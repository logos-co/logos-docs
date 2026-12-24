---
title: Read LEZ state from a client
doc_type: procedure
user_type: developer
product: lez
topics: [lez, rpc, clients]
steps_layout: sectioned
authors: kashepavadan
owner: logos
doc_version: 1
slug: read-lez-state-from-client
sidebar_position: 1
---

# Read LEZ state from a client

#### Query an LEZ sequencer's JSON-RPC methods for accounts, transactions and stored messages, and decode what they return.

:::tip[Version]
This document is accurate for **Testnet v0.4.0**.
:::

Almost everything an application built on the [Logos Execution Zone (LEZ)](../../get-started/glossary.md#logos-execution-zone) shows its users comes from the sequencer's JSON-RPC interface. The sequencer answers reads at its latest block, so a client that needs only current state can talk to it directly, without running an indexer.

This procedure reads an account, a transaction and the stored messages from a local sequencer with `curl`, and decodes the results. It is intended for developers of wallets, explorers and services who need to know what each method returns, and what no method can return. The same requests work against the testnet sequencer at `https://testnet.lez.logos.co`. For every method and its parameters, see the [LEZ sequencer RPC reference](../reference/lez-sequencer-rpc-reference.md).

:::info[Prerequisites]

- A [local LEZ sequencer](../sequencing/run-local-lez-sequencer.md) from [LEZ](../../get-started/glossary.md#lez) v0.4.1, running, with a wallet connected to it and both funded test accounts imported.
- `curl` and Python 3.
:::

## What to expect

- You can read a public account's state and balance from the sequencer, and decode its actor states.
- You can check whether a transaction was included and whether it succeeded.
- You can list the messages stored for private accounts, and recognise what the sequencer can't tell you.

## Step 1: Check the sequencer

The examples in this procedure call the sequencer through a small shell function.

1. Define a function that sends one JSON-RPC request to the local sequencer:

   ```bash
   rpc() {
     curl -s -X POST http://127.0.0.1:3040 -H 'Content-Type: application/json' \
       -d "{\"jsonrpc\":\"2.0\",\"id\":1,\"method\":\"$1\",\"params\":$2}"
     echo
   }
   ```

   To query the testnet instead, replace `http://127.0.0.1:3040` with `https://testnet.lez.logos.co`.

1. Check that the sequencer is producing blocks:

   ```bash
   rpc getSequencerStatus '[]'
   ```

   **Expected result:**

   ```json
   {"jsonrpc":"2.0","id":1,"result":{"state":"online","height":85,"isOurTurn":true}}
   ```

   - `state` is `online` once the sequencer has caught up with the LEZ channel. While it's still catching up, `state` is `bootstrapping`, and requests that need its state fail with error code `-31902`.
   - `height` is the latest block ID, which `getLastBlockId` also returns.

## Step 2: Read a public account

An account holds a nonce and a map of *actor states*, keyed by the account ID of the program each one belongs to. The native token balance is one of those entries, under the native token program, not a field of its own.

1. Read one of the test accounts:

   ```bash
   rpc getAccount '["6AtC7ekAeMXh9QgiBoUnsb69SVEnCy9DMhCy4nmJDbkh"]'
   ```

   **Expected result:**

   ```json
   {"jsonrpc":"2.0","id":1,"result":{"nonce":0,"data":{"actor_states":{"11111111111111111111111111111111":[0,64,229,156,48,18,0,0,0,0,0,0,0,0,0,0]}}}}
   ```

   - Each actor state is a list of bytes, in whatever layout its program writes. Decoding them is the client's job.
   - `11111111111111111111111111111111` is the native token program, whose ID is 32 zero bytes. Its state is the balance, as a 16-byte little-endian integer.

1. Decode the native balance from the bytes:

   ```bash
   rpc getAccount '["6AtC7ekAeMXh9QgiBoUnsb69SVEnCy9DMhCy4nmJDbkh"]' | python3 -c '
   import json, sys
   state = json.load(sys.stdin)["result"]["data"]["actor_states"]["11111111111111111111111111111111"]
   print(int.from_bytes(bytes(state), "little"))'
   ```

   **Expected result:** the account's balance, for example `20000000000000` on a new local chain.

1. Read the same balance with the methods that return less:

   ```bash
   rpc getAccountBalance '["6AtC7ekAeMXh9QgiBoUnsb69SVEnCy9DMhCy4nmJDbkh"]'
   rpc getAccountView '[{"account_id":"6AtC7ekAeMXh9QgiBoUnsb69SVEnCy9DMhCy4nmJDbkh","program_account_id":"11111111111111111111111111111111"}]'
   ```

   **Expected result:** `getAccountBalance` returns the balance as a number, and `getAccountView` returns the account with only the actor state of the program you name.

   - A response is limited to 10 MiB, and a full read of an account with large actor states can exceed it. Use `getAccountView` to read one program's state.
   - `getAccountsNonces` returns the nonce of each account in a list, which a client needs to sign its next transaction.

## Step 3: Follow a transaction

A transaction you submitted is in one of three states: still waiting, included and applied, or included and reverted. A fourth case looks the same as waiting: a transaction that the sequencer dropped without including it.

1. Send a transfer from the wallet, and record the transaction hash it prints:

   ```bash
   wallet auth-transfer send \
       --from Public/7VDm7YRPvimbZgCzuFqCGf6RwPsTV3XY5W9DzT71oain \
       --to Public/6AtC7ekAeMXh9QgiBoUnsb69SVEnCy9DMhCy4nmJDbkh \
       --amount 1000
   ```

   **Expected result:** `Transaction hash is <transaction_hash>`, then `Transaction is included in block <block_id>`.

1. Read the transaction's receipt:

   ```bash
   rpc getTransactionReceipt '["<transaction_hash>"]'
   ```

   **Expected result:**

   ```json
   {"jsonrpc":"2.0","id":1,"result":{"success":true,"fee":{"gas_exec":0,"gas_stor":588,"fee_base":4704,"tip":0,"refund":0}}}
   ```

   - `success` is `false` for a transaction that reverted: it stayed in its block and paid its fee, but none of its other changes applied. The receipt doesn't say why it failed.
   - `fee` shows the gas the transaction used and what it paid. For what each field means, see [About LEZ transaction fees](../concepts/about-lez-transaction-fees.md).

1. Read the transaction itself:

   ```bash
   rpc getTransaction '["<transaction_hash>"]'
   ```

   **Expected result:** a list of two values: the transaction, as base64 of its `borsh` bytes, and the ID of the block that includes it. Decoding the transaction takes the LEZ Rust types.

1. Ask for a transaction that the sequencer doesn't know:

   ```bash
   rpc getTransactionReceipt '["0000000000000000000000000000000000000000000000000000000000000000"]'
   ```

   **Expected result:** `"result":null`.

   A client polling for a transaction it submitted can't tell a transaction still waiting from one the sequencer dropped: nothing records a dropped transaction. So treat `null` as a possible final answer, and decide how long to wait before you treat the transaction as dropped. The LEZ wallet stops polling after a fixed number of polls, not a number of blocks.

## Step 4: Read stored messages

Messages sent to private accounts are stored on chain, at positions in the chain's commitment tree, until their recipients collect them. A wallet finds its own by reading every stored message and trying to decrypt it.

1. Read the first stored messages:

   ```bash
   rpc getPublications '[0, 10]' | python3 -c '
   import json, sys
   page = json.load(sys.stdin)["result"]
   for position, publication in page["publications"]:
       kind = next(iter(publication))
       print(position, kind, publication[kind]["to"]["account_id"] if kind == "Clear" else "")
   print(len(page["recovery_bindings"]), "recovery bindings")'
   ```

   **Expected result:** one line for each stored message, with its position, its form, and for a message in the clear, its recipient's address. On a local chain where you sent a transfer to a private account by its keys, the list includes it:

   ```text
   11 Clear 7jXo3Bg2V8nFqvzg9yaEeAtQfiuz1iz6pgetqcSD8hXZ
   ```

   - The two parameters are the first position to read and the most messages to return.
   - A message sent by a public account is `Clear`: its sender, recipient and bytes are readable by everyone. A message sent by a private account is `Sealed`, and only its recipient can read it.
   - `recovery_bindings` maps each recipient address to an encrypted note, which tells the address's owner which of their accounts it belongs to.

1. Try to read the private account behind that address:

   ```bash
   rpc getAccount '["<private_account_id>"]'
   ```

   **Expected result:** `"result":null`. The chain holds only commitments and encrypted notes for a private account, and the sequencer doesn't have the keys to decrypt them, so no method returns a private account's state. Only a client that holds the account's keys can read it, by scanning the chain as `wallet account sync-private` does.

## Troubleshooting

### A request fails with `Response is too big`

The response would be larger than the 10 MiB limit. Read less at a time: use `getAccountView` instead of `getAccount`, or ask `getBlockRange` and `getPublications` for fewer items.

### A request fails with error code `-31902`

The sequencer is still catching up with the LEZ channel. Run `rpc getSequencerStatus '[]'`, and wait until `state` is `online`.
