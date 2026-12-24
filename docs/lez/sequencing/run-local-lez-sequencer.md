---
title: Run a local LEZ sequencer
doc_type: procedure
user_type: developer
product: lez
topics: [lez, sequencer, wallet]
steps_layout: sectioned
authors: kashepavadan
owner: logos
doc_version: 2
slug: run-local-lez-sequencer
sidebar_position: 1
---

# Run a local LEZ sequencer

#### Start a standalone LEZ sequencer on your machine, with funded test accounts, to try the wallet and programs without testnet tokens.

:::tip[Version]
This document is accurate for **Testnet v0.4.0**.
:::

The standalone sequencer runs a local [Logos Execution Zone](../../get-started/glossary.md#logos-execution-zone) (LEZ) chain with no [Logos Blockchain](../../get-started/glossary.md#logos-blockchain) node and no Docker. It produces its own blocks and posts them nowhere, so the chain exists only on your machine. Its genesis funds test [accounts](../../get-started/glossary.md#account) whose keys ship with the repository, so you need no tokens.

This procedure builds the sequencer from the LEZ `v0.4.1` release, starts it on an empty chain, and points a wallet at it. It's intended for developers who want a disposable chain for testing wallet commands, fees, and [programs](../../get-started/glossary.md#program). To run a sequencer that joins a network, see [Run a decentralised LEZ sequencer](./run-decentralised-lez-sequencer.md).

:::info[Prerequisites]

- A supported OS:
   - Linux
   - macOS
- Build dependencies for the LEZ repository:
   - On Ubuntu or Debian:

     ```bash
     sudo apt install build-essential clang libclang-dev libssl-dev pkg-config libpcsclite-dev
     ```

   - On macOS:

     ```bash
     xcode-select --install
     brew install pkg-config openssl
     ```

- [Rust](https://www.rust-lang.org/tools/install), installed with `rustup`. The repository's `rust-toolchain.toml` selects Rust 1.98.1 for you.
- The Risc0 toolchain, with `r0vm` at version 3.1.0. Restart your shell after the first command:

   ```bash
   curl -L https://risczero.com/install | bash
   rzup install
   rzup install r0vm 3.1.0
   ```

- [`just`](https://github.com/casey/just) (**1.38 or later**), `curl`, and `git`.

:::

## What to expect

- You can start a local LEZ sequencer that serves RPC on `127.0.0.1:3040` and produces a block every 15 seconds.
- You can import the two funded public test accounts into a wallet that talks to that sequencer.
- You can reset the local chain to an empty state.

## Step 1: Get the LEZ release

1. Clone the LEZ repository and check out the `v0.4.1` release:

   ```bash
   git clone https://github.com/logos-blockchain/logos-execution-zone
   cd logos-execution-zone
   git checkout v0.4.1
   ```

1. If you reuse an existing clone, start from an empty chain:

   ```bash
   just clean
   ```

   `just clean` deletes the local chain data and the wallet storage in `lez/wallet/configs/debug`, then ends by tearing down the Compose projects. Without a running Docker daemon that last part stops with `failed to connect to the docker API`, which you can ignore: the chain data is already gone by then.

## Step 2: Start the sequencer

1. From the repository root, start the sequencer. It stays in the foreground, so keep this terminal open:

   ```bash
   RISC0_DEV_MODE=1 just run-sequencer-standalone
   ```

   The first run sets up a sequencer home in `lez/sequencer/service/sequencer_home` from the [local network configuration](https://github.com/logos-blockchain/logos-execution-zone/blob/v0.4.1/lez/sequencer/service/networks/local.json), then builds the sequencer in release mode. On a cold cache that takes about 20 minutes on a four-core machine, most of it with no output. Later runs reuse the home and continue the same chain.

   **Expected result:** the log shows that the RPC server started, then a new block every 15 seconds:

   ```text
   RPC Server Actor spawned
   Publishing block block_id=2 pin=<msg-id>
   ```

   - `RISC0_DEV_MODE=1` skips proof generation and verification. Use it on a local chain only.

1. In a second terminal, check that the sequencer answers:

   ```bash
   curl -s -X POST http://127.0.0.1:3040 -H 'Content-Type: application/json' \
     -d '{"jsonrpc":"2.0","id":1,"method":"getLastBlockId","params":[]}'
   ```

   **Expected result:** the ID of the latest block, which grows by one every 15 seconds:

   ```json
   {"jsonrpc":"2.0","id":1,"result":5}
   ```

## Step 3: Connect a wallet

Run every command in this step in the second terminal, from the repository root.

1. Set an empty wallet password, which skips the password prompt and leaves the wallet storage unencrypted:

   ```bash
   export LEE_WALLET_PASSWORD=
   ```

1. Import the two funded public test accounts:

   ```bash
   just wallet-import-test-accounts
   ```

   `just run-wallet` runs the wallet with its home in `lez/wallet/configs/debug`, whose configuration points at `http://127.0.0.1:3040`. The first wallet command builds the wallet and prints a recovery phrase for the new local wallet.

   **Expected result:** the wallet confirms both imports, then lists the accounts:

   ```text
   Imported public account Public/7VDm7YRPvimbZgCzuFqCGf6RwPsTV3XY5W9DzT71oain
   Imported public account Public/6AtC7ekAeMXh9QgiBoUnsb69SVEnCy9DMhCy4nmJDbkh
   ```

1. Check an account's balance. Account `7VDm…` starts with `10000000000000` and account `6AtC…` with `20000000000000`:

   ```bash
   just run-wallet account get --account-id Public/7VDm7YRPvimbZgCzuFqCGf6RwPsTV3XY5W9DzT71oain
   ```

   **Expected result:**

   ```text
   Balance 10000000000000, nonce 0
   ```

To use a wallet you installed with `cargo install` instead, give it its own home, and copy in the repository's local wallet configuration before you run any `wallet` command there:

```bash
export LEE_WALLET_HOME_DIR=~/lez-wallet-local
mkdir -p "$LEE_WALLET_HOME_DIR"
cp lez/wallet/configs/debug/wallet_config.json "$LEE_WALLET_HOME_DIR/"
```

The configuration sets the sequencer address to `http://127.0.0.1:3040`. Don't use `wallet change-network local` on a new wallet home: the wallet is created on the testnet first and records the testnet's block height as its sync point, which the local chain never reaches. Import the test accounts into that wallet with `wallet account import public --secret <key>`, using the two secret keys in the `wallet-import-test-accounts` recipe of the repository's `Justfile`.

:::warning
The test accounts' keys are public, so never use them outside a local chain. The sequencer's RPC has no authentication. It listens on `127.0.0.1:3040` by default, so only widen it with `--rpc-listen-address` behind a firewall.
:::

## Stop and reset the chain

- To stop the sequencer, press <kbd>Ctrl</kbd>+<kbd>C</kbd> in its terminal. Start it again with the same command to continue the same chain.
- To start over from an empty chain, stop the sequencer, run `just clean` from the repository root, and start it again. `just clean` also deletes the wallet storage in `lez/wallet/configs/debug`, so import the test accounts again. A wallet with its home elsewhere still holds state from the old chain, so give it a new home.

## Troubleshooting

### `Your installation of the r0vm server is not compatible with your host's risc0-zkvm crate`

`r0vm` is missing or at the wrong version. Run `r0vm --version`: it should report `risc0-r0vm 3.1.0`. If it doesn't, run `rzup install r0vm 3.1.0`.

### `Address already in use`

Another process listens on port `3040`, such as another local sequencer or a `logos-scaffold` localnet. Stop it first, or start this sequencer on another address by setting `SEQUENCER_RPC_LISTEN_ADDRESS=127.0.0.1:<port>` before `just run-sequencer-standalone`, and point the wallet at `http://127.0.0.1:<port>`.

## Next steps

- [Run an LEZ wallet via the CLI](../get-started/run-lez-wallet-via-cli.md)
- [Read LEZ state from a client](../integrate/read-lez-state-from-client.md)
- [Build an LEZ client with the wallet library](../integrate/build-lez-client-with-wallet-library.md)
- [Call the LEZ wallet from C](../integrate/call-lez-wallet-from-c.md)
