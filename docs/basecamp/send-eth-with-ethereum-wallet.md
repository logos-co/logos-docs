---
title: Send ETH with the Ethereum Wallet in Basecamp
doc_type: procedure
user_type: gui_user
product: core
topics: core
steps_layout: sectioned
authors: kashepavadan
owner: logos
doc_version: 1
slug: send-eth-with-ethereum-wallet
sidebar_position: 6
---

# Send ETH with the Ethereum Wallet in Basecamp

#### Create an Ethereum account in the Keystore, unlock it in the Signer, and send ETH from the Ethereum Wallet with a review before anything is signed.

:::tip[Version]
This document is accurate for **Testnet v0.4.0**. It describes Logos Basecamp [0.4.2](https://github.com/logos-co/logos-basecamp/releases/tag/0.4.2) with the Ethereum Wallet 0.2.1, Signer 0.2.2 and Keystore 0.2.1 apps from the official catalogue.
:::

Three apps share the work of an Ethereum wallet in Logos [Basecamp](../get-started/glossary.md#basecamp), so that no single app both shows a transaction and signs it:

| App | What it does |
| --- | --- |
| **Keystore** | Creates, imports, exports and removes accounts. It is the only app that can change them. |
| **Signer** | Unlocks a wallet once per session, for every app, and is the only app that can approve a signature. |
| **Ethereum Wallet** | Shows balances and activity, and builds transfers for the Signer to approve. |

This procedure sends ETH on the Sepolia test network, so no real funds are at risk. The steps are the same on Ethereum mainnet.

:::info[Prerequisites]

- [Basecamp installed and running](./install-logos-basecamp.md), version 0.4.2 or later.
- Some Sepolia ETH to send, from a Sepolia faucet, and an address to send it to. You receive it in [Step 4](#step-4-choose-the-network-and-see-your-balance).
:::

## What to expect

- You can create an Ethereum account and keep its recovery phrase.
- You can see your balances on the networks you choose.
- You can send ETH, check what leaves and what it can cost, and approve it in the Signer.

## Step 1: Install the apps

1. At the bottom of the sidebar, click **Applications**.
1. Find **Ethereum Wallet**, click it, then click **Install** in its **Details** panel. Check who signed it in the **Install App?** dialogue, then confirm.
1. Install **Signer** and **Keystore** the same way.

   **Expected result:** **Ethereum Wallet**, **Signer** and **Keystore** have icons in the sidebar.

## Step 2: Create a wallet in the Keystore

1. Open **Keystore** from the sidebar and click **Create wallet**.
1. Make sure nobody is watching and nothing is recording your screen, then click **Show recovery phrase**. Write the words down on paper, in order, then click **I've written it down**.

   - Anyone with the recovery phrase controls the wallet's funds, and nobody can restore the wallet without it.

1. Type the three words that the Keystore asks for, then click **Continue**.
1. Under **Choose accounts**, tick the first Ethereum account, then continue. The Keystore uses the path `m/44'/60'/0'/0/i`.
1. Optionally, name the wallet and the account, then continue.
1. Under **Set a password**, type a password twice, then finish.

   **Expected result:** the Keystore shows a card for the wallet, with its **Wallet ID** and a row for the account with its address.

## Step 3: Unlock the wallet in the Signer

A wallet stays locked until you unlock it in the Signer. An unlocked wallet stays open for every app until you lock it or quit Basecamp.

1. Open **Signer** from the sidebar and click the **Wallets** tab.
1. Click **Unlock** on the wallet's card, type the password from Step 2, then click **Unlock**.

   **Expected result:** the card shows the wallet's account and address.

   - **Lock** on the card locks the wallet again, and **Lock all** in the header locks every wallet.

## Step 4: Choose the network and see your balance

1. Open **Ethereum Wallet** from the sidebar. The header shows the selected account and a scope badge, such as **MAINNETS**.
1. Click the scope badge, then click **Change network settings**. Basecamp opens **Ethereum RPC**.
1. In **Ethereum RPC**, set the scope to `TESTNETS` or `MAINNETS + TESTNETS`, and check that **Sepolia** is turned on. Then go back to **Ethereum Wallet**.
1. Click **Receive**, copy the address, and send Sepolia ETH to it from a faucet.
1. Click **Tokens**. When the faucet's transaction is confirmed, click refresh in the toolbar.

   **Expected result:** **Tokens** lists ETH with your balance, labelled with its network, **Sepolia**.

## Step 5: Send ETH

1. Click **Send**.
1. Choose **Sepolia** as the network, ETH as the asset, then enter the recipient's address and the amount.
1. Choose a fee: **Low**, **Market** or **Fast**.
1. Click to review the send. The review shows what leaves, to whom, on which network, the most the send can cost, the fee ceiling and the nonce. Check each one, then click **Confirm**.

   **Expected result:** the Signer gets the request to approve.

## Step 6: Approve the send in the Signer

1. Open **Signer** from the sidebar, on its **Requests** tab.
1. Check that the request matches what you reviewed in the wallet. The Signer names who asked and which account signs.
1. If the Signer asks for it, type the account's password, then click **Approve**. Click **Reject** to refuse the send.

   **Expected result:** the request leaves the **Requests** tab, and the Ethereum Wallet sends the transaction.

1. In **Ethereum Wallet**, click **Activity**.

   **Expected result:** the send is listed on **Sepolia**, and its status becomes confirmed once a block includes it.

## Troubleshooting

### The balance stays at 0 after funds arrive

The Ethereum Wallet may not read balances again for incoming funds ([logos-eth-wallet-ui#49](https://github.com/logos-co/logos-eth-wallet-ui/issues/49)). Click refresh in the **Tokens** toolbar. If the balance still shows 0, quit and restart Basecamp.

### A send shows `Not confirmed`

The transaction was broadcast, but no node has reported it in a block yet, so it may still be included. Check the address on a block explorer before sending again. A send that holds up later ones offers **Resend with current fees**, which sends the same transaction again at the same nonce with higher fees.

### Every app asks to unlock the wallet

The wallet is locked. Unlock it in the Signer, as in [Step 3](#step-3-unlock-the-wallet-in-the-signer). Quitting Basecamp locks every wallet.
