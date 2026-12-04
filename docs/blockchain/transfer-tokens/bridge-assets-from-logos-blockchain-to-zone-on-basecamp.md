---
title: Bridge assets from Logos Blockchain to a Zone on Basecamp
doc_type: procedure
user_type: gui_user
product: blockchain
topics: [lez, bridging]
steps_layout: flat
authors: danielsanchezq, kashepavadan
owner: logos
doc_version: 3
slug: bridge-assets-from-logos-blockchain-to-zone-on-basecamp
sidebar_position: 2
---

# Bridge assets from Logos Blockchain to a Zone on Basecamp

#### Get started locking wallet notes into a Logos Zone, including the LEZ, using Basecamp.

:::tip[Version]
This document is accurate for **Testnet v0.4.0**.
:::

This procedure covers how to lock one or more of your Logos Blockchain wallet [notes](../../get-started/glossary.md#note) (UTXOs) into a Logos [Zone](../../get-started/glossary.md#zone) (such as the [LEZ](../../get-started/glossary.md#lez)) using the Logos Blockchain app on Basecamp, and receive the resulting transaction hash. It is intended for wallet users who need to fund a [channel](../../get-started/glossary.md#channel) without hand-assembling note IDs, keys, and fees on a CLI.

:::info[Prerequisites]

- The [Logos Blockchain app](../get-started/run-blockchain-node-from-basecamp.md) running on Basecamp version [0.4.0](https://github.com/logos-co/logos-basecamp/releases/tag/0.4.0) or later, with the `Blockchain` UI module at `v0.4.0` or later and the node in **Online** mode.
- At least one wallet account with a positive balance, for example one funded by [mining](../get-started/run-blockchain-node-from-basecamp.md#step-4-fund-your-node-and-propose-blocks).
- The channel ID of the target Zone. For the public LEZ testnet address, see [Testnet endpoints](../../get-started/testnet-endpoints.md).
- For an LEZ deposit:
    - A public account in the [LEZ wallet app](../../lez/get-started/run-lez-wallet-app-initiate-native-token-transfers.md) to receive the funds.
    - The [LEZ wallet CLI](../../lez/get-started/run-lez-wallet-via-cli.md) installed from the `v0.4.1` release, to read the account's initial key. You don't need to create a wallet with it.
    - `python3`, to encode the deposit metadata.

:::

## What to expect

- You can select one or more wallet notes and lock their full value into a channel through a four-step wizard.
- You can review the exact deposit payload, including channel ID, notes, keys, fee, and metadata, before submitting.
- You can confirm the deposit succeeded by finding the returned transaction hash in the **Explorer** tab, where the transaction carries a **Channel Deposit** operation.
- You can build the deposit metadata that names your LEZ account, and see a LEZ deposit arrive in your LEZ wallet once the block that includes it is final.

## Build the deposit metadata for the LEZ

A LEZ deposit names the account it credits in its metadata. The metadata is not the account ID: it is the bytes `01 00` followed by the account's initial key, the key the account was created with, encoded in base58. The LEZ derives the account ID from that key. The LEZ wallet app does not show the initial key, so read it with the wallet CLI. Skip this section for a deposit to another Zone.

1. Find the LEZ wallet app's wallet folder. With the default Basecamp data directory, it is:

   - Linux: `~/.local/share/Logos/LogosBasecamp/module_data/lez_core/<id>/wallet`
   - macOS: `~/Library/Application Support/Logos/LogosBasecamp/module_data/lez_core/<id>/wallet`

   `<id>` is a folder name that Basecamp generates. The wallet folder holds `config.json` and `storage.json`.

1. In the LEZ wallet app, click the copy button next to the public account that receives the deposit, to copy its account ID.

1. Read the account's initial key from a copy of the wallet folder, replacing `<ACCOUNT_ID>` with the account ID you copied. On Linux:

   ```bash
   cp -r ~/.local/share/Logos/LogosBasecamp/module_data/lez_core/*/wallet /tmp/lez-wallet
   LEE_WALLET_HOME_DIR=/tmp/lez-wallet wallet account get --keys --account-id Public/<ACCOUNT_ID>
   rm -r /tmp/lez-wallet
   ```

   - At `Wallet password:`, enter the password you set in the LEZ wallet app.
   - If you created the account with the wallet CLI instead, run `wallet account get --keys --account-id Public/<ACCOUNT_ID>` against your own wallet. `wallet account new public` also prints the key when it creates an account, as `With initial key`.

   **Expected result:** the output ends with the initial key, 66 hex characters that start with `00`:

   ```text
   initial key 00<64-hex-characters>
   ```

1. Encode the metadata, replacing `<INITIAL_KEY>` with the 66 hex characters from the previous step:

   ```bash
   python3 -c "import sys;A='123456789ABCDEFGHJKLMNPQRSTUVWXYZabcdefghijkmnopqrstuvwxyz';n=int('0100'+sys.argv[1],16);s='';exec('while n:n,r=divmod(n,58);s=A[r]+s');print(s)" <INITIAL_KEY>
   ```

   **Expected result:** a base58 string of about 47 characters. Copy it for the **Metadata** field in the next section.

:::warning
Never use the account ID, or the initial key without the `01 00` prefix, as the metadata. The Blockchain app accepts any valid base58, so such a deposit is submitted and locks your notes, but the LEZ cannot decode it and never credits it.
:::

## Submit a deposit

The wizard collects the deposit payload across two input steps and a review step, then submits it on confirmation. A **Step N of 4** counter in the top-right corner shows where you are.

1. Click the **Wallet** tab, then click **Channel Deposit** in the left menu.

   - The deposit wizard opens at **Step 1 of 4**.
   - While the node cannot answer, a notice at the top of the wizard says why, for example `Start the node from the Node tab.`

1. On **Step 1 of 4**, choose the account to deposit from in **Deposit from**.

   - The account's notes load automatically. Choosing a different account reloads them.

1. Select one or more notes. The counter below the list shows how many notes are selected and their total. **Next** is enabled once at least one note is selected; the full value of each selected note is consumed. Click **Next**.

   ![Step 1 of 4 with one note selected](../assets/bridge-assets-from-logos-blockchain-to-zone-using-app/deposit-step1.png)

1. On **Step 2 of 4**, enter the deposit parameters:

   - **Channel ID hex**: the target channel. For the public LEZ testnet, tick **LEZ testnet**, which fills in the **Blockchain channel** listed in [Testnet endpoints](../../get-started/testnet-endpoints.md), `0404040404040404040404040404040404040404040404040404040404040404`. For any other Zone, paste the 64-hex-character channel ID.

      :::warning
      In `Blockchain` UI module versions before `v0.4.0`, the **LEZ testnet** checkbox fills in `0303030303030303030303030303030303030303030303030303030303030303`, the Testnet v0.3 channel. The LEZ testnet no longer reads it, so a deposit sent to it locks your notes but never arrives on the LEZ. On an older module, leave the checkbox clear and paste the ID instead. To confirm the current ID, run the `getChannelId` call in [The LEZ testnet checkbox is missing](#the-lez-testnet-checkbox-is-missing).
      :::

   - **Change goes to**: the account that receives any leftover value. It defaults to the account you deposit from.
   - **Accounts funding the gas fee**: the accounts the node draws the transaction fee from. The account you deposit from is added for you. To add another, choose it in the **Account…** dropdown and click **Add**.
   - **Max tx fee**: the maximum fee you allow, in TestToken.
   - **Metadata (base58, optional)**: data for the Zone, usually specific to it. For the LEZ, paste the metadata you encoded in [Build the deposit metadata for the LEZ](#build-the-deposit-metadata-for-the-lez). For other Zones, leave it empty if the Zone does not need any.

     :::warning
     A LEZ deposit without valid metadata is locked on the Logos Blockchain but never credited on the LEZ.
     :::
   - **Optional tip hex (leave empty for current tip)**: the chain tip the deposit is built against. Leave it empty to use the node's current tip, or click **Use query tip** to use the tip that the notes were loaded at.

   - **Next** is enabled once the channel ID, change account, at least one funding account, and max fee are present, and any metadata entered is valid base58. Click **Next**.

1. On **Step 3 of 4**, review the exact payload: channel ID, notes to consume and total amount, change and funding public keys, max transaction fee, metadata, and tip. Then click **Confirm & deposit**.

   ![Step 3 of 4, the deposit review](../assets/bridge-assets-from-logos-blockchain-to-zone-using-app/deposit-step3-review.png)

   :::warning
   Review the information carefully. Deposits are irreversible once included in a block.
   :::

## Read the deposit result

1. On **Step 4 of 4**, wait while the wizard shows **Submitting deposit…**, then read the result:

   - On success, the wizard shows **Deposit submitted** with the transaction hash. Click the copy button to copy it.
   - On failure, the wizard shows **Deposit failed** with the error message.

   ![Step 4 of 4 showing Deposit submitted](../assets/bridge-assets-from-logos-blockchain-to-zone-using-app/deposit-step4-result.png)

1. Click **New deposit** to reset the wizard for another deposit.

1. Confirm the transaction on chain. Open the **Explorer** tab, paste the transaction hash in **Search a block id or transaction hash**, and press **Enter**.

   - The result shows the transaction and the slot of the block it was included in. Its operation is labelled **Channel Deposit** (`op 18`).
   - If the result reads `Nothing found for “<hash>”.`, the transaction is not in a block yet. Wait for a few blocks and search again.

1. For a LEZ deposit, wait for the funds to arrive in the LEZ wallet. The LEZ credits a deposit only once the block that includes it is [final](../concepts/about-cryptarchia.md#fork-choice-rule) on the Logos Blockchain. The deposit is then credited in the next LEZ block.

   - To check, open the [LEZ wallet app](../../lez/get-started/run-lez-wallet-app-initiate-native-token-transfers.md) and click **Refresh** in the **Accounts** panel. The public account whose initial key you encoded in **Metadata** shows the deposited amount added to its balance.

## Troubleshooting channel deposits

### Confirm & deposit is disabled

The node is not running. Start it with **Start Node** in the header and wait for the **Node** tab to read **Online** before submitting.

### The note list reads `This account holds no notes to deposit.`

Either the account has no spendable notes, or the node was not running when you chose the account, so its notes were never loaded.

- If the node was not running, start it and wait for it to reach **Online** mode. Then choose a different account in **Deposit from**, and choose yours again to reload its notes.
- If the node was running, the account has nothing to deposit. Fund it first, or choose another account.

### The LEZ testnet checkbox is missing

The app has no LEZ channel ID: it could not read the one built into its `metadata.json`. Get the channel ID from the LEZ testnet and paste it in **Channel ID hex**:

```bash
curl https://testnet.lez.logos.co/ \
 -H "Content-Type: application/json" \
 -d "{ \
     \"jsonrpc\": \"2.0\", \
     \"method\": \"getChannelId\", \
     \"params\": {}, \
     \"id\": 1 \
 }"
```

### Next stays disabled on Step 2 of 4

A required field is missing or invalid:

- The channel ID is not 64 hex characters. The field shows `A channel ID is 64 hex characters (32 bytes).`
- No change account or funding account is selected, or **Max tx fee** is empty.
- The metadata is not valid base58. The field shows `Invalid base58 input`.

### The wizard shows Deposit failed

The module rejected the transaction. Common causes are insufficient funds to cover the selected notes plus the maximum transaction fee, an invalid channel ID or key, or a rejected or expired tip. The exact error is shown in the result step.

### The deposit does not show up in the LEZ wallet

- The block that includes the deposit is not final on the Logos Blockchain yet. The LEZ credits it only once that block is final. Wait, then click **Refresh** in the **Accounts** panel of the LEZ wallet again.
- **Metadata** did not hold `01 00` followed by the account's initial key, encoded in base58. A deposit with an account ID, or with no metadata, can't be decoded, so the LEZ never credits it, and the notes stay locked.
- The deposit was sent to a channel other than the LEZ testnet's **Blockchain channel** in [Testnet endpoints](../../get-started/testnet-endpoints.md).

## Next steps

- [Register an RLN membership on LEZ with a Delivery node](../../lez/rln/register-rln-membership-on-lez-with-delivery-node.md)
- [Register an RLN membership from Basecamp](../../lez/rln/register-rln-membership-from-basecamp.md)
