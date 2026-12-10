---
title: Calculate the fees for public LEZ transactions
doc_type: procedure
user_type: developer
product: lez
topics: [lez, fees, gas, wallet]
steps_layout: sectioned
authors: erhant, kashepavadan
owner: logos
doc_version: 2
slug: calculate-fees-for-public-lez-transactions
sidebar_position: 2
---

# Calculate the fees for public LEZ transactions

#### Send public transactions on a local LEZ sequencer and work out what each one reserved, paid, and got refunded.

:::tip[Version]
This document is accurate for **Testnet v0.4.0**.
:::

Every [public](../../get-started/glossary.md#public-account) transaction you submit to the [Logos Execution Zone](../../get-started/glossary.md#logos-execution-zone) (LEZ) carries a signed fee declaration. The sequencer rejects a transaction without one instead of running it for free. The declaration names a payer, which must be one of the transaction's signers, along with a gas limit, a tip, and a maximum fee. The LEZ wallet simulates every public transaction it sends by default, and builds the declaration from the result.

A transaction's fee has two parts, each priced by its own per-block base fee: execution gas for the [program](../../get-started/glossary.md#program) cycles a transaction uses, and storage gas for its serialised size in bytes. The sequencer first holds a reserve from the payer that covers the whole gas limit. It then runs the transaction metered under that limit and refunds the part it didn't use:

```text
reserve = gas_limit × base_fee_exec + tx_bytes × base_fee_stor + tip
actual  = min(cycles, gas_limit) × base_fee_exec + tx_bytes × base_fee_stor + tip
refund  = reserve − actual
```

A transaction that reverts stays in the block and still pays: up to the point of the revert for a clean non-zero exit, or the full gas limit for a panic, out-of-gas, or most other failures.

This procedure runs a standalone sequencer on your machine, sends native transfers and program calls, and works out each fee. The wallet reports the cost before sending with `--dry-run`, and the sequencer reports it after inclusion through `getTransactionReceipt`. It's intended for wallet and app developers who need to size balances, choose gas limits, and explain charges to their users. It uses a local LEZ sequencer, so you need no testnet tokens.

:::info[Prerequisites]

- A supported OS:
   - Linux
   - macOS
- Build dependencies for the LEZ repository:
   - On Ubuntu or Debian:

     ```bash
     sudo apt install build-essential clang libclang-dev libssl-dev pkg-config libpcsclite-dev
     ```

   - On macOS:

     ```bash
     xcode-select --install
     brew install pkg-config openssl
     ```

- [Rust](https://www.rust-lang.org/tools/install), installed with `rustup`. The repository's `rust-toolchain.toml` selects Rust 1.98.1 for you.
- The Risc0 toolchain, with `r0vm` at version 3.1.0. Restart your shell after the first command:

   ```bash
   curl -L https://risczero.com/install | bash
   rzup install
   rzup install r0vm 3.1.0
   ```

- [`just`](https://github.com/casey/just) (**1.38 or later**), `curl`, and `git`.

:::

## What to expect

- You can work out the reserve, the charge, and the refund of a public transaction, and check them against a dry run and the transaction's receipt.
- You can tell a transaction that pays storage gas only from one that also pays execution gas.
- You can recognise a reverted transaction from its receipt, and see that it was charged without changing any other state.

## Step 1: Start a local sequencer

The standalone sequencer runs a local LEZ with no [Logos Blockchain](../../get-started/glossary.md#logos-blockchain) node and no Docker. Its genesis funds two test [accounts](../../get-started/glossary.md#account), so you need no tokens.

1. Clone the LEZ repository and check out the `v0.4.1` release:

   ```bash
   git clone https://github.com/logos-blockchain/logos-execution-zone
   cd logos-execution-zone
   git checkout v0.4.1
   ```

   - If you reuse an existing clone, run `just clean` to start from an empty chain. It deletes the local chain data and the wallet storage in `lez/wallet/configs/debug`, then ends by tearing down the Compose projects. Without a running Docker daemon that last part stops with `failed to connect to the docker API`, which you can ignore: the chain data is already gone by then.

1. Start the sequencer. It stays in the foreground, serves RPC on `127.0.0.1:3040`, and produces a block every 15 seconds:

   ```bash
   RISC0_DEV_MODE=1 just run-sequencer-standalone
   ```

   The first run builds the sequencer in release mode, which takes several minutes.

   **Expected result:** the log shows that the RPC server started, then a new block every 15 seconds:

   ```text
   RPC Server Actor spawned
   Publishing block block_id=2 pin=<msg-id>
   ```

   - `RISC0_DEV_MODE=1` skips proof generation and verification. Use it on a local chain only.

## Step 2: Read the current base fees

Run every command in the following steps in a second terminal from the repository root.

1. Ask the sequencer for its fee state:

   ```bash
   curl -s -X POST http://127.0.0.1:3040 -H 'Content-Type: application/json' \
     -d '{"jsonrpc":"2.0","id":1,"method":"getFeeState","params":[]}'
   ```

   **Expected result:**

   ```json
   {"jsonrpc":"2.0","id":1,"result":{"height":2,"base_fee_exec":8,"base_fee_stor":8,"next_base_fee_exec_floor":8,"next_base_fee_exec_ceiling":9,"next_base_fee_stor_floor":8,"next_base_fee_stor_ceiling":9,"max_gas_exec":10000000,"max_gas_stor":1000000}}
   ```

   | Field | Meaning |
   |:---|:---|
   | `height` | The block the quote applies to. It advances every 15 seconds while the sequencer runs, so expect a larger number than the sample above. |
   | `base_fee_exec` | Price of one cycle of execution gas. Starts at the minimum of `8`. |
   | `base_fee_stor` | Price of one byte of storage gas. Starts at the minimum of `8`. |
   | `next_base_fee_*_floor`, `next_base_fee_*_ceiling` | The range each base fee can move to in the next block. It moves by at most 12.5% per block, and by at least `1` when the previous block was above its target. |
   | `max_gas_exec` | Execution gas a block can hold, `10000000` cycles. A transaction's gas limit can't exceed it. |
   | `max_gas_stor` | Storage gas a block can hold, `1000000` bytes. |

   Each block targets half of its maximum. A busier block raises the base fee for the next one and a quieter block lowers it, never below `8`. On an idle local chain both stay at `8`, which keeps the arithmetic in the next steps exact.

## Step 3: Import the funded test accounts

1. Set an empty wallet password, which skips the password prompt and leaves the wallet storage unencrypted:

   ```bash
   export LEE_WALLET_PASSWORD=
   ```

1. Import the two funded genesis accounts that the recipe ships private keys for:

   ```bash
   just wallet-import-test-accounts
   ```

   The first wallet command builds the wallet and prints a recovery phrase for the new local wallet.

   **Expected result:** the output includes both accounts:

   ```text
   Imported public account Public/7VDm7YRPvimbZgCzuFqCGf6RwPsTV3XY5W9DzT71oain
   Imported public account Public/6AtC7ekAeMXh9QgiBoUnsb69SVEnCy9DMhCy4nmJDbkh
   ```

1. Export the account IDs. Account A starts with a balance of `10000000000000` and account B with `20000000000000`:

   ```bash
   export A=7VDm7YRPvimbZgCzuFqCGf6RwPsTV3XY5W9DzT71oain
   export B=6AtC7ekAeMXh9QgiBoUnsb69SVEnCy9DMhCy4nmJDbkh
   ```

## Step 4: Calculate the fee of a native transfer

A native transfer meters no execution gas, so it pays storage gas only.

1. Dry-run a transfer of 100 from A to B. The wallet simulates it and reports the cost without sending anything:

   ```bash
   just run-wallet --dry-run auth-transfer send \
     --from Public/$A --to Public/$B --amount 100
   ```

   **Expected result:**

   ```text
   Dry run: nothing sent
     fee payer:        7VDm7YRPvimbZgCzuFqCGf6RwPsTV3XY5W9DzT71oain
     declared gas:     0
     metered cycles:   0
     wire bytes:       587
     base fees:        exec 8 / stor 8 (height 30)
     fee at head:      4696 (tip 0)
     reserve at head:  4696 (max fee 7631)
     signer authority: 7VDm7YRPvimbZgCzuFqCGf6RwPsTV3XY5W9DzT71oain under 11111111111111111111111111111111
     action:           applies
   ```

   With no declared gas and no tip, the reserve equals the fee, so nothing is refunded:

   ```text
   fee     = 587 wire bytes × 8 = 4696
   reserve = 0 declared gas × 8 + 587 × 8 = 4696
   max fee = 587 × 13 = 7631
   ```

1. Send the transfer:

   ```bash
   just run-wallet auth-transfer send \
     --from Public/$A --to Public/$B --amount 100
   ```

   **Expected result:** the wallet prints the transaction hash, the block that includes it, and the transaction data, which contains the fee declaration the wallet built:

   ```text
   Transaction hash is <tx-hash>
   Transaction is included in block <n>
   Transaction data is ... fee: Some(FeeDeclaration { payer: 7VDm7YRPvimbZgCzuFqCGf6RwPsTV3XY5W9DzT71oain, gas_limit: 0, tip: 0, max_fee: 7631 }) ...
   ```

   | Field | Value the wallet sets |
   |:---|:---|
   | `payer` | A funded signing account of the transaction, here the sender. |
   | `gas_limit` | The cycles the simulation measured plus 25%, up to the wallet's `gas_limit` setting. Override it with `--gas-limit`. |
   | `tip` | `0` unless you pass `--tip`. |
   | `max_fee` | The reserve priced at the base fees after five blocks of the steepest climb, which is `13` from a base fee of `8`. It caps the reserve, not the charge. Override it with `--max-fee`, or change the number of blocks with `--fee-headroom`. |

1. Read the receipt, replacing `<tx-hash>` with the hash the wallet printed:

   ```bash
   curl -s -X POST http://127.0.0.1:3040 -H 'Content-Type: application/json' \
     -d '{"jsonrpc":"2.0","id":1,"method":"getTransactionReceipt","params":["<tx-hash>"]}'
   ```

   **Expected result:**

   ```json
   {"jsonrpc":"2.0","id":1,"result":{"success":true,"fee":{"gas_exec":0,"gas_stor":587,"fee_base":4696,"tip":0,"refund":0}}}
   ```

   | Field | Meaning |
   |:---|:---|
   | `success` | `false` if the transaction reverted. |
   | `gas_exec` | Execution gas charged, in cycles. |
   | `gas_stor` | Storage gas charged, in bytes. |
   | `fee_base` | The fee without the tip. The payer is charged `fee_base + tip`. |
   | `tip` | The tip paid to the block producer. |
   | `refund` | The part of the reserve returned to the payer. |

1. Read A's balance:

   ```bash
   just run-wallet account get --account-id Public/$A
   ```

   **Expected result:** `10000000000000 − 100 − 4696`:

   ```text
   Balance 9999999995204, nonce 1
   ```

1. Send the same transfer with a tip, which is paid on top of the base fee:

   ```bash
   just run-wallet --tip 500 auth-transfer send \
     --from Public/$A --to Public/$B --amount 100
   ```

   **Expected result:** the fee declaration includes the tip:

   ```text
   ... fee: Some(FeeDeclaration { payer: 7VDm7YRPvimbZgCzuFqCGf6RwPsTV3XY5W9DzT71oain, gas_limit: 0, tip: 500, max_fee: 7702 }) ...
   ```

   This transfer is 554 bytes, smaller than A's first one, so A pays `554 × 8 + 500 = 4932`, and `max_fee` is `554 × 13 + 500 = 7702`.

## Step 5: Deploy a program to call

Running a program requires execution gas for its cycles on top of storage gas. This procedure uses the `hello_world` example program, which appends the message it receives to its state on an account. Account B pays for the deployment, so A's balance stays easy to follow.

1. Build the example programs:

   ```bash
   cargo build --release -p example_program_deployment_methods
   export EXAMPLE_PROGRAMS_BUILD_DIR=$(pwd)/target/riscv-guest/example_program_deployment_methods/example_program_deployment_programs/riscv32im-risc0-zkvm-elf/release
   ```

1. Point the example runner at the wallet home that `just run-wallet` uses:

   ```bash
   export LEE_WALLET_HOME_DIR=$(pwd)/lez/wallet/configs/debug
   ```

1. Run the `hello_world` runner, which deploys the program and calls it once on account B:

   ```bash
   (cd examples/program_deployment && \
     cargo run --bin run_hello_world $EXAMPLE_PROGRAMS_BUILD_DIR/hello_world.bin $B $B)
   ```

   The deployment sends one transaction per bytecode segment plus one for the header, so it takes a couple of minutes after the build.

   **Expected result:** the output includes the ID of the deployed program, which differs on every deployment:

   ```text
   Deployed Program with {"program_id":"<program-id>"}
   ```

1. Export the program ID, replacing `<program-id>` with the one the runner printed:

   ```bash
   export HELLO=<program-id>
   ```

## Step 6: Calculate the fee of a program call

1. Dry-run a call to the program on account B, paid by A. The message is the `borsh` encoding of the bytes `Hola mundo!`:

   ```bash
   just run-wallet --dry-run program call --program $HELLO \
     --message-hex 0b000000486f6c61206d756e646f21 --to Public/$B --payer Public/$A
   ```

   **Expected result:** a report like the following:

   ```text
   Dry run: nothing sent
     fee payer:        7VDm7YRPvimbZgCzuFqCGf6RwPsTV3XY5W9DzT71oain
     declared gas:     8452
     metered cycles:   6761
     wire bytes:       455
     base fees:        exec 8 / stor 8 (height 71)
     fee at head:      57728 (tip 0)
     reserve at head:  71256 (max fee 115791)
     signer authority: none
     action:           applies
   ```

   The declared gas is the metered cycles plus 25%, rounded up. The payer is refunded the difference:

   ```text
   fee     = (6761 cycles + 455 wire bytes) × 8        = 57728
   reserve = (8452 declared gas + 455 wire bytes) × 8  = 71256
   refund  = 71256 − 57728                             = 13528
   max fee = (8452 + 455) × 13                         = 115791
   ```

## Step 7: Watch a reverted transaction get charged

A transaction that runs out of gas reverts but stays in the block. The payer is charged the full gas limit plus storage, and the payer's nonce advances. No other state changes.

1. Call the program with a gas limit far below what it needs:

   ```bash
   just run-wallet --gas-limit 1000 program call --program $HELLO \
     --message-hex 0b000000486f6c61206d756e646f21 --to Public/$B --payer Public/$A
   ```

   **Expected result:** the wallet simulates the call and refuses to send it:

   ```text
   Error: The transaction reverts when simulated and would still pay its fee, so it was not sent: Execution exceeded its cycle budget of 1000 cycles
   ```

1. Send it anyway with `--allow-revert`:

   ```bash
   just run-wallet --gas-limit 1000 --allow-revert program call --program $HELLO \
     --message-hex 0b000000486f6c61206d756e646f21 --to Public/$B --payer Public/$A
   ```

   **Expected result:** the wallet prints the transaction hash and `Transaction is included in block <n>`, even though the call reverted. The wallet doesn't report reverts of public transactions.

1. Read the receipt, replacing `<tx-hash>` with the hash the wallet printed:

   ```bash
   curl -s -X POST http://127.0.0.1:3040 -H 'Content-Type: application/json' \
     -d '{"jsonrpc":"2.0","id":1,"method":"getTransactionReceipt","params":["<tx-hash>"]}'
   ```

   **Expected result:** `success` is `false`:

   ```json
   {"jsonrpc":"2.0","id":1,"result":{"success":false,"fee":{"gas_exec":1000,"gas_stor":455,"fee_base":11640,"tip":0,"refund":0}}}
   ```

   The fee is `(1000 gas limit + 455 bytes) × 8 = 11640`. Running out of gas is billed at the whole gas limit, so nothing is refunded.

## Step 8: Retry with the wallet's defaults

1. Send the same call without `--gas-limit`, so the wallet declares the gas it measures:

   ```bash
   just run-wallet program call --program $HELLO \
     --message-hex 0b000000486f6c61206d756e646f21 --to Public/$B --payer Public/$A
   ```

1. Read the receipt, replacing `<tx-hash>` with the hash the wallet printed:

   ```bash
   curl -s -X POST http://127.0.0.1:3040 -H 'Content-Type: application/json' \
     -d '{"jsonrpc":"2.0","id":1,"method":"getTransactionReceipt","params":["<tx-hash>"]}'
   ```

   **Expected result:** the call succeeded, and the fee and refund match your own dry run in Step 6. If your dry run reported different metered cycles from the sample, `gas_exec`, `fee_base`, and `refund` differ here too:

   ```json
   {"jsonrpc":"2.0","id":1,"result":{"success":true,"fee":{"gas_exec":6761,"gas_stor":455,"fee_base":57728,"tip":0,"refund":13528}}}
   ```

1. Read account B with all of its program state:

   ```bash
   just run-wallet account get --raw --scope all --account-id Public/$B
   ```

   **Expected result:** `actor_states` has an entry for your program ID. Its value is the hex encoding of `Hola mundo!` twice: once from the runner in Step 5, and once from this call. The reverted call added nothing:

   ```text
   "<program-id>": "486f6c61206d756e646f21486f6c61206d756e646f21"
   ```

1. Check the total that A paid across this procedure:

   ```bash
   just run-wallet account get --account-id Public/$A
   ```

   **Expected result:** the nonce is `4`. The balance is `9999999920804` if your dry run in Step 6 reported 6761 metered cycles. Otherwise it is `9999999978532` minus your `fee at head` from Step 6:

   ```text
   Balance 9999999920804, nonce 4
   ```

   A sent `100` twice and paid `4696 + 4932 + 11640 + 57728 = 78996` for its four transactions. The refund is already back in the balance.

:::warning
The imported private keys are public test keys from the debug configuration, so never use them outside a local chain. The sequencer's RPC has no authentication. It listens on `127.0.0.1:3040` by default, so only widen it with `--rpc-listen-address` behind a firewall.
:::

## Fee flags and settings

These global wallet flags apply to one command:

| Flag | Effect |
|:---|:---|
| `--dry-run` | Simulates the transaction and reports its cost without sending it. |
| `--allow-revert` | Sends a public transaction even though its simulation reverts. |
| `--gas-limit <GAS>` | Declares this execution gas limit instead of the measured cycles plus the margin. |
| `--max-fee <AMOUNT>` | Caps the fee at this amount instead of the reserve at the base fees after the headroom. |
| `--tip <AMOUNT>` | Adds a tip on top of the base fees. The default is `0`. |
| `--fee-headroom <BLOCKS>` | Prices `max_fee` this many blocks of the steepest climb past the quote. |

Passing both `--gas-limit` and `--max-fee` skips the simulation, and with it the check for reverts.

These settings apply to every command. The shipped `lez/wallet/configs/debug/wallet_config.json` holds none of them, so each one keeps its default until you add the key to that file:

| Setting | Default | Meaning |
|:---|:---|:---|
| `gas_limit` | `10000000` | The most execution gas a transaction declares when you don't pass `--gas-limit`, and the budget it is simulated within. Change it with `just run-wallet config set gas_limit <n>`. |
| `public_gas_margin_percent` | `25` | Gas declared above the measured cycles, as a percentage. Add the key to the file to change it. |
| `fee_headroom_blocks` | `5` | Blocks of the steepest climb that `max_fee` covers, about 80% above the quote at the 12.5% cap. Add the key to the file to change it. |

## Troubleshooting

### `Your installation of the r0vm server is not compatible with your host's risc0-zkvm crate`, or `No such file or directory (os error 2)`

The LEZ programs run in `r0vm`, the Risc0 zkVM server, which is missing or at the wrong version. The build succeeds without it, so the error appears only when a program first runs. Run `r0vm --version`: it should report `risc0-r0vm 3.1.0`, matching the `risc0-zkvm` version the repository pins. If it doesn't, run `rzup install r0vm 3.1.0`, which also sets 3.1.0 as the default version `rzup` serves. That default is the one the host crate uses: it reads `RISC0_SERVER_PATH`, then the version `rzup` defaults to, and only falls back to your `PATH`.

### `The transaction reverts when simulated and would still pay its fee, so it was not sent: <reason>`

The wallet simulated the transaction, and it reverted for the reason shown. Correct the call, for example by removing a `--gas-limit` that is too low. During development, if you want to test a revert or are sure the transaction will succeed by the time it is included, pass `--allow-revert` to send it anyway.

### The wallet prints `Incorrect fee`

The sequencer refused the transaction at admission, and the payer's nonce didn't advance. The text after `Incorrect fee:` gives the reason, for example `max_fee 4000 below the fee reserve 4432` or `payer <account-id> holds 3000 but the fee reserve is 4696`. The usual causes are:

- `--max-fee` is below the reserve that a dry run reports. Raise it or leave it out.
- Base fees rose past the headroom between the quote and the submission. Send the transaction again, or raise `--fee-headroom`.
- The payer's balance is below the reserve, which a high `--gas-limit` makes larger. Fund the payer, or lower the gas limit.

A different error, `Can not pay for operation`, comes from the wallet's own checks before it sends. It means the sender holds less than the amount it's sending, or, for a privacy-preserving transaction such as a transfer to a [private account](../../get-started/glossary.md#private-account), that the fee payer holds less than the fee reserve. A dry run stops with the same error in the first case, and reports the reserve in the second.

### A transaction is included but nothing changed

The wallet printed `Transaction is included in block <n>`, the payer's balance dropped and its nonce advanced, but the expected state change is missing. Read the transaction's receipt with `getTransactionReceipt`. If `success` is `false`, the transaction reverted. If its `gas_exec` equals the gas limit it declared, the limit was probably too low: raise it with `--gas-limit <n>`, or leave the flag out, and send the transaction again.

### Program state is missing from `account get`

`account get` shows only the native `Balance` and `nonce` by default. Add `--scope all` to include program state.

### Known constraints

- This procedure covers public transactions only. Privacy-preserving transactions also pay fees in LEZ v0.4, under different rules; see [Calculate the fees for privacy-preserving LEZ transactions](./calculate-fees-for-privacy-preserving-lez-transactions.md).
- The wallet doesn't report reverts of public transactions. Read the receipt from the sequencer with `getTransactionReceipt`.
- A tip is paid to the block producer, but doesn't change the order of transactions in a block. Leave it at `0` for now.
- Native transfers pay storage gas only. Deploying a program pays storage gas plus one cycle for each byte of state that the program loader reads.
- A transaction that fails during execution is charged its whole gas limit, as in Step 7, with two exceptions that pay only the cycles that ran: a program that exits with a non-zero exit code, and an asynchronous message to a public account that the transaction doesn't declare (`UnboundAsyncDestination`). A transaction refused before execution, for example for a bad signature, pays nothing.
- The wallet declares the simulated cycles plus the margin, so a revert that the simulation misses, such as a validity window that has closed by the time the transaction is included, pays the simulated cycles plus the margin. The receipt shows only `success: false` and the fee, not the reason.
- Some transactions pay no fee: genesis transactions, sequencer injections such as bridge deposits and system upgrades, sequencer-stake operations, and the clock and fee-distribution transactions the sequencer adds to each block. Any other public transaction without a fee declaration is rejected with `MissingFeeDeclaration`.

## Next steps

- [Calculate the fees for privacy-preserving LEZ transactions](./calculate-fees-for-privacy-preserving-lez-transactions.md)
