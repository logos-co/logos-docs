---
title: Run an LEZ Indexer
doc_type: procedure
user_type: developer
product: lez
topics: lez
steps_layout: flat
authors: Pravdyvy, kashepavadan
owner: logos
doc_version: 1
slug: run-lez-indexer
sidebar_position: 1
---

# Run an LEZ Indexer

#### Get started with the LEZ Indexer and query finalised LEZ state over HTTP RPC.

:::tip[Version]
This document is accurate for **Testnet v0.4.0**.
:::

The [LEZ](../../get-started/glossary.md#lez) Indexer is a service that reads the finalised LEZ state from the [Logos Blockchain](../../get-started/glossary.md#logos-blockchain) node and exposes it over an HTTP RPC interface. Any application can use this interface to query blocks, transactions, and [account](../../get-started/glossary.md#account) state. This procedure walks you through running an LEZ Indexer locally alongside its dependencies, verifying it is indexing blocks, and querying account state through the RPC.

:::info[Prerequisites]

- A supported OS:
   - Linux
   - macOS
- A local clone of the [LEZ repository](https://github.com/logos-blockchain/logos-execution-zone), checked out at the `v0.4.1` tag.
- For a local deployment, the RISC Zero `r0vm` server at version 3.1: install [`rzup`](https://dev.risczero.com/api/zkvm/install), then run `rzup install r0vm 3.1.0`. With another version, `just run-sequencer` fails with `Your installation of the r0vm server is not compatible with your host's risc0-zkvm crate`.
- An [LEZ CLI wallet](../get-started/run-lez-wallet-via-cli.md) set up and funded.
- [`just`](https://github.com/casey/just) installed.
- [Docker](https://docs.docker.com/get-docker/) installed.
- A running [Logos Blockchain node](../../blockchain/get-started/run-blockchain-node-from-cli.md) (if not deploying locally).
- Port `8779` free on your machine.
:::

## What to expect

- You can query finalised LEZ blockchain state including blocks, transactions, and accounts via HTTP RPC on `http://localhost:8779`.
- You have a running local stack with the Logos Blockchain node, LEZ Sequencer, and LEZ Indexer coordinated through `just` commands.
- You can verify indexer health and confirm it is progressing by calling the `getLastFinalizedBlockId` and `checkHealth` RPC methods.

## Start the LEZ stack and run the indexer

The indexer depends on the Logos Blockchain Node and benefits from an LEZ Sequencer running alongside it. For a local deployment, start each service in its own terminal.

1. In the LEZ repository, check out the release the testnet runs and remove any leftover artifacts from previous runs:

    ```sh
    git checkout v0.4.1
    just clean
    ```

1.  Point the indexer at a Logos Blockchain node and an LEZ [channel](../../get-started/glossary.md#channel). The indexer reads both from `lez/indexer/service/configs/debug/indexer_config.json`:

    - To index the public testnet, replace the default value of `bedrock_config.addr` with your Logos Blockchain node's endpoint, and replace the default `channel_id` with the testnet LEZ's channel ID. Get the channel ID from the public LEZ sequencer by running:

      ```bash
      curl https://testnet.lez.logos.co/ \
       -H "Content-Type: application/json" \
       -d '{"jsonrpc":"2.0","method":"getChannelId","params":[],"id":1}'
      ```

    - For a local deployment, keep the default values, `http://localhost:18080` and channel `0101…01`, which match the local node and sequencer. Start them in two separate terminal windows:

      ```sh
      # Terminal 1: the Logos Blockchain node, in Docker
      just run-bedrock
      ```

      ```sh
      # Terminal 2: the LEZ Sequencer
      just run-sequencer
      ```

      - On its first run, `just run-sequencer` sets up a sequencer home in `lez/sequencer/service/sequencer_home` from the [local network config](https://github.com/logos-blockchain/logos-execution-zone/blob/v0.4.1/lez/sequencer/service/networks/local.json), funded by the local node and with a new channel. The [node config](https://github.com/logos-blockchain/logos-execution-zone/tree/v0.4.1/bedrock) is in the `bedrock` directory.

1.  In a third terminal window, start the LEZ Indexer:

    ```sh
    just run-indexer
    ```

    The indexer serves JSON-RPC over HTTP (and WebSocket) on `http://localhost:8779` by default. At startup, you will see:

    - `Starting Indexer Service RPC server`, with the address `0.0.0.0:8779`.
    - `Starting indexer from beginning of channel`.

    The indexer then listens for block finalisations.

## Verify the indexer is progressing

1.  Call `getLastFinalizedBlockId` to confirm the indexer is receiving blocks:

    ```sh
    curl -X POST http://localhost:8779 \
      -H "Content-Type: application/json" \
      -d '{"jsonrpc":"2.0","method":"getLastFinalizedBlockId","params":[],"id":1}'
    ```

    You will receive a response similar to:

    ```sh
    {"jsonrpc":"2.0","id":1,"result":15}
    ```

    The `result` value should increase each time you repeat the call.
1.  Run the health check to confirm the indexer can reconstruct the full state from the database:

    ```sh
    curl -X POST http://localhost:8779 \
      -H "Content-Type: application/json" \
      -d '{"jsonrpc":"2.0","method":"checkHealth","params":[],"id":1}'
    ```

    A healthy indexer returns:

    ```sh
    {"jsonrpc":"2.0","id":1,"result":null}
    ```

    :::info
    `checkHealth` reconstructs the full LEZ state from the database and can produce heavy disk usage. Run it sparingly.
    :::

## Query account state using the wallet and RPC

1.  In a fourth terminal window, query an account's state by calling `getAccountSummary` with the account ID. This example uses an account that the local configuration funds at genesis:

    ```sh
    curl -X POST http://localhost:8779 \
      -H "Content-Type: application/json" \
      -d '{"jsonrpc":"2.0","method":"getAccountSummary","params":{"account_id":"7VDm7YRPvimbZgCzuFqCGf6RwPsTV3XY5W9DzT71oain"},"id":1}'
    ```

    The `result` holds the account's `nonce`, its native token `balance`, and an `actor_states` list with one entry per program that holds state on the account, each giving the program's account ID and the size of its state.

    - `getAccount` returns the full account, including the content of every [actor](../../get-started/glossary.md#actor) state, so its response can be large.
1. Run `just run-wallet --help` to see all available wallet commands.

## Frequently asked questions

### Why is there a delay between sending a transaction and seeing it in the indexer?

The delay is caused by Logos Blockchain's block finality time. The indexer only processes finalised blocks from the L1 node, so transactions sent through the sequencer are not visible until the corresponding block is finalised. This is expected behaviour.

### Why doesn't the indexer return a private account's state?

The chain holds only a commitment and an encrypted note for each [private account](../../get-started/glossary.md#private-account), and the indexer doesn't have the keys to open them. No RPC method returns a private account's state. Only a wallet that holds the account's keys can read it, after `wallet account sync-private`.

### Why can't I find a transaction I submitted?

The indexer only knows about transactions that were included in a finalised block. A transaction that's missing may still be on its way, or it may have been refused, for example when the public part of a privacy-preserving transaction fails and nothing pays its fee. Nothing records a refusal, so the indexer can't tell the two apart. Decide how long to wait before you treat a missing transaction as refused.

To check a transaction before its block is final, call the sequencer's `getTransactionReceipt` on port `3040` instead. The sequencer answers from the latest block, which can still change until it's final.

### How do I tell a failed transaction from a successful one?

Read its receipt with `getTransactionReceipt`. A reverted transaction stays in its block and still pays its fee, but its receipt has `success: false`. The receipt doesn't say why the transaction reverted.

```sh
curl -X POST http://localhost:8779 \
  -H "Content-Type: application/json" \
  -d '{"jsonrpc":"2.0","method":"getTransactionReceipt","params":["<tx-hash>"],"id":1}'
```

The result is `null` for a transaction the indexer hasn't seen, and for the fee and clock transactions at the end of each block.

### How do I change the indexer configuration?

The indexer config used by `just run-indexer` is located at [lez/indexer/service/configs/debug/indexer\_config.json](https://github.com/logos-blockchain/logos-execution-zone/blob/v0.4.1/lez/indexer/service/configs/debug/indexer_config.json) (a `lez/configs/docker-all-in-one/indexer_config.json` variant is used for the Docker setup). Two fields control connectivity:

- `bedrock_config`—the HTTP address of the Logos Blockchain node.
- `channel_id`—the channel that LEZ Sequencer writes into. This must match the sequencer you are using.

## Next steps

- [Emit and query LEZ program events](./emit-and-query-lez-program-events.md)
- [Start and use an instance of the LEZ Explorer](./start-and-use-instance-of-lez-explorer.md)
