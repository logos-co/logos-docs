---
title: Calculate the fees for privacy-preserving LEZ transactions
doc_type: procedure
user_type: cli_user
product: lez
topics: [lez, fees, gas, wallet, privacy]
steps_layout: sectioned
authors: erhant, kashepavadan
owner: logos
doc_version: 1
slug: calculate-fees-for-privacy-preserving-lez-transactions
sidebar_position: 3
---

# Calculate the fees for privacy-preserving LEZ transactions

#### Send privacy-preserving transactions on a local LEZ sequencer, pay their fees inside the proof or through a public signer, and account for every reserve, charge, and refund.

:::tip[Version]
This document is accurate for **Testnet v0.4.0**.
:::

Privacy-preserving transactions on the [Logos Execution Zone](../../get-started/glossary.md#logos-execution-zone) (LEZ) pay fees from LEZ v0.4 onwards. A transaction that touches a [private account](../../get-started/glossary.md#private-account) pays its fee in one of two ways, never both:

- **Paid in the proof.** An owned private account pays. The proof debits it privately and sends a reserve to the public fee inbox from a blinded alias of the account, so observers see the amounts but not the payer. The sequencer refunds the surplus to that alias as a pending credit, which the account's next transaction claims.
- **Declared by a public signer.** A [public account](../../get-started/glossary.md#public-account) that signs the transaction declares the fee, and pays it like a public transaction. The payer is visible next to the transaction, and the private participants stay hidden.

Either way, the execution gas includes a flat `409764` for verifying the proof, and the storage gas is the transaction's size in bytes, with the proof charged at a fixed size. For a fee paid in the proof:

```text
reserve  ≥ 409764 × base_fee_exec + tx_bytes × base_fee_stor + tip      (checked at admission)
actual   = (409764 + public cycles) × base_fee_exec + tx_bytes × base_fee_stor
surplus  = reserve − actual − tip
refund   = surplus, if it is above 1000000; otherwise the surplus is added to the tip
```

The wallet sets the reserve to the fee at the base fees after five blocks of the steepest climb, capped at what the payer holds and never below the fee at the current base fees, so it covers base fees that rise while the proof is generated. For how base fees, gas limits, and refunds work for public transactions, see [Calculate the fees for public LEZ transactions](./calculate-fees-for-public-lez-transactions.md).

This procedure runs a standalone sequencer on your machine and sends shielded and deshielded native transfers between public and private accounts. It's intended for wallet and app developers who need to fund private accounts for the reserve, pick the payer, and explain why a private balance dropped by more than the fee. It uses a local LEZ sequencer and dev-mode proofs, so you need no testnet tokens and no GPU.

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

- You can work out the reserve, the charge, and the refund of a privacy-preserving transaction, and check them against a dry run and the transaction's receipt.
- You can claim a pending refund back into a private balance, or send it straight to a public account.
- You can choose whether a private account pays inside the proof or a public signer declares the fee.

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

## Step 2: Set up the wallet

Run every command in the following steps in a second terminal from the repository root.

1. Set the wallet's environment for this terminal:

   ```bash
   export LEE_WALLET_PASSWORD=
   export RISC0_DEV_MODE=1
   export SUPPRESS_VERBOSE_PRINTS=1
   ```

   | Variable | Effect |
   |:---|:---|
   | `LEE_WALLET_PASSWORD` | Empty: skips the password prompt and leaves the wallet storage unencrypted. |
   | `RISC0_DEV_MODE` | The wallet proves privacy-preserving transactions itself. `1` generates dev-mode proofs, which take seconds instead of minutes. |
   | `SUPPRESS_VERBOSE_PRINTS` | Stops the wallet from printing each included transaction in full. |

1. Read the current base fees:

   ```bash
   curl -s -X POST http://127.0.0.1:3040 -H 'Content-Type: application/json' \
     -d '{"jsonrpc":"2.0","id":1,"method":"getFeeState","params":[]}'
   ```

   **Expected result:** both base fees are at their minimum of `8`, and stay there on an idle local chain:

   ```json
   {"jsonrpc":"2.0","id":1,"result":{"height":5,"base_fee_exec":8,"base_fee_stor":8,"next_base_fee_exec_floor":8,"next_base_fee_exec_ceiling":9,"next_base_fee_stor_floor":8,"next_base_fee_stor_ceiling":9,"max_gas_exec":10000000,"max_gas_stor":1000000}}
   ```

1. Import the two funded genesis accounts:

   ```bash
   just wallet-import-test-accounts
   ```

   The first wallet command builds the wallet and prints a recovery phrase for the new local wallet.

1. Export the account IDs. Account A starts with a balance of `10000000000000` and account B with `20000000000000`:

   ```bash
   export A=7VDm7YRPvimbZgCzuFqCGf6RwPsTV3XY5W9DzT71oain
   export B=6AtC7ekAeMXh9QgiBoUnsb69SVEnCy9DMhCy4nmJDbkh
   ```

1. Create a private account. It exists only in the wallet until a transaction credits it:

   ```bash
   just run-wallet account new private
   ```

   **Expected result:**

   ```text
   Generated new account with account_id Private/<private-account-id> at path /0
   With npk <nullifier-public-key>
   With vpk <viewing-public-key>
   ```

   The viewing public key prints as one line of about 2,000 hexadecimal characters. Only the account ID matters for this procedure.

1. Export the private account's ID, replacing `<private-account-id>` with the one the wallet printed:

   ```bash
   export P=<private-account-id>
   ```

## Step 3: Shield tokens with a fee declared by the public sender

A shield sends from a public account to a private one. P holds nothing yet, so it can't pay inside the proof, and the wallet has the public sender A declare the fee instead.

1. Dry-run a transfer of `1000000000` from A to P. Nothing is proven or sent:

   ```bash
   just run-wallet --dry-run auth-transfer send --from Public/$A --to Private/$P --amount 1000000000
   ```

   **Expected result:** the report of a fee declared by a public signer, in the same form as a public transaction's:

   ```text
   Dry run: nothing sent
     fee payer:        7VDm7YRPvimbZgCzuFqCGf6RwPsTV3XY5W9DzT71oain
     declared gas:     409764
     metered cycles:   0
     wire bytes:       235694
     base fees:        exec 8 / stor 8 (height 15)
     fee at head:      5163664 (tip 0)
     reserve at head:  5163664 (max fee 8390954)
     signer authority: 7VDm7YRPvimbZgCzuFqCGf6RwPsTV3XY5W9DzT71oain under 11111111111111111111111111111111
     action:           applies
   ```

   The declared gas is the gas for verifying the proof. The transaction runs no public program cycles, so the reserve equals the fee:

   ```text
   fee     = (409764 verification gas + 235694 wire bytes) × 8 = 5163664
   max fee = (409764 + 235694) × 13                          = 8390954
   ```

1. Send the transfer:

   ```bash
   just run-wallet auth-transfer send --from Public/$A --to Private/$P --amount 1000000000
   ```

   **Expected result:**

   ```text
   WARNING: proving in dev mode. This will not generate valid, secure proofs.
   WARNING: Proving in dev mode does not generate a valid receipt. Receipts generated from this process are invalid and should never be used in production.
   Transaction hash is <tx-hash>
   Transaction is included in block <n>
   ```

   `RISC0_DEV_MODE=1` prints both warnings before every send in this procedure. They're expected on a local chain.

1. Read the receipt, replacing `<tx-hash>` with the hash the wallet printed:

   ```bash
   curl -s -X POST http://127.0.0.1:3040 -H 'Content-Type: application/json' \
     -d '{"jsonrpc":"2.0","id":1,"method":"getTransactionReceipt","params":["<tx-hash>"]}'
   ```

   **Expected result:** `gas_exec` is the verification gas, and nothing is refunded:

   ```json
   {"jsonrpc":"2.0","id":1,"result":{"success":true,"fee":{"gas_exec":409764,"gas_stor":235694,"fee_base":5163664,"tip":0,"refund":0}}}
   ```

1. Read both balances:

   ```bash
   just run-wallet account get --account-id Public/$A
   just run-wallet account get --account-id Private/$P
   ```

   **Expected result:** A paid the amount and the fee, `10000000000000 − 1000000000 − 5163664`, and P received the full amount:

   ```text
   Balance 9998994836336, nonce 1
   Balance 1000000000, nonce <large number>
   ```

   - P's balance is read from the wallet's local storage. The chain doesn't see it.
   - A private account's nonce isn't a counter, so it differs on every run.

## Step 4: Deshield tokens with the fee paid in the proof

A deshield sends from a private account to a public one. P now holds enough to cover the fee, so it pays inside the proof.

1. Dry-run a transfer of `1000` from P to B:

   ```bash
   just run-wallet --dry-run auth-transfer send --from Private/$P --to Public/$B --amount 1000
   ```

   **Expected result:** the report of a fee paid in the proof:

   ```text
   Dry run: nothing proven or sent
     public cycles:  0
     wire bytes:     237526
     base fees:      exec 8 / stor 8 (height 27)
     fee at head:    5178320
     headroom:       5 blocks, up to exec 13 / stor 13 (8414770)
     reserve:        8414770 (tip 0, surplus refunded)
     fee payer:      <private-account-id>
     signer authority: none
     claims:         0 pending credit(s), 0 to the payer
     refund to:      the payer's alias
   ```

   | Field | Meaning |
   |:---|:---|
   | `public cycles` | Execution gas the transaction's public part uses, on top of the verification gas. |
   | `wire bytes` | The transaction's size, which it pays storage gas for. |
   | `fee at head` | The fee at the current base fees. |
   | `headroom` | How many blocks of the steepest climb the reserve covers, the base fees it prices at, and the fee at those base fees. |
   | `reserve` | What the proof debits from the payer. |
   | `fee payer` | The private account that pays, P. |
   | `claims` | Pending credits to the payer that this transaction claims first. |
   | `refund to` | Where the surplus goes. |

   The fee is priced at `8` and the reserve at `13`:

   ```text
   fee at head = (409764 + 237526) × 8  = 5178320
   reserve     = (409764 + 237526) × 13 = 8414770
   ```

1. Send the transfer:

   ```bash
   just run-wallet auth-transfer send --from Private/$P --to Public/$B --amount 1000
   ```

1. Read the receipt, replacing `<tx-hash>` with the hash the wallet printed:

   ```bash
   curl -s -X POST http://127.0.0.1:3040 -H 'Content-Type: application/json' \
     -d '{"jsonrpc":"2.0","id":1,"method":"getTransactionReceipt","params":["<tx-hash>"]}'
   ```

   **Expected result:** the surplus of the reserve, `8414770 − 5178320 = 3236450`, is refunded:

   ```json
   {"jsonrpc":"2.0","id":1,"result":{"success":true,"fee":{"gas_exec":409764,"gas_stor":237526,"fee_base":5178320,"tip":0,"refund":3236450}}}
   ```

1. Read P's balance:

   ```bash
   just run-wallet account get --account-id Private/$P
   ```

   **Expected result:** P lost the amount and the whole reserve, `1000000000 − 1000 − 8414770`:

   ```text
   Balance 991584230, nonce <large number>
   ```

1. List the wallet's pending credits:

   ```bash
   just run-wallet pending list
   ```

   **Expected result:** one pending credit. The refund was published to the alias the fee was paid from, and waits there:

   ```text
   Latest block is <n>
   Syncing to block <n>. Blocks to sync: <k>
   Synced to block <n> in <duration>
   Message 18: to <alias> at program 11111111111111111111111111111111, from <fee inbox> at program 11111111111111111111111111111111, 17 bytes
   ```

## Step 5: Claim the refund

The next transaction from P claims the pending refund before it runs. This step also sends that transaction's own refund straight to B, which the transaction credits anyway, so nothing is left pending.

1. Dry-run a second transfer of `1000` from P to B, with `--refund-to`:

   ```bash
   just run-wallet --dry-run --refund-to $B auth-transfer send --from Private/$P --to Public/$B --amount 1000
   ```

   **Expected result:** the transaction claims the pending refund, and refunds its own surplus to B:

   ```text
     reserve:        8398832 (tip 0, surplus refunded)
     fee payer:      <private-account-id>
     signer authority: none
     claims:         1 pending credit(s), 3236450 to the payer
     refund to:      6AtC7ekAeMXh9QgiBoUnsb69SVEnCy9DMhCy4nmJDbkh
   ```

1. Send it:

   ```bash
   just run-wallet --refund-to $B auth-transfer send --from Private/$P --to Public/$B --amount 1000
   ```

1. Read the receipt, replacing `<tx-hash>` with the hash the wallet printed:

   ```bash
   curl -s -X POST http://127.0.0.1:3040 -H 'Content-Type: application/json' \
     -d '{"jsonrpc":"2.0","id":1,"method":"getTransactionReceipt","params":["<tx-hash>"]}'
   ```

   **Expected result:**

   ```json
   {"jsonrpc":"2.0","id":1,"result":{"success":true,"fee":{"gas_exec":409764,"gas_stor":236300,"fee_base":5168512,"tip":0,"refund":3230320}}}
   ```

1. Read B's balance, and check that nothing is pending:

   ```bash
   just run-wallet account get --account-id Public/$B
   just run-wallet pending list
   ```

   **Expected result:** B received both transfers and the second refund, `20000000000000 + 1000 + 1000 + 3230320`. `pending list` prints no credits:

   ```text
   Balance 20000003232320, nonce 0
   ```

1. Read P's balance:

   ```bash
   just run-wallet account get --account-id Private/$P
   ```

   **Expected result:** `991584230 + 3236450 − 1000 − 8398832`. The first refund came back into P, and the second transfer cost P its whole reserve, because its refund went to B:

   ```text
   Balance 986420848, nonce <large number>
   ```

## Step 6: Choose the fee payer

When you don't name a payer, the wallet picks the first that applies:

- A private account of the transaction that authorises it and holds the reserve.
- Another owned private account that holds the reserve.
- A public signer of the transaction, through a declared fee.

Where the transaction's public part can fail, the payer's own balance must cover the fee, otherwise the third option applies. Pass `--fee-payer` to choose the payer for one command.

1. Dry-run another shield from A to P, now that P is funded:

   ```bash
   just run-wallet --dry-run auth-transfer send --from Public/$A --to Private/$P --amount 1000
   ```

   **Expected result:** P pays inside the proof, although A signs the transaction:

   ```text
     reserve:        8419164 (tip 0, surplus refunded)
     fee payer:      <private-account-id>
     signer authority: 7VDm7YRPvimbZgCzuFqCGf6RwPsTV3XY5W9DzT71oain under 11111111111111111111111111111111
   ```

1. Dry-run the same shield with A as the payer:

   ```bash
   just run-wallet --dry-run --fee-payer Public/$A auth-transfer send --from Public/$A --to Private/$P --amount 1000
   ```

   **Expected result:** A declares the fee, and the reserve equals the fee at head:

   ```text
   Dry run: nothing sent
     fee payer:        7VDm7YRPvimbZgCzuFqCGf6RwPsTV3XY5W9DzT71oain
     declared gas:     409764
     fee at head:      5163400 (tip 0)
     reserve at head:  5163400 (max fee 8390525)
   ```

   A declared fee holds no more than the fee, because a public payer is refunded in the same block. A fee paid in the proof holds a larger reserve, and the private account waits for its refund until its next transaction.

:::warning
The imported private keys are public test keys from the local network configuration, so never use them outside a local chain. `RISC0_DEV_MODE=1` disables proving and proof verification, and an empty `LEE_WALLET_PASSWORD` leaves the keys of private accounts unencrypted: use both on a local chain only. The sequencer's RPC has no authentication. It listens on `127.0.0.1:3040` by default, so only widen it with `--rpc-listen-address` behind a firewall.
:::

## Fee flags and privacy

These global wallet flags apply to one command:

| Flag | Effect |
|:---|:---|
| `--dry-run` | Simulates the transaction and reports its cost. Nothing is proven or sent. |
| `--fee-payer <ACCOUNT>` | `Private/<id>`: an owned private account pays inside the proof. `Public/<id>`: a public account the transaction already signs with declares the fee. |
| `--refund-to <ACCOUNT_ID>` | Refunds the surplus of a fee paid in the proof to this public account instead of the payer's alias. |
| `--tip <AMOUNT>` | Adds a tip on top of the base fees, declared or paid inside the proof. |
| `--fee-headroom <BLOCKS>` | Prices the reserve this many blocks of the steepest climb past the quote. |
| `--gas-limit`, `--max-fee` | Apply when a public signer declares the fee. |

The wallet setting `fee_headroom_blocks` sets the default headroom, `5`, which prices the reserve up to about 80% above the quote at the 12.5% per-block cap. The cap is an integer `base_fee / 8` per block, so near the minimum base fee of `8` the climb is a flat `+1` a block and the reserve lands lower: the dry runs above price `8` at `13`. Add the key to `lez/wallet/configs/debug/wallet_config.json` to change it.

How the fee is paid decides what an observer learns:

- A fee paid in the proof hides the payer, but not the amounts: the reserve, the refund, and so the fee are public.
- When the proof carries a fee fallback, an observer can tell which of the transaction's private updates belongs to the payer. Nothing links two transactions of the same account.
- `--refund-to` makes the refund immediate, but names a public account. Use it only for an account the transaction credits anyway, or the refund links the transaction to that account.
- A public payer is visible next to the transaction. Paying for several privacy-preserving transactions from the same public account links them together.

## Troubleshooting

### `Fee payer <id> holds <n>, short of the fee of <m>`

The private account that pays holds less than the fee. The error ends with `fund it first, or have a public signer pay the fee`. When the transaction's public part can fail, the payer must cover the fee from what it already holds, so a fresh private account can't pay for a transaction out of what that transaction sends it. Fund the private account first, or, for a transaction that a public account signs, pass `--fee-payer Public/<id>`.

### `Privacy-preserving transaction has no account to pay its fee`

No owned private account holds the reserve, and no public account signs the transaction. Fund a private account, or send from a public account.

### `Can not pay for operation`

The private account the transfer sends from holds less than the amount. The wallet reports this before it prices any fee, so the message mentions neither the balance nor the fee. Read the balance with `just run-wallet account get --account-id Private/<id>`, then lower the amount or fund the account.

### The wallet prints `Incorrect fee`

The sequencer refused the transaction at admission. The reserve was below the verification, storage, and tip at the current base fees, which happens when base fees rose past the headroom while the proof was generated. The wallet prices the reserve and proves again a few times before giving up, so this shows only on a busy chain. Send again with a larger `--fee-headroom`.

A transaction built by hand gets the same error if it pays its fee in the proof without a fee fallback while its public part can fail.

### `Transaction reverted: its fee was charged and nothing else applied`

The transaction's public part failed, or ran out of the cycles the reserve pays for, and the sequencer applied the fee fallback instead: the payer paid, and no other account changed. The surplus is refunded as usual. Run the command with `--dry-run` to see the public cycles, and raise `--fee-headroom` if the public part needs more room.

### The private balance dropped by the whole reserve

The refund is a pending credit at the payer's alias until the account's next transaction claims it. Check `just run-wallet pending list`. A surplus of `1000000` or less is never refunded; it is added to the tip.

### A pending refund isn't claimed

The dry run shows `claims: 0 pending credit(s)`, although `pending list` shows a credit. The wallet is too far behind the chain head to claim it safely. Run `just run-wallet account sync-private --yes`, then send again.

### `Your installation of the r0vm server is not compatible with your host's risc0-zkvm crate`

`r0vm` is missing or at the wrong version. Run `r0vm --version`: it should report `risc0-r0vm 3.1.0`. If it doesn't, run `rzup install r0vm 3.1.0`.

### Known constraints

- The reserve leaves the private account in full. Size private balances for the reserve, not for the fee.
- With real proofs, proving takes several minutes, long enough for base fees to move. The headroom exists for that.
- A tip doesn't change the order of transactions in a block yet.
- A dry run lets the public part of a privacy-preserving transaction run up to 32M cycles, but the sequencer allows at most 10M cycles, the most execution gas one block holds. A public part between the two passes the dry run and then runs out of gas at settlement. It's charged through the fee fallback, or, without one and without a public signer that declares the fee, dropped unpaid.
- A privacy-preserving transaction must pay a fee, in the proof or through a public signer's declaration. One that does neither is rejected with `MissingPrivateFee`.
