---
title: Gate an LEZ program on time
doc_type: procedure
user_type: developer
product: lez
topics: [lez, programs, clock]
steps_layout: sectioned
authors: kashepavadan
owner: logos
doc_version: 1
slug: gate-lez-program-on-time
sidebar_position: 5
---

# Gate an LEZ program on time

#### Deploy two example LEZ programs to a local sequencer, and see how a validity window holds a transfer until a deadline and how a program reads the time from the clock.

:::tip[Version]
This document is accurate for **Testnet v0.4.0**.
:::

A [program](../../get-started/glossary.md#program) on the [Logos Execution Zone (LEZ)](../../get-started/glossary.md#logos-execution-zone) can depend on time in two ways. Its handler can return a [validity window](../../get-started/glossary.md#validity-window), a range of blocks or timestamps in which the transaction is valid, without ever learning the time. Or it can ask the built-in clock program for the current block ID or timestamp, and act on the reply. A window is cheaper and enough for most deadlines, while a clock read suits a program that has to store the time or act differently depending on it.

This procedure deploys two of the test programs in the LEZ repository to a local sequencer: `time_locked_transfer`, which sends native tokens only from a deadline on, and `clock_reader`, which stores the clock's reply. It sends each one a message with `wallet program call`, so that you see a transaction rejected by its window and a clock read rounded to the granularity you ask for. It is intended for developers who need deadlines or time locks in their own programs. The code of both mechanisms is walked through in [Write an LEZ program that handles messages](./write-lez-program-that-handles-messages.md#limit-when-a-transaction-is-valid).

:::info[Prerequisites]

- A [local LEZ sequencer](../sequencing/run-local-lez-sequencer.md) from [LEZ](../../get-started/glossary.md#lez) v0.4.1, running, and a wallet installed with `cargo install --path lez/wallet --locked`, with its own home connected to the sequencer and both funded test accounts imported, as described at the end of Step 3 of that procedure.
- `spel` v0.8.1, the RISC Zero toolchain and Docker, installed as in [Write and deploy an LEZ program with `spel`](./write-and-deploy-lez-program-with-spel.md).
- Python 3, to encode the messages.
:::

## What to expect

- You can hold a transfer until a deadline with a validity window, and see the transaction revert when it's sent too early.
- You can read the clock's timestamp from a program, rounded to the granularity the program asks for.
- You can build and deploy the LEZ test programs to a local chain.

## Step 1: Build and deploy the test programs

1. In the root of the LEZ repository, at the `v0.4.1` release, build the test guest programs:

   ```bash
   RISC0_DOCKER_CONTAINER_TAG=r0.1.91.1 \
   CARGO_TARGET_DIR=target/test_programs \
     cargo risczero build --manifest-path test_programs/guest/Cargo.toml
   ```

   **Expected result:** one `ImageID` line for each test program, including `time_locked_transfer.bin` and `clock_reader.bin`. Expect the first build to take several minutes.

1. Export the directory the binaries are written to, and the test account that pays the fees:

   ```bash
   export TEST_PROGRAMS=$(pwd)/target/test_programs/riscv32im-risc0-zkvm-elf/docker
   export PAYER=7VDm7YRPvimbZgCzuFqCGf6RwPsTV3XY5W9DzT71oain
   ```

1. In a terminal where `LEE_WALLET_HOME_DIR` names your local wallet, deploy both programs:

   ```bash
   export TIME_LOCK=$(spel deploy $TEST_PROGRAMS/time_locked_transfer.bin --fee-payer $PAYER)
   export CLOCK_READER=$(spel deploy $TEST_PROGRAMS/clock_reader.bin --fee-payer $PAYER)
   echo $TIME_LOCK $CLOCK_READER
   ```

   **Expected result:** each deployment ends with `✅ Program deployed at <program_address>.`, and the last command prints the two program addresses. Each deployment sends one transaction per segment and one for the header, and waits for a block to include each, so expect each one to take about two minutes on the local chain.

## Step 2: Hold a transfer until a deadline

`time_locked_transfer` takes an amount, a deadline in milliseconds since the Unix epoch, and a recipient. Its handler sends a native token transfer from the account it receives the message on, and returns `timestamp_window(deadline..)`, so the transaction is valid only in a block whose timestamp is at or past the deadline.

1. Export the recipient and the amount, and set a deadline two minutes from now:

   ```bash
   export RECIPIENT=6AtC7ekAeMXh9QgiBoUnsb69SVEnCy9DMhCy4nmJDbkh
   export AMOUNT=777
   export DEADLINE=$(( $(date +%s) * 1000 + 120000 ))
   ```

1. Encode the message as `borsh`: the amount as a 16-byte little-endian integer, the deadline as an 8-byte one, then the 32 bytes of the recipient's account ID:

   ```bash
   MESSAGE=$(python3 -c '
   import sys
   alphabet = "123456789ABCDEFGHJKLMNPQRSTUVWXYZabcdefghijkmnopqrstuvwxyz"
   n = 0
   for c in sys.argv[3]:
       n = n * 58 + alphabet.index(c)
   print(int(sys.argv[1]).to_bytes(16, "little").hex() + int(sys.argv[2]).to_bytes(8, "little").hex() + n.to_bytes(32, "big").hex())
   ' "$AMOUNT" "$DEADLINE" "$RECIPIENT")
   ```

1. Check the recipient's balance:

   ```bash
   wallet account get --account-id Public/$RECIPIENT
   ```

1. Send the message before the deadline:

   ```bash
   wallet program call \
       --program Public/$TIME_LOCK \
       --message-hex $MESSAGE \
       --to Public/$PAYER \
       --actor Public/$PAYER@11111111111111111111111111111111:sign \
       --actor Public/$RECIPIENT@11111111111111111111111111111111 \
       --payer Public/$PAYER
   ```

   **Expected result:** `Transaction is included in block <block_id>`. The wallet doesn't check validity windows when it simulates a call, so it sends the transaction.

   - `--to` names the program's actor on the payer's account, which receives the message.
   - The handler debits the payer's native balance, the native token program's actor on the account, so the call declares that actor and marks it `:sign`. The signature gives the message a grant over it, which the handler passes on to the transfer.
   - The second `--actor` declares the recipient's native balance, which receives the credit.

1. Check the recipient's balance again:

   ```bash
   wallet account get --account-id Public/$RECIPIENT
   ```

   **Expected result:** the balance hasn't changed. The transaction was outside its window, so it reverted: it stays in its block and pays a fee for the cycles that ran, but none of its other changes apply. The sequencer's `getTransactionReceipt` method reports it with `"success":false`.

1. Wait until the deadline has passed, then send the same `wallet program call` command again:

   ```bash
   echo "Seconds to wait: $(( (DEADLINE / 1000) - $(date +%s) ))"
   ```

   **Expected result:** `Transaction is included in block <block_id>`, and the recipient's balance is now higher by `777`.

## Step 3: Read the time from the clock

The clock program holds the latest block ID and timestamp, and replies to a read with the value rounded down to a multiple of the granularity the reader asks for. `clock_reader` forwards any message it receives to the clock, and stores the clock's reply as its state.

1. Create an account for `clock_reader` to store its state on:

   ```bash
   wallet account new public --label clock-target
   ```

1. Encode a `ReadTimestamp` message with a granularity of one minute. It's variant `2` of the clock's message enum, followed by the granularity in milliseconds as an 8-byte little-endian integer:

   ```bash
   MESSAGE=02$(python3 -c 'print((60000).to_bytes(8, "little").hex())')
   echo $MESSAGE
   ```

   **Expected result:** `0260ea000000000000`.

1. Send the message to `clock_reader`, and declare the clock's actor, which it sends the read to:

   ```bash
   wallet program call \
       --program Public/$CLOCK_READER \
       --message-hex $MESSAGE \
       --to clock-target \
       --actor Public/4BdcjoXkq786TMWcBGGHqcxeLYMZmn17rL4eM9ZyRWNT@7timEoFDdtDAjQdKWNB5GFAHBAtZy6j1hfu6UKvjoki2 \
       --payer Public/$PAYER
   ```

   **Expected result:** `Transaction is included in block <block_id>`.

   - `4BdcjoXkq786TMWcBGGHqcxeLYMZmn17rL4eM9ZyRWNT` is the clock's account, and `7timEoFDdtDAjQdKWNB5GFAHBAtZy6j1hfu6UKvjoki2` is the clock program. Both are the same on every LEZ network.
   - Without the clock's actor, the wallet refuses to send the call, with `which is neither a declared public actor nor private`.

1. Read the stored reply:

   ```bash
   wallet account get --raw --scope all --account-id clock-target
   ```

   **Expected result:** an `actor_states` entry keyed by `clock_reader`'s address, holding 9 bytes:

   ```text
   "<clock_reader_address>": "0140bab7a9a2010000"
   ```

   The first byte, `01`, is the clock's `Timestamp` reply, and the other 8 bytes are the timestamp in little-endian order.

1. Decode the timestamp, replacing `<hex>` with the 16 hex digits after `01`:

   ```bash
   python3 -c 'import sys; t = int.from_bytes(bytes.fromhex(sys.argv[1]), "little"); print(t, t % 60000)' <hex>
   ```

   **Expected result:** the timestamp of the latest block before yours, in milliseconds, and `0`: the clock rounded it down to a whole minute.

## Choose a window or a clock read

A validity window and a clock read behave differently for the transactions that use them:

| | Validity window | Clock read |
|:--|:--|:--|
| What the program learns | Nothing: the deadline comes in the message or the state. | The block ID or timestamp, rounded down to the granularity it asks for. |
| Messages | None. | A read to the clock and a reply, so the reader runs twice and must check that the reply came from the clock. |
| Outside the window | A public transaction reverts and pays its fee. A private transaction whose private handlers' windows exclude the block is skipped and pays nothing. | Not applicable. |
| Private transactions | Valid for any block inside the window. | Valid only while the rounded value is still the one it read, so a small granularity expires almost at once. |

Use a window when the program only needs an earliest or a latest time, and read the clock only when it has to store the time or branch on it. In both cases the time is the previous block's: the clock is updated by the last transaction of every block.

## Next steps

- [Write an LEZ program that handles messages](./write-lez-program-that-handles-messages.md)
