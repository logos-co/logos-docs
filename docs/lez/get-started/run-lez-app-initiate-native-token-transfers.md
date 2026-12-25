---
title: Run the LEZ App and initiate native token transfers
doc_type: procedure
user_type: gui_user
product: lez
topics: lez
steps_layout: flat
authors: schohy, kashepavadan
owner: logos
doc_version: 3
slug: run-lez-app-initiate-native-token-transfers
sidebar_position: 1
---

# Run the LEZ App and initiate native token transfers

#### Use the LEZ App to set up accounts and try every type of native token transfer on the LEZ testnet.

:::tip[Version]
This document is accurate for **Testnet v0.4.0**.
:::

The LEZ App is a simple entrypoint for getting started on the [LEZ](../../get-started/glossary.md#lez). It combines a wallet, the bridge from the Logos Blockchain, and a block explorer. This procedure walks you through installing the app, creating a wallet on the public LEZ testnet, creating and funding [accounts](../../get-started/glossary.md#account), and sending public, private, shielded, and deshielded native token transfers. The app manages your accounts locally and submits your transactions to the testnet's sequencer.

This page describes version 1.5.0 of the **LEZ App** (`lez_wallet_ui`), a Basecamp [app](../../get-started/glossary.md#app) that earlier versions called **LEZ Wallet**. It requires the `lez_core` module version 0.8.0 or later.

:::note
Recovering a wallet from its recovery phrase is not yet supported in the app.
:::

:::info[Prerequisites]
- [Logos Basecamp installed and running](../../basecamp/install-logos-basecamp.md), version [0.4.1](https://github.com/logos-co/logos-basecamp/releases/tag/0.4.1) or later.
- [A running Logos Blockchain node with funds available for bridging to the LEZ](../../blockchain/get-started/run-blockchain-node-from-basecamp.md#step-4-fund-your-node-and-propose-blocks).
- macOS (Apple silicon) or Linux (x86-64 or ARM64) only.
:::

## What to expect

- You can run the LEZ App in Logos Basecamp and connect it to the live LEZ testnet.
- You can create and name public and private accounts, and fund them to test transfers.
- You can complete public, private, shielded, and deshielded token transfers, check each transfer's fee before you send it, and find the transfer in the explorer.

## Run the LEZ App in Basecamp

:::tip[Quick install]
If you've opened Basecamp at least once, open [`basecamp://app/lez_wallet_ui`](basecamp://app/lez_wallet_ui) to go straight to the install. Your browser may ask to open Basecamp, then Basecamp asks **Install an app for this?**. Click **Install**, and Basecamp opens the **Install App?** dialogue for LEZ App at its newest version. Basecamp also shows `Couldn't Load App`, because LEZ App isn't installed yet: click **OK** to close it.

After the installation is complete, open the link again to launch LEZ App, then proceed to [Set up your wallet](#set-up-your-wallet).
:::

1. At the bottom of the sidebar, click **Applications**.
1. Select `Wallet` in **Categories**, or search for `LEZ App`, then click the **LEZ App** card.
1. In the **Details** panel, click **Install**.
1.  In the **Install App?** dialogue, check that the app is signed by Logos, then click **Install**.

    ![The Install App? dialogue for the LEZ App](../assets/run-lez-wallet-ui-and-initiate-native-token-transfers/install-app.png)

    - The dialogue lists the `lez_core` [module](../../get-started/glossary.md#module), which the app needs, under **Dependency changes**.
    - Under **Optional Packages**, the **Blockchain Module** is ticked. It runs the Logos Blockchain node that the app's **Explorer** tab reads from. The wallet works without it.

1. Wait until the button changes to **Open**, then click it. A **LEZ App** icon appears in the sidebar, so you can reopen the app from there later.

To install [packages](../../get-started/glossary.md#package) one by one instead, see [Install and load a module in Basecamp](../../basecamp/install-and-load-module-in-basecamp.md).

## Set up your wallet

1.  On the **LEZ App** welcome screen, click **Set up your wallet**.

    ![The LEZ App welcome screen](../assets/run-lez-wallet-ui-and-initiate-native-token-transfers/setup-welcome.png)

    - To look at the chain without a wallet, click **Explore the chain** instead.

1.  Follow the four steps of the **Set up your wallet** wizard:

    1.  **Setup**: select **Create a new wallet** and click **Continue**. To reuse wallet files you already have, select **I already have a wallet** instead, choose your **Storage file** and **Config file**, enter the wallet's password, or leave it empty if the wallet has none, and click **Open Wallet**.

        ![Step 1. Setup of the Set up your wallet wizard](../assets/run-lez-wallet-ui-and-initiate-native-token-transfers/setup-wizard1.png)

    1.  **Network**: keep **Testnet** selected and click **Continue**.

        ![Step 2. Network with Testnet selected](../assets/run-lez-wallet-ui-and-initiate-native-token-transfers/setup-wizard-network.png)

    1.  **Password**: enter a password in both fields and click **Create Wallet**. The password encrypts the wallet on this machine; it is not your recovery phrase.

        ![Step 3. Password](../assets/run-lez-wallet-ui-and-initiate-native-token-transfers/setup-wizard-password.png)

    1.  **Keys**: write down the 24-word recovery phrase, which is shown only once, tick **I've written down my recovery phrase and stored it safely**, and click **Open wallet**.

        ![Step 4. Keys, with the recovery phrase hidden](../assets/run-lez-wallet-ui-and-initiate-native-token-transfers/setup-backup-keys.png)

    **Expected result:** the app opens on the **Accounts** tab, with one public and one private account. The badges at the top show **TESTNET** and **WALLET · SYNCED**.

A new wallet starts at the latest block, so it has nothing to catch up on. The app then keeps the wallet synced and refreshes the balances by itself. If the wallet falls behind, for example because Basecamp was closed, the badge shows **Syncing** with a percentage, and private accounts and balances may be missing until the sync finishes.

The **EXPLORER · NODE OFFLINE** badge means that no Logos Blockchain node is running in Basecamp. The wallet, accounts and **Send** work without one; the **Explorer** tab and bridging in both need it.

After you restart Basecamp and open the app again, the welcome screen asks for the password of the wallet you used last. Enter it and click **Unlock**. To use a different wallet, or to create another one, click **Open another wallet**.

## Create and fund a public account

A new wallet starts with one public account and one private account, both empty. Accounts you create are controlled only by you, and you need a funded account before you can send a transfer.

1.  On the **Accounts** tab, click **New account** next to **Public**.

    The new [public account](../../get-started/glossary.md#public-account) appears in the list with its address and its balance in TestToken.

    ![The Accounts tab with two public accounts and one private account](../assets/run-lez-wallet-ui-and-initiate-native-token-transfers/accounts.png)

1.  Optional: to name the account, click the pencil next to its name, enter a name in the **Add name** dialogue, and click **Save**. Each name must be unique in the wallet, and you can't change a name once you set it.

1.  Click the account to open its page, which shows the details that others need to pay it.

    ![The page of a public account that hasn't received funds yet](../assets/run-lez-wallet-ui-and-initiate-native-token-transfers/account-page.png)

    - Until the account first receives funds, the page also shows its **Initial key**. A wallet other than yours needs this key to send the account its first public transfer.

1.  Fund the account by bridging tokens from the Logos Blockchain. Every transfer pays a fee, so fund the account with more than you plan to send.

    1. Open the **Bridge** tab and select **L1 → LEZ**.
    1. Choose the account that receives the tokens.
    1. Click **Bridge in Blockchain app**. Basecamp asks **Use this app?**, with **Blockchain** as the app that answers. Click **Open**, and the Blockchain app opens with your account as the recipient. It must be [installed and running a node](../../blockchain/get-started/run-blockchain-node-from-basecamp.md).
    1. Enter the amount and confirm the deposit, as described in [Bridge to the LEZ](../../blockchain/transfer-tokens/bridge-assets-from-logos-blockchain-to-zone-on-basecamp.md#bridge-to-the-lez).

    ![The Bridge tab with L1 to LEZ selected](../assets/run-lez-wallet-ui-and-initiate-native-token-transfers/bridge-in.png)

    ![The Use this app? dialogue that opens the Blockchain app](../assets/run-lez-wallet-ui-and-initiate-native-token-transfers/bridge-use-this-app.png)

    **Expected result:** the account's balance on the **Accounts** tab grows by the amount, usually within minutes. If it doesn't, don't deposit again: the LEZ then credits the deposit once it's final, which can take 7 to 10 hours.

## Send a public transfer

This task moves tokens from a funded public account to another public account.

1. Open the **Send** tab and select **Public**.
1. In **From**, choose a public account with a positive balance.
1.  In **To**, paste the recipient's address, or click **My accounts** and choose one of your own public accounts.

    - The app sends to an address only if the account has already received funds, or if it's your own. For another person's new account, use the [wallet CLI](run-lez-wallet-via-cli.md#create-and-fund-the-recipient-public-account) and the account's initial key.

1. In **Amount**, enter the amount to send, or click **Max**.
1.  In **Network fee**, keep **Market**, or choose **Low** or **Fast**.

    The app simulates the transfer and shows its fee under **Network fee**, followed by the total and your balance afterwards. The choice sets how much of a rise in the network's fees the transfer can absorb before it's included. The app may hold more than the fee while the transfer is sent, and what isn't used comes back.

    ![The Send tab with a public transfer ready to send](../assets/run-lez-wallet-ui-and-initiate-native-token-transfers/send.png)

    - To set the limits yourself, open **Advanced**.

1.  Click **Send**, which becomes available once the simulation succeeds.

    **Expected result:** a **Sent** notice with the transaction hash, a copy button, and **View in explorer**.

    ![The Sent notice with the transaction hash](../assets/run-lez-wallet-ui-and-initiate-native-token-transfers/send-sent.png)

## Find the transfer in the explorer

The **Explorer** tab reads the LEZ chain from the Logos Blockchain node in Basecamp, so the node must be running and **Online**.

1. If the tab says **The Blockchain app isn't open** or **The Blockchain node isn't running**, click **Open Blockchain app** and start the node.
1.  In the **Sent** notice, click **View in explorer**, or paste the transaction hash into the search field on the **Explorer** tab.

    The transfer appears a couple of minutes after you send it, once a block includes it. You can also search by block number, block hash, or account.

    - The first time you use the tab, it has to sync first, which can take 20 minutes or more. Until the badge at the top shows **EXPLORER · UP TO DATE**, a transfer that is already in a block can show `Not in a block yet, or doesn't exist`. Wait for the badge, then click **Check again**.

    ![The Explorer tab showing the transfer's details](../assets/run-lez-wallet-ui-and-initiate-native-token-transfers/explorer-transaction.png)

## Try private, shielded, and deshielded transfers

Repeat the previous tasks for the other account and transfer types. Each of these transfers also generates a proof on your machine, which can take several minutes. The app shows **Generating proof…** until it finishes.

1. On the **Accounts** tab, click **New account** next to **Private** to create one or more [private accounts](../../get-started/glossary.md#private-account).
1.  On the **Send** tab, select **Shielded** and send from a public account to a private one.

    ![A shielded transfer while the app generates its proof](../assets/run-lez-wallet-ui-and-initiate-native-token-transfers/send-shielded-proof.png)

1. Select **Private** and send from a private account to a private one.
1. Select **Deshielded** and send from a private account to a public one.

Private transfers cost more than public ones, because they carry a proof. If the amount that comes back from the fee would be under 0.001 TestToken, it goes to the block producer instead.

:::warning
A shielded transfer to another wallet publishes the recipient's account ID on chain, along with the amount, although the app says that who gets it isn't visible. To hide the recipient, send from a private account with **Private**.
:::

To send to one of your own accounts, click **My accounts** and choose the recipient. To send to a private account in another wallet, paste the recipient's keys. To receive into your own private account, share its keys: on the **Accounts** tab, click the copy button next to **Keys**. A private account's address is only for your own reference, and nobody can send to it.

## Withdraw tokens to the L1

LEZ v0.4.1, which the testnet runs, doesn't allow withdrawals. On the **Bridge** tab, **LEZ → L1** shows `LEZ doesn't allow withdrawals yet on this version.`, and its form is disabled.

![The Bridge tab with withdrawals disabled](../assets/run-lez-wallet-ui-and-initiate-native-token-transfers/bridge-withdraw-disabled.png)

## Troubleshooting the LEZ App

### Why does the welcome screen ask for a password instead of showing Set up your wallet?

The app found a wallet from an earlier run: the one it opened last, or one in the `lez_core` module's default wallet folder. Enter that wallet's password and click **Unlock**, or click **Open another wallet** to open different wallet files or create a new wallet. A new wallet gets its own folder next to the first one, so it doesn't replace the wallet you already have.

The app remembers the last wallet under the organisation `Logos` and application `ExecutionZoneWalletUI`, whether it runs in Basecamp or on its own. To make it forget that wallet, quit the app and remove the settings. This doesn't delete the wallet files:

- **Linux**: remove `~/.config/Logos/ExecutionZoneWalletUI.conf`.
- **macOS**: run the following commands:

    ```bash
    defaults delete com.logos.ExecutionZoneWalletUI 2>/dev/null
    rm -f ~/Library/Preferences/com.logos.ExecutionZoneWalletUI.plist
    killall cfprefsd
    ```

### Why does unlocking fail with `Wrong password, or the wallet file is damaged.`?

The password doesn't decrypt the wallet's storage file. Enter the password again. If you set no password for the wallet, leave the field empty.

### Why does Send stay disabled?

The app enables **Send** only when its simulation of the transfer succeeds. Otherwise, it shows the reason under **Network fee**:

- `Not enough for this amount plus the fee.`: lower the amount, click **Max**, or fund the account.
- `This account hasn't received anything yet.`: the recipient's public account is new and isn't yours. Send with its initial key from the [wallet CLI](run-lez-wallet-via-cli.md#create-and-fund-the-recipient-public-account), or ask the recipient to bridge funds into it first.
- `Pay at most is below the least the sequencer accepts`: raise **Pay at most** under **Advanced**, or clear it.
- `This send would fail`: the message continues with the reason. The app doesn't send the transfer, so it costs nothing.

### Why does syncing stop before the latest block?

Versions before 1.5.0 could request more blocks at once than the testnet's sequencer returns, and the sync stopped there. Update the **LEZ App** in **Applications**.

## Next steps

- [Bridge assets from Logos Blockchain to a Zone on Basecamp](../../blockchain/transfer-tokens/bridge-assets-from-logos-blockchain-to-zone-on-basecamp.md)
