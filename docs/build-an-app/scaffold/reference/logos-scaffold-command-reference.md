---
title: Logos Scaffold command reference
doc_type: reference
product: core
owner: logos
mdx:
  format: md
sidebar_position: 100
description: Look up every logos-scaffold command and what it does.
custom_edit_url: https://github.com/logos-co/scaffold/blob/master/docs/commands.md
source_repo: logos-co/scaffold
source_version: v0.6.0
---

# Logos Scaffold command reference

#### Look up every logos-scaffold command and what it does.

:::note[Mirrored page]
This page mirrors [`docs/commands.md`](https://github.com/logos-co/scaffold/blob/v0.6.0/docs/commands.md) from
`scaffold` v0.6.0, and is regenerated automatically after each release. To change it, edit
the source in [`logos-co/scaffold`](https://github.com/logos-co/scaffold), not this page.
:::

`cargo install logos-scaffold` installs one command under two names:
`logos-scaffold` and the short `lgs`. They are identical; this reference, the
CLI's `--help` and its hints use `lgs`.

Each subcommand documents copy-paste examples under `--help`:

```bash
lgs deploy --help
lgs test-node start --help
```

Global `-q` / `--quiet` (or `LOGOS_SCAFFOLD_QUIET=1`) suppresses echoed
external commands.

The flags below were verified against logos-scaffold 0.6.0. `--help` is
always authoritative.

## Create or adopt a project

```bash
lgs create <name> [--template NAME] [--vendor-deps] [--lez-path PATH] [--cache-root PATH]
lgs new <name> [--template NAME] [--vendor-deps] [--lez-path PATH] [--cache-root PATH]
lgs init [--dry-run] [--no-backup]
```

## Set up, build, generate

```bash
lgs setup
lgs build [project-path] [--guest <local|docker>]
lgs build idl [project-path]
```

`--guest` overrides `[build].guest` for one invocation. See
[configuration.md](https://github.com/logos-co/scaffold/blob/v0.6.0/docs/configuration.md#build--guest-program-build-strategy) for
the durable setting and what each mode costs.

## Run the local sequencer

```bash
lgs localnet start [--timeout-sec N]
lgs localnet stop
lgs localnet status [--json]
lgs localnet logs [--tail N] [--json]
lgs localnet reset (--yes | --dry-run) [--reset-wallet] [--verify-timeout-sec N]
```

## Deploy

```bash
lgs deploy [program-name] [--program-path PATH] [--json]
```

## The inner loop

```bash
lgs run [--profile NAME] [--reset | --no-reset] [--post-deploy <cmd>...] [--no-post-deploy] [--watch] [--watch-debounce-ms MS] [--localnet-timeout N]
```

See [configuration.md](https://github.com/logos-co/scaffold/blob/v0.6.0/docs/configuration.md) for `[run]` profiles, post-deploy
hooks, and watch mode.

## Wallet

```bash
lgs wallet list [--long] [--json]
lgs wallet topup [<address> | --address <address-ref>] [--dry-run] [--json]
lgs wallet default set <address-ref>
lgs wallet default set --address <address-ref>
lgs wallet -- <wallet-command...>
```

## Pass through to `spel`

```bash
lgs spel -- <spel-command...>
```

## Test nodes

Isolated, short-lived sequencer instances for integration tests. Unlike
`localnet` (one long-lived developer sequencer per project on a fixed port),
each test node gets its own RPC port, config, database, log, and runtime
directory under `.scaffold/test-nodes/<id>`.

Lifecycle:

```bash
lgs test-node pins [--project DIR] [--lez-source URL|DIR] [--lez-ref REF] [--json]
lgs test-node prepare [--project DIR] [--cache-root DIR] [--lez-source URL|DIR] [--lez-ref REF] [--json]
lgs test-node doctor [--project DIR] [--json]
lgs test-node start [--project DIR] [--state DIR] [--port N] [--work-dir DIR] [--preserve-work-dir] [--timeout-sec N] [--block-create-timeout-ms MS] [--retry-pending-blocks-timeout-ms MS] [--json]
lgs test-node status --node <id|dir> [--json]
lgs test-node stop --node <id|dir> [--preserve-work-dir]
lgs test-node run [--project DIR] [--state DIR] [--timeout-sec N] [--block-create-timeout-ms MS] [--retry-pending-blocks-timeout-ms MS] [--serial | --parallel N] -- <command...>
```

Transactions:

```bash
lgs test-node tx submit --url URL --file PATH [--encoding borsh-base64|borsh] [--json]
lgs test-node tx wait --url URL --hash HASH [--after-block N] [--timeout-sec N] [--json]
lgs test-node tx submit-and-wait --url URL --file PATH [--encoding borsh-base64|borsh] [--timeout-sec N] [--json]
```

Blocks and clock:

```bash
lgs test-node blocks head --url URL [--json]
lgs test-node blocks range --url URL --from N --to N [--json]
lgs test-node blocks wait --url URL --after N [--count N] [--timeout-sec N] [--json]
lgs test-node clock read --url URL [--json]
lgs test-node clock wait-stable --url URL [--samples N] [--timeout-sec N] [--json]
```

Account and proof reads:

```bash
lgs test-node account get --url URL --account-id ID [--at-block N] [--json]
lgs test-node account batch-get --url URL --account-id ID... [--at-block N] [--json]
lgs test-node proof get --url URL --commitment HEX|BASE58 [--at-block N] [--json]
lgs test-node snapshot accounts --url URL --account-id ID... --output PATH [--json]
```

State snapshots and seeding:

```bash
lgs test-node state schema [--project DIR] [--json]
lgs test-node state seed [--project DIR] --input PATH [--output DIR] [--json]
```

The same surface is available in Rust via
`logos_scaffold::api::testnode::{TestNode, TestNodeConfig}`.

## Basecamp

```bash
lgs basecamp setup
lgs basecamp modules [--path PATH]... [--flake REF]... [--show]
lgs basecamp install [--print-output]
lgs basecamp launch <profile> [--log-file[=PATH]]
lgs basecamp develop <module> [--dev-shell ATTR]
lgs basecamp build [--variant lgx|lgx-portable|all] [--module NAME]
lgs basecamp build-portable [--module NAME]
lgs basecamp run <module> [--host standalone]
lgs basecamp paths <profile> [--json]
lgs basecamp doctor [--json]
lgs basecamp docs
```

Project contract for modules: [basecamp-module-requirements.md](https://github.com/logos-co/scaffold/blob/v0.6.0/docs/basecamp-module-requirements.md).

## Dashboard

```bash
lgs tui
```

## Diagnostics

```bash
lgs doctor [--json]
lgs report [--out PATH] [--tail N]
lgs completions install [--shell bash|zsh|fish] [--dry-run]
lgs completions <bash|zsh|fish>
lgs help [COMMAND]...   # same text as `[COMMAND]... --help`
```

## Command semantics

- `create` and `new` are aliases.
- `new` / `create` take `--template default` (the bare LEZ template, also the default) or `--template spel`. The default template is LEZ's own `examples/program_deployment` at the pinned LEZ, plus a scaffold overlay (a standalone workspace `Cargo.toml`, `rust-toolchain.toml`, `README.md`); `--template spel` runs the pinned `spel init`.
- `init` writes `scaffold.toml` (schema v0.3.0) with defaults into the current directory so an existing project can use the scaffold workflow. It creates `.scaffold/{state,logs}` and appends `.scaffold` to `.gitignore`. When `scaffold.toml` is at the previous schema (v0.2.0, written by scaffold 0.4/0.5), `init` migrates it in place via `toml_edit`, so comments, key ordering, and unrelated sections survive: every `[repos.*]` pin on scaffold's default source moves to this release's stack (LEZ `v0.4.1`, spel `v0.8.1`, basecamp `0.4.2` and its `lgpm`), a scaffold-captured `[modules.delivery_module]` flake moves to the current default, and `[circuits]`, `[framework].version` and `[framework.idl]` are dropped. Pins on another source (a fork) are left alone, with a hint. Older schemas are refused with a pointer to scaffold 0.5.x, and a `framework.kind = "lez-framework"` file with a porting hint. Migrations write a `scaffold.toml.bak` next to the original by default (skip with `--no-backup`); preview either form with `--dry-run`. Already-current configs succeed, leave `scaffold.toml` unchanged, and refresh the shipped AI skills. Run `setup` next after a fresh init or migration.
- `setup` syncs LEZ and `spel` to their pinned commits (read from `[repos.lez]` / `[repos.spel]`), builds LEZ's standalone `sequencer_service` and `wallet` in one cargo invocation (`--features sequencer_service/standalone`: the sequencer's Logos Blockchain client is a mock, so no blockchain node is needed) and the `spel` CLI, and prepares the project wallet: it writes `.scaffold/wallet/wallet_config.json` pointed at `[localnet].port`, imports the localnet's genesis-funded dev account (the source `wallet topup` transfers from), and, when no default is set, creates a fresh public account labelled `default` and records it in `.scaffold/state/wallet.state`. None of that needs a running sequencer. The wallet storage password is `LOGOS_SCAFFOLD_WALLET_PASSWORD`, default empty (an unencrypted local dev wallet; see [SECURITY.md](https://github.com/logos-co/scaffold/blob/v0.6.0/SECURITY.md)). All binaries are project-local and are not installed to PATH — use `lgs wallet ...` / `lgs spel -- ...` to interact with them. By default `[repos.lez].path` / `[repos.spel].path` are empty in `scaffold.toml`; the on-disk location is resolved at runtime from `<cache_root>/repos/<name>/<pin>` (`<pin>-src-<hash>` when `[repos.<name>].source` is not scaffold's default, e.g. after `create --lez-path`, so projects on the same pin but different sources never share a checkout; `basecamp setup` keys `repos/basecamp/` the same way, and `test-node` resolves a `--lez-path` source to that same cache copy), so the file is portable across machines and CI. `--vendor-deps` projects keep relative `.scaffold/repos/{lez,spel}` literals; an explicit absolute `path` set in `scaffold.toml` is honored as-is.
- `build [project-path]` runs `setup` and then `cargo build --workspace`. When the project has a `methods/Cargo.toml`, it then builds the risc0 guest programs using the strategy in `[build].guest` — `docker` (default) with the pinned `risczero/risc0-guest-builder` container for a reproducible ELF, or `local` with the host toolchain. `--guest <local|docker>` overrides the config for one run. Spel projects (`framework.kind = "spel"`) ignore `[build].guest`: they always build the guest in Docker through `make build` (`cargo risczero build`) and then regenerate the IDL (`make idl`), and `--guest local` prints a note saying so instead of switching to the host toolchain. Guest artefacts from the mode that did *not* run are removed, so the last `build` is unambiguously what `deploy` ships.
- `deploy [program-name]` deploys one or all guest programs discovered in `methods/guest/src/bin/*.rs` (`guest/src/bin/*.rs` in spel projects) using prebuilt `.bin` artifacts. Artefacts from a deterministic build outrank host-toolchain ones (`.../release/`), which outrank debug builds. Only the deterministic output scaffold itself writes earns that top rank — `target/riscv-guest-docker/.../docker/` in default projects, `guest/target/.../docker/` in spel projects — so a `docker/` leftover elsewhere cannot shadow a fresh `build`; `deploy` names any it ignores in a `note:` on stderr. Each program goes on chain through the vendored `spel deploy <binary> --fee-payer <default account>`, which creates the `program_loader` header and segment accounts, uploads the program, and checks the header landed (spel projects also get the address in `spel.toml`). `deploy` prints `program_id: <address>` — the program's on-chain address, its header account — and records it in `.scaffold/state/deployments.json`. A deploy is paid by the project default account, so it needs funds (`wallet topup`). Use `--json` for machine-readable output: `{"deploys":[…]}` with one entry per attempted program, `--program-path` included (see FURPS R12 for the field contract).
- `build idl [project-path]` regenerates a SPEL project's IDL by running `make idl` with the vendored `spel` (`spel generate-idl`, IDL v2 from the program's core crate). Other projects have no IDL, and the command says so.
- `localnet start` sets up the project's sequencer home at `.scaffold/localnet/home` on first use (`sequencer_service setup`, from LEZ's `networks/local.json` with 2 s blocks and gossip off), then runs `sequencer_service start` with its RPC on `127.0.0.1:<[localnet].port>` and waits until it is ready (`pid alive` + the port reachable), otherwise fails with diagnostics. The standalone sequencer re-executes every block it stored before it serves RPC (its mocked Bedrock never finalizes a snapshot), so a restart takes longer the older the chain: minutes for an hour-old chain at 2 s blocks. While it does, `start` says so and keeps waiting: `--timeout-sec` (default 20) bounds how long the sequencer may go without serving RPC *or logging*, not the whole start. `localnet reset` starts a fresh chain when the history is not worth the wait. The sequencer is daemonized via `setsid` so it survives shell/tmux session closure — closing the terminal or detaching a tmux session does not kill the localnet.
- `localnet status` distinguishes managed process, stale state, and foreign listeners.
- `localnet reset` stops the sequencer, deletes the sequencer home (config, keys, chain database) and `.scaffold/state/deployments.json`, restarts, and verifies blocks. Destructive: `--yes` is required unless `--dry-run` is passed (`--dry-run` prints the plan without changing anything). `--reset-wallet` also deletes the project wallet home and default-address state (irrecoverable).
- `test-node` manages isolated, short-lived sequencer instances for integration tests — unlike `localnet` (one long-lived developer sequencer per project on a fixed port), each test node gets its own RPC port, sequencer home (config, keys, database under `<work dir>/home`), log, and runtime directory under `.scaffold/test-nodes/<id>`. Test-node commands follow the **caller project's pins**: `pins` reports the LEZ source/ref, resolved commit, checkout location and ownership, and sequencer binary path that test-node commands will use — each value annotated with where it came from (CLI override → `scaffold.toml` → scaffold default). `prepare` resolves those pins, materialises the LEZ checkout, and builds the standalone sequencer (and wallet) for them; managed cache checkouts may be cloned/re-synced, while caller-provided checkouts (`[repos.lez].path`, or a local directory passed via `--lez-source`) are only validated — clean worktree at the requested commit, any origin URL form — and never reset or force-checked-out. `doctor` reports pin drift, missing/dirty/mismatched checkouts, missing binaries, and unsupported platforms as separate categorized checks. `start` spawns a node (`--port 0`/default picks a free port; `--state DIR` seeds the node from a caller-provided state directory; `--block-create-timeout-ms` / `--retry-pending-blocks-timeout-ms` override sequencer block timing in milliseconds, from 1 to 3,600,000) and prints connection details — machine-readable with `--json` (`rpc_url`, `pid`, `state_dir`, `config_path`, `log_path`, `genesis_block_id`, `block_height`). `status --node <id>` reports health and the served RPC URL. `stop --node <id>` terminates only that node and removes its runtime state unless `--preserve-work-dir` is passed. `run -- <cmd>` starts a node, waits for health, runs the command with `LGS_TEST_NODE_RPC_URL` / `LGS_TEST_NODE_PORT` / `LGS_TEST_NODE_STATE_DIR` (and friends) exported, forwards the command's exit status, and stops the node; `--serial` caps machine-wide node concurrency at one for low-resource CI, `--parallel N` at N. The same surface is available in Rust via `logos_scaffold::api::testnode::{TestNode, TestNodeConfig}`, with timing overrides through `BlockTimingOverrides` helper APIs. `tx submit` / `tx wait` / `tx submit-and-wait` give test harnesses definitive transaction outcomes: `submit` returns the tx hash or a structured stateless rejection; `submit-and-wait --json` prints exactly one terminal outcome object — `committed` (with the actual sequencer `block_id` and `timestamp`), `rejected` (`phase: stateless|stateful`, with reason or `observed_after_block_id`), `timeout` (`last_observed_block_id`), `transport_error`, or `wire_mismatch` — and exits non-zero for anything but `committed`. Stateful rejection follows an explicit observation rule (a configurable number of new blocks past the submission boundary without inclusion, confirmed by scanning the chain's blocks for the hash, since a node resumed from a database forgets `getTransaction` lookups), never a single sleep — a scan that meets a block it cannot fully parse (a privacy-preserving transaction) ends in `timeout`, not `rejected`; transport failures are never reported as business rejections. In Rust: `node.client().submit_and_wait(&TransactionBytes::borsh_base64(..)?, &WaitOptions::default())`. `blocks head|range|wait` expose deterministic block context for replay: per block they report the real sequencer `block_id` and `timestamp`, transaction count, and explicit classification — genesis (block 1 at timestamp 0, carrying the chain's setup transactions; there is no clock tick to replay), system-only (every other block ends with the fee and clock system transactions, so an empty block still advances the clock), and user transactions (those that declare a fee) — plus per-transaction hashes for public transactions. `clock read` returns the clock program's account (`/LEZ/ClockProgramAccount/0000000`) with its decoded `block_id`/`timestamp` state; `clock wait-stable` is a read barrier that requires consecutive identical samples (head + clock state) before returning, so tests comparing local expected state against an always-ticking sequencer get a consistent snapshot or a retryable timeout. In Rust: `client.block_head()`, `client.blocks(BlockRange { from, to })`, `client.wait_blocks(after, count, timeout)`, `client.clock_snapshot(ClockReadMode::Stable { samples, timeout })`. `account get` / `account batch-get` / `proof get` give parity assertions stable, block-scoped state reads: every read reports the `block_id` it was performed at (head verified identical before and after, retried when a clock block landed mid-read, structured retryable error when the head keeps advancing); `batch-get` reads all accounts at ONE consistent boundary. Account values distinguish `present` (with a lossless base64 encoding plus the decoded nonce, native-token balance and every actor state by program), `missing` (never written), and `decode_error` (raw payload preserved); proof reads distinguish a missing commitment (`proof: null`), an invalid commitment (local error before any RPC), and transport failures. `snapshot accounts` writes a block-consistent JSON snapshot for later comparison. In Rust: `client.account(id, ReadAt::Latest)`, `client.accounts(&ids, ReadAt::Block(n))`, `client.proof(commitment, ReadAt::Latest)`. `state schema|seed` support caller-provided state: `schema` identifies the exact snapshot formats the project's pins accept; `seed` validates a snapshot and produces a state directory for `test-node start --state`. Two inputs are accepted. An `lgs-state-snapshot/2` JSON seeds genesis: each public account by its initial signing key (`key`, 33-byte hex as `wallet account get --keys` prints it — LEZ derives a public account id from that key, and genesis cannot credit an id it cannot verify) and balance, each private account by address and balance; the network config's own supply actions are dropped, so the node starts with exactly those balances — plus LEZ's built-in initial state, which is always present and funds its two test accounts (the localnet dev funder among them) whatever the genesis says. A directory holding a stopped node's sequencer home (start one with `--preserve-work-dir` and pass its work dir) is copied verbatim, and the node resumes from it exactly, data and nonces included. Validation distinguishes format mismatch, storage-schema mismatch (any field other than balance), LEZ pin mismatch, and account decode errors, and the output reports the LEZ commit, state format version, and account counts. In Rust: `StateSchema::for_project`, `StateSnapshot::from_file/new`, `api::testnode::seed_state(&project, input, output)`.
- `wallet list` shows known wallet accounts (`wallet account list`).
- `wallet topup` transfers native tokens to the destination from the localnet's genesis-funded dev account (`wallet auth-transfer send --from Public/<dev account> --to <address> --amount 10000000000`), importing the dev account's key first if the wallet lacks it. LEZ 0.4 has no faucet. If address is omitted, scaffold uses project default wallet from `.scaffold/state/wallet.state`.
- `wallet default set` stores a project-scoped default wallet address in `.scaffold/state/wallet.state`.
- `wallet -- ...` forwards raw wallet CLI arguments to the project-local wallet binary while preserving project wallet environment.
- `run` combines build (which chains `setup`, and in a SPEL project IDL generation), localnet start, wallet topup, and deploy into a single command — the inner loop for day-to-day development. It works with no configuration. If a `[run]` section with `post_deploy` is present in `scaffold.toml`, each hook is executed after deploy via `sh -c` (cwd = project root) with `SEQUENCER_URL`, `LEE_WALLET_HOME_DIR`, `LEE_WALLET_PASSWORD`, `SCAFFOLD_PROJECT_ROOT`, `SCAFFOLD_TOPUP_SKIPPED`, and `SCAFFOLD_DEPLOY_SKIPPED` env vars; when the project has exactly one deployable program, `SCAFFOLD_PROGRAM_ID` (its deployed address) and `SCAFFOLD_GUEST_BIN` are also set. If a localnet is already running it is reused; otherwise it is started, and deploy is skipped when the guest binaries + IDL + config and the sequencer instance are unchanged. `--profile NAME` selects a named pipeline from `[run.profiles.<name>]`; `--reset` wipes sequencer state + wallet and re-seeds before the run (`--no-reset` overrides a config-set default); `--post-deploy <cmd>` (repeatable) overrides the configured hooks and `--no-post-deploy` skips them entirely; `--watch` re-runs the pipeline on file changes. `run` covers the deploy loop only — it does not run `wallet -- check-health` or any `basecamp` command.
- `spel -- ...` forwards raw spel CLI arguments to the project-vendored `spel` binary so any spel subcommand (`send`, `inspect`, `tx`, `upgrade`, `generate-idl`, …) runs against the project's pinned version without a global install. Like `wallet -- ...`, it always points spel at the project wallet (`[wallet].home_dir`, exported as `LEE_WALLET_HOME_DIR`, with the wallet password as `LEE_WALLET_PASSWORD`), overriding any value exported in the shell; to drive spel against another wallet, run the vendored binary directly.
- `basecamp setup` pins basecamp + `lgpm` (read from `[repos.basecamp]` / `[repos.lgpm]` — both `build = "nix-flake"`), builds both (logged to `.scaffold/logs/<timestamp>-setup-*.log`), and seeds per-profile XDG directories for `alice` and `bob` under `.scaffold/basecamp/profiles/`. The two pins move as a set: scaffold's default `lgpm` rev is the one the pinned basecamp release locks, because that same package-manager library is what the app uses to read the modules `lgpm` installed. Scaffold supports basecamp 0.4.2 only; the defaults are that release's set. A project made by an earlier scaffold moves onto it through `init` (see above); `basecamp setup` builds whatever `scaffold.toml` pins. A commit pin that is already built is reused rather than re-evaluated, so a second `setup` does not pay the basecamp flake's multi-GB evaluation again. `[basecamp].port_base` and `port_stride` are reserved: scaffold still accepts and preserves them, but nothing reads them, and `init` does not write them.
- `basecamp modules` is the sole writer of the captured module set, which lives in top-level `[modules.<name>]` sections (each with `flake` and `role = "project" | "dependency"`). Modules aren't basecamp's property — they're the project's Logos modules, which basecamp happens to be one consumer of. Zero-arg runs auto-discovery: walks project flakes (root `.#lgx` first, else immediate sub-flakes), derives a `module_name` per source (from `metadata.json.name` for local paths; heuristic from the github repo slug for remote refs, with a one-line assumption note you can correct in `scaffold.toml`), then resolves each declared dep name (plain names and 0.3.0's `{name, version, signer}` objects, from `dependencies` and `optional_dependencies`) by: (1) already keyed in `[modules]`, (2) the list of modules basecamp bundles itself, (3) the source's own `flake.lock`, (4) scaffold-default pin. Unresolved required deps **fail fast** — no silent skip; an unresolved optional dep is skipped with a note. `--flake <ref>` / `--path <file>` capture explicit project sources; `--show` prints the current set without mutating. Re-runs are idempotent: existing `[modules]` entries are preserved so hand-edits survive. Project contract: see [docs/basecamp-module-requirements.md](https://github.com/logos-co/scaffold/blob/v0.6.0/docs/basecamp-module-requirements.md).
- `basecamp install` is pure replay: builds every captured source (dependencies first, then project modules — fail-fast on a broken companion pin) and installs them into both `alice` and `bob` via `lgpm`. No source-set flags. If the state is empty on first call it transparently invokes `basecamp modules` in auto-discover mode, prints what was captured, and proceeds. Each nix build logs to `.scaffold/logs/<timestamp>-install.log` with a one-line progress status (duration on both success and failure); `--print-output` (or `LOGOS_SCAFFOLD_PRINT_OUTPUT=1`) opts back into streaming nix output directly for CI.
- `basecamp launch <profile>` scrubs the profile's data/cache under `.scaffold/basecamp/profiles/<profile>/`, replays captured modules, and execs `basecamp` with the profile's XDG environment, a per-profile `HOME` (`<profile>/home`, kept across launches so modules that store identity under `$HOME` stay distinct per profile and out of the developer's real home), plus an absolute `LOGOS_USER_DIR` (basecamp resolves its data tree from that; on macOS it ignores `XDG_DATA_HOME`, so without it every profile would share one tree). `TMPDIR` and `XDG_RUNTIME_DIR` point at a private per-profile runtime dir, so a bare `WAYLAND_DISPLAY` such as `wayland-0` is rewritten to the absolute socket path under the caller's own `XDG_RUNTIME_DIR`; without that, basecamp could not reach the Wayland compositor. The scrub also discards the profile's `module_data/` and basecamp's own `logs/`, both of which live under that root. `--log-file` tees basecamp's output to `.scaffold/basecamp/profiles/<profile>/basecamp.log`, or to `--log-file=PATH`. Before exec, prints a one-line variant-check summary of installed modules so the freeze-on-first-click case (upstream manifest variant mismatch) is visible. The scrub is scoped to the project's own profiles directory and is the whole point of the command — clean-slate semantics on every launch. Custom launch env is declarative via `scaffold.toml`: `[basecamp.env]` sets plain vars on every profile, `[basecamp.env_append]` `:`-joins path lists (e.g. `QT_PLUGIN_PATH`, `LD_LIBRARY_PATH`) onto the value `lgs` inherited so basecamp's own paths aren't clobbered, and `[basecamp.profiles.<name>.env]` sets per-profile vars that win over the global `[basecamp.env]` (e.g. distinct `LOGOS_STORAGE_API_PORT` for `alice` vs `bob`). `launch` assigns no module ports itself, so this per-profile env is how two profiles running a port-binding module avoid a collision.
- `basecamp develop <module>` resolves the module's flake from `[modules.<module>]`, strips its `#lgx` output fragment, and execs `nix develop <flake>` from the project root — so an in-shell `lgs` resolves this project via its normal cwd-upward search (the dev shell starts in the project root). It also exports `SCAFFOLD_PROJECT_ROOT` / `LOGOS_PROFILE` as context for scripts in the shell (project discovery itself doesn't read them). `--dev-shell <attr>` selects a non-default dev shell (`nix develop <flake>#<attr>`). An unknown module name fails fast with the captured-module list before any `nix` invocation. This is the verb-set-symmetry wrapper so contributors stop reaching for raw `cd <module> && nix develop`.
- `basecamp build-portable` rebuilds every `role = "project"` entry in `[modules]` with attr-swapped `#lgx-portable` for hand-loading into a basecamp AppImage. Sources come from scaffold.toml (managed via `basecamp modules`); `--module NAME` narrows the run to one of them. `role = "dependency"` entries are intentionally skipped — the target AppImage provides its own release companion modules via its Package Manager catalog. Output is ordered topologically by `metadata.json` dependencies (leaves first, so basecamp's AppImage can resolve each module's deps before loading it), and symlinked into `.scaffold/basecamp/portable/` as `<NN>-<module_name>.lgx` so the AppImage's "install lgx" file picker has browsable, human-named files in the right order. The directory is wiped and recreated per run.
- `basecamp build` builds the project's `.lgx` artefacts without installing them. `--variant` picks `lgx`, `lgx-portable`, or `all` (the default); `--module NAME` restricts the build to one captured project module. `build-portable` is the alias for `build --variant lgx-portable`.
- `basecamp run <module>` runs a captured module standalone via `nix run <flake>`, without starting the project's basecamp profiles. A UI module built with `logos-module-builder` 0.4.0 opens in basecamp's standalone mode (`--module`) on `nix run`, from the flake its launcher reads in `LOGOS_BASECAMP` (basecamp `master` by default); `run` exports `LOGOS_BASECAMP` as the project's pinned basecamp (`git+<[repos.basecamp].source>?rev=<pin>`) unless it is already set, so `run` and `launch` use the same release. Like `install`, `build` and `develop`, it passes `--override-input <name> path:<sibling>` for each `path:../<sibling>` input that names another captured project module, so multi-flake projects resolve their siblings from the working tree.
- `basecamp paths <profile>` prints the resolved per-profile path manifest: XDG dirs, the per-profile `home` (exported as `HOME`), runtime dir, module and plugin dirs, and the log file. `--json` for machine-readable output.
- `basecamp docs` prints the embedded copy of [basecamp-module-requirements.md](https://github.com/logos-co/scaffold/blob/v0.6.0/docs/basecamp-module-requirements.md), so the project contract is available offline and at the pinned version.
- `basecamp doctor` emits a basecamp-specific health report: the resolved basecamp/`lgpm` pin set (warning when one of the pair is at scaffold's default and the other isn't — the two are read as one set), captured modules summary (each entry's flake ref, parsed tag/commit annotation for github refs, and any API headers already installed in alice's profile), manifest variant check per seeded profile (flags modules whose `main` is missing the current-platform `-dev` key — the freeze-on-first-click failure mode), dep-pin drift (captured `role = "dependency"` rev vs. scaffold default), and auto-discovery drift (project sources discoverable today but absent from the captured set). `--json` for machine-readable output.
- `tui` opens a terminal dashboard for the project: localnet state and block height, the default wallet, each guest program with the build `deploy` would ship (`docker`, `release` or `debug`) and whether the last `run` deployed exactly that build to the running localnet, plus an Output pane. Each key runs the matching command as a child `lgs` process in the project root and streams its output into the pane: `r` `run`, `w` `run --watch`, `b` `build`, `d` `deploy <selected program>`, `s` `localnet start` (or `stop` when scaffold's sequencer is running), `R` `localnet reset --yes` (after a y/n confirmation; the wallet is kept), `t` `wallet topup`, `c` `doctor`. One job runs at a time; `x` stops it and everything it started, except a localnet, which keeps running after the dashboard exits, as it does after `localnet start`. `l` switches the pane to the tail of `.scaffold/logs/sequencer.log`. It opens on a large Logos λ, shown until the first status read (at least about a second and a half, at most three); any key skips it. On terminals of at least 120×30 a small λ sits in the top-right corner and spins while a job runs. It refuses to start without an interactive terminal; scripts and agents use the commands it wraps.
- `doctor` prints actionable checks and next steps; `--json` is for CI/machine parsing.
- `report` creates a `.tar.gz` diagnostics bundle for GitHub issues using strict allowlist collection with redaction and explicit skip reporting.
- Tab completion needs no command: an interactive run of `lgs` (stdin and stderr are terminals, `CI` unset) installs the completion script for the shell in `$SHELL` (bash, zsh or fish) into a directory **under `$HOME`** that the shell already loads completions from — bash-completion's user directory (`${BASH_COMPLETION_USER_DIR:-${XDG_DATA_HOME:-~/.local/share}/bash-completion}/completions`), `~/.config/fish/completions/`, oh-my-zsh's `completions/`, or a writable zsh `fpath` directory under `$HOME` — and prints one line saying so. It never writes outside `$HOME` (not even as root, where system directories are writable), never touches an rc file, never overwrites a file it did not write, and checks writability without creating files. `-q` / `LOGOS_SCAFFOLD_QUIET=1` keeps it silent; `LOGOS_SCAFFOLD_NO_AUTO_COMPLETIONS=1` turns it off. Scripts carry the scaffold version; a record in `~/.cache/logos-scaffold/completions-<shell>` names the installed files, so a run costs one small file read (no `zsh` subprocess) and the files are rewritten after an upgrade — including files `completions install` put elsewhere. When the shell has no automatic place, `lgs` prints a one-time hint. `completions install [--shell S] [--dry-run]` installs on demand: where there is no automatic place it may use a shared directory the shell loads (Homebrew's `share/zsh/site-functions`), else appends one marked block (`# >>> logos-scaffold completions >>>`) to `~/.zshrc` (`fpath=(~/.zfunc $fpath)` + `compinit`, script in `~/.zfunc/_lgs`) or `~/.bashrc` (sources the script when bash-completion is not installed); it prints the paths, and re-running it changes nothing. `completions <bash|zsh|fish>` prints the script to stdout (fish: one script per name — install with `completions install`, since fish loads completions per command). Every script completes both `lgs` and `logos-scaffold`.
- Wallet-facing commands take the project wallet's storage password from `LOGOS_SCAFFOLD_WALLET_PASSWORD` (default: empty, an unencrypted local dev wallet) and pass it to the wallet as `LEE_WALLET_PASSWORD`, so no command ever prompts.
