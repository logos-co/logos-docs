---
title: Build a Logos Core module that interacts with an ERC-20 smart contract
doc_type: procedure
user_type: developer
product: core
topics: core
steps_layout: sectioned
authors: kashepavadan
owner: logos
doc_version: 1
slug: build-logos-core-module-that-interacts-with-erc20-smart-contract
sidebar_position: 6
---

# Build a Logos Core module that interacts with an ERC-20 smart contract

#### Write a Rust Logos Core module that reads an ERC-20 balance and sends a token transfer that a person approves, without ever handling a private key.

:::tip[Version]
This document is accurate for **Testnet v0.4.0**.
:::

Any Logos Basecamp app or Logos Core service that works with Ethereum or another EVM chain needs to read on-chain state and send transactions. The Logos EVM [modules](../../get-started/glossary.md#module) do this for every app on the device, so your own module doesn't bundle an RPC client, a nonce tracker or a key vault. This procedure builds `erc20_hello`, a [core module](../../get-started/glossary.md#core-module) of about 200 lines of Rust that lists an imported account, reads `balanceOf` from a deployed ERC-20 contract, and sends a `transfer` that a person approves, all on a local Anvil chain. Use it as a starting point for any module that calls EVM smart contracts.

`erc20_hello` calls three shared modules:

- `eth_rpc_module`: the device-wide chain registry and JSON-RPC client. It runs the contract read.
- `signer_manager_module`: the list of accounts across software vaults (`keystore_module`) and hardware signers, and the queue of signing requests waiting for a person to approve them.
- `tx_sender_module`: the one transaction sender on the device. It prices a transaction through `fee_module`, reserves its nonce, asks `signer_manager_module` for approval, broadcasts it and tracks its receipt.

Your module never sees a private key, a seed phrase or a vault password. Keys stay in `keystore_module` as scrypt-encrypted vaults, or on a Keycard. Only a configured custodian module can create or import accounts, and only a configured approver module can show a signing request to a person and approve it. In this procedure, those are the headless `evm_keystore_cli` and `evm_signer_cli`. In Logos Basecamp, they are the Keystore and Signer apps.

:::info[Prerequisites]

- A supported OS:
   - Linux: Ubuntu 22.04+
   - macOS: 14+
- 4 GB RAM and 10 GB of free disk space for the first Nix build
- Familiarity with building a core module. See [Build and run a Logos core module](./build-and-run-a-logos-core-module.md).
- **Nix** with flakes enabled.
   - Install from [nixos.org](https://nixos.org/download.html), then enable flakes:

   ```bash
   mkdir -p ~/.config/nix
   echo 'experimental-features = nix-command flakes' >> ~/.config/nix/nix.conf
   ```

- [`logosctl`](https://github.com/logos-co/logos-logoscore-cli/releases/tag/0.4.0) installed.
   - Install it by running `curl -fsSL https://raw.githubusercontent.com/logos-co/logos-docs/main/resources/scripts/install-logosctl.sh | sudo sh`
   - To install it for your user only, run the same command without `sudo`. On Linux, the script then installs `logosctl` into `~/.local/bin` and says so if that directory is not on your `PATH`.
- [Foundry](https://getfoundry.sh/) 1.0 or later, for `anvil`, `cast` and `forge`.
- Git and Python 3. Python extracts fields from JSON output in Step 6.
:::

## What to expect

- You can build a Rust core module that sends an ERC-20 transfer through `tx_sender_module` and gets it approved, broadcast and confirmed.
- You can read state from a deployed smart contract through `eth_rpc_module`, with the module reporting how each answer was obtained.
- You can run the whole flow headlessly with `logosctl` against a local Anvil chain, and hand approval to the Basecamp Signer app later.

## Step 1: Scaffold and configure `erc20_hello`

Scaffold a Rust core module from the `logos-module-builder` template, rename it, and declare the three EVM modules as dependencies.

1. Create a working directory and initialise the module from the `#rust` template:

   ```bash
   mkdir -p evm-erc20-walkthrough/logos-erc20-hello
   cd evm-erc20-walkthrough/logos-erc20-hello
   nix flake init -t 'github:logos-co/logos-module-builder/0.4.0#rust'
   ```

   The template writes `CMakeLists.txt`, `flake.nix`, `metadata.json` and `rust-lib/`, with a `Cargo.lock` that already includes `serde_json` and the `logos-rust-sdk` that the builder provides.

1. Rename the Rust package from `minimal_rust` to `erc20_hello` in both `Cargo.toml` and `Cargo.lock`, so the lockfile stays valid without being resolved again:

   ```bash
   python3 - <<'PY'
   for path in ("rust-lib/Cargo.toml", "rust-lib/Cargo.lock"):
       text = open(path).read().replace('name = "minimal_rust"', 'name = "erc20_hello"')
       open(path, "w").write(text)
   PY
   ```

1. Replace `metadata.json` with the following. It declares the three EVM modules as dependencies and sets `"concurrency": "multi"`, so one slow RPC call doesn't hold up the module's other methods:

   ```json
   {
     "name": "erc20_hello",
     "display_name": "ERC-20 Hello",
     "version": "0.1.0",
     "type": "core",
     "interface": "cdylib",
     "concurrency": "multi",
     "category": "wallet",
     "description": "Minimal EVM wallet consumer: list accounts, read ERC-20 balanceOf, and send an approved ERC-20 transfer.",
     "author": "Logos Developer",
     "main": "erc20_hello_plugin",
     "dependencies": [
       { "name": "eth_rpc_module", "version": "~0.2.0" },
       { "name": "signer_manager_module", "version": "~0.2.0" },
       { "name": "tx_sender_module", "version": "~0.2.0" }
     ],
     "codegen": {
       "rust": { "crate": "rust-lib", "trait": "Erc20HelloModule" }
     },
     "nix": {
       "packages": { "build": [], "runtime": [] },
       "external_libraries": [],
       "cmake": {
         "find_packages": [],
         "extra_sources": [],
         "extra_include_dirs": [],
         "extra_link_libraries": []
       }
     }
   }
   ```

1. Replace `flake.nix` with the following. Each dependency's input name matches its `name` in `metadata.json`, and each is pinned to the commit of its latest release:

   ```nix
   {
     description = "erc20_hello: a minimal Logos EVM consumer module";

     inputs = {
       logos-module-builder.url = "github:logos-co/logos-module-builder/0.4.0";

       # eth_rpc_module 0.2.1
       eth_rpc_module = {
         url = "github:logos-co/logos-evm-eth-rpc-module/46ff432dbd639350a9b5354f9aa88f133f113a66";
         inputs.logos-module-builder.follows = "logos-module-builder";
       };
       # signer_manager_module 0.2.2
       signer_manager_module = {
         url = "github:logos-co/logos-signer-manager-module/8ed1bd953ef41e16d28b247d8c9e673267d79412";
         inputs.logos-module-builder.follows = "logos-module-builder";
       };
       # tx_sender_module 0.2.1
       tx_sender_module = {
         url = "github:logos-co/logos-evm-tx-sender-module/37629bbee2f5c27e3475807493df5fe23ec04193";
         inputs.logos-module-builder.follows = "logos-module-builder";
         inputs.eth_rpc_module.follows = "eth_rpc_module";
         inputs.signer_manager_module.follows = "signer_manager_module";
       };
     };

     outputs = inputs@{ logos-module-builder, ... }:
       logos-module-builder.lib.mkLogosModule {
         src = ./.;
         configFile = ./metadata.json;
         flakeInputs = inputs;
       };
   }
   ```

   - The builder only takes each dependency's interface from these inputs, to generate typed clients for it. It doesn't bundle the dependencies into your package.

## Step 2: Implement and build `erc20_hello`

In a Rust module, the `Erc20HelloModule` trait is the module's public API. From the dependencies in `metadata.json`, the builder generates typed clients for the other modules: `modules().eth_rpc_module`, `modules().signer_manager_module` and `modules().tx_sender_module`.

1. Replace `rust-lib/src/lib.rs` with the following implementation:

   ```rust
   //! `erc20_hello`: a minimal consumer of the Logos EVM wallet modules.
   //!
   //! Holds no private keys, tracks no nonces, and opens no raw sockets:
   //! - `signer_manager_module` supplies enrolled EVM accounts across software and hardware signers.
   //! - `eth_rpc_module` executes read-only `eth_call` requests (`balanceOf(address)`).
   //! - `tx_sender_module` prices, reserves nonces, requests human approval, broadcasts, and confirms
   //!   unsigned call bundles (`transfer(address,uint256)`).

   use std::time::Duration;
   use serde_json::{json, Value};

   const RPC_TIMEOUT: Duration = Duration::from_secs(15);
   const SEND_TIMEOUT: Duration = Duration::from_secs(20);

   pub trait Erc20HelloModule: Send + Sync + 'static {
       /// List EVM accounts enrolled across all configured signers.
       fn list_accounts(&self) -> String;

       /// Read `balanceOf(owner)` (base units, decimal string) from an ERC-20 contract on `chain_id`.
       fn balance_of(&self, chain_id: i64, token: String, owner: String) -> String;

       /// Preview gas limit, fee ceiling, and next nonce without reserving a nonce or asking to sign.
       /// `request_json`: `{ "chainId": 31337, "token": "0x...", "from": "0x...", "to": "0x...", "amount": "1000" }`
       fn prepare_transfer(&self, request_json: String) -> String;

       /// Submit an ERC-20 transfer for human approval. Returns `{ ok, pending: true, requestId, handle }`.
       fn transfer(&self, request_json: String) -> String;

       /// Advance a pending transfer: collects the signature after approval and broadcasts once.
       fn transfer_status(&self, request_id: String) -> String;

       /// Re-read the transaction receipt on-chain and settle the local history row in `tx_sender_module`.
       fn confirm_transfer(&self, from: String, tx_hash: String) -> String;

       fn on_context_ready(&self, _ctx: &RustModuleContext) {}
   }

   include!(concat!(env!("CARGO_MANIFEST_DIR"), "/generated/provider_gen.rs"));

   #[derive(Default)]
   struct Erc20Hello;

   fn err(msg: impl Into<String>) -> String {
       json!({ "ok": false, "error": msg.into() }).to_string()
   }

   /// Validate a 20-byte `0x`-prefixed hex address and return its 40-char lowercase hex body.
   fn parse_address(label: &str, raw: &str) -> Result<String, String> {
       let trimmed = raw.trim();
       let hex = trimmed
           .strip_prefix("0x")
           .or_else(|| trimmed.strip_prefix("0X"))
           .ok_or_else(|| format!("{label} must start with 0x"))?;
       if hex.len() != 40 || !hex.chars().all(|c| c.is_ascii_hexdigit()) {
           return Err(format!("{label} must be a 20-byte hex address (got '{trimmed}')"));
       }
       Ok(hex.to_ascii_lowercase())
   }

   /// Parse a positive base-unit integer string (fits up to 3.4e38 base units).
   fn parse_amount(raw: &str) -> Result<u128, String> {
       let amount: u128 = raw
           .trim()
           .parse()
           .map_err(|_| format!("amount '{raw}' is not a non-negative integer in base units"))?;
       if amount == 0 {
           return Err("amount must be greater than zero".to_string());
       }
       Ok(amount)
   }

   /// Decode a 32-byte ABI `uint256` return word (`0x` + 64 hex chars) into `u128`.
   fn decode_uint256(result_hex: &str) -> Result<u128, String> {
       let hex = result_hex
           .trim()
           .strip_prefix("0x")
           .or_else(|| result_hex.trim().strip_prefix("0X"))
           .unwrap_or(result_hex.trim());
       if hex.is_empty() {
           return Err("empty eth_call return (no contract code at token address)".to_string());
       }
       if hex.len() != 64 || !hex.chars().all(|c| c.is_ascii_hexdigit()) {
           return Err(format!("unexpected ABI uint256 return: {result_hex}"));
       }
       if hex[..32].chars().any(|c| c != '0') {
           return Err("uint256 balance exceeds u128".to_string());
       }
       u128::from_str_radix(&hex[32..], 16).map_err(|e| e.to_string())
   }

   /// Build a single-call `tx_sender_module` bundle for `transfer(address,uint256)`.
   fn build_transfer_bundle(request_json: &str, with_purpose: bool) -> Result<String, String> {
       let v: Value = serde_json::from_str(request_json)
           .map_err(|e| format!("invalid transfer JSON: {e}"))?;
       let chain_id = v["chainId"]
           .as_i64()
           .filter(|&id| id > 0)
           .ok_or_else(|| "chainId must be a positive integer".to_string())?;
       let token_hex = parse_address("token", v["token"].as_str().unwrap_or_default())?;
       let from_hex = parse_address("from", v["from"].as_str().unwrap_or_default())?;
       let to_hex = parse_address("to", v["to"].as_str().unwrap_or_default())?;
       let amount_str = v["amount"]
           .as_str()
           .ok_or_else(|| "amount must be a decimal string in base units".to_string())?;
       let amount = parse_amount(amount_str)?;

       // keccak256("transfer(address,uint256)")[..4] == 0xa9059cbb, followed by two 32-byte words.
       let calldata = format!("0xa9059cbb{to_hex:0>64}{amount:064x}");
       let token = format!("0x{token_hex}");
       let from = format!("0x{from_hex}");
       let to = format!("0x{to_hex}");

       let mut bundle = json!({
           "chainId": chain_id,
           "from": from,
           "calls": [{
               "to": token,
               "value": "0x0",
               "data": calldata,
               "label": "Transfer ERC-20",
               "meta": {
                   "kind": "erc20",
                   "token": token,
                   "to": to,
                   "amount": amount.to_string()
               }
           }]
       });
       if with_purpose {
           bundle["purpose"] = json!(format!(
               "Transfer {amount} base units of {token} from {from} to {to}"
           ));
       }
       Ok(bundle.to_string())
   }

   impl Erc20HelloModule for Erc20Hello {
       fn list_accounts(&self) -> String {
           let raw = match modules().signer_manager_module.accounts_with_timeout(RPC_TIMEOUT) {
               Ok(r) => r,
               Err(e) => return err(format!("signer_manager_module: {e:?}")),
           };
           let v: Value = match serde_json::from_str(&raw) {
               Ok(v) => v,
               Err(e) => return err(format!("invalid signer_manager reply: {e}")),
           };
           if v["ok"] != true {
               return raw;
           }
           let evm_accounts: Vec<&Value> = v["accounts"]
               .as_array()
               .map(|rows| rows.iter().filter(|a| a["family"] == "evm").collect())
               .unwrap_or_default();
           json!({ "ok": true, "accounts": evm_accounts }).to_string()
       }

       fn balance_of(&self, chain_id: i64, token: String, owner: String) -> String {
           if chain_id <= 0 {
               return err("chain_id must be a positive integer");
           }
           let token_hex = match parse_address("token", &token) {
               Ok(h) => h,
               Err(e) => return err(e),
           };
           let owner_hex = match parse_address("owner", &owner) {
               Ok(h) => h,
               Err(e) => return err(e),
           };

           // keccak256("balanceOf(address)")[..4] == 0x70a08231, followed by one 32-byte address word.
           let call_json = json!({
               "to": format!("0x{token_hex}"),
               "data": format!("0x70a08231{owner_hex:0>64}")
           })
           .to_string();

           let raw = match modules()
               .eth_rpc_module
               .call_with_timeout(chain_id, &call_json, Some(10_000), RPC_TIMEOUT)
           {
               Ok(r) => r,
               Err(e) => return err(format!("eth_rpc_module: {e:?}")),
           };
           let v: Value = match serde_json::from_str(&raw) {
               Ok(v) => v,
               Err(e) => return err(format!("invalid eth_rpc reply: {e}")),
           };
           // Preserve structured refusals (such as `verified_blocked`) untouched.
           if v["ok"] != true {
               return raw;
           }
           let result_hex = v["result"].as_str().unwrap_or_default();
           match decode_uint256(result_hex) {
               Ok(balance) => json!({
                   "ok": true,
                   "chainId": chain_id,
                   "token": format!("0x{token_hex}"),
                   "owner": format!("0x{owner_hex}"),
                   "balance": balance.to_string(),
                   "route": v["route"]
               })
               .to_string(),
               Err(e) => err(e),
           }
       }

       fn prepare_transfer(&self, request_json: String) -> String {
           let bundle = match build_transfer_bundle(&request_json, false) {
               Ok(b) => b,
               Err(e) => return err(e),
           };
           match modules().tx_sender_module.prepare_with_timeout(&bundle, SEND_TIMEOUT) {
               Ok(reply) => reply,
               Err(e) => err(format!("tx_sender_module: {e:?}")),
           }
       }

       fn transfer(&self, request_json: String) -> String {
           let bundle = match build_transfer_bundle(&request_json, true) {
               Ok(b) => b,
               Err(e) => return err(e),
           };
           match modules().tx_sender_module.send_with_timeout(&bundle, SEND_TIMEOUT) {
               Ok(reply) => reply,
               Err(e) => err(format!("tx_sender_module: {e:?}")),
           }
       }

       fn transfer_status(&self, request_id: String) -> String {
           match modules()
               .tx_sender_module
               .send_status_with_timeout(request_id.trim(), SEND_TIMEOUT)
           {
               Ok(reply) => reply,
               Err(e) => err(format!("tx_sender_module: {e:?}")),
           }
       }

       fn confirm_transfer(&self, from: String, tx_hash: String) -> String {
           let from_hex = match parse_address("from", &from) {
               Ok(h) => h,
               Err(e) => return err(e),
           };
           match modules()
               .tx_sender_module
               .refresh_tx_status_with_timeout(&format!("0x{from_hex}"), tx_hash.trim(), RPC_TIMEOUT)
           {
               Ok(reply) => reply,
               Err(e) => err(format!("tx_sender_module: {e:?}")),
           }
       }
   }

   #[no_mangle]
   pub extern "Rust" fn logos_module_install() {
       install::<Erc20Hello>();
   }
   ```

   - Every method returns a JSON string with `"ok"`. Bad input, such as an address that isn't 20 bytes, returns `{"ok":false,"error":"..."}` without calling another module.
   - A refusal from `eth_rpc_module` is passed through unchanged, so callers still see its `code`, for example `verified_blocked`.
   - For contract calls with structs or tuples, add a crate such as `alloy-sol-types` to `rust-lib/Cargo.toml`. Then regenerate `Cargo.lock` against the builder's SDK, as the comment in `Cargo.toml` describes.

1. Track all files in Git, since Nix flakes only see tracked files, and build the portable [LGX](../../get-started/glossary.md#lgx) package:

   ```bash
   git init && git add -A
   nix build '.#lgx-portable' --out-link ../result-erc20-hello
   cd ..
   ```

   The first build downloads Qt 6, the Rust toolchain and the code generator, and can take 10 to 15 minutes. Later builds reuse the cache.

1. Check that the package was built:

   ```bash
   ls result-erc20-hello/
   ```

   Expected output:

   ```text
   logos-erc20_hello-module-lib.lgx
   ```

## Step 3: Install and load the modules

Start a local Ethereum chain and a `logosctl` daemon, then install the EVM modules from the [catalogue](../../get-started/glossary.md#catalogue) and `erc20_hello` from your build. Run every command from here on in the `evm-erc20-walkthrough/` directory.

This procedure uses its own `logosctl` session, `./session`, so that the role configuration in Step 4 doesn't change your default session.

1. Start Anvil in the background and check that it answers with chain ID `31337`:

   ```bash
   anvil --port 8545 > anvil.log 2>&1 &
   echo $! > anvil.pid
   cast chain-id --rpc-url http://127.0.0.1:8545
   ```

   Expected output:

   ```text
   31337
   ```

1. Start the `logosctl` daemon:

   ```bash
   logosctl --config-dir ./session daemon start --detach
   ```

1. Install `tx_sender_module` and the two headless operator modules from the catalogue. `logosctl` installs their dependencies with them:

   ```bash
   logosctl --config-dir ./session catalog refresh
   logosctl --config-dir ./session package install tx_sender_module evm_keystore_cli evm_signer_cli -y
   ```

   Expected output:

   ```text
   The following changes will be made (install):
     install    eth_rpc_module 0.2.1
     install    fee_module 0.2.1
     install    keystore_module 0.2.2
     install    signer_manager_module 0.2.2
     install    tx_sender_module 0.2.1
     install    evm_keystore_cli 0.2.1
     install    evm_signer_cli 0.2.2
     install    beacon_api_module 0.2.1 (optional, required by verified_proxy_module)
     install    verified_proxy_module 0.2.2 (optional)
     install    keycard_module 0.2.1 (optional)
     install    keycard_shell_module 0.2.1 (optional)
     install    token_list_module 0.2.1 (optional)
   ```

   - The optional modules add the light client (`verified_proxy_module` and `beacon_api_module`) and Keycard signing. This procedure doesn't use them. To leave them out, add `--no-optional`.

1. Install your `erc20_hello` package:

   ```bash
   logosctl --config-dir ./session package install --file ./result-erc20-hello/logos-erc20_hello-module-lib.lgx -y
   ```

1. Load `erc20_hello` and the two operator modules. `module load` also loads each module's dependencies:

   ```bash
   for m in erc20_hello evm_signer_cli evm_keystore_cli; do
     logosctl --config-dir ./session module load "$m"
   done
   ```

   Expected output (the dependencies are listed in any order):

   ```text
   Loaded module: erc20_hello (v0.1.0)
     Dependencies loaded: verified_proxy_module, signer_manager_module, beacon_api_module, keystore_module, eth_rpc_module, keycard_shell_module, fee_module, tx_sender_module, keycard_module
   Loaded module: evm_signer_cli (v0.2.2)
     Dependencies loaded: token_list_module
   Loaded module: evm_keystore_cli (v0.2.1)
   ```

   - Load `evm_signer_cli` before you call `transfer` in Step 6. A signing request that no approver claims is dropped after 60 seconds.

## Step 4: Configure the roles, the chain and an account

Name the modules allowed to manage accounts and approve signatures, point `eth_rpc_module` at Anvil, and import a test account.

1. Configure `keystore_module` and `signer_manager_module` so the headless operator modules hold the custodian and approver roles alongside the Basecamp apps:

   ```bash
   logosctl --config-dir ./session call keystore_module configure \
     '{"custodians":["evm_keystore_ui_backend","evm_keystore_cli"],"managers":["signer_manager_module"]}'

   logosctl --config-dir ./session call signer_manager_module configure \
     '{"approvers":["evm_signer_ui_backend","evm_signer_cli"],"custodians":["evm_keystore_ui_backend"],"signers":["keystore_module"]}'
   ```

   Expected output:

   ```json
   {"approvers":[],"custodians":["evm_keystore_ui_backend","evm_keystore_cli"],"managers":["signer_manager_module"],"ok":true}
   {"approvers":["evm_signer_ui_backend","evm_signer_cli"],"custodians":["evm_keystore_ui_backend"],"ok":true,"signers":["keystore_module"]}
   ```

   - `configure` replaces the whole configuration: a role that the JSON doesn't name is held by no module. Keep `evm_keystore_ui_backend` and `evm_signer_ui_backend`, the backends of the Basecamp Keystore and Signer apps, in the lists if the session is shared with Basecamp.
   - Until something calls `configure`, the defaults name the Basecamp apps. In Basecamp, you don't need to call it.
   - `"signers":["keystore_module"]` consults only the software keystore. Leave `signers` out to keep the default, which also consults `keycard_shell_module` and `keycard_module`.

1. Point chain `31337` at Anvil, and check the chain ID that the endpoint reports:

   ```bash
   logosctl --config-dir ./session call eth_rpc_module set_chain_config 31337 \
     '{"endpoint":"http://127.0.0.1:8545"}'

   logosctl --config-dir ./session call eth_rpc_module verify_chain_id 31337
   ```

   Expected output:

   ```json
   true
   {"chainId":31337,"ok":true,"route":"direct"}
   ```

   `eth_rpc_module` stores one configuration per chain ID for every app on the device. The fields of the `set_chain_config` JSON are listed in the table below. For the full API, see the [`eth_rpc_module` specification](https://github.com/logos-co/logos-evm-eth-rpc-module/blob/46ff432dbd639350a9b5354f9aa88f133f113a66/docs/specs.md).

   | Field | Description |
   |:---|:---|
   | `endpoint` | The JSON-RPC URL. Required. |
   | `proxy` | An outbound proxy, such as `socks5h://127.0.0.1:9050` for Tor. |
   | `proxyRequired` | If `true`, a request that can't go through `proxy` is refused rather than sent directly. |
   | `timeoutSecs` | The HTTP timeout for each phase of a request. Defaults to `8`. |
   | `verifiedProxyMode` | `"required"` sends reads through the `verified_proxy_module` light client and refuses rather than falling back to the endpoint. Defaults to `"off"`. Can't be combined with `proxyRequired: true`. |

   - `eth_rpc_module.init_defaults` adds Ethereum (`1`), Sepolia (`11155111`) and Hoodi (`560048`), each with a public `publicnode.com` endpoint. It doesn't replace an endpoint you have set.
   - Every answer carries a `route`. `direct` means `eth_rpc_module` sent the request itself. `verified` means the light client proved the answer against a verified block header. `proxied` means it went through the light client but wasn't proven, as for fee estimates and broadcasts.
   - The light client reads consensus-layer data from the Beacon API providers that `beacon_api_module` stores for each chain. See the [`beacon_api_module` specification](https://github.com/logos-co/logos-evm-beacon-api-module/blob/5914fdbb53622f6e1cee173d4ff01b9061fdb057/docs/specs.md).

1. Write a vault password to a file, and import the published Anvil test Account 0 through `evm_keystore_cli`. Passing the password as `@pw.txt` keeps it out of your shell history and process list:

   ```bash
   echo "tutorial-vault-pw" > pw.txt
   logosctl --config-dir ./session call evm_keystore_cli import_private_key \
     ac0974bec39a17e36ba4a6b4d238ff944bacb478cbed5efcae784d7bf4f2ff80 @pw.txt
   ```

   Expected output:

   ```json
   {"address":"0xf39Fd6e51aad88F6F4ce6aB8827279cffFb92266","ok":true}
   ```

   :::warning
   This private key is the publicly known Anvil Account 0 key. Never send funds to it on a public network.
   :::

1. Check that `erc20_hello` sees the account:

   ```bash
   logosctl --config-dir ./session call erc20_hello list_accounts
   ```

   Expected output:

   ```json
   {"accounts":[{"address":"0xf39Fd6e51aad88F6F4ce6aB8827279cffFb92266","available":true,"chain":null,"family":"evm","id":"0xf39Fd6e51aad88F6F4ce6aB8827279cffFb92266","key":"0xf39fd6e51aad88f6f4ce6ab8827279cfffb92266","label":null,"origin":{"devices":[{"id":"local","kind":"keystore","name":""}],"kind":"imported-key","path":"","phrase":null},"signer":"keystore_module"}],"ok":true}
   ```

## Step 5: Deploy an ERC-20 contract and read balances

Deploy a minimal ERC-20 token from Anvil Account 9, so that Account 0 stays at nonce `0`. Then mint 1000 tokens to Account 0 and read balances through `erc20_hello`.

1. Write `Token.sol`:

   ```bash
   cat > Token.sol <<'SOL'
   // SPDX-License-Identifier: MIT
   pragma solidity ^0.8.19;

   contract MockERC20 {
       string public name = "Test Token";
       string public symbol = "TKN";
       uint8 public decimals = 18;
       uint256 public totalSupply;
       mapping(address => uint256) public balanceOf;
       event Transfer(address indexed from, address indexed to, uint256 value);

       function mint(address to, uint256 amount) external {
           balanceOf[to] += amount;
           totalSupply += amount;
           emit Transfer(address(0), to, amount);
       }

       function transfer(address to, uint256 amount) external returns (bool) {
           require(balanceOf[msg.sender] >= amount, "insufficient balance");
           balanceOf[msg.sender] -= amount;
           balanceOf[to] += amount;
           emit Transfer(msg.sender, to, amount);
           return true;
       }
   }
   SOL
   ```

1. Set the addresses and keys used in the rest of this procedure, then deploy the contract:

   ```bash
   RPC=http://127.0.0.1:8545
   PK9=0x2a871d0798f97d79848a013d4936a73bf4cc922c825d33c1cf7073dff6d409c6
   ACC0=0xf39Fd6e51aad88F6F4ce6aB8827279cffFb92266
   ACC1=0x70997970C51812dc3A010C7d01b50e0d17dc79C8

   forge create Token.sol:MockERC20 --rpc-url "$RPC" --private-key "$PK9" --broadcast
   ```

   Expected output (on a fresh Anvil chain):

   ```text
   Deployer: 0xa0Ee7A142d267C1f36714E4a8F75612F20a79720
   Deployed to: 0x700b6A60ce7EaaEA56F065753d8dcB9653dbAD35
   ```

1. Save the contract address and mint 1000 TKN (`1000 * 10^18` base units) to Account 0:

   ```bash
   TKN=0x700b6A60ce7EaaEA56F065753d8dcB9653dbAD35
   cast send --rpc-url "$RPC" --private-key "$PK9" "$TKN" \
     "mint(address,uint256)" "$ACC0" 1000000000000000000000
   ```

   - If `forge create` printed another address, use that address for `TKN`.

1. Read the balances of Account 0 and Account 1. To see the error handling, also read a balance from `$ACC1`, an account with no contract code:

   ```bash
   logosctl --config-dir ./session call erc20_hello balance_of 31337 "$TKN" "$ACC0"
   logosctl --config-dir ./session call erc20_hello balance_of 31337 "$TKN" "$ACC1"
   logosctl --config-dir ./session call erc20_hello balance_of 31337 "$ACC1" "$ACC0"
   ```

   Expected output:

   ```json
   {"balance":"1000000000000000000000","chainId":31337,"ok":true,"owner":"0xf39fd6e51aad88f6f4ce6ab8827279cfffb92266","route":"direct","token":"0x700b6a60ce7eaaea56f065753d8dcb9653dbad35"}
   {"balance":"0","chainId":31337,"ok":true,"owner":"0x70997970c51812dc3a010c7d01b50e0d17dc79c8","route":"direct","token":"0x700b6a60ce7eaaea56f065753d8dcb9653dbad35"}
   {"error":"empty eth_call return (no contract code at token address)","ok":false}
   ```

   - `logosctl` passes `0x` addresses and hashes to the module as strings, so they need no quoting or prefix.

## Step 6: Send, approve and confirm an ERC-20 transfer

Send 25 TKN (`25000000000000000000` base units) from Account 0 to Account 1. `transfer` doesn't sign or broadcast anything by itself: `tx_sender_module` reserves a nonce and queues a signing request, a person approves it in `evm_signer_cli`, and the next `transfer_status` call collects the signature and broadcasts the transaction.

1. Write `transfer.json`, and preview the gas limit, fee ceiling and nonce with `prepare_transfer`. This reserves no nonce and asks no one to sign:

   ```bash
   cat > transfer.json <<EOF
   {
     "chainId": 31337,
     "token": "$TKN",
     "from": "$ACC0",
     "to": "$ACC1",
     "amount": "25000000000000000000"
   }
   EOF

   logosctl --config-dir ./session call erc20_hello prepare_transfer @transfer.json
   ```

   Expected output (fee values vary with the base fee):

   ```json
   {"assumptions":[],"chainId":31337,"feeCeilingWei":"79350817899717","feeCeilingWeiDisplay":"0.00007","feeCeilingWeiExact":"0.000079350817899717","feeRoute":"unknown","feeSource":"feeHistory","from":"0xf39Fd6e51aad88F6F4ce6aB8827279cffFb92266","gasLimit":51597,"legs":[{"data":"0xa9059cbb00000000000000000000000070997970c51812dc3a010c7d01b50e0d17dc79c80000000000000000000000000000000000000000000000015af1d78b58c40000","gasLimit":51597,"gasSource":"estimated","label":"Transfer ERC-20","to":"0x700b6A60ce7EaaEA56F065753d8dcB9653dbAD35","value":"0"}],"maxCostWei":"79350817899717","maxCostWeiDisplay":"0.00007","maxCostWeiExact":"0.000079350817899717","maxFeePerGas":"1537895961","maxPriorityFeePerGas":"1","nativeSymbol":"ETH","nonce":0,"ok":true,"route":"direct","valueWei":"0","valueWeiDisplay":"0","valueWeiExact":"0"}
   ```

1. Start watching `evm_signer_cli` for signing prompts, then send the transfer. Start the watcher first, because `watch` doesn't show events from before it started:

   ```bash
   logosctl --config-dir ./session watch evm_signer_cli --event prompt --json > watch.jsonl 2>&1 &
   echo $! > watch.pid
   sleep 2

   logosctl --config-dir ./session call erc20_hello transfer @transfer.json | tee send.json
   RID=$(python3 -c 'import json; print(json.load(open("send.json"))["requestId"])')
   ```

   Expected output (the handle differs on each run):

   ```json
   {"handle":"smh_10989422d7f5c639ea871465d913629b1","ok":true,"pending":true,"requestId":"snd_smh_10989422d7f5c639ea871465d913629b1"}
   ```

   - There is no transaction hash yet. `tx_sender_module` has reserved nonce `0` and queued the signing request, and nothing has been signed.

1. Check the transfer status, then print the signing prompt that `evm_signer_cli` received:

   ```bash
   logosctl --config-dir ./session call erc20_hello transfer_status "$RID"
   python3 -c '
   import json
   for line in open("watch.jsonl"):
       if line.strip():
           d = json.loads(line)
           if d.get("event") == "prompt":
               print(d["data"]["arg1"])
   '
   ```

   **Expected result:** `transfer_status` reports `"status":"awaitingApproval"`, `"final":false`, `"origin":"erc20_hello"` and `"hashes":[]`. The prompt keeps what the requester claims apart from what will be signed:

   ```text
   ================================================================
   SIGNING REQUEST  smh_10989422d7f5c639ea871465d913629b1
   ----------------------------------------------------------------
   1.  Requested by: tx_sender_module
       What that app says this is for. Its own words — this signer
       cannot check any of it.
     Purpose (claimed by the requester): Transfer 25000000000000000000 base units of 0x700b6a60ce7eaaea56f065753d8dcb9653dbad35 from 0xf39fd6e51aad88f6f4ce6ab8827279cfffb92266 to 0x70997970c51812dc3a010c7d01b50e0d17dc79c8 [asked by erc20_hello]
   ----------------------------------------------------------------
   2.  What you are signing
       The signer manager's own reading of the request, shown in full
       and never shortened. This is what the signature will cover.
     Account: 0xf39Fd6e51aad88F6F4ce6aB8827279cffFb92266
     Commitment: 446d2e427c5aafc715b2b5302f413594d9df577276ed82e7e618d1b455f45127
     1 item(s) to sign:
       [1] Transaction on chain 31337
           To: 0x700b6A60ce7EaaEA56F065753d8dcB9653dbAD35
           Value: 0x0 (0)
           Nonce: 0x0 (0)
           Gas limit: 0xc98d (51597)
           Max fee per gas: 1537895961 wei (1.537895961 gwei)
           Max priority fee per gas: 1 wei (0.000000001 gwei)
           Fee at most: 79350817899717 wei (0.000079350817899717 of the native coin)
           Selector: 0xa9059cbb
           Data: 0xa9059cbb00000000000000000000000070997970c51812dc3a010c7d01b50e0d17dc79c80000000000000000000000000000000000000000000000015af1d78b58c40000
   ----------------------------------------------------------------
   3.  What this signer makes of section 2
       Decoded on this device from the lines above. Not part of what
       is signed, and every line says how sure it is.
     Interpreted: UNVERIFIED — guessed from the 4-byte selector alone
       Function: transfer(address,uint256)
         to:    0x70997970C51812dc3A010C7d01b50e0d17dc79C8
         value: 25000000000000000000
       ! This contract is not in the database. The function named here is a guess from the 4-byte selector alone and proves nothing about what the code does.
   ----------------------------------------------------------------
   signer:   keystore_module — asks for the account's password
   approve:  logosctl call evm_signer_cli approve smh_10989422d7f5c639ea871465d913629b1 446d2e427c5aafc715b2b5302f413594d9df577276ed82e7e618d1b455f45127 @/path/to/pwfile
   reject:   logosctl call evm_signer_cli reject smh_10989422d7f5c639ea871465d913629b1
   ================================================================
   ```

1. Read the request handle and its commitment (`bundle_id`) from `evm_signer_cli`, approve the request with the vault password, and call `transfer_status` again to broadcast the transaction:

   ```bash
   logosctl --config-dir ./session call evm_signer_cli status > signer_status.json
   HANDLE=$(python3 -c 'import json; print(json.load(open("signer_status.json"))["rendered"]["handle"])')
   BUNDLE=$(python3 -c 'import json; print(json.load(open("signer_status.json"))["rendered"]["bundle_id"])')

   logosctl --config-dir ./session call evm_signer_cli approve "$HANDLE" "$BUNDLE" @pw.txt

   logosctl --config-dir ./session call erc20_hello transfer_status "$RID" | tee status1.json
   HASH=$(python3 -c 'import json; print(json.load(open("status1.json"))["hash"])')
   ```

   Expected output:

   ```json
   {"handle":"smh_10989422d7f5c639ea871465d913629b1","ok":true,"signed_count":1}
   {"chainId":31337,"final":true,"from":"0xf39Fd6e51aad88F6F4ce6aB8827279cffFb92266","handle":"smh_10989422d7f5c639ea871465d913629b1","hash":"0x597cba39d93aab84d79541ea624cda8a1a4464897ebb2756894109967e5f8003","hashes":["0x597cba39d93aab84d79541ea624cda8a1a4464897ebb2756894109967e5f8003"],"legs":[{"hash":"0x597cba39d93aab84d79541ea624cda8a1a4464897ebb2756894109967e5f8003","label":"Transfer ERC-20","left":true,"nonce":0,"to":"0x700b6A60ce7EaaEA56F065753d8dcB9653dbAD35"}],"ok":true,"origin":"erc20_hello","purpose":"Transfer 25000000000000000000 base units of 0x700b6a60ce7eaaea56f065753d8dcb9653dbad35 from 0xf39fd6e51aad88f6f4ce6ab8827279cfffb92266 to 0x70997970c51812dc3a010c7d01b50e0d17dc79c8","requestId":"snd_smh_10989422d7f5c639ea871465d913629b1","route":"direct","status":"broadcast"}
   ```

   - `approve` takes both the handle and the commitment, so the request can't be swapped for another between showing it and signing it. The approver only gets `signed_count`, never the signature.
   - `tx_sender_module` doesn't poll in the background. Calling `transfer_status` is what collects the signature and broadcasts the transaction, once. Poll it about every 1.5 seconds until `"final"` is `true`. A refusal with `"final":false` may pass on the next poll, so don't stop polling on `"ok":false` alone.
   - To withdraw a request that no one has approved yet and get its nonce back, call `tx_sender_module.cancel_send` with the request ID. If the person rejects it, `transfer_status` returns `"status":"rejected"` with `"final":true`.

1. Confirm the mined receipt, and check both balances: 975 TKN on Account 0 and 25 TKN on Account 1:

   ```bash
   logosctl --config-dir ./session call erc20_hello confirm_transfer "$ACC0" "$HASH"
   logosctl --config-dir ./session call erc20_hello balance_of 31337 "$TKN" "$ACC0"
   logosctl --config-dir ./session call erc20_hello balance_of 31337 "$TKN" "$ACC1"
   ```

   Expected output:

   ```json
   {"chainId":31337,"hash":"0x597cba39d93aab84d79541ea624cda8a1a4464897ebb2756894109967e5f8003","ok":true,"route":"direct","status":"confirmed"}
   {"balance":"975000000000000000000","chainId":31337,"ok":true,"owner":"0xf39fd6e51aad88f6f4ce6ab8827279cfffb92266","route":"direct","token":"0x700b6a60ce7eaaea56f065753d8dcb9653dbad35"}
   {"balance":"25000000000000000000","chainId":31337,"ok":true,"owner":"0x70997970c51812dc3a010c7d01b50e0d17dc79c8","route":"direct","token":"0x700b6a60ce7eaaea56f065753d8dcb9653dbad35"}
   ```

1. Stop the watcher, Anvil and the daemon, and delete the password file:

   ```bash
   kill "$(cat watch.pid)" "$(cat anvil.pid)"
   logosctl --config-dir ./session daemon stop
   rm pw.txt
   ```

## Step 7: Hand approval to the Basecamp apps (optional)

In Logos Basecamp, `erc20_hello` stays the same. Instead of `evm_keystore_cli` and `evm_signer_cli`, a [UI module](../../get-started/glossary.md#ui-module) that uses `erc20_hello` asks the Basecamp Signer and Keystore apps to act through intents. Only the UI module's backend can ask for an intent: a request from QML is not answered. To build a UI module with a backend, see [Build a Logos C++ UI module](./build-a-logos-cpp-ui-module.md).

1. In your UI module's `metadata.json`, depend on `erc20_hello`, declare the two intents it uses, and add the intents interface:

   ```json
   "dependencies": [
     { "name": "erc20_hello", "version": "~0.1.0" }
   ],
   "interface_dependencies": [
     { "name": "intents", "file": "contracts/intents.lidl", "input": "logos-intents-module" }
   ],
   "uses": [
     { "intent": "evm.signing.approve", "cardinality": "single" },
     { "intent": "evm.accounts.manage", "cardinality": "single" }
   ]
   ```

1. Add `logos-intents-module` to the UI module's `flake.nix` inputs. The builder reads only its interface file:

   ```nix
   logos-intents-module = {
     url = "github:logos-co/logos-intents-module";
     inputs.logos-module-builder.follows = "logos-module-builder";
   };
   ```

1. In the backend, once `transfer` returns `"pending":true`, ask for `evm.signing.approve` with the returned `handle`, and keep polling `transfer_status` with the `requestId` until `"final"` is `true`:

   ```cpp
   // Brings the Signer app up with the request. The intent's answer is only advisory:
   // erc20_hello.transfer_status(requestId) is what broadcasts once the person approves.
   modules().bind_intents(QStringLiteral("intents_module")).requestAsyncResult(
       QStringLiteral("evm.signing.approve"),
       QStringLiteral("{\"handle\":\"%1\"}").arg(handle),
       [this](logos::AsyncResult<QString> reply) {
           // reply.value is a JSON object with "ok", "handle" and "receipt".
       },
       Timeout(10000));
   ```

   - If `list_accounts` returns no accounts, ask for `evm.accounts.manage` with the parameters `{}`. This opens the Keystore app, where the person creates or imports a wallet.
   - Basecamp's default roles already name the Signer and Keystore apps' backends, so don't call `configure`.

## Troubleshooting

### A pending transfer settles as `"status":"failed"` after a minute

No approver claimed the signing request: `signer_manager_module` drops requests that no approver claims within 60 seconds. Load `evm_signer_cli`, or `evm_signer_ui` in Basecamp, and make sure it is in the `"approvers"` list of `signer_manager_module.configure` before you call `transfer`.

### `balance_of` returns `empty eth_call return (no contract code at token address)`

The call went to an address with no contract code on that chain, so `eth_call` returned `0x`. Check the chain ID with `eth_rpc_module.verify_chain_id`, and check that the token contract is deployed at that address on that chain.

### `list_accounts` returns `"accounts":[]` after creating a wallet in Basecamp

A locked seed wallet is sealed, so `keystore_module` lists none of its accounts until it is unlocked (`list_groups` counts it in `lockedWallets`). Unlock the wallet in the Signer app. In a headless session, import a key with `evm_keystore_cli` instead.

### A call returns `"code":"verified_blocked"`

The chain has `verifiedProxyMode` set to `"required"`, and the `verified_proxy_module` light client can't answer yet, so `eth_rpc_module` refuses rather than using the unverified endpoint. The `verifiedProxy` object in the reply says why and what to do, for example waiting for the light client to sync. Call `eth_rpc_module.verified_proxy_status` with the chain ID to check it again.

### Known constraints

- `tx_sender_module.history` lists only the transactions that `tx_sender_module` broadcast on this device. It's a local record, not a blockchain indexer.
- A bundle can hold 1 to 8 calls, priced together and approved once. Inspect the [`tx_sender_module` README](https://github.com/logos-co/logos-evm-tx-sender-module/blob/37629bbee2f5c27e3475807493df5fe23ec04193/README.md) for multi-call bundles, such as an ERC-20 `approve` followed by a contract call.
- `keystore_module.configure` and `signer_manager_module.configure` are not access-controlled yet: any caller can change the roles.
