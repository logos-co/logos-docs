---
title: Write an LEZ program that handles messages
doc_type: procedure
user_type: developer
product: lez
topics:
  - lez
  - programs
steps_layout: sectioned
authors: kashepavadan
owner: logos
doc_version: 2
slug: write-lez-program-that-handles-messages
sidebar_position: 2
---

# Write an LEZ program that handles messages

#### Walk through the example guest programs to learn how an LEZ program handles a message, updates its own actor state, and sends messages to other programs.

:::tip[Version]
This document is accurate for **Testnet v0.4.0**.
:::

When a [Logos Execution Zone (LEZ)](../../get-started/glossary.md#logos-execution-zone) [program](../../get-started/glossary.md#program) executes and consequently modifies an LEZ [account](../../get-started/glossary.md#account), it doesn't receive full [account](../../get-started/glossary.md#account) states or return full post-states. Instead, LEE [actors](../../get-started/glossary.md#actor) execute changes for their own portions of the state, communicating with other actors via the use of messages.

:::note
For more information about the [LEE](../../get-started/glossary.md#lee) actor model, see [About the LEE program model](../../lez/introduction-to-the-logos-execution-zone.md).
:::

This procedure walks through the example programs in the [`examples/program_deployment`](https://github.com/logos-blockchain/logos-execution-zone/tree/v0.4.1/examples/program_deployment) directory of the LEZ repository, from a short program to ones that send messages and authorise program derived accounts. It follows the tutorial in that directory's README. It is intended for developers writing or reviewing LEZ programs who want to understand the interface before writing their own.

:::info[Prerequisites]

- [Git](https://git-scm.com/) and the [Rust toolchain](https://www.rust-lang.org/tools/install).
- Familiarity with Rust and the [`borsh`](https://borsh.io/) serialisation format.
- The [RISC Zero toolchain](https://dev.risczero.com/api/zkvm/install) (`rzup`) and [Docker](https://docs.docker.com/get-docker/), to build the guest programs and run a local network.
- [`just`](https://github.com/casey/just), for the local network.
- `xxd` installed. Install it with `sudo apt install xxd` on Ubuntu or Debian.
:::

## What to expect

- You can write a program's message handler that reads its actor state and returns a new one.
- You can require authorisation over the receiving account, and pass authorisation on to another program with a [PDA](../../get-started/glossary.md#pda) seed.
- You can compose programs by sending messages from one actor to another.
- You can deploy the example programs to a local network and run them against public and [private accounts](../../get-started/glossary.md#private-account).
- You can pass authorisation on, limit when a transaction is valid, read another actor's state, and test a handler without a chain.

## Step 1: Get the example programs

1. Clone the LEZ repository at the `v0.4.1` release, which the testnet runs, and list the example programs:

   ```bash
   git clone https://github.com/logos-blockchain/logos-execution-zone.git
   cd logos-execution-zone
   git checkout v0.4.1
   ls examples/program_deployment/methods/guest/src/bin
   ```

   **Expected result:**

   ```text
   hello_world.rs
   hello_world_with_authorization.rs
   hello_world_with_move_function.rs
   simple_tail_call.rs
   tail_call_with_pda.rs
   ```

   Each file is a standalone program. The rest of this procedure reads them in order of complexity.

## Step 2: Understand accounts and actors

Before writing a program, you need to know what it is allowed to change.

1. Note how an account stores data. An account is a nonce plus a map of **actor states**, each keyed by the account ID of the program it belongs to. A program can only change its own actor state on an account. There is no claiming of accounts: any program can write its own actor state on any account where it receives a message.

1. Note the types that address an actor state:

   | Type | Fields | Purpose |
   | :--- | :--- | :--- |
   | `Actor` | `account_id`, `program_account_id` | Names one program's actor state on one account. A client sends a transaction's message to an `Actor`, and a program sends its messages to `Actor`s. |
   | `ActorState` | Wrapped `Vec<u8>` | The contents of one actor state, as the handler receives it and returns it. |

1. Note where the native balance lives. An account's balance is the actor state of the native token program, whose account ID is 32 zero bytes, which base58 displays as 11111111111111111111111111111111. The balance can be obtained by calling `Actor::native_balance(account_id)`. A program moves native tokens by sending a transfer message to the native token program.

## Step 3: Wire the entry point with `actor_entrypoint!`

Every example program starts the same way. `actor_entrypoint!` generates `main`: it reads the delivery from the zkVM, decodes the message with `borsh` into the handler's message type, calls the handler, and writes the returned `Response` to the journal.

1. Open `hello_world.rs`. It appends the bytes in `greeting` to the existing Actor state:

   ```rust
   use lee_core::program::{ReceiveInput, Response};

   lee_core::actor_entrypoint!(handle_message);

   fn handle_message(input: &ReceiveInput, greeting: Vec<u8>) -> Response {
       let mut bytes = input.pre_state.to_vec();
       bytes.extend(greeting);
       Response::set_state(bytes)
   }
   ```

   The handler's second parameter is the message type, here a `Vec<u8>` greeting. Use your own `borsh` enum when a program handles several kinds of message.

1. Note what the handler receives in `ReceiveInput`:

   | Field | Description |
   | :--- | :--- |
   | `receiver` | The `Actor` processing the message: the receiving account and this program. |
   | `from` | The `Actor` that sent the message, or `None` when the transaction itself sent it. |
   | `grants` | The actors this delivery authorises. `input.is_authorized()` reports whether they include the receiver. |
   | `pre_state` | The program's actor state on the receiving account before this message. |
   | `message` | The raw message bytes, which `actor_entrypoint!` has already decoded for the handler. |

## Step 4: Update the actor state

`hello_world` appends the greeting to its own actor state and leaves the balance unchanged. A `Response` builds the result:

- `Response::set_state(data)` replaces the program's actor state on the receiving account with `data`.
- `Response::keep_state()` leaves it unchanged.
- `.send(..)`, `.send_sync(..)` and `.send_async(..)` add messages to other actors, as [Step 6](#step-6-send-messages-to-other-programs) shows.
- `.event(..)` emits an event. See [Emit and query LEZ program events](../follow-chain/emit-and-query-lez-program-events.md).

The program logic doesn't know whether the receiving account is public or private. The same binary runs on the sequencer for a public account, and on your machine, with a proof, for a private one.

## Step 5: Require authorisation

`hello_world` writes its actor state on any account where it receives a message, without checking authorisation. `hello_world_with_authorization` refuses unless the delivery authorises the receiving account.

1. Open `hello_world_with_authorization.rs`. It differs from `hello_world` by one line, before the write:

   ```rust
   assert!(input.is_authorized(), "Missing required authorization");
   ```

1. Note where a delivery's [grants](../../get-started/glossary.md#grant) come from:

   - A transaction signature, for the public accounts the transaction marks as signers.
   - Knowledge of the [authorisation secret key](../../get-started/glossary.md#authorisation-secret-key) (`ask`), for private accounts.
   - A PDA seed, for the program derived account it derives, on a message that the authority program of the PDA sends with it.

   A signature or `ask` authorises only the transaction's own message. A program passes a grant on only by attaching it to a message it sends.

## Step 6: Send messages to other programs

A program can send messages to other actors. A **synchronous** message is handled in the same transaction, after the sender's handler returns. An **asynchronous** message is handled in a separate transaction later.

1. Open `simple_tail_call.rs`. It keeps its own actor state unchanged and sends a fixed greeting to the actor named in its message:

   ```rust
   fn handle_message(_input: &ReceiveInput, callee: Actor) -> Response {
       let greeting: Vec<u8> = b"Hello from tail call".to_vec();
       Response::keep_state().send_sync(callee, &greeting)
   }
   ```

   The receiving actor is named in the message, not in the program, because a deployed program's address isn't known until deploy time.

1. Open `hello_world_with_move_function.rs`. It handles three types of messages, as shown below:

     ```rust
      fn handle_message(input: &ReceiveInput, message: Message) -> Response {
         match message {

            // Appends data to the actor state
            Message::Write(data) => append(input, &data),

            // Clears its actor state on the receiving account and sends `Append(data)` to its own actor on `to`.
            // The caller states the bytes in `data`, and the program refuses unless its actor state holds exactly those bytes,
            // so the destination appends a pinned value, not a caller's claim.
            Message::MoveData { data, to } => {

                  // Checks that source account holds bytes being moved out
                  assert_eq!(
                     input.pre_state.as_ref(),
                     data.as_slice(),
                     "the source account does not hold the bytes the instruction moves out of it"
                  );
                  Response::set_state(Vec::new()).send_sync(
                     Actor::new(to, input.receiver.program_account_id),
                     &Message::Append(data),
                  )
            }

            // Append data only from a message from the actor's own program
            Message::Append(data) => {
                  assert!(

                     // Check that message came from its own program
                     input.from_own_program(),
                     "only a move of this program appends to its destination"
                  );
                  append(input, &data)
            }
         }
      }

      // Append helper
      fn append(input: &ReceiveInput, data: &[u8]) -> Response {
         Response::set_state([input.pre_state.as_ref(), data].concat())
      }
     ```

1. Open `tail_call_with_pda.rs`. It receives a message at one of its program derived accounts (PDA), derived from its own address and a fixed seed. It sends a greeting to the actor of `hello_world_with_authorization` on that PDA, with the seed attached, so the delivery authorises the PDA:

   ```rust
   fn handle_message(input: &ReceiveInput, callee_account_id: AccountId) -> Response {
      let greeting: Vec<u8> = b"Hello from tail call with Program Derived Account ID".to_vec();

      Response::keep_state().send(
         SyncMessage::new(
               Actor::new(input.receiver.account_id, callee_account_id),
               &greeting,
         )
         .with_pda_seeds(vec![PDA_SEED]),
      )
   }
   ```

   Nobody signs for the PDA. `tail_call_with_pda` stays its authority.

## Step 7: See the example programs in action

Each example ships with a runner in `examples/program_deployment/src/bin` that deploys its program and submits a transaction to it. Deploying and running them is quickest on a local network.

### Start a local network and set up the wallet

1. In the `logos-execution-zone` repository, start the local Logos Blockchain node in one terminal, and the local sequencer in a second one. Both stay in the foreground:

   ```bash
   # Terminal 1
   just run-bedrock
   ```

   ```bash
   # Terminal 2
   just run-sequencer
   ```

1. In a third terminal, from the repository root, install the wallet and point it at the local sequencer:

   ```bash
   cargo install --path lez/wallet --force
   wallet change-network local
   ```

   - If this is your first wallet, it asks for a password twice, then prints a recovery phrase. An empty password leaves the wallet storage unencrypted. The runners load the same wallet, so they ask for a non-empty password too, or read it from `LEE_WALLET_PASSWORD`.
   - To keep a wallet you already use for the testnet, set `LEE_WALLET_HOME_DIR` to a new directory for this procedure first.

1. Check the connection:

   ```bash
   wallet check-health
   ```

   **Expected result:** `✅All looks good!`

1. Import the test account that the local genesis funds, and export its account ID. Every runner takes it as the fee payer:

   ```bash
   wallet account import public --secret 10a26a9aec7d34b82364eeae45c5294dbb0a764b000b94eeb9b58511dc487c4d
   export PAYER=7VDm7YRPvimbZgCzuFqCGf6RwPsTV3XY5W9DzT71oain
   ```

   **Expected result:** `Imported public account Public/7VDm7YRPvimbZgCzuFqCGf6RwPsTV3XY5W9DzT71oain`

   - Deploying a program and sending a transaction both cost fees, and a new account has no balance to pay them.
   - The runners take account IDs as bare base58 strings, so drop the `Public/` or `Private/` prefix that the wallet prints.

### Build the example programs

1. From the repository root, build the example guest programs and export the directory they are written to:

   ```bash
   cargo risczero build --manifest-path examples/program_deployment/methods/guest/Cargo.toml
   export EXAMPLE_PROGRAMS_BUILD_DIR=$(pwd)/target/riscv32im-risc0-zkvm-elf/docker
   ls $EXAMPLE_PROGRAMS_BUILD_DIR/*.bin
   ```

   **Expected result:** one `.bin` file per program from [Step 1](#step-1-get-the-example-programs), such as `hello_world.bin`.

   - `cargo risczero build` needs Docker. Without it, build with the local Risc0 toolchain instead: run `cargo build --release -p example_program_deployment_methods`, and set `EXAMPLE_PROGRAMS_BUILD_DIR` to `$(pwd)/target/riscv-guest/example_program_deployment_methods/example_program_deployment_programs/riscv32im-risc0-zkvm-elf/release`.

1. Change to the example directory. Run all remaining commands from here, in a terminal that has `PAYER` and `EXAMPLE_PROGRAMS_BUILD_DIR` exported:

   ```bash
   cd examples/program_deployment
   ```

:::note
Each runner deploys its program first, sending one transaction per bytecode segment plus one for the header, and waits for each. Expect each deployment to take a couple of minutes. By default, every run deploys a new instance of the program at a new program account ID, and an actor state belongs to one instance. To carry on from an earlier run, pass its program account ID to a runner that accepts one, as the steps below do.
:::

### Run `hello_world` publicly and privately

1. Create a public account and record its account ID:

   ```bash
   wallet account new public
   ```

   **Expected result:** `Generated new account with account_id Public/<public_account_id> at path /0`

1. Deploy `hello_world` and append the greeting `Hola mundo!` to its actor state on the account:

   ```bash
   cargo run --bin run_hello_world \
       $EXAMPLE_PROGRAMS_BUILD_DIR/hello_world.bin \
       <public_account_id> \
       $PAYER
   ```

   **Expected result:** the runner prints `Deployed Program with {"program_id":"<hello_world_program_id>"}`. Export that ID, because a later step calls the same instance:

   ```bash
   export HELLO_WORLD_ID=<hello_world_program_id>
   ```

   - Only the fee payer signs the transaction. The account doesn't exist on chain yet, so the runner admits it as an actor with evidence: its public key, which hashes to the account ID.

1. Wait for the next block, about 15 seconds on the local network, then inspect the account:

   ```bash
   sleep 20
   wallet account get --raw --scope all --account-id Public/<public_account_id>
   ```

   **Expected result:** the `actor_states` map has an entry keyed by `$HELLO_WORLD_ID`, with the hex value `486f6c61206d756e646f21`. Decode it with `echo 486f6c61206d756e646f21 | xxd -r -p` to see `Hola mundo!`.

1. Run the same program against a private account. Create the account and record its account ID:

   ```bash
   wallet account new private
   ```

1. Fund the private account. A private execution pays its fee from a private account, inside the proof:

   ```bash
   wallet auth-transfer send \
       --from Public/$PAYER \
       --to Private/<private_account_id> \
       --amount 1000000000
   ```

   This is enough for every private execution in this procedure.

1. Run the private runner:

   ```bash
   cargo run --bin run_hello_world_private \
       $EXAMPLE_PROGRAMS_BUILD_DIR/hello_world.bin \
       <private_account_id> \
       $PAYER
   ```

   The guest binary is the same: only the privacy of the input account differs. Your machine runs the program locally and generates the proofs, which can take several minutes.

1. Sync private state and inspect the account:

   ```bash
   wallet account sync-private
   wallet account get --raw --scope all --account-id Private/<private_account_id>
   ```

   **Expected result:** the `actor_states` map has an entry for the new `hello_world` instance holding `486f6c61206d756e646f21`, and an entry keyed by `11111111111111111111111111111111`: the account's balance, lower than the amount you sent, because the private transactions paid their fees from it. Before the sync, the wallet still shows only the balance, because the new state exists on chain only as an encrypted commitment.

### Check authorisation with `hello_world_with_authorization`

1. Create a public account for this example and record its account ID:

   ```bash
   wallet account new public
   ```

1. Run the authorised runner:

   ```bash
   cargo run --bin run_hello_world_with_authorization \
       $EXAMPLE_PROGRAMS_BUILD_DIR/hello_world_with_authorization.bin \
       <public_account_id> \
       $PAYER
   ```

   Unlike `run_hello_world`, this runner includes the account's current nonce in the message and signs the transaction with the account's key, next to the fee payer's signature. The account's signature authorises it, so the assertion from [Step 5](#step-5-require-authorisation) passes.

1. Inspect the account as in the previous step.

   **Expected result:** the program's actor state holds `486f6c61206d756e646f21`, and the account's nonce went up by one, because it signed.

1. Optionally, run the unauthorised runner against the same program:

   ```bash
   cargo run --bin run_hello_world \
       $EXAMPLE_PROGRAMS_BUILD_DIR/hello_world_with_authorization.bin \
       <public_account_id> \
       $PAYER
   ```

   **Expected result:** the runner finishes without an error, but the account gains no new actor state. The sequencer's log shows the program's panic: `Missing required authorization`.

### Move data and send messages

1. Create a public account and write to it with `hello_world_with_move_function`. Note that `$PAYER` comes before the subcommand for this runner:

   ```bash
   wallet account new public
   cargo run --bin run_hello_world_with_move_function \
       $EXAMPLE_PROGRAMS_BUILD_DIR/hello_world_with_move_function.bin \
       $PAYER \
       write-public <public_account_id> mundo!
   ```

   **Expected result:** the runner prints the new program's ID. Export it, because the next runs must use this same instance:

   ```bash
   export MOVE_PROGRAM_ID=<hello_world_with_move_function_program_id>
   ```

1. Create a private account and write to it with the same instance:

   ```bash
   wallet account new private
   cargo run --bin run_hello_world_with_move_function \
       $EXAMPLE_PROGRAMS_BUILD_DIR/hello_world_with_move_function.bin \
       $PAYER \
       --program-id $MOVE_PROGRAM_ID \
       write-private <private_account_id> Hola
   ```

   The new private account doesn't need funds: the wallet pays the fee from the private account you funded earlier.

1. Sync private state, then move the public account's data to the private account:

   ```bash
   wallet account sync-private
   cargo run --bin run_hello_world_with_move_function \
       $EXAMPLE_PROGRAMS_BUILD_DIR/hello_world_with_move_function.bin \
       $PAYER \
       --program-id $MOVE_PROGRAM_ID \
       move-data-public-to-private <public_account_id> <private_account_id>
   ```

   **Expected result:** after you sync and inspect both accounts again, the program's actor state is empty on the public account and decodes to `Holamundo!` on the private account. The runner also has a `move-data-public-to-public` subcommand.

1. Run `simple_tail_call`, which sends a greeting to the `hello_world` instance from earlier. Pass the public account from the `hello_world` run, and `$HELLO_WORLD_ID` as the last argument:

   ```bash
   cargo run --bin run_hello_world_through_tail_call \
       $EXAMPLE_PROGRAMS_BUILD_DIR/simple_tail_call.bin \
       $EXAMPLE_PROGRAMS_BUILD_DIR/hello_world.bin \
       <public_account_id> \
       $PAYER \
       $HELLO_WORLD_ID
   ```

   **Expected result:** inspecting the account shows the `hello_world` actor state decoding to `Hola mundo!Hello from tail call`. `simple_tail_call` itself writes no actor state. Without the last argument, the runner deploys a new `hello_world`, and the greeting lands in that instance's actor state instead.

   To run the same chain privately, use `run_hello_world_through_tail_call_private` with the same arguments and a private account ID, then sync private state before you inspect it. The runner proves both programs locally, so it takes longer than the earlier private run.

1. Run `tail_call_with_pda`, which authorises its PDA for `hello_world_with_authorization`. The runner computes the PDA itself, so it takes no account ID:

   ```bash
   cargo run --bin run_hello_world_with_authorization_through_tail_call_with_pda \
       $EXAMPLE_PROGRAMS_BUILD_DIR/tail_call_with_pda.bin \
       $EXAMPLE_PROGRAMS_BUILD_DIR/hello_world_with_authorization.bin \
       $PAYER
   ```

   **Expected result:** `The program derived account id is: <pda_account_id>`

1. Inspect the PDA:

   ```bash
   wallet account get --raw --scope all --account-id Public/<pda_account_id>
   ```

   **Expected result:** the actor state of `hello_world_with_authorization` decodes to `Hello from tail call with Program Derived Account ID`. Nobody signed for the PDA: the delivery authorised it because `tail_call_with_pda` attached its seed to the message.

## Go further with the handler interface

The example programs use a small part of the handler interface. The rest of this section walks through the other parts, with code from the protocol's own test programs in [`test_programs/guest/src/bin`](https://github.com/logos-blockchain/logos-execution-zone/tree/v0.4.1/test_programs/guest/src/bin) and from [`lee/state_machine/core/src/native_token.rs`](https://github.com/logos-blockchain/logos-execution-zone/blob/v0.4.1/lee/state_machine/core/src/native_token.rs) at `v0.4.1`.

### Refuse a message

A handler refuses a message by panicking, as `hello_world_with_authorization` does. A panic fails the whole transaction, including the state changes of every handler that ran before it:

- When a public handler panics, its state changes are dropped, but the fee payer is still charged.
- When a private handler panics, no proof can be made, so there is no transaction to submit.

### Pass authorisation on with `with_grants`

A program can't create a [grant](../../get-started/glossary.md#grant), only pass on one that it holds. `send_sync` attaches no grant, so a message sent with it fails at runtime wherever the receiver checks `is_authorized()`. For example, the native token program refuses a debit with `UnauthorizedSender`. To pass a grant on, build the message with `SyncMessage::new` and attach the grant with `.with_grants(..)`.

`time_locked_transfer.rs` debits the account it receives a message on. The transaction's signature gives it a grant over the account's native balance, which it attaches to the transfer:

```rust
fn handle_message(
    input: &ReceiveInput,
    (amount, deadline, receiver): (u128, Timestamp, AccountId),
) -> Response {
    let payer = Actor::native_balance(input.receiver.account_id);
    Response::keep_state().timestamp_window(deadline..).send(
        SyncMessage::new(
            payer,
            &native_token::Message::Transfer {
                to: receiver,
                amount,
            },
        )
        .with_grants([payer]),
    )
}
```

Attaching a grant that the sender doesn't hold fails the transaction with `UnheldGrant`. An `AsyncMessage` never carries a grant, and neither does a stored message when its owner receives it.

A grant means that this delivery carries authority over the receiver, not that the account's owner asked for this message. A program you sign for holds your grant for the transaction's first message, and it can attach that grant to anything it sends. Keep these rules in mind:

- If only the account's owner may start an operation, check both `input.is_authorized()` and `input.from.is_none()`. A message the transaction itself sends has no sender, and its grant exists only because the owner signed.
- If another program may start the operation, check `input.from` against that program.
- When you build a transaction, mark the fewest accounts as signers: its first program holds a grant over every one of them.

### Limit when a transaction is valid

A handler can limit the blocks or times at which its transaction is valid. In `time_locked_transfer.rs` above, `.timestamp_window(deadline..)` makes the transfer valid only in a block whose timestamp is at or past `deadline`. Timestamps are in milliseconds.

- `.block_window(..)` takes a range of block IDs, and `.timestamp_window(..)` takes a range of timestamps. Both take open-ended ranges, such as `from..` or `..to`.
- A closed range such as `from..to` can be empty, so it goes to `.try_block_window(..)` or `.try_timestamp_window(..)`, which return an error for an empty range.
- The lower bound is inclusive, and the upper bound is exclusive.
- The sequencer intersects the windows of every handler in the transaction and checks the result against the block it's building. An empty intersection fails the transaction.

### Read another actor's state

A handler can't read another actor's state directly, so reading takes two messages: one asking for the state, and a reply. The native token program answers a `ReadState` message by sending a `StateReply` with its balance back to the sender:

```rust
Message::ReadState => {
    let reader = input
        .from
        .ok_or(TransferError::UnroutableRead { account_id })?;
    // The reply returns the grant the reader lent, so its handler can act on it.
    Response::keep_state()
        .send(SyncMessage::new(reader, &StateReply::from(input)).with_lent_grant(input))
}
```

- The reader's handler runs again to receive the reply, so it must tell a reply from its other messages. Decode a `StateReply` only from the program you asked, by checking `input.from`. Without that check, anyone could send a forged reply.
- `.with_lent_grant(input)` hands back the grant over the reader that the request carried, if any, so the reader can act on what it read.
- A message that the transaction itself sends has no sender to reply to, so a `ReadState` sent that way fails.

`cooldown.rs` reads the time from the clock program the same way. It uses the `raw` form of the entry point, which passes the handler only the input, because it decodes the message bytes differently depending on the sender:

```rust
lee_core::actor_entrypoint!(raw handle_message);

fn handle_message(input: &ReceiveInput) -> Response {
    let clock = clock_core::clock_actor();
    if input.from != Some(clock) {
        return Response::keep_state().send_sync(
            clock,
            &clock_core::Message::ReadTimestamp { granularity: 1 },
        );
    }
    let Reply::Timestamp(now) = Reply::from_message(&input.message) else {
        // ...
```

### Know the order messages run in

A transaction's messages form a tree, rooted at the message the transaction sends. They're processed depth first: of several messages a handler returns, the first and everything it triggers complete before the second is delivered. Within one response, synchronous messages run before any asynchronous ones that are delivered in the same transaction.

So a handler can run more than once in one transaction, as in the `ReadState` exchange above. The second time, `pre_state` holds the state that its first run wrote.

An asynchronous message runs on whatever program is deployed at its destination when it's received, which can be much later. When you update a program, keep it accepting the messages that may still be pending to it.

### Keep a message layout that matches who may send it

A program needs a handler for every message it can receive, not for the messages it sends. One layout that keeps handlers honest separates the message types by sender:

```rust
/// Anyone may send these.
enum Message { Transfer { .. }, ReadState }

/// Only actors of this same program may send these.
enum Internal { Credit(u128) }

/// Sent to other programs, never received.
enum Outbound { StateReply(..) }
```

The handler checks `input.from` first, then decodes the message with the type that sender may use. For a value that must be set only once, `lee_core::program::write_once(pre_state, data)` returns `data`, and panics if the actor state already holds something different.

### Test a handler without generating proofs

A handler is an ordinary function, so you can test it without generating proofs, running a chain or setting up a wallet by building its input by hand. The clock program's tests in [`lez/programs/clock/src/main.rs`](https://github.com/logos-blockchain/logos-execution-zone/blob/v0.4.1/lez/programs/clock/src/main.rs) show the shape:

```rust
fn run_on(account_id: AccountId, from: Option<Actor>, pre: ClockAccountData, message: Message)
    -> Transition
{
    let receiver = Actor::new(account_id, CLOCK);
    let input = ReceiveInput {
        receiver,
        from,
        grants: std::collections::BTreeSet::new(),
        pre_state: ActorState::from(pre.to_bytes()),
        message: borsh::to_vec(&message).unwrap(),
    };
    handle_message(&input, message).into_transition(input)
}
```

For each message the program handles, test that an authorised message from the right sender gives the right state and messages, and that a message from the wrong sender or without authorisation is refused. These tests cover each handler on its own. To test the messages between programs, run them on a local sequencer, as in [Step 7](#step-7-see-the-example-programs-in-action).

## Troubleshooting

### A program written for LEZ v0.3 no longer compiles

LEZ v0.4 replaced the `plan` and `apply` entry points, `run_program`, shards and `ProgramShardSelector` with actors. Rewrite the program as a handler that takes a `ReceiveInput` and a message and returns a `Response`, wired with `actor_entrypoint!`, as in [Step 3](#step-3-wire-the-entry-point-with-actor_entrypoint).

### A public call on a new account reverts with `UnadmittedPublicActor`

The account doesn't exist on chain yet, and the transaction doesn't carry evidence to admit it. The example runners add the account's public key as evidence when your wallet holds the account. The reverted transaction is still charged its fee.

### The private runner fails with `Fee reserve of ... fails`

No private account in the wallet can pay the fee. Fund a private account, as in [Run `hello_world` publicly and privately](#run-hello_world-publicly-and-privately).

## Next steps

- [Send verified messages between LEZ Zones](../cross-zone/send-verified-messages-between-lez-zones.md)
- [Emit and query LEZ program events](../follow-chain/emit-and-query-lez-program-events.md)
- [Calculate the fees for public LEZ transactions](./calculate-fees-for-public-lez-transactions.md)
