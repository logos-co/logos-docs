---
title: Run the LEZ wallet app and initiate native token transfers
doc_type: procedure
user_type: gui_user
product: lez
topics: lez
steps_layout: flat
authors: schohy, kashepavadan
owner: logos
doc_version: 2
slug: run-lez-wallet-app-initiate-native-token-transfers
sidebar_position: 1
---

# Run the LEZ wallet app and initiate native token transfers

#### Use the wallet app to set up accounts and try every type of native token transfer on the LEZ testnet.

:::tip[Version]
This document is accurate for **Testnet v0.4.0**.
:::

The wallet app is a simple entrypoint for getting started on the [LEZ](../../get-started/glossary.md#lez). This procedure walks you through running the wallet app, syncing it with the public LEZ testnet, creating [accounts](../../get-started/glossary.md#account), executing all combinations of public, private, shielded, and deshielded native token transfers, and withdrawing tokens to the L1 through the bridge. The LEZ testnet runs the centralised LEZ sequencer, which processes the transactions the wallet app submits, while the wallet app itself manages your accounts locally and can execute transfers with any combination of private and public accounts.

This page describes the **LEZ Wallet** [app](../../get-started/glossary.md#app) version 1.4.0 (`lez_wallet_ui`), which requires the `lez_core` module version 0.8.0 or later.

:::note
Recovering a wallet from its recovery phrase is not yet supported.
:::

:::info[Prerequisites]
- [Logos Basecamp installed and running](../../basecamp/install-logos-basecamp.md), version [0.4.0](https://github.com/logos-co/logos-basecamp/releases/tag/0.4.0) or later.
 - [A running Logos Blockchain node with funds available for bridging to the LEZ](../../blockchain/get-started/run-blockchain-node-from-cli.md#step-4-mine-tokens-to-fund-your-node).
- macOS (Apple silicon) or Linux (x86-64 or ARM64) only.
:::

## What to expect

- You can run the wallet app in Logos Basecamp and sync it with the live LEZ testnet.
- You can create and name public and private accounts, and fund them to test transfers.
- You can complete public, private, shielded, and deshielded token transfers, review each transfer's fee before it is sent, verify finalisation on the L1, and withdraw tokens to the L1.

## Run the wallet app in Basecamp

1. At the bottom of the sidebar, click **Applications**.
1. Select `Wallet` in **Categories**, or search for `LEZ Wallet`, then click the **LEZ Wallet** card.
1. In the **Details** panel, click **Install**. **Install** also installs the `lez_core` [module](../../get-started/glossary.md#module), listed as **LEZ Core Module** under **Required Packages**.
1. In the **Install App?** dialogue, click **Install anyway**. The wallet packages aren't signed yet, so the dialogue warns that not everything is from a publisher you trust.
1. Wait until the button changes to **Open**, then click it. A **LEZ Wallet** icon appears in the sidebar, so you can reopen the wallet from there later.

To install [packages](../../get-started/glossary.md#package) one by one instead, see [Install and load a module in Basecamp](../../basecamp/install-and-load-module-in-basecamp.md).

## Set up and sync the wallet app

This task creates your wallet and syncs it with the LEZ testnet.

1.  On the **LEZ Wallet** welcome screen, click **Set up your wallet**.

    ![The LEZ Wallet welcome screen](../assets/run-lez-wallet-ui-and-initiate-native-token-transfers/setup-welcome.png)

1.  Follow the four steps of the **Set up your wallet** wizard:

    1.  **Setup**: select **Create a new wallet** and click **Continue**. To reuse wallet files you already have, select **I already have a wallet** instead, choose your **Storage file** and **Config file**, enter the wallet's password, or leave it empty if the wallet has none, and click **Open Wallet**.

        ![Step 1. Setup of the Set up your wallet wizard](../assets/run-lez-wallet-ui-and-initiate-native-token-transfers/setup-wizard1.png)

    1.  **Network**: keep the **Testnet** preset (`https://testnet.lez.logos.co`) and click **Continue**.

        ![Step 2. Network with the Testnet preset](../assets/run-lez-wallet-ui-and-initiate-native-token-transfers/setup-wizard-network.png)

    1.  **Password**: enter a password in both fields and click **Create Wallet**. The password encrypts the wallet on this machine; it is not your recovery phrase.

        ![Step 3. Password](../assets/run-lez-wallet-ui-and-initiate-native-token-transfers/setup-wizard-password.png)

    1.  **Keys**: write down the 24-word recovery phrase, which is shown only once, tick **I've written down my recovery phrase and stored it safely**, and click **Open wallet**.

        ![Step 4. Keys, with the recovery phrase blurred](../assets/run-lez-wallet-ui-and-initiate-native-token-transfers/setup-backup-keys.png)

1.  Wait for the wallet app to sync with the testnet. The wallet finds your [private account](../../get-started/glossary.md#private-account) values by scanning blocks, so accounts and balances may be missing until the sync finishes.

    While it syncs, the **Accounts** panel shows **Syncing** with the number of blocks processed and a progress bar. This can take a few minutes. When the sync finishes, the panel briefly shows **Up to date · block** followed by the current block height.

    ![The Accounts panel while the wallet syncs](../assets/run-lez-wallet-ui-and-initiate-native-token-transfers/sync-progress.png)

    ![The Accounts panel after the sync, with one public and one private account](../assets/run-lez-wallet-ui-and-initiate-native-token-transfers/sync-done.png)

    To sync again and reload balances later, click **Refresh** in the **Accounts** panel.

After you restart Basecamp and open the wallet app again, the welcome screen asks for the password of the wallet you used last. Enter it and click **Unlock**. To use a different wallet, click **Open another wallet**.

## Create a new public account

A new wallet starts with one public account and one private account, both empty. Accounts you create are controlled only by you, and you need a funded account before you can send a transfer.

1.  In the **Accounts** panel, click **+ Create** next to **Public Accounts**. If your account list is empty, click **+ Public account** instead.

    The new [public account](../../get-started/glossary.md#public-account) appears in the account list with its account ID and balance in TestToken. The edit (pencil) and copy buttons sit on the right of each account.

    ![A public account with its edit and copy buttons highlighted](../assets/run-lez-wallet-ui-and-initiate-native-token-transfers/account-actions.png)

1.  Optional: to name the account, click the edit (pencil) button next to it, enter a name in the **Add name** dialogue, and click **Save**. Each name must be unique in the wallet, and the edit button shows only on accounts that don't have a name yet.

1.  Fund the account by [bridging tokens from Bedrock](../../blockchain/transfer-tokens/bridge-assets-from-logos-blockchain-to-zone-on-basecamp.md#bridge-to-the-lez). Every transfer pays a fee, so fund the account with more than you plan to send.

## Send a public transfer

This task moves tokens from a funded public account to another public account.

1. In the transfer panel, select **Send**, then select the **Public** tab.
1. In the **From** field, choose a public account with a positive balance.
1. In the **To** field, either paste the recipient's account ID, or tick **Use owned account** and choose one of your own public accounts.
1. In **Amount (TestToken)**, enter the amount to send.
1.  Click **Send**.

    With **Review the fee before sending** switched on, which is the default, the wallet simulates the transfer first and opens the **Review fee** dialogue. It shows the **Estimated fee**, the **Gas limit**, the **Maximum fee** the transfer can be charged, the **Lowest accepted maximum fee**, and the **Tip**.

1.  In the **Review fee** dialogue, click **Send**.

    - To change the fee first, fill in the fields under **Change the fee (optional)**, click **Update estimate**, then click **Send**. An empty field keeps the wallet's own value.
    - If the dialogue says that the transaction would revert, the transfer would fail and still pay its fee. Click **Cancel** and check the transfer details.

    A result line displays below the **Send** button and reads `Success. Tx:` followed by the transaction hash. Use its copy button to copy the hash for the next task.

## Verify L1 finalisation

1.  In your browser, navigate to `https://explorer.testnet.lez.logos.co/transaction/<TX_HASH>`, replacing `<TX_HASH>` with the transaction hash from the previous task.

    The explorer shows only LEZ blocks that are finalised on the L1, so the transaction details display about an hour after the transfer. Until then, the page cannot find the transaction. You can also paste the hash in the search box on the [LEZ block explorer](https://explorer.testnet.lez.logos.co/) home page.

    ![Transaction details on the explorer](../assets/run-lez-wallet-ui-and-initiate-native-token-transfers/tx-finalized.png)

## Try private, shielded, and deshielded transfers

Repeat the create-account and transfer tasks for the other account types and transfer flows. Each transfer opens the **Review fee** dialogue as before. Each of these transfers also generates a proof, and after you click **Send** in the dialogue, the transfer panel shows **Generating proof, please wait…** until it finishes.

1. Create one or more private accounts: click **+ Create** next to **Private Accounts**, or **+ Private account** if your account list is empty.
1. On the **Private** tab, send a private transfer from a private sender to a private recipient.
1. On the **Shielded** tab, send a shielded transfer from a public sender to a private recipient.
1. On the **Deshielded** tab, send a deshielded transfer from a private sender to a public recipient.

Each transfer shows `Success. Tx:` followed by its transaction hash below the button. To check its status, look it up on the explorer as in [Verify L1 finalisation](#verify-l1-finalisation), and expect the same delay of about an hour.

To send to one of your own accounts, tick **Use owned account** and choose the recipient. To send to a private account in another wallet, paste the recipient's public keys as JSON with `nullifier_public_key` and `viewing_public_key`. To share your own private keys, click the copy button next to **Accounts under keys** in the **Private Accounts** section.

## Withdraw tokens to the L1

The **Bridge** section withdraws native tokens from one of your public accounts to a public key on the L1 (Bedrock). Only public accounts can send bridge withdrawals.

1. In the transfer panel, select **Bridge**.
1. In the **From** field, choose a public account with a positive balance.
1. In **Bedrock (L1) public key**, paste the recipient's Bedrock public key as hex.
1. In **Amount (TestToken)**, enter the amount to withdraw.
1.  Click **Withdraw**, then click **Send** in the **Review fee** dialogue.

:::warning
In LEZ v0.4.1, which the testnet runs, withdrawals are disabled. The **Review fee** dialogue says `This transaction would revert: Failed to execute program: Guest panicked: Withdraws are disabled in the current version of LEZ`, and **Send** stays disabled. Click **Cancel**. Don't tick **Send anyway (the fee is still charged)**: the withdrawal would fail and still pay its fee.
:::

- A result line displays below the **Withdraw** button. On success, it reads `Success. Tx:` followed by the transaction hash.

## Troubleshooting wallet app setup

### Why does the welcome screen ask for a password instead of showing Set up your wallet?

The wallet app found a wallet from an earlier run: either the wallet whose paths it saved, or the wallet files in the `lez_core` module's default wallet folder. Enter that wallet's password and click **Unlock**, or click **Open another wallet** to open different wallet files. If the saved wallet can't be read, the wallet app forgets it, says so, and shows **Set up your wallet**.

To create a new wallet in the default folder, move or remove the existing wallet files first: see [Why does creating a wallet fail with `A wallet already exists at`?](#why-does-creating-a-wallet-fail-with-a-wallet-already-exists-at).

The saved paths are stored under the organisation `Logos` and application `ExecutionZoneWalletUI`, whether the wallet runs in Basecamp or on its own. To make the wallet app forget the saved paths, quit it and remove the settings:

- **Linux**: remove `~/.config/Logos/ExecutionZoneWalletUI.conf`.
- **macOS**: run the following commands:

    ```bash
    defaults delete com.logos.ExecutionZoneWalletUI 2>/dev/null
    rm -f ~/Library/Preferences/com.logos.ExecutionZoneWalletUI.plist
    killall cfprefsd
    ```

### Why does creating a wallet fail with `A wallet already exists at`?

The wallet UI won't create a new wallet over existing wallet files. The error message names the existing storage file. To keep using that wallet, select **I already have a wallet** in the **Setup** step and choose that storage file and the `config.json` file in the same folder. To create a new wallet instead, move or remove those files first.

### Why does unlocking fail with `Wrong password, or the wallet file is damaged.`?

The password doesn't decrypt the wallet's storage file. Enter the password again. If you set no password for the wallet, leave the field empty.

### Why does Send stay disabled in the Review fee dialogue?

The dialogue enables **Send** only for the fee it last simulated. After you change a fee field, click **Update estimate**. If the dialogue says that the maximum fee is below the lowest the sequencer accepts, raise **Maximum fee** or clear the field. If it says that the transaction would revert, **Send** stays disabled unless you tick **Send anyway (the fee is still charged)**. Don't: the transaction would fail and still pay its fee. Click **Cancel** and check the transfer details instead.

### Why does syncing stop before the latest block?

The sequencer refused the batch of blocks the wallet asked for next. The wallet reads blocks in batches of `seq_block_poll_max_amount` blocks, 100 by default, and the testnet sequencer refuses a response larger than 10 MiB. Some stretches of the testnet hold blocks that each take over 1 MB in a response. In Basecamp, the log at `~/.local/share/Logos/LogosBasecamp/logs/basecamp.log` on Linux shows a line like `[lez_core] [ffi] Sync failed: ... message: "Response is too big"`.

To lower the batch size, quit the wallet app, or Basecamp if the wallet runs in it. In the `config.json` file next to your wallet's storage file, set `seq_block_poll_max_amount` to a smaller value, such as `5`. In Basecamp on Linux, the default wallet folder is `~/.local/share/Logos/LogosBasecamp/module_data/lez_core/<id>/wallet/`. If that folder also holds a `wallet_config.json` file, set the same value there. Start the app again: syncing carries on from the last block it reached.

## Next steps

- [Bridge assets from Logos Blockchain to a Zone on Basecamp](../../blockchain/transfer-tokens/bridge-assets-from-logos-blockchain-to-zone-on-basecamp.md)
