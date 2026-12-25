---
title: Register an RLN membership from Basecamp
doc_type: procedure
user_type: gui_user
product: messaging
topics: [lez, rln]
steps_layout: sectioned
authors: adklempner, kashepavadan
owner: logos
doc_version: 2
slug: register-rln-membership-from-basecamp
sidebar_position: 1
---

# Register an RLN membership from Basecamp

#### Get an RLN membership on the LEZ testnet for a Delivery node running in Logos Basecamp.

:::tip[Version]
This document is accurate for **Testnet v0.4.0**.
:::

This procedure covers how to get an RLN membership on the [LEZ](../../get-started/glossary.md#lez) testnet registry for a Logos Delivery node that runs in Logos Basecamp. On the `logos.test` network, a node needs an active membership before any message it sends goes out. When you create the node from the Delivery Demo [app](../../get-started/glossary.md#app), the node typically receives its membership automatically.

The node first asks one of the network's membership allocators, which grants a membership at no cost to you. If no allocator grants one, the node registers the membership itself and pays with native tokens from a payer [account](../../get-started/glossary.md#account) that it derives. In that case, you fund the payer yourself, for example by bridging tokens from the Logos Blockchain.

:::info[Prerequisites]

- [Logos Basecamp installed](../../basecamp/install-logos-basecamp.md), version [0.4.0](https://github.com/logos-co/logos-basecamp/releases/tag/0.4.0) or later.
- Network access to the testnet sequencer [`https://testnet.lez.logos.co/`](https://testnet.lez.logos.co/).
- Approximately 1 GB free disk for the downloaded module packages.
- On an x86-64 computer, a CPU with ADX and BMI2 support, such as Intel Broadwell or later, or any AMD Zen. On an older CPU, `rln_lez_module` crashes with `signal 4` as it loads, and the apps that depend on it, such as Delivery Demo, fail to load.

**The following are required only if no allocator grants a membership**

- `250000000` units of native LEZ tokens for the payer account, from one of these sources:
   - A [Logos Blockchain](../../get-started/glossary.md#logos-blockchain) wallet you can [bridge assets](../../blockchain/transfer-tokens/bridge-assets-from-logos-blockchain-to-zone-on-basecamp.md) from.
   - A LEZ account you already hold on the testnet Zone, with enough extra to cover the transfer's own fee.
- [The LEZ wallet CLI installed](../../lez/get-started/run-lez-wallet-via-cli.md)

:::

## What to expect

- You can create a `logos.test` Delivery node in Basecamp and watch it get a membership from an allocator, with no wizard and no faucet.
- If no allocator grants one, you can find the payer account the node registers from, fund it, and watch the node register its own membership.
- You can confirm the membership's state and message quota in the **RLN** panel of Delivery Demo.

## Step 1: Install the Delivery Demo app

:::tip[Quick install]
If you've opened Basecamp at least once, open [`basecamp://app/delivery_demo`](basecamp://app/delivery_demo) to go straight to the install. Your browser may ask to open Basecamp, then Basecamp asks **Install an app for this?**. Click **Install**, and Basecamp opens the **Install App?** dialogue for Delivery Demo at its newest version. Basecamp also shows `Couldn't Load App`, because Delivery Demo isn't installed yet: click **OK** to close it.

After the installation is complete, proceed to [Step 2](#step-2-create-the-delivery-node).
:::

1. In Basecamp's **Package Manager**, find **Delivery Demo** in the official catalogue and click **INSTALL**.
1. In the **Install Package?** dialogue, click **Install**.

   - The dialogue lists the packages Delivery Demo needs that aren't installed yet: `delivery_module` 0.4.2, `rln_module` 0.20.3, `rln_lez_module` 6.3.2, and `membership_allocation_client_module` 0.3.5. These modules ask the allocators, hold the node's wallet, and register its membership. No extra package repository is needed.
   - Under **Optional Packages**, leave `libp2p_module` ticked.
   - Every package is signed by Logos, a publisher Basecamp trusts from the start, so the dialogue asks nothing more.

   **Expected result:** the **Delivery Demo** row reads **INSTALLED**. If the row shows **RETRY**, click it once more.

## Step 2: Create the Delivery node

1. Open **Delivery Demo** from its icon in the sidebar.
1. In the `createNode` panel, keep `preset` set to `logos.test`, `mode` set to `Core`, and `anonymityLevel` set to `None`, then click **Call**.

   **Expected result:** the status badges read `RLN READY` and `CONNECTED`. While the node is still finding peers, the second badge may read `PARTIALLYCONNECTED`, as in the screenshot below, and settles on `CONNECTED`. The **RLN** panel shows **Membership** `unknown` and **Messages left this epoch** `0 / 0`, because the node has no membership yet. If an allocator answers quickly, **Membership** may already read `pending`.

   ![Delivery Demo after creating the node, with the RLN panel showing Membership unknown and 0 / 0 messages left](../assets/register-rln-membership-from-basecamp/delivery-demo-membership-unknown.png)

## Step 3: Wait for an allocator to grant the membership

1. Keep Basecamp running with the node from Step 2, and watch the **RLN** panel in Delivery Demo.

   **Expected result:** within about 15 minutes, **Membership** reads `pending` while the registration confirms, then `active`. **Messages left this epoch** reads `600 / 600`, and a **Membership** hash appears below.

   - An epoch on `logos.test` lasts 600 seconds, so the membership allows the node 600 messages every 10 minutes, or one a second on average.

   ![The RLN panel of Delivery Demo showing Membership active, 600 / 600 messages left, and the membership hash](../assets/register-rln-membership-from-basecamp/delivery-demo-membership-active.png)

1. If **Membership** reads `active`, you are done. If it still reads `unknown` after 15 minutes, no allocator granted a membership: continue with [Step 4](#step-4-find-the-payer-initial-key) to fund the registration yourself.

The membership is stored with the node's keystore in Basecamp's data directory. Later launches of Basecamp pick it up, and nothing is requested, registered, or paid again.

## Step 4: Find the payer initial key

Creating the Delivery node also creates a related LEZ wallet and derives a payer account from it. If no allocator grants a membership, the payer has to pay for the registration.

1. Read the payer account ID from the wallet in Basecamp's data directory:

   ```bash
   # On Linux, with the default data directory
   cat ~/.local/share/Logos/LogosBasecamp/module_data/rln_lez_module/*/wallet-home/payer.json

   # On macOS
   cat ~/Library/Application Support/Logos/LogosBasecamp/module_data/rln_lez_module/*/wallet-home/payer.json
   ```

   **Expected result:** a 64-character hex account ID.

   - If you started Basecamp with `--user-dir <path>`, replace `~/.local/share/Logos/LogosBasecamp` with that path.
   - Basecamp's log also names the payer, in a line that reads `derived the payer <ACCOUNT> — it holds nothing until something transfers to it`.

1. Convert the account ID to the base58 form that the sequencer and LEZ wallets use. Replace `<ACCOUNT>` with the hex value:

   ```bash
   ACCOUNT=<ACCOUNT>
   python3 -c '
   import sys
   A = "123456789ABCDEFGHJKLMNPQRSTUVWXYZabcdefghijkmnopqrstuvwxyz"
   h = sys.argv[1]
   n, s = int(h, 16), ""
   while n:
       n, r = divmod(n, 58)
       s = A[r] + s
   print("1" * ((len(h) - len(h.lstrip("0"))) // 2) + s)' $ACCOUNT
   ```

1. The payer is a new account, so fund it by its initial key, not its account ID. To read the initial key, [install the wallet CLI](../../lez/get-started/run-lez-wallet-via-cli.md) and run it on a copy of the payer's wallet folder, replacing `<BASE58>` with the value above:

     ```bash
     cp -r ~/.local/share/Logos/LogosBasecamp/module_data/rln_lez_module/*/wallet-home /tmp/payer-wallet
     LEE_WALLET_HOME_DIR=/tmp/payer-wallet wallet account get --keys --account-id Public/<BASE58>
     rm -r /tmp/payer-wallet
     ```

   **Expected result:** the output ends with the initial key, 66 hex characters that start with `00`:

   ```text
   initial key <66-hex-characters>
   ```

   The initial key is the key type (`00`) followed by the 32-byte key commitment.

1. Encode the payer's deposit code, the metadata that names the payer in a bridge deposit. Replace `<INITIAL_KEY>` with the initial key from the previous step:

   ```bash
   python3 -c "import sys;A='123456789ABCDEFGHJKLMNPQRSTUVWXYZabcdefghijkmnopqrstuvwxyz';n=int('0100'+sys.argv[1],16);s='';exec('while n:n,r=divmod(n,58);s=A[r]+s');print(s)" <INITIAL_KEY>
   ```

   **Expected result:** a base58 string of exactly 47 characters. It encodes the bytes `01 00 00` followed by the key commitment, the layout the [LEZ bridge](https://github.com/logos-blockchain/logos-execution-zone/blob/v0.4.1/lez/programs/bridge/core/src/deposit.rs) accepts.

## Step 5: Fund the payer account

To register, the payer must hold the registry's price plus a fee reserve. At the testnet's current fees that is `187800000` native units in total: a price of `6000000` for the `logos.test` rate of 600 messages per epoch, and a fee reserve of `181800000`. The reserve follows the chain's fees, so sending `250000000` leaves headroom. The registration spends the price and the transaction's fee, and the rest stays in the payer account.

1. Send `250000000` native units to the payer account.

   - To bridge from the Logos Blockchain, [submit a deposit with Channel Deposit](../../blockchain/transfer-tokens/bridge-assets-from-logos-blockchain-to-zone-on-basecamp.md#submit-a-deposit-with-channel-deposit), and paste the payer's deposit code from Step 4 as **Metadata**. The payer isn't an account in the LEZ App, so the **Bridge** form can't name it. The LEZ credits a deposit before the block that includes it is final, usually within minutes.
   - For instructions on transferring tokens from an existing LEZ account, see [Transfer native tokens on the LEZ](../../lez/transfer-tokens/transfer-native-tokens-on-lez.md#method-1-transfer-tokens-using-the-recipient-account-id).

1. Check the payer's balance. Replace `<BASE58>` with the value from Step 4:

   ```bash
   curl -sS -X POST -H 'Content-Type: application/json' \
     --data '{"jsonrpc":"2.0","method":"getAccountBalance","params":["<BASE58>"],"id":1}' \
     https://testnet.lez.logos.co/
   ```

   **Expected result:** `result` is at or above `187800000`.

   - Basecamp's log shows the exact amount the node waits for, in a line that reads `waiting for <ACCOUNT> to hold <REQUIRED> native (<PRICE> price + <RESERVE> fee reserve); it holds <BALANCE>`.

## Step 6: Wait for the membership to register

The node registers its membership as soon as it sees a funded payer. While it waits, it keeps asking the allocators about once a minute, so a membership may still come from an allocator instead.

1. Keep Basecamp running with the node from Step 2.

   - If you closed Basecamp after Step 2, start it again, open **Delivery Demo**, and click **Call** in the `createNode` panel with the same values. The node finds the funded payer and registers.

1. Watch the **RLN** panel in Delivery Demo.

   **Expected result:** within a few minutes of the payer being funded, **Membership** reads `active`, **Messages left this epoch** reads `600 / 600`, and a **Membership** hash appears below, as in [Step 3](#step-3-wait-for-an-allocator-to-grant-the-membership).

## Troubleshooting RLN membership in Basecamp

### The RLN Membership app shows "Setup failed" with `bridge_failure: Call refused`

The **RLN Membership** app (`rln_membership_ui` 0.7.4) from the **Logos RLN Membership** package repository registers through a faucet that the current RLN modules no longer have. It can't complete on the current testnet. Get a membership through a Delivery node as described on this page instead. You can remove the **Logos RLN Membership** repository under **Manage Repositories**.

### The node held a membership on Testnet v0.3

It doesn't carry over. On Testnet v0.4.0, `logos.test` names new registries on a new LEZ zone, and the RLN modules have new names, so they keep their wallet and keystore in new folders. Create the node as in [Step 2](#step-2-create-the-delivery-node) to get a new membership. A payer you funded on Testnet v0.3 is not the new payer.

### Membership stays `unknown`

No allocator granted a membership, and the payer holds less than the node waits for. Check its balance as in [Step 5](#step-5-fund-the-payer-account), and compare it with the amount in the `waiting for` line of Basecamp's log.

### The balance check returns `0` long after a bridge deposit

The LEZ credits a deposit before the block that includes it is final, usually within minutes, so a balance still at `0` after half an hour points at the metadata. Check that the deposit's **Metadata** was the payer's 47-character deposit code from [Step 4](#step-4-find-the-payer-initial-key): the bytes `01 00 00` followed by the payer's key commitment. A deposit whose metadata is the account ID, the initial key without the `01 00` prefix, or an initial key read with a wallet CLI from before LEZ `v0.4.0` can't be decoded, so it is never credited.
