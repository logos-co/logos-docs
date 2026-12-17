---
title: Start and use an instance of the LEZ Explorer
doc_type: procedure
user_type: developer
product: lez
topics: lez
steps_layout: flat
authors: arjentix, kashepavadan
owner: logos
doc_version: 1
slug: start-and-use-instance-of-lez-explorer
sidebar_position: 2
---

# Start and use an instance of the LEZ Explorer

#### Get a clear view of on-chain activity including blocks, transactions, and accounts.

:::tip[Version]
This document is accurate for **Testnet v0.4.0**.
:::

The [LEZ](../../get-started/glossary.md#lez) Explorer lets you inspect the state of the [Logos Execution Zone](../../get-started/glossary.md#logos-execution-zone) in real time. This procedure walks you through starting all required services locally and using the Explorer UI to browse blocks, search transactions, and look up [account](../../get-started/glossary.md#account) balances. It is intended for developers working on the testnet who want to verify on-chain state or test wallet interactions.

If you don't want to run your own LEZ explorer instance, navigate instead to the [public LEZ explorer](https://explorer.testnet.lez.logos.co/).

:::info[Prerequisites]

- [`cargo-leptos`](https://crates.io/crates/cargo-leptos) installed.
- The WebAssembly Rust target, which `cargo-leptos` uses to build the Explorer front end: `rustup target add wasm32-unknown-unknown`. Without it, `just run-explorer` fails with ``error[E0463]: can't find crate for `core` ``.
- A running instance of an [LEZ Indexer](run-lez-indexer.md), from LEZ v0.4.1.
:::

## What to expect

- You can browse all committed blocks and click through to inspect individual block details.
- You can search for transactions and accounts and view their current state and balances.

## Start the LEZ Explorer

1. Navigate to your local clone of the [LEZ repository](https://github.com/logos-blockchain/logos-execution-zone/), checked out at the `v0.4.1` tag.
1.  In a new terminal window, start the LEZ Explorer:

    ```bash
    just run-explorer
    ```

    :::info
    By default, the LEZ Explorer connects to the LEZ Indexer at `http://localhost:8779`. Set the `INDEXER_RPC_URL` environment variable or pass `--indexer-rpc-url` to use a different address.
    :::
1.  Open `http://localhost:3000/` in your browser.

    You will see a **No blocks found** message initially:

    ![No blocks found screen](../assets/start-and-use-instance-of-lez-explorer/no-blocks-found.png)

    After approximately one minute, refresh the page. Blocks will appear:

    ![Blocks visible after refresh](../assets/start-and-use-instance-of-lez-explorer/updated-page.png)

## Browse blocks, transactions, and accounts

1.  Click any block in the list to view its details.

    ![Block detail view](../assets/start-and-use-instance-of-lez-explorer/block-details.png)
1.  Use the search bar to look up a block, transaction, or account by ID.

    ![Transaction search result](../assets/start-and-use-instance-of-lez-explorer/transaction-details.png)

    ![Account detail view](../assets/start-and-use-instance-of-lez-explorer/account-details.png)

    The account page shows the account's **Balance:** and **Nonce:**, then an **ActorStates** list with each program that holds state on the account and the size of that state, then the account's **Transactions**.

## Troubleshooting LEZ Explorer

### Why does the Explorer show "No blocks found" after startup?

Block production takes up to one minute after the stack starts. Refresh the page manually; live updates are not yet implemented.

### Why doesn't a transaction I just sent appear?

The Explorer reads from the LEZ Indexer, which only processes finalised blocks. A transaction appears once its block is final. A transaction that the sequencer refused never appears, because it's in no block.

### Why doesn't a private account show its balance?

The chain holds only a commitment and an encrypted note for each [private account](../../get-started/glossary.md#private-account), so the Explorer, like the indexer, can't show its state. Read a private account from a wallet that holds its keys, with `wallet account sync-private` followed by `wallet account get`.

### Why does LEZ Explorer fail to load block data?

Confirm that the LEZ Indexer is running and reachable. By default, the Explorer connects to `http://localhost:8779`. Check that `just run-indexer` is active in its terminal and that no firewall rule is blocking port `8779`.
