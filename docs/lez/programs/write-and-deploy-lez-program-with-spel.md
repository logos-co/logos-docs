---
title: Write and deploy an LEZ program with `spel`
doc_type: procedure
user_type: developer
product: lez
topics:
  - lez
  - programs
  - spel
steps_layout: sectioned
authors: kashepavadan
owner: logos
doc_version: 1
slug: write-and-deploy-lez-program-with-spel
sidebar_position: 1
---

# Write and deploy an LEZ program with `spel`

#### Read a minimal LEZ program, build it, deploy it to the testnet with `spel`, and send it a message.

:::tip[Version]
This document is accurate for **Testnet v0.4.0**. It uses LEZ [`v0.4.1`](https://github.com/logos-blockchain/logos-execution-zone/releases/tag/v0.4.1), which the testnet runs, and `spel` [`v0.8.1`](https://github.com/logos-co/spel/releases/tag/v0.8.1), which links LEZ `v0.4.1`.
:::

A [Logos Execution Zone (LEZ)](../../get-started/glossary.md#logos-execution-zone) [program](../../get-started/glossary.md#program) is a Rust function that handles one message for one [actor](../../get-started/glossary.md#actor) and returns that actor's new state. It compiles to a RISC Zero guest binary, which you deploy to the chain and then send messages to.

[`spel`](https://github.com/logos-co/spel) is the client toolchain for LEZ programs: it deploys a program's guest binary, sends messages to its actors and reads their state. This procedure takes `hello_world`, the shortest of the example programs in the LEZ repository, through that whole cycle on the public testnet. It is intended for developers who want to write their own LEZ programs.

:::info[Prerequisites]

- An LEZ wallet connected to the testnet, with a funded public account to pay fees. To set one up, see [Run an LEZ wallet via the CLI](../get-started/run-lez-wallet-via-cli.md).
- [Git](https://git-scm.com/) and the [Rust toolchain](https://www.rust-lang.org/tools/install), installed with `rustup`.
- The [RISC Zero toolchain](https://dev.risczero.com/api/zkvm/install) (`rzup`) with `cargo-risczero`, and [Docker](https://docs.docker.com/get-docker/), to build the guest program.
- `r0vm` 3.1, which the wallet uses to run your program locally before it sends a message to it. Install it with `rzup install r0vm 3.1.0`.
- Familiarity with Rust and the [`borsh`](https://borsh.io/) serialisation format.
- `xxd` installed. Install it with `sudo apt install xxd` on Ubuntu or Debian.
:::

## What to expect

- You understand how an LEZ program's handler receives a message and returns its actor's new state.
- You can build an LEZ guest program so that every build gives the same binary.
- You can deploy a program to the testnet with `spel deploy` and get its program address.
- You can send a message to your program and read the state it wrote with `spel inspect`.

## Step 1: Install `spel`

1. Clone the `spel` repository at the `v0.8.1` release and install the `spel` binary:

   ```bash
   git clone https://github.com/logos-co/spel.git
   cd spel
   git checkout v0.8.1
   cargo install --path spel-cli --locked
   cd ..
   ```

   The repository pins its Rust toolchain in `rust-toolchain.toml`, and `rustup` installs that version on the first build. Install from the clone rather than with `cargo install --git`, which ignores the pinned toolchain and can fail on an older default.

1. Check the installation:

   ```bash
   spel --help
   ```

   **Expected result:** the usage summary, starting with `Usage: spel [OPTIONS] <COMMAND> [ARGS]`.

## Step 2: Get the example program

1. Clone the LEZ repository at the `v0.4.1` release, which the testnet runs:

   ```bash
   git clone https://github.com/logos-blockchain/logos-execution-zone.git
   cd logos-execution-zone
   git checkout v0.4.1
   ```

   If you cloned the repository to install the wallet, use that clone. Run the remaining commands from its root.

1. Open [`examples/program_deployment/methods/guest/src/bin/hello_world.rs`](https://github.com/logos-blockchain/logos-execution-zone/blob/v0.4.1/examples/program_deployment/methods/guest/src/bin/hello_world.rs). This is the whole program:

   ```rust
   use lee_core::program::{ReceiveInput, Response};

   // Hello-world example program.
   //
   // This program reads an arbitrary sequence of bytes as its message
   // and appends those bytes to this program's own actor state on the receiving account.

   lee_core::actor_entrypoint!(handle_message);

   fn handle_message(input: &ReceiveInput, greeting: Vec<u8>) -> Response {
       let mut bytes = input.pre_state.to_vec();
       bytes.extend(greeting);
       Response::set_state(bytes)
   }
   ```

## Step 3: Understand the program

1. Note what the program is allowed to change. An [account](../../get-started/glossary.md#account) holds a nonce and a map of **actor states**, each keyed by the account ID of the program it belongs to. An actor is one program's state on one account. A program can only change its own actor state, on the account where it receives a message. An account's native balance is itself an actor state, of the native token program, so `hello_world` can't touch it. For the full model, see [About the LEE program model](../concepts/about-the-lee-program-model.md).

1. Note what `actor_entrypoint!` does. It generates the guest's `main`: it reads the delivery from the zkVM, decodes the message with `borsh` into the handler's message type, calls the handler, and writes the returned `Response` to the journal. The handler's second parameter is the message type, here `Vec<u8>`. A program that handles several kinds of message uses its own `borsh` enum instead.

1. Note what the handler receives in `ReceiveInput`:

   | Field | Description |
   | :--- | :--- |
   | `receiver` | The actor processing the message: the receiving account and this program. |
   | `from` | The actor that sent the message, or `None` when the transaction itself sent it. |
   | `grants` | The actors this delivery authorises. `input.is_authorized()` reports whether they include the receiver. |
   | `pre_state` | This program's actor state on the receiving account before this message. |
   | `message` | The raw message bytes, which `actor_entrypoint!` has already decoded for the handler. |

1. Note what the handler returns. `hello_world` appends the greeting to `pre_state` and returns the result with `Response::set_state(bytes)`, which replaces the program's actor state on the receiving account. A `Response` is returned, not applied in place:

   - `Response::set_state(data)` replaces the actor state with `data`.
   - `Response::keep_state()` leaves it unchanged.
   - Either can carry messages to other actors and events, as [Write an LEZ program that handles messages](./write-lez-program-that-handles-messages.md) shows.

   `hello_world` doesn't check authorisation, so it writes its actor state on any account where it receives a message. The program also doesn't know whether the receiving account is public or private: the same binary runs on the sequencer for a public account, and on your machine, with a proof, for a private one.

## Step 4: Build the program

1. From the repository root, build the example guest programs:

   ```bash
   RISC0_DOCKER_CONTAINER_TAG=r0.1.91.1 \
   CARGO_TARGET_DIR=target/examples/program_deployment/methods \
     cargo risczero build --manifest-path examples/program_deployment/methods/guest/Cargo.toml
   ```

   - `cargo risczero build` compiles the guests inside Docker, so every build of the same source gives the same binary and the same ImageID. Expect the first build to take several minutes.
   - `RISC0_DOCKER_CONTAINER_TAG` pins the builder image to the one the LEZ repository's `Justfile` uses. Without it, the default image's Rust compiler is too old for some dependencies, and the build fails with `rustc 1.88.0-dev is not supported by the following packages`.
   - Without Docker, build with the local RISC Zero toolchain instead: run `cargo build --release -p example_program_deployment_methods`, and in the next step set `EXAMPLES` to `$(pwd)/target/riscv-guest/example_program_deployment_methods/example_program_deployment_programs/riscv32im-risc0-zkvm-elf/release`. This build isn't reproducible, so the ImageID differs from the one in Step 5.

1. Export the directory the binaries are written to, and list them:

   ```bash
   export EXAMPLES=$(pwd)/target/examples/program_deployment/methods/riscv32im-risc0-zkvm-elf/docker
   ls $EXAMPLES/*.bin
   ```

   **Expected result:** one `.bin` file per example program, including `hello_world.bin`. Each is a packaged guest binary: the program's ELF together with the RISC Zero kernel.

1. Print the program's ImageID, the hash that identifies its code:

   ```bash
   spel program-id $EXAMPLES/hello_world.bin
   ```

   The ImageID identifies the code, not a deployment. A deployed program is addressed by the account that holds its code, which you get in the next step.

## Step 5: Deploy the program to the testnet

1. In a terminal where `LEE_WALLET_HOME_DIR` names your testnet wallet, check that the wallet reaches the testnet:

   ```bash
   wallet check-health
   ```

   **Expected result:** `✅All looks good!`

   `spel` opens the same wallet, from `LEE_WALLET_HOME_DIR`, and sends to the sequencer the wallet's configuration names. To skip the password prompt in the following commands, set the password in `LEE_WALLET_PASSWORD`.

1. Export the account ID of your funded public account, without the `Public/` prefix:

   ```bash
   export PAYER=<funded_account_id>
   ```

   `spel deploy` takes the fee payer as an account ID, not a wallet label.

1. Check that the payer can cover the deployment:

   ```bash
   wallet account get --account-id Public/$PAYER
   ```

   **Expected result:** `Balance <amount>, nonce <n>`.

   `hello_world.bin` deploys in four transactions, each paying its own fee from this account. A balance that covers only part of the deployment leaves it half-finished, with the segments already paid for, so confirm the balance before you start. Testnet has no faucet: fund the account as described in [Run an LEZ wallet via the CLI](../get-started/run-lez-wallet-via-cli.md) first.

1. Deploy `hello_world`:

   ```bash
   export PROGRAM=$(spel deploy $EXAMPLES/hello_world.bin --fee-payer $PAYER)
   echo $PROGRAM
   ```

   **Expected result:** `spel` reports the binary's size and number of segments, then each transaction as a block includes it, and ends with `✅ Program deployed at <program_address>.` Only the address goes to standard output, so `PROGRAM` holds it. `hello_world.bin` takes three segments, so the deployment sends four transactions. After each `Transaction is included in block` line, the wallet also prints `Transaction data is ...` with the whole transaction, about 200 KB for a segment. The listing below leaves those lines out:

   ```text
   📦 Deploying .../hello_world.bin (255456 bytes, 3 segments), fee payer <funded_account_id>
      header account: <program_address>
   Transaction hash is <hash>
   Transaction is included in block <block_id>
   ...
   ✅ Program deployed at <program_address>.
   ```

   - `spel deploy` creates a header account and one segment account for each part of the binary in your wallet, uploads the binary through the LEZ program loader, then reads the header back to check that it holds the binary's ImageID. The program's address is the header account.
   - Each segment and the header are separate transactions, and each pays a fee from `$PAYER`. `spel` waits for a block to include each one before it sends the next, so expect the deployment to take at least a minute.
   - Every deployment gets a new address. To replace the code at an address you already deployed, use `spel --program $PROGRAM upgrade <binary> --fee-payer $PAYER` from the same wallet. Pass `--immutable` to `spel deploy` to make a program that can't be upgraded.

1. Check the deployed program:

   ```bash
   spel program-info $PROGRAM --verify $EXAMPLES/hello_world.bin
   ```

   **Expected result:**

   ```text
   program   <program_address>
   ImageID   af09490c1e18139586f6adc1d868ae56abd4e49657e682040d831c98d14d7f7a
   code      223032 bytes in 3 segments
             <segment_account_id> (98304 bytes)
             <segment_account_id> (98304 bytes)
             <segment_account_id> (26424 bytes)
   upgrades  mutable; this wallet holds the header's key
   verify    ✅ .../hello_world.bin is the deployed code
   ```

   The ImageID is the one `spel program-id` printed in [Step 4](#step-4-build-the-program). A build from the same source with the same builder image gives the same ImageID.

## Step 6: Send a message to the program

`spel send` builds a message from a program's [IDL](../reference/spel-idl-reference.md), which describes the message as an enum and encodes it with a leading tag byte. `hello_world` takes a bare `Vec<u8>` with no enum around it, so this step encodes the message by hand and sends it with the wallet's generic `program call` command.

1. Create a public account for the program to write to, and export its account ID:

   ```bash
   wallet account new public --label hello-target
   export TARGET=<new_account_id>
   ```

   **Expected result:** `Generated new account with account_id Public/<new_account_id> at path ...`. Export the ID without the `Public/` prefix.

1. Encode the greeting `Hola mundo!` as a `borsh` `Vec<u8>`: its length as a 4-byte little-endian integer, then the bytes:

   ```bash
   GREETING="Hola mundo!"
   MESSAGE=$(printf '%08x' ${#GREETING} | fold -w2 | tac | tr -d '\n'; printf '%s' "$GREETING" | xxd -p | tr -d '\n')
   echo $MESSAGE
   ```

   **Expected result:** `0b000000486f6c61206d756e646f21`. The first four bytes, `0b000000`, are the length, 11.

1. Send the message to `hello_world`'s actor on the new account:

   ```bash
   wallet program call \
       --program Public/$PROGRAM \
       --message-hex $MESSAGE \
       --to Public/$TARGET \
       --payer Public/$PAYER
   ```

   **Expected result:** the wallet prints the transaction hash, waits for a block to include it, and prints `Transaction is included in block <block_id>`, followed by the transaction's data.

   - `--to` names the root actor that receives the message: the account, under `--program`. It also takes a wallet label, such as `hello-target`.
   - The payer signs the transaction and pays its fee. Its signature authorises only the fee, not the actor. The receiving account doesn't sign, which `hello_world` doesn't need, because it doesn't check authorisation.

## Step 7: Read the program's state

1. Read `hello_world`'s actor state on the account. `ACCOUNT@PROGRAM` names one actor:

   ```bash
   spel inspect $TARGET@$PROGRAM
   ```

   **Expected result:**

   ```text
   (hello-target (<new_account_id>), <program_address>): 11 bytes
   486f6c61206d756e646f21
   ```

   Without an IDL to decode it with, `spel` prints the state as hex. The first line goes to standard error, and the hex to standard output.

1. Decode the state:

   ```bash
   spel inspect $TARGET@$PROGRAM 2>/dev/null | xxd -r -p; echo
   ```

   **Expected result:** `Hola mundo!`

1. Optionally, run the `wallet program call` command from [Step 6](#step-6-send-a-message-to-the-program) again, and decode the state once more. Each message appends to the existing state, so it decodes to `Hola mundo!Hola mundo!`, and the listing in the next step shows the hex twice.

1. List every program that holds state on the account:

   ```bash
   spel inspect $TARGET
   ```

   **Expected result:** a JSON object keyed by program address, with one entry for `hello_world`:

   ```text
   hello-target (<new_account_id>): state under 1 program(s). Name one (ACCOUNT@PROGRAM) to decode it.
   {
     "<program_address>": "486f6c61206d756e646f21"
   }
   ```

   The account's native balance doesn't appear: the account holds none. The wallet's `wallet account get --raw --scope all --account-id Public/$TARGET` shows the same `actor_states` map, with the account's nonce, which is still `0` because the account never signed.

## Troubleshooting

### `cargo install --git` fails with `rustc ... is not supported by the following packages`

Install `spel` from a clone of its repository, as in [Step 1](#step-1-install-spel), so that `rustup` uses the toolchain the repository pins.

### The build fails with `rustc 1.88.0-dev is not supported by the following packages`

Set `RISC0_DOCKER_CONTAINER_TAG=r0.1.91.1`, as in [Step 4](#step-4-build-the-program).

### `spel deploy` fails with `transaction did not finalize`

`spel` sent a transaction, but the wallet stopped waiting for it before a block included it. The wallet waits a fixed time, not a number of blocks: `seq_tx_poll_max_blocks` − 1 polls, `seq_poll_timeout` apart, which is about 48 seconds with the testnet defaults of 5 and 12 seconds. A testnet block can take longer than that. Before you deploy again:

1. Raise the wait with `wallet config set seq_tx_poll_max_blocks 60`.
1. Check the transaction from the failed attempt, using the last `Transaction hash` that `spel` printed: `spel tx <hash> --wait`. While it is still pending, a new deployment is refused with `Refused by the mempool: Account <funded_account_id>'s nonce <n> is already pending`. A pending transaction can still be included hours later, and its fee is then charged.
1. Check that the chain is producing blocks by running `wallet chain-info current-block-id` twice, at least two minutes apart. The testnet's block interval is around a minute, so two readings closer together often give the same block ID on a healthy chain. If the block ID doesn't change over two minutes, the sequencer isn't producing blocks: wait until it does.

Then deploy again. The new deployment creates new header and segment accounts, so the accounts from the failed attempt stay unused in your wallet.

## Next steps

- [Write an LEZ program that handles messages](./write-lez-program-that-handles-messages.md)
