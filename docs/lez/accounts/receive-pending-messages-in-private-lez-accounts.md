---
title: Receive pending messages in private LEZ accounts
doc_type: procedure
user_type: cli_user
product: lez
topics: [lez, private accounts, wallet]
steps_layout: sectioned
authors: kashepavadan
owner: logos
doc_version: 1
slug: receive-pending-messages-in-private-lez-accounts
sidebar_position: 2
---

# Receive pending messages in private LEZ accounts

#### Find the messages that others sent to your private LEZ accounts, check what receiving them costs, and receive them into your accounts with the wallet CLI.

:::tip[Version]
This document is accurate for **Testnet v0.4.0**.
:::

Only the holder of a [private account](../../get-started/glossary.md#private-account)'s keys can update it, so a transfer or any other message that someone else sends to your private account on the [Logos Execution Zone (LEZ)](../../get-started/glossary.md#logos-execution-zone) isn't applied to it straight away. It's stored on chain as a *pending message*, addressed to your account, and stays there until you receive it in a transaction of your own. Until then it isn't part of your balance, and it never expires or goes back to the sender.

This procedure lists the pending messages for the accounts in your wallet, checks what receiving one costs with a dry run, and receives it. It is intended for wallet users who are sent private transfers, for example by the keys they published in [Transfer LEZ tokens between public and private states](../transfer-tokens/transfer-lez-tokens-between-public-private-states.md).

:::info[Prerequisites]

- An [LEZ CLI wallet](../get-started/run-lez-wallet-via-cli.md) from [LEZ](../../get-started/glossary.md#lez) v0.4.1, set up, with a private account.
- At least one pending message sent to that account, for example a transfer by its keys, as in [Transfer LEZ tokens between public and private states](../transfer-tokens/transfer-lez-tokens-between-public-private-states.md). A pending native token transfer can pay for its own receipt, so the account doesn't need a balance.
:::

## What to expect

- You can list the pending messages sent to the private accounts in your wallet.
- You can check what receiving a message costs, and which other pending transfers it claims, before you send anything.
- You can receive pending messages into your account, so that their transfers become part of its balance.

## Step 1: Find your pending messages

The wallet finds pending messages by scanning the chain, so sync it first.

1. Scan the chain for updates to your private accounts:

   ```sh
   wallet account sync-private
   ```

   **Expected result:** `Synced to block <block_id> in <time>`.

1. List the pending messages sent to the wallet's accounts:

   ```sh
   wallet pending list
   ```

   **Expected result:** one line for each message:

   ```text
   Message 11: to <account_id> at program 11111111111111111111111111111111, from <sender_account_id> at program 11111111111111111111111111111111, 17 bytes
   Message 12: to <account_id> at program 11111111111111111111111111111111, from <sender_account_id> at program 11111111111111111111111111111111, 17 bytes
   ```

   - The number after `Message` is the message's position in the chain's commitment tree. You pass it to `wallet pending receive`.
   - `to` and `from` name the receiving and sending actors: an account, and the program whose actor state on it the message is for. Program `11111111111111111111111111111111` is the native token, so these two messages are native token transfers.
   - A transfer from a public account is published in the clear, so anyone can read its sender, recipient and amount. A transfer from a private account is encrypted, and only you and the sender can read it.

## Step 2: Check what receiving costs

Receiving a message is a private transaction, which needs a proof and pays a fee. A dry run shows the fee without generating the proof.

1. Run `wallet pending receive` with `--dry-run`. Replace `<position>` with a position from [Step 1](#step-1-find-your-pending-messages):

   ```sh
   wallet --dry-run pending receive --position <position>
   ```

   **Expected result:** the wallet reports the fee it would reserve, and the other pending transfers it would claim in the same transaction:

   ```text
   Dry run: nothing proven or sent
     public cycles:  0
     wire bytes:     236527
     base fees:      exec 8 / stor 8 (height 20)
     fee at head:    5170328
     headroom:       5 blocks, up to exec 13 / stor 13 (8401783)
     reserve:        5170328 (tip 0, surplus refunded)
     fee payer:      <account_id>
     signer authority: none
     claims:         1 pending credit(s), 2000000 to the payer
     refund to:      the payer's alias
   ```

   - `fee payer` is the receiving account itself: the fee is paid out of what the transaction brings in.
   - `claims` lists other pending native token transfers that the same transaction receives before the message you named. The wallet adds up to four, largest first, for the private accounts the transaction involves and for its fee payer. So receiving one message can clear up to five.
   - The fee is mostly the fixed cost of verifying a proof, so it hardly depends on the amounts. For more information, see [About LEZ transaction fees](../concepts/about-lez-transaction-fees.md#fees-for-private-transactions).

## Step 3: Receive the messages

1. Receive the message:

   ```sh
   wallet pending receive --position <position>
   ```

   **Expected result:** after the proof is generated, the wallet prints `Transaction hash is <hash>`, then `Transaction is included in block <block_id>`.

   - Generating the proof takes a few minutes and can take 7 to 10 GB of memory.
   - To see which other transfers the wallet claimed, run the command with `RUST_LOG=info` in front of it. The wallet then logs `Claiming pending credits before the root`, with the position and amount of each one.

1. Sync and list the pending messages again:

   ```sh
   wallet account sync-private
   wallet pending list
   ```

   **Expected result:** the messages you received, and the ones claimed with them, are no longer listed. Repeat the previous action for each message that is still listed.

1. Check the account's balance:

   ```sh
   wallet account get --account-id <account_id_or_label>
   ```

   **Expected result:** `Balance <amount>, nonce <n>`. The balance is the sum of the transfers you received, less the fee.

A later private send from the same wallet also claims pending transfers on the way, for the accounts it signs for and for its fee payer, so some messages can disappear from the list without a `wallet pending receive`.

## Receive a message for a program

A pending message to an actor of another [program](../../get-started/glossary.md#program) runs through that program's handler when you receive it, with the original sender as the message's sender. If the handler reads or writes other actors, or sends messages of its own, `wallet pending receive` needs to know about them. It takes these options beside `--position`, each of which you can repeat:

| Option | Description |
|:-------|:------------|
| `--actor <account> <program>` | Declare another actor the handler reaches, without authorising it. |
| `--authorized-actor <account> <program>` | Declare an actor whose account signs, or whose key the wallet holds. The received message carries no [grant](../../get-started/glossary.md#grant), so this authorises nothing that the message itself asks for. |
| `--async-destination <account> <program>` | A destination of an asynchronous message that public execution sends. A public destination is declared, and a private one gets its recovery binding published. |
| `--seal-destination <account> <program>` | A destination of an asynchronous message that private execution sends. A public destination is declared, and a message to a private one is sealed to it. |
| `--address-opening <account> <opening>` | The opening of a [blinded address](../../get-started/glossary.md#blinded-address) that a private account above is reached at, used instead of its account ID when it's a destination. |
| `--promote-public <index>` | Run an asynchronous message from public execution in this transaction instead of storing it. |
| `--promote-private <index>` | Run an asynchronous message from private execution in this transaction instead of storing it. |
| `--listed-only` | Run in this transaction only the asynchronous messages from private execution that `--promote-private` lists. |
| `--cross-messages <file>` | A JSON file of the messages that public execution is predicted to send to private execution. |
| `--shadow-program <elf>` | A program binary that was never deployed, run as a shadow program. |

Native token transfers need none of these options.

## Troubleshooting

### `No pending message at this position`

The position isn't one of your pending messages: it belongs to another account, or you already received it, possibly as one of the claims of an earlier transaction. Run `wallet account sync-private` and `wallet pending list`, and use a position from the list.

### The wallet doesn't claim other pending transfers

The wallet claims other pending transfers only when it's synced to within 64 blocks of the latest block. Further behind, it claims none, and logs `Pending credits are not claimed: the wallet is not synced to the head` when you run it with `RUST_LOG=info`. Run `wallet account sync-private`, then send again.

### `wallet pending list` shows nothing after a transfer to you

The sender's transaction may not be included yet, or the sender used other keys. Wait for the next block, then run `wallet account sync-private` and `wallet pending list` again. If you expect a message to an account that the wallet doesn't know yet, see [Why doesn't `sync-private` find a transfer to an account in this wallet?](../transfer-tokens/transfer-lez-tokens-between-public-private-states.md#why-doesnt-sync-private-find-a-transfer-to-an-account-in-this-wallet).
