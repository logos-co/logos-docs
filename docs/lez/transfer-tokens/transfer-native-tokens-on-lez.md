---
title: Transfer native tokens on the LEZ
doc_type: procedure
user_type: cli_user
product: LEZ
topics: LEZ
steps_layout: flat
authors: cheny0, jorge-campo, moudyellaz
owner: logos
doc_version: 2
slug: transfer-native-tokens-on-lez
sidebar_position: 1
---

# Transfer native tokens on the LEZ

#### Use the wallet CLI to send native tokens to public and private accounts.

:::tip[Version]
This document is accurate for **Testnet v0.4.0**.
:::

The Logos Execution Zone ([LEZ](../../get-started/glossary.md#lez)) is a programmable blockchain that cleanly separates public and private state while keeping them fully interoperable. It's a component of the Logos project. You can use the wallet CLI to invoke LEZ's authenticated-transfers [program](../../get-started/glossary.md#program) to transfer native tokens between public and private accounts.

On LEZ, public and private accounts differ in where their state lives and how transfers update that state.

- Public accounts
  - Live on-chain.
  - Identified by a 32-byte [account](../../get-started/glossary.md#account) ID derived from the public key
  - The private key signs transactions and authorises program executions.
- Transfers between public accounts
  - Validators execute the authenticated-transfers program transparently.
  - The public state (the on-chain map from [public account](../../get-started/glossary.md#public-account) IDs to their account states) is updated in place by debiting the sender's public account and crediting the recipient's public account.
- Private accounts
  - Structurally identical to public accounts, but their values are stored off-chain.
  - Use two keypairs: [nullifier keys](../../get-started/glossary.md#nullifier-keys) for privacy-preserving executions and [viewing keys](../../get-started/glossary.md#viewing-keys) for encrypting and decrypting values.
  - The [private account](../../get-started/glossary.md#private-account) ID is derived from the [nullifier public key](../../get-started/glossary.md#nullifier-public-key) and the viewing public key.
  - Only the owner's keys can modify a private account. Anyone else credits it with a pending message, which the owner then receives into the account.
- Transfers involving any private account
  - The execution is privacy-preserving.
  - The transfer generates a zero-knowledge proof of correct execution locally, and submits the proof for validators to verify. Each update to the private state produces a new commitment (a 32-byte, hash-like binding to the actual values), and the previous commitment is marked as spent via a nullifier set so only the latest version can be used, while the actual private values remain local to the account owner.
  - Any public accounts involved are still updated visibly on-chain.

:::danger
Transfers are irreversible. Double-check all details before proceeding.
:::

:::info[Prerequisites]

- An [LEZ CLI wallet](../get-started/run-lez-wallet-via-cli.md) from LEZ v0.4.1, set up and funded.
:::

## What to expect

- The authenticated-transfers program manages native token transfers and enforces authenticated debits. When making transfers, you use the wallet CLI to interact with the program.
  - The authenticated-transfers program is built into LEZ rather than published in [`lez-programs`](https://github.com/logos-blockchain/lez-programs) with an IDL, so the [SPEL CLI](https://github.com/logos-co/spel) can't drive it.
- You can initialise accounts by sending tokens to them. The authenticated-transfers program claims any uninitialised account used in a transfer. To send to a public account that has never been used, pass its initial key with `--to-initial-key` instead of its account ID with `--to`.
- You can transfer native tokens to public accounts and verify balances on-chain.
- Your private account balances are in your local wallet storage and rely on zero-knowledge proofs for privacy.
- Every transfer pays a fee. A public transfer pays it from the sender. A transfer that involves a private account pays it from one of your private accounts that can cover it, or from the public sender when none can. To choose the account that pays, add `--fee-payer ACCOUNT-TYPE/ACCOUNT-ID` to the command. To see the fee before you send, add `--dry-run`.

## Step 1: Create and fund a sender account

1.  Create a public account or private account according to your needs.

    - Public account:

    ```sh
    wallet account new public
    ```

    - Private account:

    ```sh
    wallet account new private
    ```

    If you create a public account, the output includes the account ID and its initial key. If you create a private account, the output includes the account ID, nullifier public key (`npk`), and [viewing public key](../../get-started/glossary.md#viewing-public-key) (`vpk`).

    :::info
    Your account keys and data are stored in the local file `$HOME/.lee/wallet/storage.json`.
    :::

1.  Use the `wallet account ls` command to confirm the accounts are created successfully. You should see a list showing all of your accounts.

    ```sh
    wallet account ls
    ```
    
1.  Fund the sender account. Bridge tokens from the Logos Blockchain with a [channel deposit](../../blockchain/transfer-tokens/bridge-assets-from-logos-blockchain-to-zone-on-basecamp.md), pasting the account ID without its `Public/` prefix in **Metadata**, or have another testnet user transfer native tokens to it. A deposit can only fund a public account.
1.  Confirm your account balance after funding using the `wallet account get` command:

    ```sh
    wallet account get --account-id ACCOUNT-TYPE/ACCOUNT-ID
    ```

    The output shows `Balance` followed by a number greater than `0`. The balance needs to cover the amount you send plus the fee.

## Step 2: Transfer tokens

When transferring native tokens using the `wallet auth-transfer send` command, you specify the sender account with its account ID.

There are two ways to specify the recipient account depending on the account type:

- [Method 1: Use the recipient account ID](transfer-native-tokens-on-lez.md#method-1-transfer-tokens-using-the-recipient-account-id)
- [Method 2: Use the recipient account `npk` and `vpk`](transfer-native-tokens-on-lez.md#method-2-transfer-tokens-using-the-recipient-account-npk-and-vpk)

With the recipient account ID, you can transfer native tokens across the following account types:

- Public → public (yours or someone else's)
- Private → public (yours or someone else's)
- Public → your private
- Private → your private

:::info
Transfers involving private accounts may take a few minutes because the wallet needs to generate a local proof.
:::

With the `npk` and `vpk` of the recipient account, you can transfer native tokens across the following account types:

- Public → private (someone else's)
- Private → private (someone else's)

:::info
A transfer by `npk` and `vpk` doesn't change the recipient's account directly. It leaves a pending message for the recipient, who receives it into their account, as described in Method 2.
:::

### Method 1: Transfer tokens using the recipient account ID

Use the `wallet auth-transfer send` to transfer tokens. Replace `ACCOUNT-TYPE` with the type of the account (public or private) and `TOKEN-AMOUNT` with the amount of tokens to transfer.

```sh
wallet auth-transfer send \
    --from ACCOUNT-TYPE/SENDER-ACCOUNT-ID \
    --to ACCOUNT-TYPE/RECIPIENT-ACCOUNT-ID \
    --amount TOKEN-AMOUNT
```

For example, to transfer 17 tokens from the public account with ID `Ev1JprP9BmhbFVQyBcbznU8bAXcwrzwRoPTetXdQPAWS` to the private account with ID `HacPU3hakLYzWtSqUPw6TUr8fqoMieVWovsUR6sJf7cL`, you run:

```sh
wallet auth-transfer send \
    --from Public/Ev1JprP9BmhbFVQyBcbznU8bAXcwrzwRoPTetXdQPAWS \
    --to Private/HacPU3hakLYzWtSqUPw6TUr8fqoMieVWovsUR6sJf7cL \
    --amount 17
```

### Method 2: Transfer tokens using the recipient account `npk` and `vpk`

When transferring to someone else's private account, you need their account `npk` (nullifier public key) and `vpk` (viewing public key) instead of the account ID because LEZ uses the `npk` to confirm the ownership of the private account, and `vpk` to verify transactions without revealing the account owner. These keys do not expose sensitive information and allow others to verify transaction validity.

:::tip
To share your own `npk` and `vpk`, run `wallet account show-keys --account-id Private/ACCOUNT-ID > my.keys`. The file holds the `npk` and the `vpk` on separate lines, and a sender can pass it with `--to-keys my.keys` instead of `--to-npk` and `--to-vpk`.
:::

1.  Use the `wallet auth-transfer send` to transfer tokens to another user's private account. Replace `ACCOUNT-TYPE` with the type of the sender account (public or private) and `TOKEN-AMOUNT` with the amount of tokens to transfer.

    ```sh
    wallet auth-transfer send \
        --from ACCOUNT-TYPE/SENDER-ACCOUNT-ID \
        --to-npk RECIPIENT-NPK \
        --to-vpk RECIPIENT-VPK \
        --amount TOKEN-AMOUNT
    ```

1.  Once the transaction is accepted, the recipient receives the transfer in their own wallet:

    1. Scan the chain for private account updates:

       ```sh
       wallet account sync-private
       ```

    1. List the pending messages sent to the wallet's accounts:

       ```sh
       wallet pending list
       ```

       Each line starts with `Message` followed by the message's position, then names the recipient account and the sender.

    1. Receive the transfer. Replace `POSITION` with the position from the previous step:

       ```sh
       wallet pending receive --position POSITION
       ```

       Receiving is itself a transaction, and its fee is paid out of the received amount.

## Step 3: Verify the transfer

Confirm the transfer by checking the balances of both accounts using the `wallet account get` command.

```sh
wallet account get --account-id ACCOUNT-TYPE/ACCOUNT-ID
```

For example, to check the balance of the private account with ID `HacPU3hakLYzWtSqUPw6TUr8fqoMieVWovsUR6sJf7cL`, you run:

```sh
wallet account get --account-id Private/HacPU3hakLYzWtSqUPw6TUr8fqoMieVWovsUR6sJf7cL
```

The output looks like this:

```text
Balance BALANCE-AMOUNT, nonce NONCE
```

:::tip
When checking the balance of a private account, the `wallet account get` command doesn't query the network. It works offline because private account data lives only in your wallet storage. Other users cannot read your private balances using this command and your private account ID.
:::

:::tip
You can also use the `wallet account ls -l` command to check the balances of all your accounts at once.
:::

## Troubleshooting

### Why doesn't the recipient's balance change after a transfer by `npk` and `vpk`?

A transfer by `npk` and `vpk` leaves a pending message instead of crediting the account. The recipient runs `wallet account sync-private`, finds the message with `wallet pending list`, and receives it with `wallet pending receive --position POSITION`, as in [Method 2](#method-2-transfer-tokens-using-the-recipient-account-npk-and-vpk).

### Why does a transfer fail because the sender's balance can't cover the fee?

The sender, or the account that pays the fee, holds less than the amount plus the fee reserve. Run the same command with `--dry-run` to see the fee, then fund the account or choose another payer with `--fee-payer`.
