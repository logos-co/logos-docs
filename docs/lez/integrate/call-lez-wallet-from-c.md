---
title: Call the LEZ wallet from C
doc_type: procedure
user_type: developer
product: lez
topics: [lez, wallet, clients, c, ffi]
steps_layout: sectioned
authors: kashepavadan
owner: logos
doc_version: 1
slug: call-lez-wallet-from-c
sidebar_position: 3
---

# Call the LEZ wallet from C

#### Build the LEZ wallet's C library and link a C program against it, to open a wallet and read account balances from a language other than Rust.

:::tip[Version]
This document is accurate for **Testnet v0.4.0**.
:::

The [Logos Execution Zone (LEZ)](../../get-started/glossary.md#logos-execution-zone) repository has a crate, `core_ffi`, that builds the wallet library as a C library: `libcore_ffi.so` or `libcore_ffi.a`, with a generated header, `core_ffi.h`. Through it, a program in C, or in any language that can call C functions, can open a wallet, create and list accounts, read balances, send transfers, receive pending messages, sync, and deploy programs. Logos modules written in C++ reach the LEZ this way.

This procedure builds the library, compiles a short C program that opens an existing wallet and prints the balance of each public account it holds, and runs it against a local sequencer. It is intended for developers who want to use LEZ from C, C++, or another language with a C foreign function interface.

:::info[Prerequisites]

- A [local LEZ sequencer](../sequencing/run-local-lez-sequencer.md) from [LEZ](../../get-started/glossary.md#lez) v0.4.1, running, and a wallet with its own home connected to it and both funded test accounts imported, as described at the end of Step 3 of that procedure. The wallet must be unencrypted, which it is unless you set a password.
- The LEZ repository checked out at the `v0.4.1` release, the one the sequencer runs.
- The [Rust toolchain](https://www.rust-lang.org/tools/install), installed with `rustup`, and a C compiler, such as `gcc` or `clang`.
:::

## What to expect

- You can build the LEZ wallet as a C library with its header.
- You can open an existing LEZ wallet from a C program and read the balances of its accounts.
- You can apply the library's rules for handles, error codes and freeing memory to the rest of its functions.

## Step 1: Build the C library

1. From the root of your LEZ checkout, build the `core_ffi` crate:

   ```bash
   cargo build --release -p core_ffi
   ```

   The first build compiles the wallet, the sequencer crates it shares code with, and RocksDB, which can take more than half an hour.

   **Expected result:** the build writes the libraries to `target/release/` and regenerates the header at `lez/core_ffi/core_ffi.h`:

   ```bash
   ls target/release/libcore_ffi.* lez/core_ffi/core_ffi.h
   ```

   ```text
   lez/core_ffi/core_ffi.h  target/release/libcore_ffi.a  target/release/libcore_ffi.d  target/release/libcore_ffi.rlib  target/release/libcore_ffi.so
   ```

   - On macOS the shared library is `libcore_ffi.dylib`.
   - The header documents each function: its parameters, its error codes, and what the caller must free.

## Step 2: Write the C program

1. In a new directory, create `app.c` with the following program:

   ```c
   #include <stdio.h>
   #include "core_ffi.h"

   /* Writes a 16-byte little-endian balance as a decimal string. */
   static void balance_to_string(const uint8_t balance[16], char out[40]) {
       unsigned __int128 value = 0;
       for (int i = 15; i >= 0; i--) value = (value << 8) | balance[i];
       char digits[40];
       int n = 0;
       do { digits[n++] = '0' + (int)(value % 10); value /= 10; } while (value > 0);
       for (int i = 0; i < n; i++) out[i] = digits[n - 1 - i];
       out[n] = '\0';
   }

   int main(int argc, char **argv) {
       if (argc != 3) {
           fprintf(stderr, "usage: %s <wallet_config.json> <storage.json>\n", argv[0]);
           return 1;
       }

       WalletHandle *wallet = NULL;
       FfiOperationError err = wallet_ffi_open(argv[1], argv[2], NULL, "", &wallet);
       if (err != FfiOperationError_Success) {
           fprintf(stderr, "wallet_ffi_open failed: %d\n", err);
           return 1;
       }

       uint64_t height = 0;
       if (wallet_ffi_get_current_block_height(wallet, &height) == FfiOperationError_Success) {
           printf("Latest block %llu\n", (unsigned long long)height);
       }

       FfiAccountList list = {0};
       err = wallet_ffi_list_accounts(wallet, &list);
       if (err == FfiOperationError_Success) {
           for (uintptr_t i = 0; i < list.count; i++) {
               if (!list.entries[i].is_public) continue;
               uint8_t balance[16] = {0};
               char balance_text[40];
               char *id = wallet_ffi_account_id_to_base58(&list.entries[i].account_id);
               if (wallet_ffi_get_balance(wallet, &list.entries[i].account_id, true, &balance)
                       == FfiOperationError_Success) {
                   balance_to_string(balance, balance_text);
                   printf("Public/%s balance %s\n", id, balance_text);
               }
               primitives_ffi_free_cstring(id);
           }
           wallet_ffi_free_account_list(&list);
       }

       wallet_ffi_destroy(wallet);
       return 0;
   }
   ```

   | Call | What it does |
   |:-----|:-------------|
   | `wallet_ffi_open` | Opens the wallet whose configuration and storage files it's given, and writes a handle. The third argument is a sequencer running in the same process, or `NULL` to use the sequencer address in the configuration. The fourth is the storage password, empty for an unencrypted wallet. |
   | `wallet_ffi_get_current_block_height` | Reads the latest block ID from the sequencer. |
   | `wallet_ffi_list_accounts` | Lists the wallet's accounts, public and private, in a list that the caller frees with `wallet_ffi_free_account_list`. |
   | `wallet_ffi_account_id_to_base58` | Returns an account ID as a base58 string, which the caller frees with `primitives_ffi_free_cstring`. |
   | `wallet_ffi_get_balance` | Reads an account's balance, a 128-bit integer written as 16 little-endian bytes. Pass `true` for a public account, whose balance it reads from the sequencer, or `false` for a private one, whose balance it reads from the wallet's storage. |
   | `wallet_ffi_destroy` | Frees the handle. |

## Step 3: Build and run the program

1. Export the path to your LEZ checkout, and compile the program against the library and header:

   ```bash
   export LEZ=$(realpath ../logos-execution-zone)
   cc -o app app.c -I$LEZ/lez/core_ffi -L$LEZ/target/release -lcore_ffi
   ```

   Replace `../logos-execution-zone` with the path to your checkout.

1. Run the program with the configuration and storage files from your local wallet home:

   ```bash
   LD_LIBRARY_PATH=$LEZ/target/release ./app \
       $LEE_WALLET_HOME_DIR/wallet_config.json \
       $LEE_WALLET_HOME_DIR/storage.json
   ```

   **Expected result:** the latest block, then one line for each public account in the wallet, including the two test accounts:

   ```text
   Latest block <block_id>
   Public/6AtC7ekAeMXh9QgiBoUnsb69SVEnCy9DMhCy4nmJDbkh balance <balance>
   Public/7VDm7YRPvimbZgCzuFqCGf6RwPsTV3XY5W9DzT71oain balance <balance>
   ```

   - On macOS, set `DYLD_LIBRARY_PATH` instead of `LD_LIBRARY_PATH`.
   - To avoid setting a library path, link the static library instead: `cc -o app app.c -I$LEZ/lez/core_ffi $LEZ/target/release/libcore_ffi.a -lstdc++ -lm -ldl -lpthread`. The library includes RocksDB, which is C++, so the static link needs the C++ standard library.

## Rules for the rest of the library

Every function in `core_ffi.h` follows the same conventions as the ones in the program:

- **Handles:** a wallet handle comes from `wallet_ffi_create_new` or `wallet_ffi_open`, and is passed to every wallet function until `wallet_ffi_destroy`. `wallet_ffi_create_new` creates a wallet with a new mnemonic and returns the handle and the mnemonic.
- **Errors:** a function that can fail returns an `FfiOperationError`, where `FfiOperationError_Success` is 0, and writes its result through an output pointer. The details of an error are printed to `stderr`.
- **Memory:** anything the library allocates for the caller has a matching free function, named in the function's comment in the header, such as `wallet_ffi_free_account_list` or `wallet_ffi_free_transfer_result`. Free a result before passing the same struct to another call, or its contents leak.
- **Saving:** most functions that change the wallet's state, such as creating an account or syncing, change it only in memory. A few, such as the import and rescan functions, also save it. Call `wallet_ffi_save` to write the state to storage.
- **Account IDs and amounts:** account IDs are `FfiBytes32` structs, which `wallet_ffi_account_id_from_base58` and `wallet_ffi_account_id_to_base58` convert. Amounts are 16 little-endian bytes.

The library's functions fall into these groups:

| Group | Functions |
|:------|:----------|
| Wallets | `wallet_ffi_create_new`, `wallet_ffi_open`, `wallet_ffi_save`, `wallet_ffi_destroy`, `wallet_ffi_set_password`, `wallet_ffi_restore_data` |
| Accounts | `wallet_ffi_create_account_public`, `wallet_ffi_create_account_private`, `wallet_ffi_list_accounts`, `wallet_ffi_get_balance`, `wallet_ffi_get_account_public`, `wallet_ffi_get_account_private`, `wallet_ffi_import_public_account`, `wallet_ffi_import_private_account` |
| Labels | `wallet_ffi_add_label`, `wallet_ffi_resolve_label`, `wallet_ffi_get_all_labels_for_account` |
| Transfers | `wallet_ffi_transfer_public`, `wallet_ffi_transfer_shielded`, `wallet_ffi_transfer_deshielded`, `wallet_ffi_transfer_private`, and the `_owned` variants for sending to your own private accounts |
| Program messages | `wallet_ffi_send_generic_public_transaction`, `wallet_ffi_send_generic_private_transaction`, `wallet_ffi_poll_transaction_status` |
| Pending messages | `wallet_ffi_list_pending_messages`, `wallet_ffi_receive_pending_message`, `wallet_ffi_receive_pending_message_with` |
| Sync | `wallet_ffi_sync_to_block`, `wallet_ffi_get_last_synced_block`, `wallet_ffi_rescan_private_accounts` |
| Programs | `wallet_ffi_program_loader_deploy`, `wallet_ffi_program_loader_update` |
| Fees | `wallet_ffi_get_fee_state`, `wallet_ffi_set_fee_params`, `wallet_ffi_set_dry_run`, `wallet_ffi_set_allow_revert` |

## Troubleshooting

### `wallet_ffi_open` returns 25

25 is `FfiOperationError_WrongPassword`: the wallet's storage is encrypted, and the program passes an empty password. Pass the wallet's password as the fourth argument.

### The program fails with `error while loading shared libraries: libcore_ffi.so`

The dynamic linker can't find the library. Set `LD_LIBRARY_PATH` to the directory that holds it, as in Step 3, or link the static library.
