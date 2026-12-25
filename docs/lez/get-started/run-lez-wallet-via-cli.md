---
title: Run an LEZ wallet via the CLI
doc_type: procedure
user_type: cli_user
product: lez
topics: lez
steps_layout: flat
authors: moudyellaz, kashepavadan
owner: logos
doc_version: 2
slug: run-lez-wallet-via-cli
sidebar_position: 2
---

# Run an LEZ wallet via the CLI

#### Try the wallet CLI against the live LEZ testnet.

:::tip[Version]
This document is accurate for **Testnet v0.4.0**.
:::

This procedure explains how to install the wallet CLI from the [LEZ repository](https://github.com/logos-blockchain/logos-execution-zone/) and point it at the public [LEZ](../../get-started/glossary.md#lez) testnet sequencer. It uses LEZ release [v0.4.1](https://github.com/logos-blockchain/logos-execution-zone/releases/tag/v0.4.1), which the testnet runs.

For a description of all available `wallet` commands, see the [Wallet commands reference](#wallet-commands-reference) below.

:::info[Prerequisites]

- **Rust and `cargo`**—install with [`rustup`](https://rustup.rs).
   - The wallet pins its toolchain via `rust-toolchain.toml`, so the correct version is selected automatically.
- **System build dependencies** for compiling the wallet from source:

   ```bash
  # Ubuntu / Debian
  sudo apt update
  sudo apt install git curl build-essential clang libclang-dev pkg-config libssl-dev libpcsclite-dev

  # Fedora
  sudo dnf install git curl gcc glibc-devel clang clang-devel pkgconf-pkg-config openssl-devel llvm-libs pcsc-lite-devel
  
  # macOS
  xcode-select --install
  brew install pkg-config openssl
  ```
- **`r0vm` 3.1**, which the wallet uses to run programs locally and to generate privacy proofs. Generating a privacy proof can take 7 to 10 GB of memory, so for private transactions a computer with 16 GB of RAM or more is recommended. Restart your shell after the first command:

   ```bash
   curl -L https://risczero.com/install | bash
   rzup install r0vm 3.1.0
   ```

- [A running Logos Blockchain node with funds available for bridging to the LEZ](../../blockchain/get-started/run-blockchain-node-from-cli.md#step-4-mine-tokens-to-fund-your-node).
:::

## What to expect

- You can run wallet commands against the live LEZ testnet sequencer.
- Your wallet is configured to target `https://testnet.lez.logos.co` as the sequencer address.
- Your wallet storage is encrypted with a password you choose, and every transaction pays a fee.
- You can bridge tokens from Bedrock to fund your LEZ wallet.

## Install the wallet and connect it to the testnet

1. In the LEZ repository, check out the correct release tag:

   ```sh
   git clone https://github.com/logos-blockchain/logos-execution-zone.git
   cd logos-execution-zone
   git checkout v0.4.1
   ```

   - The tag must match the programs the testnet runs.

1. Choose where the wallet keeps its configuration (`wallet_config.json`) and keys (`storage.json`). The wallet uses the directory that `LEE_WALLET_HOME_DIR` names, or `~/.lee/wallet` when the variable isn't set. Give each network its own directory, so that a testnet wallet and a local one never share keys or sync state:

   ```sh
   export LEE_WALLET_HOME_DIR=~/lez-wallets/testnet
   ```

   - Export the variable in every shell you run `wallet` from, or add it to your shell profile.
   - To keep using `~/.lee/wallet` instead, rename any existing wallet there first to avoid conflicts:

     ```sh
     mv ~/.lee/wallet ~/.lee/wallet.old 2>/dev/null || true
     ```

1. Install the wallet CLI:

   ```sh
   cargo install --path lez/wallet --locked --force
   ```

1. Point the wallet at the testnet:

   ```sh
   wallet change-network testnet
   ```

1. At `New wallet password (empty for none):` and `Repeat the wallet password:`, enter a password for the wallet storage. A forgotten password can't be recovered. If you leave it empty, the storage isn't encrypted.

1. Write down the recovery phrase that the wallet prints after `Recovery phrase:`, and store it securely.

   - The phrase restores only the accounts the wallet generates from it, with `wallet restore-keys`. It doesn't restore imported accounts, groups, or labels. Keep the secret of each imported account and each group separately.

:::note
Every later `wallet` command asks for the password at `Wallet password:`. To skip the prompt, for example in a script, set it in the `LEE_WALLET_PASSWORD` environment variable. To change the password later, run `wallet set-password`.
:::

## Verify the connection

1. Run the health check command:

   ```sh
   wallet check-health
   ```

   A successful connection returns:

   ```sh
   ✅All looks good!
   ```

:::tip[Use a local sequencer instead]
To try the wallet without testnet tokens, run a standalone sequencer on your machine and give the wallet a separate home that points at it, as in [Run a local LEZ sequencer](../sequencing/run-local-lez-sequencer.md). Create that home from the repository's local wallet configuration rather than with `wallet change-network local`, which on a new wallet records the testnet's block height as its sync point. Any other value than `testnet` or `local` given to `wallet change-network` is taken as a sequencer URL.
:::

## Complete a minimal wallet flow

In this flow, you create an [account](../../get-started/glossary.md#account), claim testnet funds, send a transfer, and confirm resulting balances.

In this task, wallet account and transfer commands interact with the LEZ's native token [program](../../get-started/glossary.md#program), and sequencer processing determines the resulting account state. Public and [private account](../../get-started/glossary.md#private-account) paths share command patterns, while private paths can include local proof generation.

### Create and initialise the sender public account

1. Create a sender [public account](../../get-started/glossary.md#public-account) and record the `account_id` and `initial_key` values:

   ```bash
   wallet account new public
   ```

   - To give the account a label, add `--label LABEL`, or set one later with `wallet account label --account-id ACCOUNT-ID --label LABEL`. A label is unique in the wallet and works wherever `--from`, `--to`, or `--account-id` takes an account ID, but not in `--fee-payer` or `--refund-to`.

1. Using the sender public `account_id` from the previous step, check the sender status:

   ```bash
   wallet account get --account-id <sender_public_account_id>
   ```

   Example:

   ```bash
   wallet account get --account-id Public/14TYHiuzKiNR1ydETpr9mJMkjY6jf1hQFZ11d3X8Tc7N
   ```

   You should see `Balance 0, nonce 0` in the output. New accounts start empty, and you don't need to initialise them: the native token program can credit native tokens to any account.

### Bridge tokens from the Logos Blockchain to fund the sender account

1. A deposit to the LEZ carries metadata that names the LEZ account it credits: here, the sender account you created in the previous section. The metadata is the prefix `0100` followed directly by that account's initial key, in hex:

   ```text
   0100<SENDER_INITIAL_KEY>
   ```

   - The initial key is the `initial_key` value that `wallet account new` printed: `00` followed by 64 hex characters. If you didn't record it, print it for an account in your wallet:

     ```bash
     wallet account get --keys --account-id Public/<sender_public_account_id>
     ```

     The line that starts with `initial key` holds it.
   - In the metadata, `01` says that the account is identified, and `00` that a key identifies it. The 33 bytes of the initial key follow.

   :::warning
   Do not use the account ID as the metadata, and do not use the initial key without the `0100` prefix. Bridging notes with faulty metadata will result in a loss of funds.
   :::

1. Create a note with the value you wish to bridge via a transfer transaction:

   ```bash
   # Create a note with the value you wish to bridge. FUNDING_KEY is the public wallet key from which you want to bridge tokens
   #
   # Arguments: key to receive UTXO change, list of keys to fund the transaction, recipient key, amount
   logosctl call blockchain_module wallet_transfer_funds \
      str:<FUNDING_KEY> \
      'json:["<FUNDING_KEY>"]' \
      str:<FUNDING_KEY> \
      str:<AMOUNT> \
      ""
   ```

   - Make sure you have enough value to pay for transaction fees in addition to the amount being sent.
   - To bridge notes that the key already holds, at their full value, skip this step and the next, and list the notes' IDs with `wallet_get_notes`.

1. Get the new note's ID with the following script:

   ```bash
   logosctl call blockchain_module wallet_get_notes str:<FUNDING_KEY> "" | jq -r .result.value | jq '.notes[] | select(.value == "<AMOUNT>")'
   ```

   - The command lists every note of that value. Mined notes all have one of a few values, so if `<AMOUNT>` is one of them, it lists those notes too. Choose an amount that no other note of the key has, or run the command before the transfer as well and take the ID that's new.

1. With the note ID from the previous step, initiate a channel deposit to the LEZ. For `<LEZ_CHANNEL_ID>`, use the **Blockchain channel** value in [Testnet endpoints](../../get-started/testnet-endpoints.md):

   ```bash
   # Send channel deposit from Blockchain node to LEZ account
   #
   # Arguments:
   # Channel ID
   # Note IDs to send (the full value of each note is deposited)
   # Metadata
   # Key to receive UTXO change
   # List of keys to fund the transaction fee
   # Maximum transaction fee
   # Optional tip (leave empty for the current tip)
   logosctl call blockchain_module channel_deposit_with_notes \
      str:<LEZ_CHANNEL_ID> \
      'json:["<NOTE_ID>"]' \
      str:0100<SENDER_INITIAL_KEY> \
      str:<FUNDING_KEY> \
      'json:["<FUNDING_KEY>"]' \
      str:<MAX_TX_FEE> \
      str:
   ```
   
   - The fee is paid from the funding key's other notes, not from the note you deposit, so the key must hold another note that covers it. If the call returns `tx_fee(...) exceeds max_tx_fee(...)`, set `<MAX_TX_FEE>` above the `tx_fee` value it shows.
   - To deposit several notes in one transaction, list all their IDs in the second argument. The node accepts up to 255 notes in one deposit. The fee grows with the number of notes: in December 2026, the node quoted about 8,200 for one note, 21,700 for 30 and 55,300 for 100.

1. Check the sender account balance. The LEZ usually credits a deposit within minutes, without waiting for the deposit's block to be final. If the balance is still `0` after that, don't deposit again: the LEZ credits the deposit once its block is final, which takes about 7 hours on the testnet:

   ```bash
   wallet account get --account-id <sender_public_account_id>
   ```

   In the output, the number after `Balance` should be greater than `0`. The sender pays the transfer's fee from this balance, so it needs to hold the amount you send plus the fee.

### Create and fund the recipient public account

1. Create a recipient public account and record the `account_id` and `initial_key` values:

   ```bash
   wallet account new public
   ```

 - Optional: check the fee before you send. Add `--dry-run` to the send command in the next step. The wallet then simulates the transfer and prints its cost, including `fee at head` and `reserve at head`, without sending anything. The sender needs to hold `37` plus the reserve.

1. Send 37 tokens from sender to recipient:

   ```bash
   wallet auth-transfer send \
       --from <sender_public_account_id> \
       --to-initial-key <recipient_initial_key> \
       --amount 37
   ```

   - Use `--to` with the recipient's account ID instead of `--to-initial-key` when sending to an account that has already been used.
   - If the command ends with `Transaction not found in preconfigured amount of blocks`, don't send again: the transaction may still be included. Wait a minute or two, then check the balances in the next step. To make the wallet wait longer, raise `seq_tx_poll_max_blocks` in `wallet_config.json`, for example to `60`.

1. Check sender and recipient balances:

   ```bash
   # Sender account
   wallet account get --account-id <sender_public_account_id>
   ```

The sender's `Balance` should be `37` plus the transfer's fee lower than before the transfer.

   ```bash
   # Recipient account
   wallet account get --account-id <recipient_public_account_id>
   ```

This should show `Balance 37`.

## Troubleshooting

### `sync-private` fails with `Response is too big`

`wallet account sync-private` stops with an error like this:

```text
Error: ErrorObject { code: ServerError(-32008), message: "Response is too big", data: Some(RawValue("Exceeded max limit of 10485760")) }
```

The wallet reads blocks from the sequencer in batches of `seq_block_poll_max_amount` blocks, 100 by default, and the testnet sequencer refuses a response larger than 10 MiB. Some stretches of the testnet hold blocks that each take over 1 MB in a response, so a batch of 100 of them is too large. Lower the batch size in `wallet_config.json` in your wallet directory, for example to `5`, then run `sync-private` again:

```json
"seq_block_poll_max_amount": 5,
```

The sync carries on from the last block it reached. Smaller batches make each request smaller, at the cost of more requests on stretches of small blocks.

## Wallet commands reference

The following are all the commands available for the `wallet` CLI, what they are used for, and the parameters they require. Run `wallet help` for more information.

| Command                  | Description                                                          |
|--------------------------|----------------------------------------------------------------------|
| `wallet auth-transfer`   | Authenticated transfer (send)                                        |
| `wallet chain-info`      | Chain info queries (current-block-id, block, transaction)            |
| `wallet account`         | Account management (id, get, new, sync-private, list, label, import, show-keys). `wallet account list` prints each account's derivation path, blank for an imported account, and its labels |
| `wallet bridge`          | Bridge withdrawals to the Logos Blockchain (withdraw). Withdrawals are disabled in this version, and the bridge program rejects them |
| `wallet program-loader`  | Program deployment and updates                                       |
| `wallet program`         | Send one public transaction to any program, with a message you encode yourself. There's no command for a private call to an arbitrary program |
| `wallet group`           | Group key management for shared private accounts (new, list, remove, invite, join, new-sealing-key) |
| `wallet pending`         | Pending messages sent to this wallet's accounts (list, receive)      |
| `wallet check-health`    | Health checks that the wallet is connected to the node               |
| `wallet config`          | Config setup (get, set, description)                                 |
| `wallet change-network`  | Point the wallet at `testnet`, `local`, or a custom sequencer URL    |
| `wallet set-password`    | Set the password the wallet storage is encrypted under               |
| `wallet restore-keys`    | Replace this wallet with the accounts restored from a recovery phrase, at the given `depth`. The imported accounts, groups, sealing key and labels in this wallet are lost, even if the restore then stops part-way. Back up `storage.json` first, or restore into a new `LEE_WALLET_HOME_DIR` |
| `wallet help`            | Help                                                                 |

The `wallet keycard` commands for Keycard signing aren't in the default build, and Keycard accounts can't be used in this version: a Keycard holds one fixed key, while the wallet signs each nonce of a public account with a new key.

### Global flags

The following flags are global, so they work with any subcommand. Put them before or after the subcommand, for example `wallet --dry-run auth-transfer send ...`.

| Flag | Description |
|------|-------------|
| `--dry-run` | Simulate the transaction the command would send and report its cost instead of sending it. |
| `--gas-limit GAS` | Declare this execution gas limit on a public transaction, instead of the cycles a simulation measures plus the configured margin. |
| `--max-fee AMOUNT` | Cap a public transaction's fee, instead of its reserve at the base fees the headroom allows for. The sequencer rejects a cap below the reserve that a dry run reports. |
| `--tip AMOUNT` | Tip on top of the base fees, declared on a public transaction or paid inside the proof of a privacy-preserving one. |
| `--fee-headroom BLOCKS` | Price the fee at the base fees after this many blocks of the steepest allowed rise, instead of the configured headroom of 5 blocks. |
| `--fee-payer ACCOUNT-TYPE/ACCOUNT-ID` | Pay a privacy-preserving transaction's fee from this account: `Private/ACCOUNT-ID` for a private account in this wallet, whether or not the transaction involves it, or `Public/ACCOUNT-ID` for a public account the transaction already signs with. |
| `--refund-to ACCOUNT-ID` | Refund a privacy-preserving transaction's fee surplus to this public account, instead of privately to the payer. Takes a base58 ID without a prefix. Use it only for a transaction that already credits that account publicly, such as a transfer from a private account to a public one: any other target links the transaction to that account. |
| `--allow-revert` | Send a public transaction even though its simulation reverts. The transaction still pays its fee. |

On a public transaction, setting both `--gas-limit` and `--max-fee` without `--dry-run` skips the simulation, so the wallet checks neither the fee nor whether the transaction reverts.

Every command that sends a transaction prints a long `Transaction data is` line after the block it was included in. To leave that line out, for example in a script, set the `SUPPRESS_VERBOSE_PRINTS` environment variable to any value.

### Fee settings

These settings in `wallet_config.json` set the defaults that the fee flags override for one command. The wallet writes them with their defaults when it creates the file, and a file without one of the keys uses its default. Only `gas_limit` can be changed with `wallet config set`. Change the other two by editing the file:

| Setting | Default | Description |
|---------|---------|-------------|
| `gas_limit` | `10000000` | The most execution gas a public transaction declares when you don't pass `--gas-limit`, and the budget it is simulated within. The default is the execution gas one block holds. |
| `public_gas_margin_percent` | `25` | The execution gas a public transaction declares above the cycles its simulation measured, as a percentage. |
| `fee_headroom_blocks` | `5` | How many blocks of the steepest base fee rise a fee is priced to cover, for a public transaction's maximum fee and a privacy-preserving transaction's reserve. Five blocks is about 80% above the current base fees. `--fee-headroom` overrides it. |

For how the wallet uses these values, see [About LEZ transaction fees](../concepts/about-lez-transaction-fees.md#how-the-wallet-builds-the-declaration).

## Next steps

- [Transfer native tokens on the LEZ](../transfer-tokens/transfer-native-tokens-on-lez.md)
- [Transfer LEZ tokens between public and private states](../transfer-tokens/transfer-lez-tokens-between-public-private-states.md)
- [Set up a shared private account](../accounts/set-up-shared-private-lez-account.md)
- [Receive pending messages in private LEZ accounts](../accounts/receive-pending-messages-in-private-lez-accounts.md)
- [Write and deploy an LEZ program with `spel`](../programs/write-and-deploy-lez-program-with-spel.md)
- [Run an LEZ Indexer](../follow-chain/run-lez-indexer.md)
- [Run a decentralised LEZ sequencer](../sequencing/run-decentralised-lez-sequencer.md)
- [Register an RLN membership from Basecamp](../../messaging/rln/register-rln-membership-from-basecamp.md)
- [Register an RLN membership on LEZ with a Delivery node](../../messaging/rln/register-rln-membership-on-lez-with-delivery-node.md)
- [Run an RLN membership allocator](../../messaging/rln/run-rln-membership-allocator.md)
