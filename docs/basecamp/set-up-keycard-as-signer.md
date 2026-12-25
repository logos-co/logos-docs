---
title: Set up a Keycard as your signer in Basecamp
doc_type: procedure
user_type: gui_user
product: core
topics: core
steps_layout: sectioned
authors: kashepavadan
owner: logos
doc_version: 1
slug: set-up-keycard-as-signer
sidebar_position: 6
---

# Set up a Keycard as your signer in Basecamp

#### Prepare a Keycard, add its accounts to Basecamp, and approve a first signature with the card's PIN.

:::tip[Version]
This document is accurate for **Testnet v0.4.0**.
:::

A [Keycard](https://keycard.tech) is a hardware wallet that keeps your private keys on a smart card, so they never reach your computer. In Logos [Basecamp](../get-started/glossary.md#basecamp), the **Keycard** app sets up the card and adds its accounts, and the **Signer** app unlocks the wallet and approves each signature, which the card then makes after you enter its PIN.

A card in a reader has no screen of its own, so check every request in the Signer before you enter the PIN. A Keycard Shell, connected over USB, shows requests and asks you to confirm on the device itself.

:::info[Prerequisites]

- [Basecamp installed and running](./install-logos-basecamp.md), version 0.4.2 or later.
- A Keycard and a PC/SC smart-card reader, or a Keycard Shell and a USB cable.
- On Linux, the PC/SC daemon, for a card in a reader. On Ubuntu or Debian, install it with `sudo apt install pcscd`.
:::

## What to expect

- You can set a new card's PIN, PUK and recovery phrase, or use a card that already holds a wallet.
- You can add Ethereum and Bitcoin accounts from the card, entering its PIN once.
- You can approve a request with the card, and unblock the card with its PUK if the PIN is blocked.

## Step 1: Install the apps

:::tip[Quick install]
If you've opened Basecamp at least once, open [`basecamp://app/keycard_ui`](basecamp://app/keycard_ui) to go straight to the Keycard install. Your browser may ask to open Basecamp, then Basecamp asks **Install an app for this?**. Click **Install**, and Basecamp opens the **Install App?** dialogue for Keycard at its newest version. Basecamp also shows `Couldn't Load App`, because Keycard isn't installed yet: click **OK** to close it. Then open [`basecamp://app/evm_signer_ui`](basecamp://app/evm_signer_ui) to install Signer the same way.

![Basecamp asks Install an app for this? after you open the Keycard link](./assets/set-up-keycard-as-signer/install-app-for-this.png)

After the installation is complete, proceed to [Step 2](#step-2-connect-the-card).
:::

1. At the bottom of the sidebar, click **Applications**.
1. Find **Keycard**, click it, then click **Install** in its **Details** panel. Check who signed it in the **Install App?** dialogue, then confirm. It brings the modules for readers and for the Keycard Shell with it.

   ![The Install App? dialogue for Keycard and the modules it brings](./assets/set-up-keycard-as-signer/keycard-install-dialog.png)

1. Install **Signer** the same way. Under **Optional Packages**, keep `keycard_module` and `keycard_shell_module` ticked. They show as installed if you installed **Keycard** first.

   ![The Install App? dialogue for Signer, with its optional packages](./assets/set-up-keycard-as-signer/signer-install-dialog.png)

   **Expected result:** **Keycard** and **Signer** have icons in the sidebar.

## Step 2: Connect the card

1. Put the card in the reader, or connect the Keycard Shell over USB and turn it on.
1. Open **Keycard** from the sidebar.

   **Expected result:** the badge at the top right of **Keycard** changes from **No reader** to **Card via reader** or **Shell via USB**.

   - If no reader is found on Linux, see [Troubleshooting](#no-card-readers-are-found-on-linux). Keycard then shows **No reader**:

     ![Keycard with no reader connected](./assets/set-up-keycard-as-signer/keycard-no-reader.png)

## Step 3: Get a new card ready

Skip this step if your card already holds a wallet.

1. In **Keycard**, click the **Administration** tab, then choose the card.
   - A card in a Keycard Shell can't be administered over USB: move it to a reader for this step.

   ![The Administration tab in Keycard, with no card connected](./assets/set-up-keycard-as-signer/keycard-administration-tab.png)

1. Click **Set up card**. Choose a six-digit **PIN** and a twelve-digit **PUK**, typing each twice.
   - The PIN approves every signature. Entering it wrongly too many times blocks it.
   - The PUK unblocks a blocked PIN. Entering it wrongly too many times makes the card unusable until it is reset, which erases its keys.
   - On cards other than 3.x, the PUK can't start with the PIN, because its first six digits work as a second PIN.
   - Only a 3.x card also asks for a **Pairing password**. Tick **Use the default Keycard pairing password** unless you know you need a custom one.

   **Expected result:** Keycard says `The card is set up. Pair it if needed, then create or import its recovery keys.` If it offers **Pair this app**, do that first.

1. Click **Create recovery phrase**, choose how many words, and enter the PIN. Click **Reveal**, write the numbered words down on paper, in order, then type the ones Keycard asks for to confirm your backup. Click **Load onto card**.
   - Anyone with the recovery phrase controls the wallet. It is the only way to restore the wallet if you lose the card.
   - To use an existing phrase instead, click **Import recovery phrase**. Enter the words and the BIP39 passphrase, if the wallet has one, confirm that you have a backup, then enter the PIN.

   **Expected result:** the card holds a wallet, and **Keycard** shows a card for it.

## Step 4: Unlock the wallet in the Signer

A Keycard wallet shows as **Locked**, with no accounts, until you unlock it in the Signer.

1. On the wallet's card in **Keycard**, click **Unlock**. Basecamp opens the **Signer**.
1. In the **Unlock** sheet, choose the card's reader or Shell, enter the card's PIN, then click **Unlock**. A Shell asks you to confirm on the device instead.

   **Expected result:** the wallet is unlocked for every app until you lock it in the Signer or quit Basecamp.

## Step 5: Add accounts from the card

1. In **Keycard**, click **Add accounts** on the wallet's card.
1. Choose the connection, then choose **Ethereum** or **Bitcoin**. For Bitcoin, also choose the address type and the network.
1. Enter the card's PIN when asked. It is asked once: Keycard then reads the accounts it shows from what the card returned.
   - A Keycard Shell asks you to confirm each address it shows.
1. Keycard shows five accounts at a time, from the **First index**. Use **Previous** and **Next** to see more, and tick the accounts you want, up to 20.
1. Optionally, name each account, then finish.

   **Expected result:** the wallet's card lists each account with its derivation path and address. Only public keys are saved on your computer.

## Step 6: Sign a first request

Use an app that asks for a signature, such as the Ethereum Wallet, with an account from the card.

1. When the app asks for a signature, open **Signer** from the sidebar, on its **Requests** tab.

   ![The Requests tab in Signer, with no requests yet](./assets/set-up-keycard-as-signer/signer-requests.png)

1. Check the request: who asked, what it does and which account signs. For a card in a reader, the **Signs with** line ends in `asks for the card's PIN`, even though you unlocked the wallet in Step 4: that unlock shows the wallet's accounts, but doesn't approve signatures. For a Keycard Shell, it ends in `confirm on the device when it asks`.
1. For a card in a reader, enter its PIN in **Card PIN**. Then click **Approve**, or **Reject** to refuse the request.
   - **Approve** reads **Reading…** and stays disabled for a moment after the request appears, to give you time to check it.
   - With a Keycard Shell, the Signer then says `Approved here. Now confirm on the device: this request stays until it answers.` Confirm on the Shell.

   **Expected result:** the request leaves the **Requests** tab, for a Shell once you confirm on it, and the app that asked gets the signature.

## Step 7: Unblock a blocked PIN

1. In **Keycard**, click the **Administration** tab, then choose the card. A blocked card shows **This card is blocked**. Click **Unblock PIN**.
1. Enter the card's PUK, then set a new PIN, typing it twice.

   **Expected result:** Keycard says `Your PIN is unblocked and set.`

   - To see how many tries are left on a card that isn't blocked, click **More details** in its status on the **Administration** tab.

## Troubleshooting

### No card readers are found on Linux

Check that `pcscd` is running with `systemctl status pcscd.socket`. If it is, the PC/SC client that Keycard ships may be newer than the daemon of your distribution: Keycard 0.2.1 ships pcsc-lite 2.3.0, which can't talk to the 2.0.3 daemon of Ubuntu 24.04 ([logos-keycard-module#20](https://github.com/logos-co/logos-keycard-module/issues/20)).

### Card administration is refused

The installed `keycard_module` doesn't let the Keycard app administer cards. Update the Keycard app and its modules in **Applications**, as in [Update installed apps](./install-logos-basecamp.md#update-installed-apps).

### Keycard warns that the card isn't verified

The card couldn't prove that it is a genuine Keycard. Check where the card came from before trusting it. You can remove that trust later with **Stop trusting** on the card's strip.
