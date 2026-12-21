---
title: Develop an LEZ program with `logos-scaffold`
doc_type: procedure
user_type: developer
product: blockchain
topics:
  - lez
  - scaffold
steps_layout: sectioned
authors: ygd58, kashepavadan, weboko
owner: logos
doc_version: 1
slug: develop-lez-program-with-scaffold
sidebar_position: 3
---

# Develop an LEZ program with `logos-scaffold`

#### Use `logos-scaffold` to create, build, and deploy a guest program on a local Logos Execution Zone sequencer, for development only.

:::tip[Version]
This document is accurate for `logos-scaffold` **0.6.0**, which pins LEZ **v0.4.1** and `spel` **v0.8.1**.
:::

:::warning[For local development only]
`logos-scaffold` is a development tool. It runs your program on a project-local sequencer, and can't deploy to the LEZ testnet. To deploy a program to the testnet, follow [Write and deploy an LEZ program with `spel`](./write-and-deploy-lez-program-with-spel.md).
:::

[`logos-scaffold`](https://github.com/logos-co/scaffold) is a project scaffold and CLI tool that manages the full lifecycle of a [LEZ](../../get-started/glossary.md#lez) guest [program](../../get-started/glossary.md#program)—from project creation to deployment. It pins LEZ and SPEL dependencies, builds a project-local standalone sequencer, and handles wallet interactions, so you can focus on writing your program logic.

This guide walks each stage separately so you can see what the tool does. Once the pieces are familiar, [`lgs run`](#use-lgs-run-for-the-inner-loop) chains them into a single command. For what else scaffold manages, including Basecamp modules, see [About Logos Scaffold](../../build-an-app/scaffold/about-logos-scaffold.md).

:::info[Prerequisites]

- A supported OS:
    - Linux: x86_64
    - macOS
- `git`, and Rust 1.85 or newer with `cargo`.
- On Linux, `pkg-config` and the PCSC development headers, which the LEZ wallet links against for Keycard support. Without them, `setup` fails to build the wallet with `Could not find a PCSC library`; `lgs doctor` reports this ahead of time as a `PCSC library` row:

    ```bash
    sudo apt install pkgconf libpcsclite-dev   # Debian and Ubuntu
    sudo dnf install pkgconf pcsc-lite-devel   # Fedora
    ```
- The Unix process helpers `lsof`, `ps`, and `kill`, and `curl`.
- The [RISC Zero toolchain](https://dev.risczero.com/api/zkvm/install), installed with `rzup`:

    ```bash
    curl -L https://risczero.com/install | bash   # installs rzup; restart your shell afterwards
    rzup install rust
    rzup install cargo-risczero 3.1.0
    ```

    `rust` builds the guest programs. `cargo-risczero` provides `r0vm`, which the sequencer needs to execute transactions, and it must be the version LEZ `v0.4.1` pins, `3.1.0`: scaffold only looks for that version, under `extensions/` in the `rzup` home: `$RISC0_HOME` if you set it, otherwise `~/.risc0`. Without it, `localnet start` still reports `localnet ready`, with a warning about `RISC0_SERVER_PATH`, and every `deploy` then fails.
- [Docker](https://docs.docker.com/get-docker/), with the daemon running. Scaffold builds guest programs inside the pinned `risczero/risc0-guest-builder` container by default, so that a program's binary is the same on every machine. Without Docker, opt out as described in [Step 5](#step-5-build-the-project). The local network itself needs no Docker.
- About 5 GB of free disk space for the pinned LEZ and `spel` builds.

Nix is not needed for this guide, only for scaffold's `basecamp` commands. If it is not installed, `lgs doctor` reports a `tool nix` warning that you can ignore.
:::

## What to expect

- You can create an LEZ program project and write a guest program that runs inside the RISC0 zkVM.
- You can build your program and deploy it to a project-local LEZ sequencer.
- You can call your deployed program and repeat the whole loop with one command.

## Step 1: Install logos-scaffold

1. Install the CLI from [crates.io](https://crates.io/crates/logos-scaffold), pinned to the release this guide describes:

    ```bash
    cargo install --locked logos-scaffold --version 0.6.0
    ```

    This installs one command under two names on your PATH: `logos-scaffold` and the short `lgs`. They are identical, and scaffold's own help and hints use `lgs`, as this guide does.

1. Verify the installation:

    ```bash
    lgs --version
    ```

    **Expected result:** `logos-scaffold 0.6.0`.

## Step 2: Create a new project

1. Create a new LEZ program project. Replace `my-program` with your project name:

    ```bash
    lgs new my-program
    cd my-program
    ```

    The `default` template is LEZ's own `examples/program_deployment` at the pinned LEZ release: five sample guest programs and a runner script for each. For the [SPEL](https://github.com/logos-co/spel) framework, with an IDL and a generated client, pass `--template spel` instead; this guide follows the default template.

    :::info
    `new` also clones the pinned LEZ source into scaffold's shared cache, which takes about a minute. With the builds from [Step 3](#step-3-set-up-the-project) the cache grows to about 5 GB. To keep it somewhere else, pass `--cache-root <path>` or set `LOGOS_SCAFFOLD_CACHE_ROOT`.
    :::

1. Inspect the project layout:

    ```text
    my-program/
    ├── scaffold.toml          # Project configuration and dependency pins
    ├── methods/
    │   └── guest/
    │       └── src/bin/       # Guest programs run inside the RISC0 zkVM
    ├── src/
    │   ├── bin/               # Runner scripts that deploy a program and call it
    │   └── lib.rs             # Helpers the runners share: deploy, fee payer, signing
    ├── README.md              # How to run every example runner
    ├── rust-toolchain.toml    # The Rust release LEZ v0.4.1 builds with
    ├── AGENTS.md              # Guidance for AI coding assistants
    ├── .claude/skills/        # The same guidance for Claude Code
    ├── .cursor/rules/         # The same guidance for Cursor
    └── .scaffold/             # Local state, wallet home, and local network
    ```

## Step 3: Set up the project

1. Run `setup` to sync the LEZ and SPEL repositories to their pinned commits, build the project-local sequencer, wallet, and `spel` binaries, and prepare the project wallet:

    ```bash
    lgs setup
    ```

    - On a cold cache this step builds the sequencer, wallet, and `spel` from source, which takes about 20 minutes. Later runs reuse the build.
    - `setup` imports the local network's development account, which holds the genesis funds that `lgs wallet topup` hands out, and creates a fresh public account labelled `default` for the project. It prints the default account as `default wallet: Public/<ID>`.

    :::warning
    By default the project wallet has no storage password, so its keys sit unencrypted under `.scaffold/wallet/`. To encrypt them, export a password **before the first `setup`** (or the first `run`, which chains `setup`), and export the same value as `LEE_WALLET_PASSWORD` for the runner scripts in [Step 9](#step-9-interact-with-your-program):

    ```bash
    export LOGOS_SCAFFOLD_WALLET_PASSWORD='<your-local-dev-password>'
    export LEE_WALLET_PASSWORD="$LOGOS_SCAFFOLD_WALLET_PASSWORD"
    ```

    These are development-only keys; never use them for real funds.
    :::

1. Check the project's environment. `doctor` reports missing tools and configuration problems, with a next step for each:

    ```bash
    lgs doctor
    ```

    At this point expect three `WARN` rows, `sequencer port 3040`, `runtime state file`, and `wallet usability`, because the local network is not running yet. [Step 6](#step-6-start-a-local-sequencer) clears them. A `FAIL` on the `guest build` row means Docker is not running or `cargo-risczero` is not on your `PATH`; see [Step 5](#step-5-build-the-project).

## Step 4: Write your guest program

Guest programs run inside the [RISC0 zkVM](https://dev.risczero.com/) and define the on-chain logic of your LEZ program. Each guest program in `methods/guest/src/bin/` becomes a deployable program with its own `program_id`.

1. Open the sample guest program:

    ```bash
    $EDITOR methods/guest/src/bin/hello_world.rs
    ```

1. Read how the program works. `lee_core::actor_entrypoint!` declares the function that handles each message the program receives. `hello_world` takes the message as raw bytes, appends them to the state it already keeps on the target account, and returns the result with `Response::set_state`:

    ```rust
    lee_core::actor_entrypoint!(handle_message);

    fn handle_message(input: &ReceiveInput, greeting: Vec<u8>) -> Response {
        let mut bytes = input.pre_state.to_vec();
        bytes.extend(greeting);
        Response::set_state(bytes)
    }
    ```

    Key concepts:
    - A program keeps its own state record on each [account](../../get-started/glossary.md#account) it writes to, separate from the account's balance and from other programs' records.
    - The sequencer executes the program in the RISC0 zkVM and applies the returned state when it includes the transaction in a block.
    - Use `RISC0_DEV_MODE=1` during development to skip ZK proof generation for faster iteration. The local network accepts such transactions because `[localnet].risc0_dev_mode` is `true` in `scaffold.toml`.

## Step 5: Build the project

1. Build the workspace. In development, use `RISC0_DEV_MODE=1` to skip proof generation:

    ```bash
    RISC0_DEV_MODE=1 lgs build
    ```

    The build compiles the workspace, including the runner scripts, then builds each guest program inside the pinned `risczero/risc0-guest-builder` Docker image and writes the `.bin` artifacts to `target/riscv-guest-docker/riscv32im-risc0-zkvm-elf/docker/`. The same source then produces the same bytes on any machine. The first build takes several minutes.

    If the Docker daemon is not running, `build` stops straight away:

    ```text
    error: [build].guest = "docker" needs a running Docker daemon; `docker info` failed.
    Start Docker and retry. Or set [build].guest = "local" in scaffold.toml to build guests with the host toolchain (non-reproducible `program_id`).
    ```

1. To build without Docker, use the host RISC Zero toolchain instead. For one build, pass `--guest local`:

    ```bash
    RISC0_DEV_MODE=1 lgs build --guest local
    ```

    To make it the project default, which [`lgs run`](#use-lgs-run-for-the-inner-loop) needs because it has no `--guest` flag, add this to `scaffold.toml`:

    ```toml
    [build]
    guest = "local"
    ```

    A local build writes the artifacts to `target/riscv-guest/example_program_deployment_methods/example_program_deployment_programs/riscv32im-risc0-zkvm-elf/release/` instead. Its bytes depend on your host's Rust and clang versions, so they can differ from what another machine builds from the same source. Each `build` removes the other mode's artifacts, so `deploy` always ships the output of the last `build`. `lgs doctor` shows the active mode in its `guest build` row.

## Step 6: Start a local sequencer

1. Start a project-local sequencer to deploy your program to:

    ```bash
    RISC0_DEV_MODE=1 lgs localnet start
    ```

    - The local network is LEZ's standalone sequencer, which needs no Logos Blockchain node. On first use, `start` sets up its home in `.scaffold/localnet/home`, with blocks every 2 seconds and its RPC on `127.0.0.1:3040`.
    - `start` returns with `localnet ready` once the sequencer process is alive and its RPC port answers. The sequencer is daemonised and survives terminal or tmux session closure. Use `lgs localnet status` to check that it is running and `lgs localnet stop` to stop it.
    - After a restart, the sequencer re-executes every block it stored before it serves RPC, so restarting an older local network takes longer. `start` keeps waiting while it does.

    :::tip
    To use another port, for example when another project's sequencer already listens on `3040`, set `port` under `[localnet]` in `scaffold.toml` and run `lgs setup`, which points the project wallet at the new port.

    For any failure, read the sequencer log with `lgs localnet logs --tail 200`. To wipe chain state and start over, run `lgs localnet reset --yes`; it also forgets the programs you deployed.
    :::

## Step 7: Fund the default account

Every deploy and transaction pays a fee from the project's default account, which `setup` created empty.

1. With the sequencer from Step 6 running, top up the default account:

    ```bash
    lgs wallet topup
    ```

    `topup` transfers native tokens from the local network's development account and prints `wallet topup complete`, with the amount and the transaction hash. Without it, `deploy` fails for every program.

1. To confirm the wallet can reach the sequencer, run:

    ```bash
    lgs wallet -- check-health
    ```

    Everything after `--` goes to the project's wallet binary unchanged.

## Step 8: Deploy your program

1. Deploy all guest programs to the running sequencer:

    ```bash
    RISC0_DEV_MODE=1 lgs deploy
    ```

    - Each program goes on chain through the project's `spel deploy`, paid by the default account. After each one, `lgs` prints `OK  <name> deployed` and `program_id: <address>`, the program's on-chain address, and records it in `.scaffold/state/deployments.json`.
    - Deploying the five sample programs takes about a minute.
    - Every deploy creates a new instance of the program at a new address, so deploying again does not update the program you deployed before.
    - Add `--json` for machine-readable output: one object per program under `{"deploys": [...]}`.

1. To deploy a specific program by name:

    ```bash
    RISC0_DEV_MODE=1 lgs deploy hello_world
    ```

## Step 9: Interact with your program

Each example runner script in `src/bin/` deploys its own instance of the program it needs, then sends a transaction to it. It takes the program binary, the account to write to, and a funded account that pays the fees.

1. Create a fresh public account for the program to write to:

    ```bash
    lgs wallet -- account new public
    ```

    The output includes `account_id Public/<ID>`. Pass the part after `Public/` to the runner.

1. Point the runner at the project wallet, the default account as payer, and the built programs:

    ```bash
    export LEE_WALLET_HOME_DIR="$(pwd)/.scaffold/wallet"
    export RISC0_DEV_MODE=1
    export PAYER="$(sed -n 's|^default_address=Public/||p' .scaffold/state/wallet.state)"
    export BIN=target/riscv-guest-docker/riscv32im-risc0-zkvm-elf/docker
    ```

    - With `[build].guest = "local"`, set `BIN` to the `target/riscv-guest/…/release` directory from [Step 5](#step-5-build-the-project) instead.
    - The runners open the project wallet themselves, so `LEE_WALLET_HOME_DIR` must point at it. Without it, the runner looks for a wallet in `~/.lee/wallet` and panics with `Storage not found at …/.lee/wallet/storage.json`.

1. Run the `hello_world` runner:

    ```bash
    cargo run --bin run_hello_world -- "$BIN/hello_world.bin" <ID> "$PAYER"
    ```

    The runner prints each block its deploy lands in, then `Deployed Program with {"program_id":"<address>"}`, and sends the greeting `Hola mundo!` to that program for your account.

1. Once the next block is produced, read the account with `--scope all`, which lists each program's record on it:

    ```bash
    lgs wallet -- account get --account-id Public/<ID> --scope all
    ```

    ```text
    Balance 0, nonce 0
    Record of program <address>
    486f6c61206d756e646f21
    ```

    The record is the greeting, hex-encoded. Without `--scope all`, `account get` shows only the balance. The project's `README.md` shows how to call the other runners, including the private-account ones.

## Use `lgs run` for the inner loop

Steps 5 to 8 are often repeated when working on developing an LEZ program. `lgs run` chains them into one command, and works with no configuration:

```bash
RISC0_DEV_MODE=1 lgs run
```

It runs these steps in order, printing progress for each:

1. **Build**, which chains `setup` internally. In a `spel` project, it also regenerates the IDL.
1. **Start localnet**, or reuse the one already running.
1. **Top up** the default account.
1. **Deploy**, skipped when the guest binaries, IDL, config, and sequencer are all unchanged since the last `run`. A manual `lgs deploy` does not count, so the first `run` deploys again. A skipped deploy still prints the `program_id` of each program from the last one.
1. **Run `post_deploy` hooks**, if the project configures any.

Useful flags:

| Flag | Effect |
|:---|:---|
| `--profile NAME` | Select a named pipeline from `[run.profiles.<name>]`. |
| `--reset` / `--no-reset` | Wipe sequencer state and wallet and re-seed before the run, or override a config-set default. |
| `--post-deploy <cmd>` | Replace the configured hooks for this run. Repeatable. |
| `--no-post-deploy` | Skip hooks entirely. |
| `--watch` | Re-run the pipeline when files change. |

Configure the loop in `scaffold.toml`:

```toml
[run]
post_deploy = ['cargo run --bin run_hello_world -- "$SCAFFOLD_GUEST_BIN_hello_world" <ID> <PAYER>']

[run.profiles.demo]
topup = false
deploy = false
post_deploy = ["scripts/demo.sh"]
```

- `topup = false` suits a project that funds its own accounts, and `deploy = false` one that deploys from a hook. Both default to `true`.

:::warning
A named profile is used as-is: selecting one shadows the inline `[run]` values instead of inheriting them. A key the profile does not state falls back to its own default, not to your `[run]` value. Set every key you need in each profile.
:::

Hooks run through `sh -c` from the project root with these variables set:

| Variable | Value |
|:---|:---|
| `SEQUENCER_URL` | The localnet RPC URL. |
| `LEE_WALLET_HOME_DIR`, `LEE_WALLET_PASSWORD` | The project wallet directory and its storage password, so a hook that runs the wallet or a runner uses the project wallet without a prompt. |
| `SCAFFOLD_PROJECT_ROOT` | Absolute path to the project root. |
| `SCAFFOLD_TOPUP_SKIPPED`, `SCAFFOLD_DEPLOY_SKIPPED` | `1` or `0`. Always set, so branch on the value rather than on whether the variable exists. |
| `SCAFFOLD_PROGRAMS` | Space-separated names of the project's deployable programs. |
| `SCAFFOLD_PROGRAM_ID_<name>`, `SCAFFOLD_GUEST_BIN_<name>` | Each program's on-chain address from the last deploy, and its guest binary. |
| `SCAFFOLD_PROGRAM_ID`, `SCAFFOLD_GUEST_BIN` | The same for the only program. Set only when the project has exactly one deployable program, so a multi-program project fails loudly instead of picking the wrong one. |

`run` covers the deploy loop only. It does not run any `basecamp` command; for that side of scaffold see [Develop a Logos module with Logos Scaffold](../../build-an-app/scaffold/get-started/develop-a-logos-module-with-logos-scaffold.md).

## Deploy to the testnet

Don't use `logos-scaffold` to deploy to the testnet. It is meant for developing a program against its project-local sequencer only:

- `deploy` has no testnet option: it submits to the sequencer address in the project wallet's `.scaffold/wallet/wallet_config.json`, which `setup` points at the local network.
- The project wallet holds development-only keys, unencrypted by default, and is funded from the local network's development account, which does not exist on the testnet.

Scaffold 0.6.0 pins LEZ `v0.4.1`, the release the public testnet runs, so a program you develop here builds against the same LEZ. To deploy it to the testnet, use `spel`, as described in [Write and deploy an LEZ program with `spel`](./write-and-deploy-lez-program-with-spel.md).

## Next steps

- [Write and deploy an LEZ program with `spel`](./write-and-deploy-lez-program-with-spel.md)
- [Write an LEZ program that handles messages](./write-lez-program-that-handles-messages.md)

## Related documentation

- [About Logos Scaffold](../../build-an-app/scaffold/about-logos-scaffold.md)
- [Develop a Logos module with Logos Scaffold](../../build-an-app/scaffold/get-started/develop-a-logos-module-with-logos-scaffold.md)
- [Troubleshoot Logos module development with Basecamp](../../build-an-app/scaffold/troubleshooting/troubleshoot-logos-module-development-with-basecamp.md)
- [Run the LEZ wallet via CLI](../get-started/run-lez-wallet-via-cli.md)
- [Scaffold command reference](https://github.com/logos-co/scaffold/blob/master/docs/commands.md) and [`scaffold.toml` run configuration](https://github.com/logos-co/scaffold/blob/master/docs/configuration.md) in the scaffold repository
