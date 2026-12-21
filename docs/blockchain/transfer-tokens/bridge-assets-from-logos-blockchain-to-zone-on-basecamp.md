---
title: Bridge assets from Logos Blockchain to a Zone on Basecamp
doc_type: procedure
user_type: gui_user
product: blockchain
topics: [lez, bridging]
steps_layout: flat
authors: danielsanchezq, kashepavadan
owner: logos
doc_version: 4
slug: bridge-assets-from-logos-blockchain-to-zone-on-basecamp
sidebar_position: 2
---

# Bridge assets from Logos Blockchain to a Zone on Basecamp

#### Get started locking wallet notes into a Logos Zone, including the LEZ, using Basecamp.

:::tip[Version]
This document is accurate for **Testnet v0.4.0**.
:::

This procedure covers how to lock Logos Blockchain wallet [notes](../../get-started/glossary.md#note) (UTXOs) into a Logos [Zone](../../get-started/glossary.md#zone) (such as the [LEZ](../../get-started/glossary.md#lez)) using the Logos Blockchain app on Basecamp. For the LEZ, the **Bridge** form does it in one step: the LEZ App names the receiving account, so you don't build any metadata yourself. For other Zones, or to set every field yourself, use the **Channel Deposit** wizard.

:::info[Prerequisites]

- The [Logos Blockchain app](../get-started/run-blockchain-node-from-basecamp.md) running on Basecamp version [0.4.1](https://github.com/logos-co/logos-basecamp/releases/tag/0.4.1) or later, with the node in **Online** mode. The **Bridge** form needs the `Blockchain` UI module at `v0.4.3` or later.
- At least one wallet account with a positive balance, for example one funded by [mining](../get-started/run-blockchain-node-from-basecamp.md#step-4-fund-your-node-and-propose-blocks).
- For an LEZ deposit: the [LEZ App](../../lez/get-started/run-lez-wallet-app-initiate-native-token-transfers.md) (`lez_wallet_ui`) at `v1.5.0` or later, with a public account to receive the funds.
- For another Zone: its channel ID.

:::

## What to expect

- You can bridge an amount to an LEZ account with the **Bridge** form: you pick the account in the LEZ App, review the deposit, and confirm.
- You can lock the full value of selected notes into any channel with the **Channel Deposit** wizard, and review the exact payload before submitting.
- You can confirm a deposit by finding its transaction hash in the **Explorer** tab, where the transaction carries a **Channel Deposit** operation.
- You can see an LEZ deposit arrive in your LEZ wallet, usually within minutes, well before the block that includes it is final.

## Bridge to the LEZ

These steps start in the Blockchain app. You can also start in the LEZ App: open **Bridge**, select **L1 → LEZ**, choose the receiving account, and click **Bridge in Blockchain app**. Basecamp asks **Use this app?**: click **Open**. The **Bridge** form then opens with **To** already filled in.

1. Click the **Wallet** tab in the Blockchain app, then click **Bridge** in the left menu.

1. In **From**, choose the account to bridge from.

1. Under **To**, click **Choose LEZ account**.

   - Basecamp asks **Use this app?** for `lez.choose_deposit_account`, with the LEZ App as the app that answers. Click **Open**.

1. In the LEZ App, under **Receive a deposit**, choose the public account that receives the funds, then click **Use this account**.

   - Back in the Blockchain app, **To** shows the account, with `Named by the app you picked. LEZ channel found on this network.` Click **Change** to pick another.

1. Enter the **Amount** in TestToken.

   ![The Bridge form filled in](../assets/bridge-assets-from-logos-blockchain-to-zone-using-app/bridge-form.png)

   - A transfer spends at most 32 notes. If the balance is spread over many small notes, the form shows how much you can send in one transfer. To send more, click **Combine notes**, which merges the 32 largest notes into one note in the same account, and wait for it to be in a block.

1. Click **Review bridge**. The **Bridge to LEZ** review shows the amount, the LEZ account, the **Deposit code** that names it, and the **Channel**.

   ![The Bridge to LEZ review](../assets/bridge-assets-from-logos-blockchain-to-zone-using-app/bridge-review.png)

   - If you don't hold a note of exactly the amount, the bridge takes two transactions: one makes a note of that amount, with the change back to the **From** account, and the next deposits it once the first is in a block.

1. Click **Confirm & bridge**.

   :::warning
   A deposit can't be undone once it is in a block.
   :::

   **Expected result:** the form shows **Deposit submitted** with the transaction hash, and a copy button.

   ![Deposit submitted with its transaction hash](../assets/bridge-assets-from-logos-blockchain-to-zone-using-app/bridge-submitted.png)

   - The LEZ usually credits the deposit within minutes. The deposit is final after about 10 hours: see [Read the deposit result](#read-the-deposit-result).

## Find an LEZ account's deposit code

To deposit to the LEZ with the **Channel Deposit** wizard, you need the account's deposit code. The deposit code is the metadata that names an LEZ account in a deposit. The **Bridge** form works it out for you, so you can copy it from there:

1. Fill in the **Bridge** form as in [Bridge to the LEZ](#bridge-to-the-lez), with any amount that the **From** account can cover, and click **Review bridge**.

1. Select the text under **Deposit code** and copy it.

1. Click **Back**. Nothing is sent until you click **Confirm & bridge**.

:::warning
Never use the account ID as the metadata. The Blockchain app accepts any valid base58, so such a deposit is submitted and locks your notes, but the LEZ cannot decode it and never credits it.
:::

:::note
You can also build the deposit code from the account's initial key. It's the bytes `01 00` followed by the initial key, encoded in base58: 47 characters. The LEZ App shows the **Initial key** on the account's page until the account first receives funds, and the [LEZ wallet CLI](../../lez/get-started/run-lez-wallet-via-cli.md) prints it with `wallet account get --keys --account-id Public/<ACCOUNT_ID>`.
:::

## Submit a deposit with Channel Deposit

In the Blockchain app, the **Channel Deposit** wizard collects the deposit payload across two input steps and a review step, then submits it on confirmation. A **Step N of 4** counter in the top-right corner shows where you are.

1. Click the **Wallet** tab in the Blockchain app, then click **Channel Deposit** in the left menu.

   - The deposit wizard opens at **Step 1 of 4**.

1. On **Step 1 of 4**, choose the account to deposit from in **Deposit from**.

   - The account's notes load automatically. Choosing a different account reloads them.

1. Select one or more notes. The counter below the list shows how many notes are selected and their total. **Next** is enabled once at least one note is selected; the full value of each selected note is consumed. Click **Next**.

   ![Step 1 of 4 with one note selected](../assets/bridge-assets-from-logos-blockchain-to-zone-using-app/deposit-step1.png)

1. On **Step 2 of 4**, enter the deposit parameters:

   - **Channel ID hex**: the target channel. For the public LEZ testnet, tick **LEZ testnet**, which fills in the **Blockchain channel** listed in [Testnet endpoints](../../get-started/testnet-endpoints.md). For any other Zone, paste the 64-hex-character channel ID.
   - **Change goes to**: the account that receives any leftover value. It defaults to the account you deposit from.
   - **Accounts funding the gas fee**: the accounts the node draws the transaction fee from. The account you deposit from is added for you by default. To add another, choose it in the **Account…** dropdown and click **Add**.
   - **Max tx fee**: the maximum fee you allow, in TestToken.
   - **Metadata (base58, optional)**: data for the Zone, usually specific to it. For the LEZ, paste the account's deposit code from [Find an LEZ account's deposit code](#find-an-lez-accounts-deposit-code). For other Zones, leave it empty if the Zone does not need any.
   - **Optional tip hex (leave empty for current tip)**: the chain tip the deposit is built against. Leave it empty to use the node's current tip, or click **Use query tip** to use the tip that the notes were loaded at.

   ![Step 2 of 4 bridging to the LEZ](../assets/bridge-assets-from-logos-blockchain-to-zone-using-app/deposit-step2.png)

   - **Next** is enabled once the channel ID, change account, at least one funding account, and max fee are present, and any metadata entered is valid base58. Click **Next**.

1. On **Step 3 of 4**, review the exact payload: channel ID, notes to consume and total amount, change and funding public keys, max transaction fee, metadata, and tip. Then click **Confirm & deposit**.

   ![Step 3 of 4, the deposit review](../assets/bridge-assets-from-logos-blockchain-to-zone-using-app/deposit-step3-review.png)

   :::warning
   Review the information carefully. Deposits are irreversible once included in a block.
   :::

## Read the deposit result

1. For a **Channel Deposit**, on **Step 4 of 4**, wait while the wizard shows **Submitting deposit…**, then read the result:

   - On success, the wizard shows **Deposit submitted** with the transaction hash. Click the copy button to copy it.
   - On failure, the wizard shows **Deposit failed** with the error message.

   ![Step 4 of 4 showing Deposit submitted](../assets/bridge-assets-from-logos-blockchain-to-zone-using-app/deposit-step4-result.png)

   - Click **New deposit** to reset the wizard for another deposit.

1. Confirm the transaction on chain. Open the **Explorer** tab, paste the transaction hash in **Search a block id or transaction hash**, and press **Enter**.

   - The result shows the transaction and the slot of the block it was included in. Its operation is labelled **Channel Deposit** (`op 18`).
   - If the result reads `Nothing found for “<hash>”.`, the transaction is not in a block yet. Wait for a few blocks and search again.

1. For an LEZ deposit, wait for the funds to arrive in the LEZ App. The LEZ sequencer does not wait for the block that includes the deposit to be [final](../concepts/about-cryptarchia.md#fork-choice-rule) on the Logos Blockchain: it credits the deposit by [pinning](../zone-sdk/bridge-assets-between-blockchain-and-zone.md) it, in a LEZ block that can only land on a branch where the deposit exists. The credit usually arrives within minutes.

   - To check, open the **Accounts** tab of the [LEZ App](../../lez/get-started/run-lez-wallet-app-initiate-native-token-transfers.md), which refreshes by itself. The public account you picked, or whose deposit code you used as **Metadata**, shows the deposited amount added to its balance.

## Troubleshooting deposits

### Choose LEZ account does nothing, or no app answers

The LEZ App is not installed, or is older than `v1.4.1`. Install or upgrade it, then click **Choose LEZ account** again.

### Review bridge stays disabled

The amount is empty, above the balance, or above what one transfer can spend (at most 32 notes). Lower the amount, or click **Combine notes** and wait for the combined note to be in a block.

### Confirm & deposit is disabled

The node is not running. Start it with **Start Node** in the header and wait for the **Node** tab to read **Online** before submitting.

### The note list reads `This account holds no notes to deposit.`

Either the account has no spendable notes, or the node was not running when you chose the account, so its notes were never loaded.

- If the node was not running, start it and wait for it to reach **Online** mode. Then choose a different account in **Deposit from**, and choose yours again to reload its notes.
- If the node was running, the account has nothing to deposit. Fund it first, or choose another account.

### Next stays disabled on Step 2 of 4

A required field is missing or invalid:

- The channel ID is not 64 hex characters. The field shows `A channel ID is 64 hex characters (32 bytes).`
- No change account or funding account is selected, or **Max tx fee** is empty.
- The metadata is not valid base58. The field shows `Invalid base58 input`.

### The wizard shows Deposit failed

The module rejected the transaction. Common causes are insufficient funds to cover the selected notes plus the maximum transaction fee, an invalid channel ID or key, or a rejected or expired tip. The exact error is shown in the result step.

### The deposit does not show up in the LEZ App

- The LEZ sequencer has not credited the deposit yet. The credit usually arrives within minutes, but some deposits are only credited once the block that includes them is final, which can take 7 to 10 hours. Don't deposit again. Wait, then check that the badge at the top of the LEZ App reads **WALLET · SYNCED**.
- **Metadata** did not hold the account's deposit code. A deposit with an account ID, or with no metadata, can't be decoded, so the LEZ never credits it, and the notes stay locked. The **Bridge** form fills the deposit code for you.
- The deposit was sent to a channel other than the LEZ testnet's **Blockchain channel** in [Testnet endpoints](../../get-started/testnet-endpoints.md).

## Next steps

- [Register an RLN membership on LEZ with a Delivery node](../../messaging/rln/register-rln-membership-on-lez-with-delivery-node.md)
- [Register an RLN membership from Basecamp](../../messaging/rln/register-rln-membership-from-basecamp.md)
