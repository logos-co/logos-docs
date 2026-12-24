---
title: Build an LEZ client with the wallet library
doc_type: procedure
user_type: developer
product: lez
topics: [lez, wallet, clients, rust]
steps_layout: sectioned
authors: kashepavadan
owner: logos
doc_version: 1
slug: build-lez-client-with-wallet-library
sidebar_position: 2
---

# Build an LEZ client with the wallet library

#### Create a Rust program outside the LEZ repository that opens an LEZ wallet, sends a native token transfer, and waits for a block to include it.

:::tip[Version]
This document is accurate for **Testnet v0.4.0**.
:::

The LEZ wallet CLI is built on a Rust library, the `wallet` crate, whose `WalletCore` type holds a wallet's keys, builds and signs transactions, proves private ones, scans the chain for the notes it can decrypt, and submits transactions to a sequencer. A service or application written in Rust can use the same library to act on the [Logos Execution Zone (LEZ)](../../get-started/glossary.md#logos-execution-zone) without calling the CLI.

This procedure creates a small Rust program in its own directory that depends on the `wallet` crate from a checkout of the LEZ repository, opens an existing wallet, sends a native token transfer between two public accounts, and prints the result. It runs against a local sequencer. It is intended for developers who want to build their own LEZ clients. The runners in the LEZ repository's [`examples/program_deployment/src/bin`](https://github.com/logos-blockchain/logos-execution-zone/tree/v0.4.1/examples/program_deployment/src/bin) directory are longer examples of clients built on the same library.

:::info[Prerequisites]

