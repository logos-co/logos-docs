---
title: Call an LEZ program from the wallet
doc_type: procedure
user_type: developer
product: lez
topics: [lez, programs, wallet]
steps_layout: sectioned
authors: kashepavadan
owner: logos
doc_version: 1
slug: call-lez-program-from-wallet
sidebar_position: 4
---

# Call an LEZ program from the wallet

#### Send a hand-encoded message to any deployed LEZ program with `wallet program call`, and name every actor the call touches and which of them your signature authorises.

:::tip[Version]
This document is accurate for **Testnet v0.4.0**.
:::

The LEZ wallet has commands for the built-in programs, such as `wallet auth-transfer send` for native tokens. Every other [program](../../get-started/glossary.md#program) on the [Logos Execution Zone (LEZ)](../../get-started/glossary.md#logos-execution-zone) takes a message through `wallet program call`, which sends one public transaction to any program, with a message that you encode yourself. The wallet infers nothing: you name the [actor](../../get-started/glossary.md#actor) that receives the message, every other public actor the call reaches, and which of them your signature authorises.

This procedure sends the native token program a transfer message by hand, the same transfer that `wallet auth-transfer send` builds for you, so that you can see each part of a call and check its effect on a balance. It runs against a local sequencer, so it needs no testnet tokens, and the same commands work on the testnet. It's intended for developers who want to call their own programs from the command line, or check what a program does with a given message.

:::info[Prerequisites]

- A [local LEZ sequencer](../sequencing/run-local-lez-sequencer.md) from [LEZ](../../get-started/glossary.md#lez) v0.4.1, running, and a wallet installed with `cargo install --path lez/wallet --locked`, with its own home connected to the sequencer and both funded test accounts imported, as described at the end of Step 3 of that procedure.
- Python 3, to encode the message.
:::

## What to expect

- You can encode a program message with `borsh` and send it to a program's actor with `wallet program call`.
- You can authorise an actor with your account's signature, and declare the other actors that a call reaches.
- You can credit a public account that has never been used, by naming it with its initial key.

## Step 1: Encode a message

A program decodes its message from `borsh` bytes, which `wallet program call` takes as hex. The native token program's messages are an enum, so the first byte is the variant's index. `Transfer { to, amount }` is variant `0`, followed by the 32 bytes of the recipient's account ID and the amount as a 16-byte little-endian integer.

1. Export the two test accounts as the sender and the recipient, without the `Public/` prefix, and the amount to send:

   ```bash
   export SENDER=7VDm7YRPvimbZgCzuFqCGf6RwPsTV3XY5W9DzT71oain
   export RECIPIENT=6AtC7ekAeMXh9QgiBoUnsb69SVEnCy9DMhCy4nmJDbkh
   export AMOUNT=1000
   ```

1. Encode the transfer. The script decodes the recipient's base58 account ID into its 32 bytes:

   ```bash
   MESSAGE=$(python3 -c '
   import sys
   alphabet = "123456789ABCDEFGHJKLMNPQRSTUVWXYZabcdefghijkmnopqrstuvwxyz"
   n = 0
   for c in sys.argv[1]:
       n = n * 58 + alphabet.index(c)
   print("00" + n.to_bytes(32, "big").hex() + int(sys.argv[2]).to_bytes(16, "little").hex())
   ' "$RECIPIENT" "$AMOUNT")
   echo $MESSAGE
   ```

   **Expected result:** 98 hex digits: `00`, then the 64 digits of the recipient's account ID, then `e8030000000000000000000000000000`, which is 1000 in little-endian order:

   ```text
   004cd28b62d00ee088394c6047a3306f730655f183a9bc1c1288d041ec453466dee8030000000000000000000000000000
   ```

1. Check the recipient's balance before the transfer:

   ```bash
   wallet account get --account-id Public/$RECIPIENT
   ```

   **Expected result:** `Balance 20000000000000, nonce 0` on a new local chain.

## Step 2: Send the message to the native token program

A transfer is a message to the sender's native balance: the native token program's actor on the sender's account. That actor debits itself only if the message carries a [grant](../../get-started/glossary.md#grant) over it, which the sender's signature provides. It then sends a credit to the recipient's native balance, which the transaction must declare.

1. Send the message:

   ```bash
   wallet program call \
       --program 11111111111111111111111111111111 \
       --message-hex $MESSAGE \
       --to Public/$SENDER:sign \
       --actor Public/$RECIPIENT \
       --payer Public/$SENDER
   ```

   **Expected result:** the wallet prints the transaction hash, waits for a block to include it, and prints `Transaction is included in block <block_id>`, followed by the transaction's data. Set `SUPPRESS_VERBOSE_PRINTS=1` to leave the transaction's data out.

   | Option | Description |
   |:-------|:------------|
   | `--program` | The program the message is for. The native token program's ID is 32 zero bytes, which base58 writes as 32 ones. For your own program, use the program ID that its deployment printed. |
   | `--message-hex` | The `borsh`-encoded message, as hex. |
   | `--to` | The root actor, which receives the message. `:sign` makes the account sign and gives the message a grant over this actor. |
   | `--actor` | Another actor the call reaches. Repeat it for each one. |
   | `--payer` | A public account that pays the fee. It signs the transaction, but its signature authorises only the fee and the actors marked `:sign`. Without it, the wallet picks a payer from the accounts that sign. |

1. Check the recipient's balance again:

   ```bash
   wallet account get --account-id Public/$RECIPIENT
   ```

   **Expected result:** `Balance 20000000001000, nonce 0`. The recipient's nonce doesn't change, because the recipient didn't sign.

1. Optionally, send the same command without `:sign` on `--to`.

   **Expected result:** the wallet simulates the call, sees it fail, and doesn't send it, so you pay nothing:

   ```text
   Error: The transaction reverts when simulated and would still pay its fee, so it was not sent: Program violated execution rules: Invalid native transfer: native transfer sender <sender_account_id> is not authorized: ...
   ```

## Step 3: Credit an account that has never been used

Before a public actor receives a message, the sequencer has to see that its account belongs to a public key or a program. An account that already exists on chain, or one your wallet holds the key of, passes this check. An account that has never been used and belongs to someone else must be named by its *initial key*, which the transaction carries as evidence.

1. In a second terminal, create a separate wallet for the recipient, with its own home and the local configuration, and create an account in it. Run these commands from the root of the LEZ repository:

   ```bash
   export LEE_WALLET_HOME_DIR=~/lez-wallet-local-recipient
   mkdir -p "$LEE_WALLET_HOME_DIR"
   cp lez/wallet/configs/debug/wallet_config.json "$LEE_WALLET_HOME_DIR/"
   wallet account new public --label carol
   ```

   The first command in a new wallet home asks for a password and prints a recovery phrase.

   **Expected result:**

   ```text
   Generated new account with account_id Public/<carol_account_id> at path /0
   With initial key <carol_initial_key>
   ```

   The initial key is `00` followed by 64 hex digits. Share it, with the account ID, with the sender.

1. Back in the first terminal, encode a transfer to the new account:

   ```bash
   export RECIPIENT=<carol_account_id>
   export AMOUNT=500
   MESSAGE=$(python3 -c '
   import sys
   alphabet = "123456789ABCDEFGHJKLMNPQRSTUVWXYZabcdefghijkmnopqrstuvwxyz"
   n = 0
   for c in sys.argv[1]:
       n = n * 58 + alphabet.index(c)
   print("00" + n.to_bytes(32, "big").hex() + int(sys.argv[2]).to_bytes(16, "little").hex())
   ' "$RECIPIENT" "$AMOUNT")
   ```

1. Send the transfer, naming the recipient's actor by its initial key with `ik:`:

   ```bash
   wallet program call \
       --program 11111111111111111111111111111111 \
       --message-hex $MESSAGE \
       --to Public/$SENDER:sign \
       --actor ik:<carol_initial_key> \
       --payer Public/$SENDER
   ```

   **Expected result:** `Transaction is included in block <block_id>`.

   - If you name the recipient as `Public/$RECIPIENT` instead, the wallet refuses to send the call, with `whose account is declared public but not admitted`.

1. Check the new account's balance:

   ```bash
   wallet account get --account-id Public/$RECIPIENT
   ```

   **Expected result:** `Balance 500, nonce 0`.

## Name actors in a call

`--to` and `--actor` take the same syntax. `wallet program call --help` shows it in full.

| Form | Actor |
|:-----|:------|
| `<account>` | The account's actor under `--program`. The account is a base58 account ID, `Public/<account_id>`, or a wallet label. |
| `<account>@<program>` | The account's actor under another program. For example, `Public/<account_id>@11111111111111111111111111111111` is the account's native balance. |
| `<actor>:sign` | The account signs the transaction, and the root message gets a grant over this actor. Your wallet must hold the account's key. |
| `pda:<seed>` | A public [PDA](../../get-started/glossary.md#pda) of `--program`, admitted by its seed. A seed is 32 bytes, as base58 or as `0x` followed by 64 hex digits. |
| `pda:<owner>/<seed>` | A public PDA of another program. |
| `ik:<initial_key>` | A public account that has never been used, named by its initial key, which admits it. |

A call is always a public transaction, so every account in it must be public. Mark as few actors `:sign` as the program needs: the program that receives the message holds a grant over every actor marked `:sign`, and it can pass those grants on to any program it sends a message to.

## Troubleshooting

### The call is included, but its effect doesn't appear

The transaction was included but reverted: the payer paid the fee and nothing else applied. The wallet's simulation doesn't catch every failure. For example, leaving out `--actor` for the recipient in [Step 2](#step-2-send-the-message-to-the-native-token-program) gives a transaction that the wallet sends, and that reverts because the credit goes to an actor the transaction didn't declare. Check the receipt with the sequencer's [`getTransactionReceipt`](../reference/lez-sequencer-rpc-reference.md#gettransactionreceipt) method, using the transaction hash the wallet printed:

```bash
curl -s -X POST http://127.0.0.1:3040 -H 'Content-Type: application/json' \
  -d '{"jsonrpc":"2.0","id":1,"method":"getTransactionReceipt","params":["<transaction_hash>"]}'
```

A reverted transaction has `"success":false`. The receipt doesn't say why it failed, so check that you declared every public actor that the program sends a message to.

### `the payer must be public`, or `is private: a call is a public transaction`

`wallet program call` sends only public transactions. To run a program on a private account, use a client built on the wallet library, such as the runners in [Write an LEZ program that handles messages](./write-lez-program-that-handles-messages.md).

## Next steps

- [Write an LEZ program that handles messages](./write-lez-program-that-handles-messages.md)
