---
title: Run an LEZ wallet via the CLI
doc_type: procedure
user_type: cli_user
product: lez
topics: lez
steps_layout: flat
authors: moudyellaz, kashepavadan
owner: logos
doc_version: 1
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

1. Rename the existing wallet directory (if you have one) to avoid conflicts:

   ```sh
   mv ~/.lee/wallet ~/.lee/wallet.old 2>/dev/null || true
   ```

1. Install the wallet CLI:

   ```sh
   cargo install --path lez/wallet --force
   ```

1. Point the wallet at the testnet:

   ```sh
   wallet change-network testnet
   ```

1. At `New wallet password (empty for none):` and `Repeat the wallet password:`, enter a password for the wallet storage. A forgotten password can't be recovered. If you leave it empty, the storage isn't encrypted.

1. Write down the recovery phrase that the wallet prints after `Recovery phrase:`, and store it securely.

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

## Complete a minimal wallet flow

In this flow, you create an [account](../../get-started/glossary.md#account), claim testnet funds, send a transfer, and confirm resulting balances.

In this task, wallet account and transfer commands interact with the `authenticated-transfer` [program](../../get-started/glossary.md#program), and sequencer processing determines the resulting account state. Public and [private account](../../get-started/glossary.md#private-account) paths share command patterns, while private paths can include local proof generation.

### Create and initialise the sender public account

1. Create a sender [public account](../../get-started/glossary.md#public-account) and record the `account_id` and `initial_key` values:

   ```bash
   wallet account new public
   ```

1. Using the sender public `account_id` from the previous step, check the sender status:

   ```bash
   wallet account get --account-id <sender_public_account_id>
   ```

   Example:

   ```bash
   wallet account get --account-id Public/14TYHiuzKiNR1ydETpr9mJMkjY6jf1hQFZ11d3X8Tc7N
   ```

   You should see `Balance 0, nonce 0` in the output. New accounts start empty and not owned, and you don't need to initialise them: the `authenticated-transfer` program can credit native tokens to any account.

### Bridge tokens from the Logos Blockchain to fund the sender account

1. Bridging tokens from the Logos Blockchain to the LEZ requires metadata with the LEZ recipient's `initial_key` to be provided. The metadata is the prefix `0100` followed directly by the sender's `initial key`, in hex:

   ```text
   0100<SENDER_INITIAL_KEY>
   ```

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

1. Get the new note's ID with the following script:

   ```bash
   logosctl call blockchain_module wallet_get_notes str:<FUNDING_KEY> "" | jq -r .result.value | jq '.notes[] | select(.value == "<AMOUNT>")'
   ```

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
   
   - The fee is paid from the funding key's other notes, not from the note you deposit. If the call returns `tx_fee(...) exceeds max_tx_fee(...)`, set `<MAX_TX_FEE>` above the `tx_fee` value it shows.
     ```

1. After the transaction is finalised (about 7 hours on testnet), check the sender account balance:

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

## Wallet commands reference

The following are all the commands available for the `wallet` CLI, what they are used for, and the parameters they require. Run `wallet help` for more information.

| Command                  | Description                                                          |
|--------------------------|----------------------------------------------------------------------|
| `wallet auth-transfer`   | Authenticated transfer (send)                                        |
| `wallet chain-info`      | Chain info queries (current-block-id, block, transaction)            |
| `wallet account`         | Account management (id, get, new, sync-private, list, label, import, show-keys) |
| `wallet bridge`          | Bridge withdrawals to the Logos Blockchain (withdraw)                |
| `wallet program-loader`  | Program deployment and updates                                       |
| `wallet program`         | Call any program with a message you encode yourself                  |
| `wallet group`           | Group key management                                                 |
| `wallet pending`         | Pending messages sent to this wallet's accounts (list, receive)      |
| `wallet check-health`    | Health checks that the wallet is connected to the node               |
| `wallet config`          | Config setup (get, set, description)                                 |
| `wallet change-network`  | Point the wallet at `testnet`, `local`, or a custom sequencer URL    |
| `wallet set-password`    | Set the password the wallet storage is encrypted under               |
| `wallet restore-keys`    | Keys restore from the recovery phrase at given `depth`               |
| `wallet help`            | Help                                                                 |

Fee options are global flags that apply to any command that sends a transaction: `--dry-run` and `--tip` for both kinds, `--max-fee` and `--gas-limit` for public transactions, and `--fee-payer` and `--refund-to` for privacy-preserving ones. Run `wallet help` to list them.

## Next steps

- [Transfer native tokens on the LEZ](../transfer-tokens/transfer-native-tokens-on-lez.md)
- [Transfer LEZ tokens between public and private states](../transfer-tokens/transfer-lez-tokens-between-public-private-states.md)
- [Set up a shared private account](../accounts/set-up-shared-private-lez-account.md)
- [Write an LEZ program that handles messages](../programs/write-lez-program-that-handles-messages.md)
- [Run an LEZ Indexer](../follow-chain/run-lez-indexer.md)
- [Run a decentralised LEZ sequencer](../sequencing/run-decentralised-lez-sequencer.md)
- [Register an RLN membership from Basecamp](../../messaging/rln/register-rln-membership-from-basecamp.md)
- [Run an RLN membership allocator](../../messaging/rln/run-rln-membership-allocator.md)
- [Bridge assets from Logos Blockchain to a Zone on Basecamp](../../blockchain/transfer-tokens/bridge-assets-from-logos-blockchain-to-zone-on-basecamp.md)
