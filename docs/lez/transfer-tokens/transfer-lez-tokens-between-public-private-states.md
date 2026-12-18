---
title: Transfer LEZ tokens between public and private states
doc_type: procedure
user_type: cli_user
product: lez
topics: lez
steps_layout: sectioned
authors: moudyellaz, kashepavadan
owner: logos
doc_version: 2
slug: transfer-lez-tokens-between-public-private-states
sidebar_position: 3
---

# Transfer LEZ tokens between public and private states

#### Get started with private transfers to accounts you don't control, using a recipient-published keypair.

:::tip[Version]
This document is accurate for **Testnet v0.4.0**.
:::

This procedure covers how to credit a [private account](../../get-started/glossary.md#private-account) that you do not control, using only the recipient's published keypair. Sending a transfer from a public to a private account is called a *shielded* transaction.

This procedure is intended for wallet users on the testnet who need to make private payments without interactive setup or per-sender [account](../../get-started/glossary.md#account) registration. For example, a recipient can publish one keypair and receive from many independent senders.

:::info[Prerequisites]

- An [LEZ CLI wallet](../get-started/run-lez-wallet-via-cli.md) from [LEZ](../../get-started/glossary.md#lez) v0.4.1, set up and funded, for the sender.
- Around 6,000,000 native LEZ tokens in the sender account to pay the transaction fee and to send the amount.
- An LEZ CLI wallet from LEZ v0.4.1 for the recipient.
- It is helpful to have gone through [Transfer native tokens on the LEZ](./transfer-native-tokens-on-lez.md).
:::

## What to expect

- You can credit a recipient's private account using only their published [NPK](../../get-started/glossary.md#npk) and [VPK](../../get-started/glossary.md#vpk), with no interactive setup required.
- Each transfer leaves a pending message for the recipient, so many senders can credit the same account independently.
- You can find incoming transfers with `wallet pending list` and receive them into the account with `wallet pending receive`, then spend the funds.

## Step 1: Publish a keypair as the recipient

The recipient creates a private account and shares its keypair (NPK and VPK) with senders.

1. Create a private account with a label:

   ```sh
   wallet account new private --label savings
   ```

   - This prints the account ID, NPK, and VPK. The account ID is derived from the NPK and VPK, so everyone who sends to this keypair credits the same account.

1. Export the keys to share with senders:

   ```sh
   wallet account show-keys --account-id savings > savings.keys
   ```

   - The file holds the NPK (hex) and the VPK (hex) on separate lines. Share it with senders, who pass it with `--to-keys`.

## Step 2: Send funds to the recipient's private account

The sender credits the recipient's account by its keys. The transaction doesn't touch the recipient's account: it publishes a pending message that only the recipient can receive. When the sender is a public account, the message isn't encrypted: the recipient's account ID and the amount are visible on chain. When the sender is a private account, the message is encrypted to the recipient's VPK.

1. Send funds to the recipient's private account using their published keys. Shielded transfers tend to be expensive, so verify the fee before sending with [`--dry-run`](../concepts/about-lez-transaction-fees.md#fees-for-private-transactions):

   ```sh
   wallet auth-transfer send \
     --from <sender-account-or-label> \
     --to-keys savings.keys \
     --amount 100
   ```

   - Pass `--to-npk <recipient-npk-hex> --to-vpk <recipient-vpk-hex>` instead of `--to-keys` if you have the keys as hex values.
   - By default, the wallet pays the fee from one of your private accounts if one holds enough to cover the fee reserve, and from the public sender otherwise. To choose the sender, add `--fee-payer Public/<sender-account-id>`.
   - When a public sender pays, the reserve covers the whole fee: nothing is refunded. Most of it is the fixed gas that verifies the privacy proof, plus the size of the proof in bytes, so it doesn't depend on the amount being sent. At the minimum base fee of `8`, a dry run reports a reserve of about 5,200,000, and it rises with the base fees.
   - Later transfers from a public account to the same recipient need no proof, because the first one registers the recipient's address on chain. They cost about the same as a public transfer.
   - Your transaction is complete once the pending message is stored. If the recipient never receives it, the tokens stay in their mailbox and don't come back to you.

## Step 3: Receive and spend the incoming funds as the recipient

The recipient finds the pending messages sent to their accounts, receives each one into the account, then spends from it.

1. Scan the chain for private account updates:

   ```sh
   wallet account sync-private
   ```

1. List the pending messages sent to the wallet's accounts:

   ```sh
   wallet pending list
   ```

   - Each line reads `Message <position>: to <account> at program <program>, from <sender> at program <program>, <size> bytes`.

1. Receive each transfer. Replace `<position>` with a position from the previous step:

   ```sh
   wallet pending receive --position <position>
   ```

   - Receiving is a transaction, and its fee is paid out of the received amount.
   - `<position>` is the message's position in the chain's commitment tree, not an index into your own list. A position that isn't yours, or that you already received, fails with `No pending message at this position`.
   - Before it runs, any privacy-preserving send from this wallet, including `wallet pending receive`, also claims up to four other pending native token transfers to the private accounts it signs for or to its fee payer, largest first. So one `receive` can clear up to five messages. The wallet claims them only when it's synced to within 64 blocks of the latest block.
   - Run `wallet pending list` again, and repeat this step for each message that is still listed.

1. Check the account's balance:

   ```sh
   wallet account get --account-id savings
   ```

   - A pending message isn't part of the balance until you receive it. If the balance looks wrong, run `wallet pending list` first.

1. Spend from the account like any private account you own, for example:

   ```sh
   wallet auth-transfer send \
     --from savings \
     --to-keys <next-recipient>.keys \
     --amount 50
   ```

## Troubleshooting private foreign transfers

### Why does the send fail with `native transfer sender <account-id> is not authorized`?

The wallet you ran the command in doesn't hold the sender's signing key, so it sent the transaction unsigned. Run `wallet account list` and check that the sender account is listed. If it isn't, set `LEE_WALLET_HOME_DIR` to the folder of the wallet that created the account, then send again.

### Why does the send fail with `Can not pay for operation`?

Either the sender holds less than the amount, or the fee payer holds less than the fee reserve. With a public sender, the fee payer is the sender, unless one of your private accounts holds enough to cover the reserve. Run the command with `wallet --dry-run`: if it reports the fee, compare its `reserve at head` with the sender's balance, and fund the sender until it holds the reserve plus the amount. If the dry run stops with the same error, the sender holds less than the amount. To pay the fee from a funded private account in the same wallet instead, add `--fee-payer Private/<account-id>` before `auth-transfer`.

:::tip
For more information on transaction fees, see [About LEZ transaction fees](../concepts/about-lez-transaction-fees.md).
:::

### Why does `wallet pending list` show nothing after the sender's transfer?

The sender's transaction may not be included yet, or the sender used other keys. Confirm that the sender used the NPK and VPK from Step 1, wait for the next block, then run `wallet account sync-private` and `wallet pending list` again.

### Why doesn't `sync-private` find a transfer to an account in this wallet?

A new wallet starts synced at the latest block, so `wallet account sync-private` only reads the blocks after it. `wallet restore-keys` and `wallet account import private` move the sync position back to the first block for you. If you still suspect the wallet missed an account, rediscover every private account that the wallet's keys open, scanning from the first block:

```sh
wallet account sync-private --rescan
```

The rescan keeps the wallet's other records and its sync position. If it fails with `History ends before block <n>`, the wallet was set up against a different network with a longer chain, for example before a `wallet change-network`: create a new wallet directory for this network with `LEE_WALLET_HOME_DIR`.

### Why does the balance not change after `sync-private`?

A transfer by keys doesn't credit the account until the recipient receives it. Run `wallet pending receive --position <position>` for each message that `wallet pending list` shows.
