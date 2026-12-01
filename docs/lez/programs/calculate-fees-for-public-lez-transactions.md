---
title: Calculate the fees for public LEZ transactions
doc_type: procedure
user_type: developer
product: lez
topics: [lez, fees, gas, wallet]
steps_layout: sectioned
authors: erhant, kashepavadan
owner: logos
doc_version: 1
slug: calculate-fees-for-public-lez-transactions
sidebar_position: 2
---

# Calculate the fees for public LEZ transactions

#### Send public transactions on a local LEZ sequencer and work out what each one reserved, paid, and got refunded.

:::tip[Version]
This document is accurate for **Testnet v0.4.0**.
:::

Every [public](../../get-started/glossary.md#public-account) transaction you submit to the [Logos Execution Zone](../../get-started/glossary.md#logos-execution-zone) (LEZ) carries a signed fee declaration. The sequencer rejects a transaction without one instead of running it for free. The declaration names a payer, which must be one of the transaction's signers, along with a gas limit, a tip, and a maximum fee. The LEZ wallet builds it for you on every public transaction, and can simulate the transaction first to show you what it will cost.

The fee has two parts, each priced by its own per-block base fee: execution gas for the [program](../../get-started/glossary.md#program) cycles a transaction uses, and storage gas for its serialised size in bytes. The sequencer first holds a reserve from the payer that covers the whole gas limit. It then runs the transaction metered under that limit and refunds the part it didn't use:

```text
reserve = gas_limit × base_fee_exec + tx_bytes × base_fee_stor + tip
actual  = min(cycles, gas_limit) × base_fee_exec + tx_bytes × base_fee_stor + tip
refund  = reserve − actual
```

A transaction that reverts stays in the block and still pays: up to the point of the revert for a clean non-zero exit, or the full gas limit for a panic or out-of-gas.

This procedure runs a standalone sequencer on your machine, simulates and sends native transfers, and checks each fee against the transaction's receipt and the payer's balance. It's intended for wallet and app developers who need to size balances, choose gas limits, and explain charges to their users.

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
- The Risc0 toolchain:

   ```bash
   curl -L https://risczero.com/install | bash
   rzup install
   ```

- [`just`](https://github.com/casey/just) (**1.38 or later**), `curl`, and `git`.

:::

## What to expect

- You can read a transaction's gas limit, reserve, and fee from the wallet's dry run before you send it.
- You can work out the reserve, the charge, and the refund of a public transaction from its gas limit, its size, and the current base fees, and check them against the transaction's receipt and the payer's balance.
- You can see how a tip and a lower gas limit change the fee, and how the wallet handles a transaction that would revert.

## Step 1: Start a local sequencer

The standalone sequencer runs a local LEZ with no Logos Blockchain node and no Docker. Its local genesis funds two test accounts, so you need no tokens.

1. Clone the LEZ repository and check out the `v0.4.1` release, which the testnet runs:

   ```bash
   git clone https://github.com/logos-blockchain/logos-execution-zone
   cd logos-execution-zone
   git checkout v0.4.1
   ```

1. Start the sequencer. It stays in the foreground and serves RPC on `127.0.0.1:3040`:

   ```bash
   RISC0_DEV_MODE=1 just run-sequencer-standalone
   ```

   - The first run builds the sequencer in release mode, which takes several minutes. It then sets up a sequencer home in `lez/sequencer/service/sequencer_home` from `lez/sequencer/service/networks/local.json`, which holds the local genesis.
   - `RISC0_DEV_MODE=1` skips proof generation and verification. Use it on a local chain only.

   **Expected result:** the sequencer keeps running in the foreground, and the `getFeeState` call in Step 2 answers.

Run every command in the following steps in a second terminal, from the repository root.

## Step 2: Read the current base fees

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
   | `height` | The block the quote applies to. It advances with every block while the sequencer runs, so expect a larger number than the sample above. |
   | `base_fee_exec` | Price of one cycle of execution gas. Starts at the minimum of `8`. |
   | `base_fee_stor` | Price of one byte of storage gas. Starts at the minimum of `8`. |
   | `next_base_fee_*_floor`, `next_base_fee_*_ceiling` | The range each base fee can move to in the next block. It moves by at most 12.5% per block. |
   | `max_gas_exec` | Execution gas a block can hold, `10000000` cycles. A transaction's gas limit can't exceed it. |
   | `max_gas_stor` | Storage gas a block can hold, `1000000` bytes. |

   Each block targets half of its maximum. A busier block raises the base fee for the next one and a quieter block lowers it, never below `8`. On an idle local chain both stay at `8`, which keeps the arithmetic in the next steps exact.

## Step 3: Import the funded test accounts

1. Import the two funded genesis accounts that the recipe ships private keys for:

   ```bash
   just wallet-import-test-accounts
   ```

   The first wallet command builds the wallet, asks you to set a password, and prints a recovery phrase for the new local wallet. Later commands ask for the password again.

   **Expected result:** the command lists both imported `Public/…` accounts.

1. Check each account's balance, and record the account that holds `10000000000000` as the sender and the other, which holds `20000000000000`, as the recipient:

   ```bash
   just run-wallet account get --account-id Public/<account-id>
   ```

The following steps use `SENDER` and `RECIPIENT` for those two account IDs.

## Step 4: Simulate a native transfer

A dry run executes the transaction against the sequencer's current state and prints its cost without sending anything.

1. Simulate sending 100 from the sender to the recipient:

   ```bash
   just run-wallet --dry-run auth-transfer send \
     --from Public/SENDER --to Public/RECIPIENT --amount 100
   ```

   **Expected result:** a report like the following, with your values:

   ```text
   Dry run: nothing sent
     fee payer:        <SENDER>
     declared gas:     <gas limit>
     metered cycles:   <cycles>
     wire bytes:       <bytes>
     base fees:        exec 8 / stor 8 (height <n>)
     fee at head:      <fee> (tip 0)
     reserve at head:  <reserve> (max fee <max fee>)
     signer authority: <actors>
     action:           applies
   ```

1. Check each value against the formulas:

   | Line | What it is |
   |:---|:---|
   | `fee payer` | The first funded signing account of the transaction, here the sender. |
   | `metered cycles` | The execution gas the transfer used in the simulation. |
   | `declared gas` | The gas limit the wallet declares: the metered cycles plus a 25% margin, rounded up. The margin is the wallet's `public_gas_margin_percent` setting. |
   | `wire bytes` | The transaction's serialised size, which it pays storage gas on. |
   | `fee at head` | `cycles × base_fee_exec + wire_bytes × base_fee_stor + tip`: what the transaction is charged if the base fees don't move before it's included. |
   | `reserve at head` | `gas_limit × base_fee_exec + wire_bytes × base_fee_stor + tip`: what the sequencer holds from the payer at admission. It's also the lowest maximum fee the sequencer accepts. |
   | `max fee` | The cap the wallet declares: the reserve priced at the base fees after 5 blocks of the steepest climb, the wallet's `fee_headroom_blocks` setting. The transaction stays valid while the base fees rise for that many blocks. |

## Step 5: Send the transfer and check the fee

1. Read the sender's balance before the transfer:

   ```bash
   just run-wallet account get --account-id Public/SENDER
   ```

   **Expected result:** `Balance 10000000000000, nonce 0`.

1. Send the transfer:

   ```bash
   just run-wallet auth-transfer send \
     --from Public/SENDER --to Public/RECIPIENT --amount 100
   ```

   **Expected result:** `Transaction hash is <hash>`, then `Transaction is included in block <n>`.

1. Read the transaction's receipt. Replace `<hash>` with the transaction hash:

   ```bash
   curl -s -X POST http://127.0.0.1:3040 -H 'Content-Type: application/json' \
     -d '{"jsonrpc":"2.0","id":1,"method":"getTransactionReceipt","params":["<hash>"]}'
   ```

   **Expected result:** `{"success":true,"fee":{"gas_exec":…,"gas_stor":…,"fee_base":…,"tip":0,"refund":…}}` in `result`.

   | Field | What it is |
   |:---|:---|
   | `success` | `true` if the transaction applied, `false` if it reverted and still paid. |
   | `gas_exec` | The execution gas charged: the metered cycles, at most the gas limit. |
   | `gas_stor` | The storage gas charged: the transaction's bytes. |
   | `fee_base` | `gas_exec × base_fee_exec + gas_stor × base_fee_stor`. |
   | `tip` | The tip paid to the block producer. |
   | `refund` | The part of the reserve returned to the payer: `reserve − fee_base − tip`. |

1. Read the sender's balance again, and check the fee against the change:

   ```text
   fee = 10000000000000 − 100 − <new balance> = fee_base + tip
   ```

   **Expected result:** the nonce is `1`, and the fee equals the dry run's `fee at head`, as long as the base fees stayed at `8`. The sender needed to hold the whole reserve at admission, but paid only the fee.

## Step 6: Add a tip and set the gas limit

The global fee options override the wallet's defaults for one command. Try them with a dry run first.

1. Simulate the same transfer with a tip of `1000`:

   ```bash
   just run-wallet --dry-run --tip 1000 auth-transfer send \
     --from Public/SENDER --to Public/RECIPIENT --amount 100
   ```

   **Expected result:** `fee at head` and `reserve at head` are both `1000` higher than in Step 4. The tip goes to the block producer on top of the base fees.

1. Simulate the transfer with a gas limit below its metered cycles:

   ```bash
   just run-wallet --dry-run --gas-limit 1 auth-transfer send \
     --from Public/SENDER --to Public/RECIPIENT --amount 100
   ```

   **Expected result:** if the transfer meters any cycles, the report's last line reads `action REVERTS:` followed by the reason and `(fee is still charged)`. Sending it without `--dry-run` fails with `The transaction reverts when simulated and would still pay its fee, so it was not sent:` and the reason.

   - To send a transaction whose simulation reverts anyway, add `--allow-revert`. It's included in a block and charged its full gas limit plus storage, its payer's nonce advances, and nothing else changes. The wallet still prints `Transaction is included in block <n>`, and the transaction's receipt has `"success":false`.

:::warning
The imported private keys are public test keys from the local network configuration, so never use them outside a local chain.
:::

## Troubleshooting

### Step 1 panics with `Failed to execute genesis transaction`

`r0vm`, the Risc0 zkVM the guest programs run in, may not be installed or not on `PATH`. Run `r0vm --version`. If the command is missing, run `rzup install` again and make sure `~/.risc0/bin` is on your `PATH`.

### The sequencer refuses the transaction because the payer can't fund the reserve

The sequencer's message reads `payer <account> holds <balance> but the fee reserve is <reserve>`. The payer's balance is below the reserve, which covers the whole gas limit, not just the fee. Fund the payer above the dry run's `reserve at head`, or lower the gas limit with `--gas-limit`.

### A transaction is included but nothing changed

The payer's balance dropped and its nonce advanced, but the expected state change is missing. The transaction reverted, and the wallet doesn't report reverts of public transactions: its receipt from `getTransactionReceipt` has `"success":false`. Run the same command with `--dry-run` to see the revert reason, and raise the gas limit if it ran out of gas.

### Known constraints

- The wallet doesn't print the fee a transaction paid. The dry run predicts it, and the transaction's receipt from `getTransactionReceipt` reports it.
- Privacy-preserving transactions also pay fees, from inside the proof. Their fee covers a fixed proof verification charge plus the transaction's bytes, so a dry run of a private transfer reports a different set of values.