- A [local LEZ sequencer](../sequencing/run-local-lez-sequencer.md) from [LEZ](../../get-started/glossary.md#lez) v0.4.1, running, and a wallet with its own home connected to it and both funded test accounts imported, as described at the end of Step 3 of that procedure.
- The LEZ repository checked out at the `v0.4.1` release, the one the sequencer runs.
- The [Rust toolchain](https://www.rust-lang.org/tools/install), installed with `rustup`.
:::

## What to expect

- You can depend on the LEZ wallet library from a Rust project outside the LEZ repository.
- You can open an existing LEZ wallet from your program and send a native token transfer with it.
- You can wait for a block to include a transaction you sent, and read the resulting balance.

## Step 1: Create the project

No LEZ crate is published, so the project depends on the `wallet` and `lee` crates by path, in a checkout that matches the sequencer it talks to. It also has to resolve its dependencies the way the LEZ repository does.

1. Export the path to your LEZ checkout, and create the project next to it:

   ```bash
   export LEZ=$(realpath logos-execution-zone)
   cargo new lez-client
   cd lez-client
   ```

   Replace `logos-execution-zone` with the path to your checkout, if it's elsewhere.

1. Copy the toolchain file and lock file of the checkout into the project, so that `rustup` uses the same Rust version and Cargo resolves the same dependency versions:

   ```bash
   cp $LEZ/rust-toolchain.toml $LEZ/Cargo.lock .
   ```

1. Replace the contents of `Cargo.toml` with the following. The `[patch.crates-io]` section is copied from the `Cargo.toml` of the checkout, which patches three cryptography crates:

   ```bash
   cat > Cargo.toml <<EOF
   [package]
   name = "lez-client"
   version = "0.1.0"
   edition = "2024"

   [dependencies]
   anyhow = "1.0.98"
   lee = { path = "$LEZ/lee/state_machine" }
   wallet = { path = "$LEZ/lez/wallet" }
   tokio = { version = "1.50", features = ["macros", "rt-multi-thread"] }

   $(sed -n '/^\[patch.crates-io\]/,/^$/p' $LEZ/Cargo.toml)
   EOF
   ```

   **Expected result:** `Cargo.toml` ends with a `[patch.crates-io]` section that lists `keccak`, `curve25519-dalek` and `crypto-bigint`.

   - The wallet embeds the built-in programs' binaries, which the checkout holds already built, so building the client compiles no guest programs and needs no Docker.

## Step 2: Write the client

1. Replace the contents of `src/main.rs` with the following program:

   ```rust
   use anyhow::Result;
   use lee::AccountId;
   use wallet::{
       AccountIdentity, WalletCore,
       program_facades::{CreditDelivery, native_token_transfer::NativeTokenTransfer},
   };

   #[tokio::main]
   async fn main() -> Result<()> {
       let mut args = std::env::args().skip(1);
       let from: AccountId = args.next().expect("sender account ID").parse()?;
       let to: AccountId = args.next().expect("recipient account ID").parse()?;
       let amount: u128 = args.next().expect("amount").parse()?;

       let wallet_core = WalletCore::from_env()?;
       let (tx_hash, _) = NativeTokenTransfer(&wallet_core)
           .transfer(
               AccountIdentity::Public(from),
               AccountIdentity::PublicNoSign(to),
               amount,
               CreditDelivery::Automatic,
           )
           .await?;
       println!("Transaction hash is {tx_hash}");

       let (_, block_id) = wallet_core.poll_transaction(tx_hash).await?;
       println!("Transaction is included in block {block_id}");
       println!("Recipient balance is {}", wallet_core.get_account_balance(to).await?);
       Ok(())
   }
   ```

   | Call | What it does |
   |:-----|:-------------|
   | `WalletCore::from_env()` | Opens the wallet in `LEE_WALLET_HOME_DIR`, with the sequencer address its configuration names. For an encrypted wallet, it reads the password from `LEE_WALLET_PASSWORD`, or asks for it on the terminal. |
   | `NativeTokenTransfer(&wallet_core).transfer(..)` | Builds, signs and submits a native token transfer, and returns the transaction hash. It checks the sender's balance first, and returns an error without sending if the balance is too low. |
   | `AccountIdentity::Public(from)` | A public account that the wallet holds the key of and signs for. |
   | `AccountIdentity::PublicNoSign(to)` | A public account that the transaction touches without signing for it. |
   | `wallet_core.poll_transaction(tx_hash)` | Waits for a block to include the transaction, and returns it with the block ID. Like the CLI, it stops after a fixed number of polls. |
   | `wallet_core.get_account_balance(to)` | Reads an account's native token balance from the sequencer. |

   - `transfer` returns when the sequencer accepts the transaction, not when it applies, so the client waits for inclusion before it reads the balance.
   - Either side of a transfer can also be private, which makes it a private transaction that the library proves on your machine. After a private transaction is included, call `wallet_core.sync_to_latest_block().await?` so the wallet records the account's new state.

## Step 3: Run the client

1. Build the client:

   ```bash
   cargo build --release
   ```

   The first build compiles the wallet and its dependencies, which takes about ten minutes on an eight-core machine.

1. In a terminal where `LEE_WALLET_HOME_DIR` and `LEE_WALLET_PASSWORD` are set for your local wallet, send 1,000 from one test account to the other:

   ```bash
   ./target/release/lez-client \
       7VDm7YRPvimbZgCzuFqCGf6RwPsTV3XY5W9DzT71oain \
       6AtC7ekAeMXh9QgiBoUnsb69SVEnCy9DMhCy4nmJDbkh \
       1000
   ```

   **Expected result:**

   ```text
   Transaction hash is <transaction_hash>
   Transaction is included in block <block_id>
   Recipient balance is <balance>
   ```

   The recipient's balance is 1,000 higher than before. The sender's nonce has advanced, which `wallet account get --account-id Public/7VDm7YRPvimbZgCzuFqCGf6RwPsTV3XY5W9DzT71oain` shows.

## Name accounts in the library

The library names an account with an `AccountIdentity`, which tells it whether the wallet signs for the account, and what it knows about an account it doesn't hold:

| Variant | Account |
|:--------|:--------|
| `Public(id)` | A public account that the wallet holds the key of and signs for. |
| `PublicNoSign(id)` | A public account that the transaction touches without signing, even if the wallet holds its key. |
| `PublicForeign { .. }` | Someone else's public account that has never been used, named by its initial key. |
| `PublicPda { .. }` | A public [PDA](../../get-started/glossary.md#pda). |
| `PrivateOwned(id)` | A private account whose keys the wallet holds. |
| `PrivateForeign { .. }` | A private account known only by its public keys. The library can send it a message, but can't update it, because that needs the account's secret keys. |
| `PrivateShared { .. }` | A shared private account, with keys derived from a group's [Group Master Secret](../../get-started/glossary.md#group-master-secret). |
| `PrivatePdaShared { .. }` | A shared private PDA, with keys derived the same way. |

To send a message to a program of your own instead of a native token transfer, select the program's actor state on each identity with `select_program_actor_state(program_account_id)`, and pass the resulting mentions to `send_pub_tx` for a public transaction or `send_privacy_preserving_tx` for a private one. The runners `run_hello_world.rs` and `run_hello_world_private.rs` in the LEZ repository show both.

## Troubleshooting

### The build fails to resolve dependencies, or two versions of a crate don't match

The project doesn't resolve its dependencies the way the LEZ checkout does. Check that its `Cargo.lock` and `rust-toolchain.toml` are copies of the ones in the checkout, and that its `Cargo.toml` has the same `[patch.crates-io]` section as the checkout.

### The client fails with `Can not pay for operation`

The sender can't cover the amount and the fee. Check its balance with `wallet account get`, and send a smaller amount.
