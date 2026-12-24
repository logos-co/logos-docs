---
title: Transfer native tokens on the LEZ
doc_type: procedure
user_type: cli_user
product: LEZ
topics: LEZ
steps_layout: flat
authors: cheny0, jorge-campo, moudyellaz
owner: logos
doc_version: 3
slug: transfer-native-tokens-on-lez
sidebar_position: 1
---

# Transfer native tokens on the LEZ

#### Use the wallet CLI to send native tokens to public and private accounts.

:::tip[Version]
This document is accurate for **Testnet v0.4.0**.
:::

The Logos Execution Zone ([LEZ](../../get-started/glossary.md#lez)) is a programmable blockchain that cleanly separates public and private state while keeping them fully interoperable. You can use the wallet CLI to invoke LEZ's native token [program](../../get-started/glossary.md#program) to transfer native tokens to both public and [private accounts](../../get-started/glossary.md#private-account).

:::danger
Transfers are irreversible. Double-check all details before proceeding.
:::

:::info[Prerequisites]

- An [LEZ CLI wallet](../get-started/run-lez-wallet-via-cli.md) from LEZ v0.4.1, set up and funded.
:::

## What to expect

- You can use the LEZ wallet CLI to interact with the native token program.
- You can initialise accounts by sending tokens to them.
- Every transaction pays a fee. You can preview it with `--dry-run` before sending.
- You can transfer native tokens to public and private accounts and verify the balances.

## Step 1: Transfer tokens

When transferring native tokens using the `wallet auth-transfer send` command, you specify the sender account with its account ID, or with a label you gave it. Labels also work with `--to`. A value that isn't an ID with a `Public/` or `Private/` prefix is taken as a label, so a derivation path such as `/0` copied from `wallet account list` fails with ``No account found for label `/0` ``.

There are two ways to specify the recipient account depending on the account type:

- [Method 1: Use the recipient account ID](#method-1-transfer-tokens-using-the-recipient-account-id)
- [Method 2: Use the recipient account `npk` and `vpk`](#method-2-transfer-tokens-using-the-recipient-account-npk-and-vpk)

:::tip[Choose who pays the fee]
For a transfer that involves a private account, add `--fee-payer` to name the account that pays the fee. It takes an ID with its prefix: `Private/ACCOUNT-ID` for any private account in your wallet, or `Public/ACCOUNT-ID` for the [public account](../../get-started/glossary.md#public-account) that signs the transaction. When sending from a public account to a private one, use `--fee-payer Public/SENDER-ACCOUNT-ID`, because a private account can pay only if it already holds the fee.

If you leave it out, the wallet picks the first of these that exists:

- A private account in your wallet that already holds the fee, whether or not the transaction involves it.
- The first private account of yours that the transaction involves, paying out of what the transaction credits to it. This option doesn't apply when the credit falls short, or when the transaction has a public part that can fail, as a transfer from a public account does.
- The public account with the largest balance among those that sign the transaction.
:::

### Method 1: Transfer tokens using the recipient account ID

With the recipient account ID, you can transfer native tokens across the following account types:

- Public → public (yours or someone else's)
- Private → public (yours or someone else's)
- Public → your private
- Private → your private

:::info
Transfers involving private accounts may take a few minutes because the wallet needs to generate a local proof.
:::

1. Preview the transfer by adding `--dry-run` before the subcommand. The wallet simulates the transaction and reports its fee without sending it. When a public account pays the fee, the report ends with an `action` line that says `applies`, or `REVERTS` with a reason. Don't send a transaction that reverts, because it still pays its fee. A private dry run that passes can still revert when the network settles it. Replace `ACCOUNT-TYPE` with the type of the account (public or private) and `TOKEN-AMOUNT` with the amount of tokens to transfer.

    ```sh
    wallet --dry-run auth-transfer send \
        --from ACCOUNT-TYPE/SENDER-ACCOUNT-ID \
        --to ACCOUNT-TYPE/RECIPIENT-ACCOUNT-ID \
        --amount TOKEN-AMOUNT
    ```

1. Use the `wallet auth-transfer send` to transfer tokens. Replace `ACCOUNT-TYPE` with the type of the account (public or private) and `TOKEN-AMOUNT` with the amount of tokens to transfer.

    ```sh
    wallet auth-transfer send \
        --from ACCOUNT-TYPE/SENDER-ACCOUNT-ID \
        --to ACCOUNT-TYPE/RECIPIENT-ACCOUNT-ID \
        --amount TOKEN-AMOUNT
    ```

:::warning
To send to someone else's public account that has never been used, replace `--to ACCOUNT-TYPE/RECIPIENT-ACCOUNT-ID` with `--to-initial-key RECIPIENT-INITIAL-KEY`, using the initial key that `wallet account new public` printed for that account. Without it, the wallet refuses the transfer. For an unused public account in your own wallet, `--to` works because the wallet attaches the key itself.
:::

For example, to transfer 17 tokens from the public account with ID `Ev1JprP9BmhbFVQyBcbznU8bAXcwrzwRoPTetXdQPAWS` to the private account with ID `HacPU3hakLYzWtSqUPw6TUr8fqoMieVWovsUR6sJf7cL`, run:

```sh
wallet auth-transfer send \
    --from Public/Ev1JprP9BmhbFVQyBcbznU8bAXcwrzwRoPTetXdQPAWS \
    --to Private/HacPU3hakLYzWtSqUPw6TUr8fqoMieVWovsUR6sJf7cL \
    --amount 17 \
    --fee-payer Public/Ev1JprP9BmhbFVQyBcbznU8bAXcwrzwRoPTetXdQPAWS
```

### Method 2: Transfer tokens using the recipient account `npk` and `vpk`

When transferring to someone else's private account, you need their account `npk` ([nullifier public key](../../get-started/glossary.md#nullifier-public-key)) and `vpk` ([viewing public key](../../get-started/glossary.md#viewing-public-key)) instead of the account ID. Only someone who holds a private account's keys can update it, so the transfer can't write to the recipient's account directly. Instead, it leaves a pending message, which the recipient finds and reads with the viewing key that matches the `vpk`. The `npk` and `vpk` are public keys, so sharing them doesn't let anyone spend from or read the account. Together they identify exactly one private account, because its account ID is derived from them.

:::info
A transfer by `npk` and `vpk` doesn't change the recipient's account directly. It leaves a pending message for the recipient, who receives it into their account, as described below.
:::

:::tip
To share your own `npk` and `vpk`, run `wallet account show-keys --account-id Private/ACCOUNT-ID > my.keys`. The file holds the `npk` and the `vpk` on separate lines, and a sender can pass it with `--to-keys my.keys` instead of `--to-npk` and `--to-vpk`.
:::

1. Preview the transfer by adding [`--dry-run`](../concepts/about-lez-transaction-fees.md#how-the-wallet-builds-the-declaration) before the subcommand. The wallet simulates the transaction and reports its fee without sending it. When a public account pays the fee, the report ends with an `action` line that says `applies`, or `REVERTS` with a reason. Don't send a transaction that reverts, because it still pays its fee. A private dry run that passes can still revert when the network settles it. Replace `ACCOUNT-TYPE` with the type of the sender account (public or private) and `TOKEN-AMOUNT` with the amount of tokens to transfer.

    ```sh
    wallet --dry-run auth-transfer send \
        --from ACCOUNT-TYPE/SENDER-ACCOUNT-ID \
        --to-npk RECIPIENT-NPK \
        --to-vpk RECIPIENT-VPK \
        --amount TOKEN-AMOUNT
    ```

1. Use the `wallet auth-transfer send` to transfer tokens to another user's private account. Replace `ACCOUNT-TYPE` with the type of the sender account (public or private) and `TOKEN-AMOUNT` with the amount of tokens to transfer.

    ```sh
    wallet auth-transfer send \
        --from ACCOUNT-TYPE/SENDER-ACCOUNT-ID \
        --to-npk RECIPIENT-NPK \
        --to-vpk RECIPIENT-VPK \
        --amount TOKEN-AMOUNT
    ```

    When sending from a public account, add `--fee-payer Public/SENDER-ACCOUNT-ID`, as described in [Choose who pays the fee](#step-1-transfer-tokens).

1. Once the transaction is accepted, the recipient receives the transfer in their own wallet:

    1. Scan the chain for private account updates:

        ```sh
        wallet account sync-private --yes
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

        Receiving is itself a transaction and pays a fee. If no private account in the wallet already holds enough to pay it, the fee comes out of the received amount. To choose the payer, add `--fee-payer Private/ACCOUNT-ID`.

        For a dry run of the receipt, the other transfers it claims, and the options for messages to other programs, see [Receive pending messages in private LEZ accounts](../accounts/receive-pending-messages-in-private-lez-accounts.md).

## Step 2: Verify the transfer

1. Confirm the transfer by checking the balances of both accounts using the `wallet account get` command. Before reading a private account, sync it so the wallet picks up transactions it didn't send itself, such as an incoming transfer:

    ```sh
    wallet account sync-private --yes
    ```

    :::tip
    When checking the balance of a private account, the `wallet account get` command doesn't query the network. It reads your wallet's own record, which `wallet account sync-private` updates from the chain. Other users cannot read your private balances using this command and your private account ID.
    :::

1. Then, read the balance:

    ```sh
    wallet account get --account-id ACCOUNT-TYPE/ACCOUNT-ID
    ```

    For example, to check the balance of the private account with ID `HacPU3hakLYzWtSqUPw6TUr8fqoMieVWovsUR6sJf7cL`, you run:

    ```sh
    wallet account get --account-id Private/HacPU3hakLYzWtSqUPw6TUr8fqoMieVWovsUR6sJf7cL
    ```

    The output looks like this, preceded by a `Label:` line if the account has a label:

    ```text
    Balance BALANCE-AMOUNT, nonce NONCE
    ```

    - A private account's nonce is a hash, not a count, so it changes unpredictably with each update.
    - A transfer by `npk` and `vpk` that the recipient hasn't received yet isn't part of the balance. `wallet pending list` shows it.

1. Optional: read more than the native balance with `--scope`:

    | `--scope` | Reads |
    |-----------|-------|
    | `balance` | The native balance only. This is the default. |
    | `all` | The state that every program keeps on the account. |
    | `PROGRAM-ACCOUNT-ID` | The state that one program keeps on the account. Takes the program's base58 account ID, such as `11111111111111111111111111111111` for the native token program. |

    Add `--raw` to print the state as hex instead of the wallet's decoding. For an account that holds state from many programs, prefer one program's account ID to `all`: a full read can exceed the sequencer's RPC response limit of 10 MiB.

    ```sh
    wallet account get --raw --scope all --account-id Public/ACCOUNT-ID
    ```

:::tip
You can also use the `wallet account ls -l` command to check the balances of all your accounts at once.
:::

## Troubleshooting

### Why doesn't the recipient's balance change after a transfer by `npk` and `vpk`?

A transfer by `npk` and `vpk` leaves a pending message instead of crediting the account. The recipient runs `wallet account sync-private`, finds the message with `wallet pending list`, and receives it with `wallet pending receive --position POSITION`, as in [Method 2](#method-2-transfer-tokens-using-the-recipient-account-npk-and-vpk).

### Why does a transfer fail because the sender's balance can't cover the fee?

The sender, or the account that pays the fee, holds less than the amount plus the fee reserve. If the sender holds at least the amount you are sending, run the same command with `--dry-run` to see the fee; if it holds less than the amount, the dry run fails the same way, so fund the account first or choose another payer with `--fee-payer`.

### Why can't I find a transaction I sent?

A transaction you can't find is usually one of the following:

- It isn't included yet. Wait for the next block, then check again with `wallet chain-info transaction --hash TRANSACTION-HASH`.
- It was refused, so it changed nothing and there is nothing to find. For example, a privacy-preserving transaction whose public part fails is refused when nothing pays its fee.
- It touched a private account and the wallet hasn't synced since. Run `wallet account sync-private --yes`.

`wallet chain-info current-block-id` prints the latest block, which isn't necessarily final yet.

## Next steps

- [Transfer LEZ tokens between public and private states](./transfer-lez-tokens-between-public-private-states.md)
