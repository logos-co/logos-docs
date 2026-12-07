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

- An [LEZ CLI wallet](../get-started/run-lez-wallet-via-cli.md) from LEZ v0.4.1, set up and funded, for the sender.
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

The sender credits the recipient's account by its keys. The transaction doesn't touch the recipient's account: it publishes a pending message, encrypted to the recipient's VPK, that only the recipient can receive.

1. Send funds to the recipient's private account using their published keys. Shielded transfers tend to be expensive, so verify the fee before sending with [`--dry-run`](../programs/calculate-fees-for-public-lez-transactions.md):

   ```sh
   wallet auth-transfer send \
     --from <sender-account-or-label> \
     --to-keys savings.keys \
     --amount 100
   ```

   - Pass `--to-npk <recipient-npk-hex> --to-vpk <recipient-vpk-hex>` instead of `--to-keys` if you have the keys as hex values.
   - The transfer pays a fee. To see it before you send, add `--dry-run`; the sender must already hold the amount, or the dry run stops with `Error: Can not pay for operation` instead of reporting the fee.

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
   - Repeat this step for each pending message.

1. Check the account's balance:

   ```sh
   wallet account get --account-id savings
   ```

1. Spend from the account like any private account you own, for example:

   ```sh
   wallet auth-transfer send \
     --from savings \
     --to-keys <next-recipient>.keys \
     --amount 50
   ```

## Troubleshooting private foreign transfers

### Why does `wallet pending list` show nothing after the sender's transfer?

The sender's transaction may not be included yet, or the sender used other keys. Confirm that the sender used the NPK and VPK from Step 1, wait for the next block, then run `wallet account sync-private` and `wallet pending list` again.

### Why does the balance not change after `sync-private`?

A transfer by keys doesn't credit the account until the recipient receives it. Run `wallet pending receive --position <position>` for each message that `wallet pending list` shows.

## Next steps

- [Calculate the fees for public LEZ transactions](../programs/calculate-fees-for-public-lez-transactions.md)
