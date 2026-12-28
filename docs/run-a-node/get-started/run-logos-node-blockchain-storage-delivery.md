---
title: Run a Logos node with Blockchain, Storage, and Delivery
doc_type: procedure
user_type: node_operator
product: core
topics: [node, core]
steps_layout: sectioned
authors:
owner: logos
doc_version: 1
slug: /run-a-node
sidebar_position: 1
---

# Run a Logos node with Blockchain, Storage, and Delivery

#### Get started running a full Logos node with all three core modules on testnet v0.4.

:::tip[Version]
This document is accurate for **Testnet v0.4.0**.
:::

:::note
This document describes how to run a Logos node with the Blockchain, Storage, and Delivery modules via the CLI. To run a node with just one of these modules (for example, a node with just Blockchain or just Storage), see their respective tutorial pages:

- [Run a Blockchain node from the CLI](../../blockchain/get-started/run-blockchain-node-from-cli.md)
- [Run a Delivery node from the CLI](../../messaging/delivery/run-delivery-node-from-cli.md)
- [Run a Storage node from the CLI](../../storage/get-started/run-storage-node-from-cli.md)
:::

This procedure covers installing and running a single [Logos node](../../get-started/glossary.md#logos-node) via one `logosctl` session. `logosctl` starts and controls the node and manages the `blockchain_module`, `storage_module`, and `delivery_module` from within that session. It is intended for node operators who want to join the testnet and contribute to the Logos network. The steps assume a Linux host.

:::note[Windows]
`blockchain_module` has no Windows build, so on Windows, run this procedure inside WSL2 with Ubuntu 24.04. Set up WSL2 as in the first step of [Build a Windows package](../../core/build-modules/build-and-run-a-logos-core-module.md#build-a-windows-package), then:

- Check that systemd runs in WSL, which the service in this procedure needs: `/etc/wsl.conf` must contain `systemd=true` under `[boot]`. Ubuntu 24.04 installed with `wsl --install` has it.
- By default, WSL2 sits behind a NAT on the Windows host, so other nodes can't reach the ports below. On Windows 11 22H2 or later, turn on mirrored networking: add `networkingMode=mirrored` under `[wsl2]` in `%UserProfile%\.wslconfig`, run `wsl --shutdown`, and open the same ports in Windows Defender Firewall.
:::

:::note
Individual module [package](../../get-started/glossary.md#package) versions are pinned independently and do not necessarily match the testnet version number.
:::

The default paths used throughout this procedure are:

```text
/usr/local/bin/logosctl
/var/lib/logos-node/.logosctl
/var/lib/logos-node
```

:::info[Prerequisites]

- Linux host with a public IPv4 address.
- Ports `3000/udp`, `9000/udp`, `30303/tcp`, `30303/udp`, and `8500/tcp` open on the host firewall.
- glibc version 2.39 or later.
- FUSE, required by the `logosctl` AppImage (Linux only). On Debian/Ubuntu: `sudo apt install fuse libfuse2t64`. Without it, `logosctl` fails with `No suitable fusermount binary found on the $PATH`.
- Root or `sudo` access to install tools and create system users.

Make sure your hardware meets the following requirements for running a blockchain node:
- CPU: 2 Cores, 2Ghz. Modern multi-core processor. **Must have ADX instruction support (on x86_64)**, such as Intel Broadwell or later, or any AMD Zen. Generic CPU models such as `kvm64` and `qemu64` hide ADX and cause the Blockchain module to crash with `signal 4`.
   - Check whether your CPU has ADX support by running:

   ```sh
   # Linux
   grep -o adx /proc/cpuinfo | head -1

   # macOS
   sysctl -a | grep -i adx
   ```
- Memory (RAM): Minimal (1 Gb).
- Storage:
   - For joining the testnet or a short-lived node: SSD with 1-2 GB free.
   - Expected for a long-lived mainnet node: SSD with 100+ GB free with ability to expand storage on demand.
- Network: Relatively reliable network connection. 1Mbps of free bandwidth.

To run a Blend node, make sure you have:
- A stable and accessible external IP.
- A stable, low-latency connection (10 Mbps+ recommended) to handle multiple concurrent connections (recommended). This is beneficial for effective message blending and random delays.
:::

## What to expect

- You can run a full Logos node with all three modules active and publicly reachable on the testnet.
- You can verify each [module](../../get-started/glossary.md#module) is healthy by querying the daemon and checking live port bindings.
- You can configure the node for unattended operation using the systemd service pattern described [here](#optional-run-the-node-unattended-with-systemd).

## Step 1: Install `logosctl`

Install the system dependencies and download the `logosctl` CLI.

1. Install `curl`, `jq`, and `tar`:

   ```sh
   apt-get update
   apt-get install -y curl jq tar
   ```

1. Download the release archive for `logosctl` version 0.4.0. For x86_64 Linux, download:

   ```sh
   curl -fL \
   -o logosctl-x86_64-linux.tar.gz \
   https://github.com/logos-co/logos-logoscore-cli/releases/download/0.4.0/logosctl-x86_64-linux.tar.gz
   ```

   Verify the archive against the SHA-256 digest for the pinned GitHub release asset, then extract it:

   ```sh
   sha256sum --check <<'EOF'
   3b466ff4053c0a5fb70d8a7c8dd4b435a6910fe6e5f6e5e9f7e3e14e224d4349  logosctl-x86_64-linux.tar.gz
   EOF
   
   tar -xzf logosctl-x86_64-linux.tar.gz
   ```

1. Verify the extracted AppImage:

   ```sh
   sha256sum --check <<'EOF'
   b76445c7677198c1f926ff6e5161b3ab665a12531ed2dd0d5f1c5bc660117de0  logosctl-x86_64.AppImage
   EOF
   ```

1. Install the tool under `/usr/local/bin` as `logosctl`:

   ```sh
   install -m755 logosctl-x86_64.AppImage /usr/local/bin/logosctl
   ```

1. Verify the tool is accessible:

   ```sh
   logosctl --version
   ```

## Step 2: Prepare the host

Create a new user that will run the Logos node, as well as the `logosctl` session directory and module data directories.

1. Create the `logos` system user and data directories:

   ```sh
   useradd --system --home /var/lib/logos-node --create-home --shell /usr/sbin/nologin logos
   mkdir -p /var/lib/logos-node/.logosctl
   mkdir -p /var/lib/logos-node/blockchain-module-testnet
   mkdir -p /var/lib/logos-node/storage-module
   mkdir -p /var/lib/logos-node/delivery-module
   chown -R logos:logos /var/lib/logos-node
   chmod 700 /var/lib/logos-node/.logosctl
   ```

1. Open these on the host firewall:

   ```text
   3000/udp
   9000/udp
   30303/tcp
   30303/udp
   8500/tcp
   ```

   If the node is behind NAT, forward these ports to the node using the listed protocols.

## Step 3: Install modules

Download and install the three module packages from the configured module [catalogue](../../get-started/glossary.md#catalogue).

1. As root, open a shell as the `logos` user. Setting `HOME` selects the default `/var/lib/logos-node/.logosctl` session:

   ```sh
   runuser -u logos -- env HOME=/var/lib/logos-node bash
   ```

1. Initialise the session with the default daemon configuration:

   ```sh
   printf '{}\n' | logosctl daemon config set -
   ```

1. Temporarily start the Logos node in detached mode so its bundled package-management modules are available:

   ```sh
   logosctl daemon start --detach
   logosctl daemon status
   ```

   - The detached command returns after the Logos node is ready to accept commands.

1. Refresh the official module catalogue. Run this even if the daemon was already running, because it does not see packages published after it last refreshed:

   ```sh
   logosctl catalog refresh
   ```

1. Install the pinned module packages. The root hashes ensure you select the published package identity that exactly matches the pinned version:

   ```sh
   logosctl package install blockchain_module \
   --version 0.4.4 \
   --root-hash c7f2db8f8ba3e06d4ebb8b48ed0e311663ba94459a4f409c023a89ccc4874241 \
   --yes
   logosctl package install storage_module \
   --version 3.2.0 \
   --root-hash 0d84acdf2195967cec8af2892a4f9a5ccf60f5fb39fb9862cc02ce94e50c6bf0 \
   --yes
   logosctl package install delivery_module \
   --version 0.4.2 \
   --root-hash e350702db4ea1399ced6eb41a36d1b02712771faeda23e770126d01b265b871e \
   --yes
   logosctl package install libp2p_module \
   --version 1.1.2 \
   --root-hash d39f8d3599c571541b69ded4575dbad21b047fb35531bdc513f79b93a999e298 \
   --yes
   ```

   :::note
   Installing a package does not load it into the running Logos node. Packages must be loaded separately.
   :::

1. Check the installed core packages:

   ```sh
   logosctl package ls --type core
   ```

   - The output must list:

   ```text
   blockchain_module 0.4.4
   delivery_module 0.4.2
   libp2p_module 1.1.2
   storage_module 3.2.0
   ```

1. Stop the Logos node after installation:

   ```sh
   logosctl daemon stop
   ```

   - In the next section, you will restart the node for normal operation.

## Step 4: Start the Logos node

Start the `logosctl` daemon before loading any modules. Make sure to run the node controls, module configuration, module calls, and health checks from the `logos` user shell created in the previous section. This keeps the Logos node and `logosctl` client on the same `/var/lib/logos-node/.logosctl` session and ensures generated files belong to `logos`.

:::tip
If the window was closed, reopen it with:

```sh
runuser -u logos -- env HOME=/var/lib/logos-node bash
```
:::

1. Set the Logos node working directory:

   ```sh
   cd /var/lib/logos-node
   ```

1. For a manual foreground run, start the Logos node with:

   ```sh
   logosctl daemon start
   ```

   - Keep this terminal open. Use another `logos` user shell for all module commands.

   :::tip
   For unattended operation, use a [systemd service](#optional-run-the-node-unattended-with-systemd) rather than a manually started daemon.
   :::

1. Verify the daemon is running:

   ```sh
   logosctl daemon status
   ```

## Step 5: Configure and start the Blockchain module

Load the Blockchain module, generate the node config, and start the module.

:::warning[Nodes on `0.3.x` no longer follow the chain]
The testnet moved to new rules at epoch 17, slot 5,100,000, on 7 December 2026 at 15:10 UTC. Nodes running Blockchain module `0.3.x` stopped following the chain at that slot. Upgrade them to `0.4.4`.

The Blockchain module `0.3.1` release started the current blockchain, and every release since, `0.4.4` included, continues on it. If your node last ran a release earlier than `0.3.1`, start it with an empty blockchain state directory. Balances and Blend declarations from the previous blockchain do not carry over.
:::

:::info[Upgrading from `0.3.x`]
Keep your existing `user_config.yaml` and `keystore.yaml`. To upgrade, install the `0.4.4` package as in [Step 3](#step-3-install-modules), restart the daemon, load the module, and run the `start` command below. Do not run `generate_user_config` again.

- On its first start, the `0.4.4` module rewrites an older `user_config.yaml` in the new format if it needs to, and keeps a copy of the original next to it as `user_config.yaml.0.3.2.bak`. Configs written before 0.4.0 carry no version number, so the node reads any 0.3.x config as `0.3.2` and names the backup after that.
- The node syncs the chain again from the start. Since `0.4.0`, the node stores its database in a new folder, `state/db-v2`, and does not read the old one, `state/db`, which you can delete once the node is `Online`.
- Your keys, balances and Blend declaration carry over, because they are in `keystore.yaml` and on the chain.
:::

1. Create the peer bootstrap file:

   ```sh
   cd /var/lib/logos-node/blockchain-module-testnet
   cat > peers.json <<EOF
   {
     "initial_peers": [
       "/ip4/65.109.51.37/udp/3000/quic-v1/p2p/12D3KooWFrouXfmrR4nsLMtE7wu15DoMJ6VtoUtHinREZCvbWHar",
       "/ip4/65.109.51.37/udp/3001/quic-v1/p2p/12D3KooWJRGau8M1rjT7R5e4YYsgdFhsMX35nRDtMwCDjxQkXAHz",
       "/ip4/65.109.51.37/udp/3002/quic-v1/p2p/12D3KooWQXJavMDTRscjauFSgVAB1VLB6Rzpy2uY5SU9Tk7927tb",
       "/ip4/65.109.51.37/udp/50001/quic-v1/p2p/12D3KooWSQc7CcGtvWDPF1yCbBthFnQjprfCVHmfmNDUrSmqQsU1"
     ]
   }
   EOF
   ```

1. Load the module and generate `user_config.yaml`:

   ```sh
   logosctl module load blockchain_module
   cd /var/lib/logos-node/blockchain-module-testnet
   logosctl call blockchain_module generate_user_config @peers.json
   chmod 600 /var/lib/logos-node/user_config.yaml /var/lib/logos-node/keystore.yaml
   ```

   :::info
   `keystore.yaml` holds the node's secret keys, and the node reads it together with `user_config.yaml`. Keep both files private, restrict file permissions, and do not publish them. Generate fresh files for each node.
   :::

   - `generate_user_config` writes `user_config.yaml` and `keystore.yaml` to the Logos node's working directory (`/var/lib/logos-node/` with this guide's layout).
   - The generated `user_config.yaml` lists only the bootstrap peers. Every other setting uses its default value, so it does not appear in the file. To change a setting, add it to `user_config.yaml` under its full path and restart the blockchain module. For example, to change the P2P port:

   ```yaml
   network:
     backend:
       swarm:
         port: 3000
   ```

   - Settings you may want to change are listed below. For every setting and its default, see [Appendix: Full Blockchain node configuration](#appendix-full-blockchain-node-configuration).

   | Field | Purpose | Default and guidance |
   |-------|---------|----------|
   | `network.backend.initial_peers` | Bootstrap peers | Generated from `peers.json`. Use the current network document |
   | `network.backend.swarm.port` | Public UDP P2P port | `3000`. Keep aligned with firewall/NAT |
   | `api.backend.listen_address` | Local API bind | `127.0.0.1:8080`. Keep private |
   | `state.base_folder` | State directory | `./state`, relative to the Logos node's working directory (`/var/lib/logos-node/state` with this guide's layout). Use a persistent local path |
   | `tracing.level` | Log verbosity | `INFO`. Use `INFO` for unattended operation |
   | `tracing.metrics.open_metrics.enabled` | Node metrics | `true`. See [expose the node's metrics](./expose-logos-node-metrics-to-prometheus.md) |
   | `blend.core.backend.listening_address` | Blend listener | `/ip4/0.0.0.0/udp/3400/quic-v1`. Only used once the node [joins the Blend Network](#optional-join-the-blend-network) |

   - The node writes hourly log files named `logos-blockchain.log.<date-hour>` to its working directory. `logos-blockchain.log.latest` links to the current one. A node upgraded from `0.3.2` keeps the log file prefix it used before, which `tracing.logger.file.prefix` in `user_config.yaml` shows.

1. Start the Blockchain module:

   ```sh
   logosctl call blockchain_module start /var/lib/logos-node/user_config.yaml ""
   ```

   - The second argument is intentionally an empty string; the Blockchain module no longer requires a downloaded `deployment.yaml` file.

1. Verify the module is running:

   ```sh
   logosctl call blockchain_module get_cryptarchia_info | jq -r .result.value | jq .
   ```

   - If the command prints only `null`, the call failed: run it without the `jq` filters to see the error.
   - If the node stops itself soon after it starts, see [The node stops with `AllPeersFailed`](#the-node-stops-with-allpeersfailed).
   - After a restart, the node first replays the blocks it already stored. The node still starts, but until the replay ends, the `start` call and every `logosctl call blockchain_module` command can fail in either of two ways: with `RPC call failed`, or with a `METHOD_FAILED` reply whose message reads `call to 'blockchain_module.<method>' timed out after 20000ms`. Meanwhile, `get_cryptarchia_info` prints `null`. The replay takes longer the more blocks the node has stored, from seconds on a new node to 10 minutes or more on a node that has synced the testnet. The node log reports `found <N> stored blocks to replay during chain recovery` when it begins.

1. Wait until the Blockchain node reaches `Online` mode. `mode` reads `Bootstrapping` until your node finishes [bootstrapping](../../get-started/glossary.md#bootstrapping), then `Online`. A new node first downloads the chain, which takes longer as the chain grows: about 1 to 1.5 hours on the testnet in December 2026. It then stays in `Bootstrapping` for a fixed 60 minutes more, so **expect 2 hours or more in total**.
   
   :::warning
   Do not call `pow_status` or `pow_claimable_rewards` before the node is `Online`. While the node is bootstrapping these calls never return, and every later `logosctl call blockchain_module` command fails with `RPC call failed` until you restart the daemon with `logosctl daemon stop`.
   :::

1. To participate in consensus, your node needs funds. Fund it by mining, as described in the next section.

### Fund the node by mining

By default, the node automatically claims its mining rewards to its `PoWClaim` key. Find this public key at `public_keys.PoWClaim` in `/var/lib/logos-node/keystore.yaml`.

1. The `pow` settings do not appear in the generated `user_config.yaml`. Without a `pow` section, the node uses these defaults, where `<your PoWClaim key>` is the key from `keystore.yaml`:

   ```yaml
   pow:
     mining:
       max_threads: 1
       max_tickets_per_block: 1
     auto_claim:
       targets:
       - public_key: <your PoWClaim key>
         threshold: 2000000000
       tick:
         unit: seconds
         value: 10
   ```

   - `max_threads` sets how many CPU threads mine. To mine faster, add `pow.mining.max_threads` to `user_config.yaml` with a higher value, or set it to `null` to use one thread per CPU core.
   - `threshold` is the balance, in tokens, that auto-claim pays the target up to. Once a target reaches its threshold, auto-claim stops paying it, and once every target has, auto-claim and mining both stop.
   - If you add `pow.auto_claim.targets` to `user_config.yaml`, it replaces the default list, so include your `PoWClaim` key in it.
   - If you edit the `pow` section, restart the Blockchain module for the change to take effect.

1. After your node reaches `Online` mode, start mining:

   ```sh
   logosctl call blockchain_module pow_start_mining
   ```

   - Mining is turned off by default and does not persist across restarts. Run `pow_start_mining` again after every restart.
   - Auto-claim starts automatically. You do not need to call `pow_start_auto_claim`.

1. Check the mining and auto-claim status:

   ```sh
   logosctl call blockchain_module pow_status | jq -r .result.value | jq .
   ```

   - `is_mining` is `true`, and the `balance` of the auto-claim target grows as auto-claim collects rewards.

### Claim leader rewards

Once your mined funds have aged into the leadership lottery, which can take up to two [epochs](../../get-started/glossary.md#epoch), your node takes part in consensus automatically. Each block it proposes mints a leader-reward voucher. Vouchers are not credited automatically; claim them to turn them into spendable balance.

Run these commands only while the node is `Online`. The chain-leader service is not available while the node is still `Bootstrapping`.

1. Check which vouchers are claimable:

   ```sh
   logosctl call blockchain_module wallet_get_claimable_vouchers | jq -r .result.value | jq .
   ```

   - `vouchers` lists the vouchers your wallet can claim now. It is empty until your node has proposed a block, and again once every voucher has been claimed.
   - `tip` is the block the vouchers were checked at.

1. Claim a voucher:

   ```sh
   logosctl call blockchain_module leader_claim
   ```

   - On success, the call returns `success: true` with the claim transaction hash in `value`.
   - Each call claims one voucher. To claim several, call `leader_claim` once per listed voucher, pausing a few seconds between calls.
   - If there is nothing to claim, `result.error` reads `No claimable voucher found`. A voucher becomes claimable only once it is provable against the current tip, so this can happen shortly after your node proposes a block. Retry later.
   - If the reply has `"status": "error"` and no `result` object, the call never reached the chain-leader service, either because it timed out or because the service is not running yet. Confirm the node is `Online` with `get_cryptarchia_info` rather than retrying the claim.

### Optional: Join the Blend Network

With a running [Logos Blockchain](../../get-started/glossary.md#logos-blockchain) node, it is possible - but not necessary - to participate in the [Blend Network](../../get-started/glossary.md#blend-network).

1. Fund both the `BlendZk` and `SdpFunding` keys from your `keystore.yaml` by mining into your `PoWClaim` key, then transferring funds from it to each key, as described in [Join the Blend Network as a core node](../../blockchain/blend/join-the-blend-network-as-a-core-node.md).

   :::info
   The public keys and [note](../../get-started/glossary.md#note) IDs below are examples. Use the corresponding values from your own `keystore.yaml` and wallet responses when running these commands.
   :::

   ```bash
   # keystore.yaml
   public_keys:
      ...
   BlendZk: 13cccf99f90fd78c2134891ce3c1afce0605753a7694b9d56678d63a8d471820
      ...
   SdpFunding: 91d381a87e05d46fc9bc95246273b6930290506f0589ad039444decd3c24940e
      ...
   ```

1. Wait until both keys have received funds. Check each balance with `wallet_get_notes`:

   ```bash
   logosctl call blockchain_module wallet_get_notes <ADDRESS> "" | jq -r .result.value | jq .notes
   ```

1. Join the Blend Network by locking one of the notes held by your `BlendZk` key.

   :::info
   Make sure to open `<YOUR_BLEND_PORT>/udp` on the public host firewall before running the following command. `<YOUR_BLEND_PORT>` is `3400` unless you set `blend.core.backend.listening_address` in `user_config.yaml`. Configure the firewall and NAT forwarding before joining and verify the local listener and public reachability after activation.
   :::

   ```sh
   logosctl call blockchain_module blend_join_as_core_node \
      "/ip4/<YOUR_IP>/udp/<YOUR_BLEND_PORT>/quic-v1" \
      "<BLEND_ZK_NOTE_ID>"
   ```

   - `<YOUR_IP>`: Must be your external IP address
   - `<YOUR_BLEND_PORT>`: Your Blend port, `3400` by default, or the port in `blend.core.backend.listening_address` if you set it in `user_config.yaml`. Note that if you do port-mapping, the external mapped port must be used.
   - `<BLEND_ZK_NOTE_ID>`: The note ID of one of the notes held by your `BlendZk` key, as queried above.
   - The Blend core listener starts only after the node's declaration becomes active.

1. Verify the declaration was accepted on chain by polling `/mantle/sdp/declarations`, looking for your declaration

   ```
   curl http://127.0.0.1:8080/mantle/sdp/declarations | jq . 
   # > {
   # >   "<DECLARATION_ID>": {
   # >     "service_type": "BN",
   # >     "provider_id": "35d60d973560b8344f83dc266a3fe89e35a3dcf9959c492d0a7a0b7a85c5d2ce",
   # >     "locked_note_id": "<BLEND_ZK_NOTE_ID>",
   # >     "locators": [
   # >       "/ip4/<YOUR_IP>/udp/<YOUR_BLEND_PORT>/quic-v1"
   # >     ],
   # >     "zk_id": "13cccf99f90fd78c2134891ce3c1afce0605753a7694b9d56678d63a8d471820",
   # >     "created": 1,
   # >     "active": 3,
   # >     "withdraw_at": null,
   # >     "nonce": 0
   # >   }
   # > }
   ```

   - The response is a JSON object keyed by declaration id (not a list). Find your entry by its `provider_id` (your BlendSigning key) or `zk_id` (your BlendZk key).
   - `service_type: BN` identifies it as a [Blend node](../../get-started/glossary.md#blend-node) declaration.
   - `created` is the epoch your declaration was included; it takes effect about two [epochs](../../get-started/glossary.md#epoch) later. `active` is the most recent epoch your node has re-attested activity for (via the periodic Active message), so it advances over time—equal to `created + 2` right after activation and higher on a long-running node.

## Step 6: Configure and start the Storage module

In `logosctl` 0.4.0, the package downloader starts Storage only when it downloads a package from Logos Storage, so the node may not be running yet.

1. Check whether the [Storage module](../../get-started/glossary.md#storage-module) is running:

   ```bash
   logosctl call storage_module isRunning
   ```

1. If `result` is `false`, start the node with its saved configuration, or the defaults on first use, listening on TCP port `8500`:

   ```bash
   logosctl call storage_module loadConfigOrDefault \
     | jq '.result.value | fromjson | ."listen-port" = 8500' > /var/lib/logos-node/storage-config.json
   logosctl call storage_module init @/var/lib/logos-node/storage-config.json
   logosctl call storage_module start
   ```

   - `start` returns as soon as the command is accepted. Run `isRunning` again, and repeat it until `result` is `true` before downloading. Startup can take a few minutes.
   - Storage takes inbound connections on a single TCP port, set by `listen-port`. Its default, `0`, picks a random free port each time Storage starts, which you cannot open on a firewall or forward through NAT. Any free TCP port works: if you pick another, use it in place of `8500` in [Step 2](#step-2-prepare-the-host) and [Step 8](#step-8-verify-the-full-node-is-healthy) too.

1. Try downloading the book [Farewell to Westphalia](https://logos.co/book):

   ```sh
   logosctl call storage_module downloadToUrl zDvZRwzkzrrYB6sS1rRpRLt4gBhc1pWoyTSjkfszfmj1seaYYLCZ\
      "$(pwd)/farewell-to-westphalia.pdf" false 65536 false false
   ```

   - The call returns `"success":true` as soon as the download starts, while the file on disk can still be empty. Wait until it holds all 2,276,462 bytes, which usually takes a few seconds:

   ```sh
   timeout 10m bash -c 'until [ "$(stat -c %s farewell-to-westphalia.pdf 2>/dev/null)" = 2276462 ]; do sleep 5; done' \
     && echo complete || echo "not complete after 10 minutes"
   ```

   - If the file is still short after 10 minutes, the download has stalled. Check that `isRunning` still returns `true`, then delete the file and run `downloadToUrl` again.

1. Logos Storage supports private downloads over the [Logos mix network](../../storage/concepts/mix.md). They are slow, but prevent others from learning that you are downloading a file. Try it out:

   ```sh
   # remove file from disk
   rm ./farewell-to-westphalia.pdf
   # remove file from node
   logosctl call storage_module remove zDvZRwzkzrrYB6sS1rRpRLt4gBhc1pWoyTSjkfszfmj1seaYYLCZ
   # download again, this time using mix
   logosctl call storage_module downloadToUrl zDvZRwzkzrrYB6sS1rRpRLt4gBhc1pWoyTSjkfszfmj1seaYYLCZ\
      "$(pwd)/farewell-to-westphalia.pdf" false 65536 true false
   ```

   - In contrast to direct downloads, downloads over mix can take a few minutes. Wait for the file to complete with the same check as above:

   ```sh
   timeout 10m bash -c 'until [ "$(stat -c %s farewell-to-westphalia.pdf 2>/dev/null)" = 2276462 ]; do sleep 5; done' \
     && echo complete || echo "not complete after 10 minutes"
   ```

   :::tip
   - Use **absolute paths** when feeding file paths to Logos Storage via the module API. Relative paths resolve relative to the daemon's working directory, which might be different from what you expect.
   - On a freshly started node, the first calls can return `"error":"Failed to start download."` while the mix relays connect. Wait about 10 seconds and run `downloadToUrl` again.
   :::

1. Logos Storage also supports downloading a file by a _name_ - a stable identifier that might refer to different versions of a file over time. A name record contains a pointer to a CID that can be updated. See the [Logos Storage Name Service](../../storage/concepts/naming.md) for more details.

## Step 7: Configure and start the Delivery module

Create the kernel-only Delivery config for a node operator and start the module. Replace `<public-ip>` with the node's public IPv4 address before running these commands.

1. Create the Delivery config:

   ```sh
   cd /var/lib/logos-node/delivery-module
   cat > config.json <<EOF
   {
      "entryLayer": "kernel",
      "kernelConf": {
         "preset": "logos.test",
         "relay": true,
         "logLevel": "INFO",
         "tcpPort": 30303,
         "discv5UdpPort": 9000,
         "discv5Discovery": true,
         "nat": "extip:<public-ip>"
      }
   }
   EOF
   ```

   - `config.json` includes the following fields:

   | Field | Purpose |
   |-------|---------|
   | `entryLayer` | Delivery stack layer; use `kernel` for a node-operator service |
   | `kernelConf` | Kernel node configuration |
   | `kernelConf.preset` | Network preset |
   | `kernelConf.relay` | Enable the [Relay](../../get-started/glossary.md#relay) protocol |
   | `kernelConf.logLevel` | Log verbosity |
   | `kernelConf.tcpPort` | Public TCP P2P port; QUIC uses the same port number over UDP by default |
   | `kernelConf.discv5UdpPort` | Public UDP discovery port |
   | `kernelConf.discv5Discovery` | Enable discv5 discovery |
   | `kernelConf.nat` | Public IP advertisement mode |

   - The kernel-only entry layer intentionally omits the messaging client and reliable channel manager.
   - Calls to `send`, `subscribe`, and `channel*` are unavailable, while `getNodeInfo`, `storeQuery`, and metrics remain available.
   - Use fixed `tcpPort` and `discv5UdpPort`; do not leave public nodes on random ports.
   - Delivery enables QUIC by default. Open and, if needed, forward both TCP and UDP on `tcpPort` (`30303` here), plus UDP on `discv5UdpPort` (`9000`).
   - The `logos.test` preset provides the delivery network bootstrap settings.
   - A kernel-only node runs with RLN off and needs no RLN membership. Delivery `0.4.2` still requires the RLN modules (`rln_module`, `rln_lez_module`, and `membership_allocation_client_module`), so loading `delivery_module` loads them too.
   - With the `logos.test` preset, Delivery `0.4.2` runs Kademlia discovery on `libp2p_module`. Without that module, `start` still succeeds, but the daemon log shows `failed to start discovery backend` and the node runs without Kademlia discovery.

1. Load and start the [Delivery module](../../get-started/glossary.md#delivery-module):

   ```sh
   cd /var/lib/logos-node/delivery-module
   logosctl module load delivery_module
   logosctl call delivery_module createNode @config.json
   logosctl call delivery_module start
   ```

1. Verify the Delivery module is running:

   ```sh
   logosctl call delivery_module getAvailableNodeInfoIDs
   logosctl call delivery_module getNodeInfo Version
   logosctl call delivery_module getNodeInfo Multiaddrs
   ```

## Step 8: Verify the full node is healthy

Run health checks against the Logos node and all three loaded modules to confirm the node is fully operational.

1. Check the daemon and all loaded modules:

   ```sh
   logosctl daemon status --json | jq .
   logosctl module ls --loaded
   ```

   Expected modules in the output: `blockchain_module`, `capability_module`, `delivery_module`, `libp2p_module`, `membership_allocation_client_module`, `modules_state`, `package_downloader`, `package_manager`, `rln_lez_module`, `rln_module`, `storage_module`.

1. Verify all ports are bound correctly:

   ```sh
   ss -lntup | egrep '(:3000|:9000|:30303|:8080|:8500)'
   ```

   Expected bindings:

   ```text
   0.0.0.0:3000/udp
   0.0.0.0:9000/udp
   0.0.0.0:30303/tcp
   0.0.0.0:30303/udp
   127.0.0.1:8080/tcp
   0.0.0.0:8500/tcp
   ```

1. Check the Blockchain module sync state:

   ```sh
   logosctl call blockchain_module get_cryptarchia_info | jq -r .result.value | jq .
   ```

   - `mode` reads `Online` once the node has finished bootstrapping. If the command prints only `null`, the call failed: run it without the `jq` filters to see the error.

1. (Optional) Check the configured Blend UDP listener:

   ```sh
   ss -lun
   ```

   - Confirm that the local Blend UDP port (`3400` unless you set `blend.core.backend.listening_address`) is present. If the public Blend port differs, also confirm that NAT forwards `<YOUR_BLEND_PORT>/udp` to this local port.

1. Check the Delivery module bound ports:

   ```sh
   logosctl call delivery_module getNodeInfo BoundPorts
   ```

1. Check that the Storage module is running, not just loaded:

   ```sh
   logosctl call storage_module isRunning
   ```

   - `result` must be `true`. The daemon loads `storage_module` without starting the Storage node, so `module ls --loaded` lists it even when Storage is stopped. If `result` is `false`, start Storage as in [Step 6](#step-6-configure-and-start-the-storage-module).

1. (Optional) To monitor the node continuously, [expose its metrics to Prometheus](./expose-logos-node-metrics-to-prometheus.md).

### Optional: Run the node unattended with systemd

Run the node under two systemd units. `logos-node.service` runs the Logos node process, started and controlled by `logosctl`. `logos-node-bootstrap.service` runs a script that loads and starts the Blockchain, Storage, and Delivery modules once the node answers, because the daemon does not start them on its own. Do not start modules from `ExecStartPost` in `logos-node.service`: slow or failing module starts may cause systemd to kill the daemon.

Complete Steps 4 to 7 first: the bootstrap script reuses the `user_config.yaml`, Storage configuration, and Delivery `config.json` they create. Run the commands below as root, not in the `logos` user shell.

1. Create the unit for the Logos node:

   ```sh
   cat > /etc/systemd/system/logos-node.service <<'EOF'
   [Unit]
   Description=Logos node managed by logosctl
   After=network-online.target
   Wants=network-online.target

   [Service]
   User=logos
   Group=logos
   WorkingDirectory=/var/lib/logos-node
   Environment=HOME=/var/lib/logos-node
   Environment=LOGOSCTL_CONFIG_DIR=/var/lib/logos-node/.logosctl
   ExecStart=/usr/local/bin/logosctl daemon start
   ExecStop=/usr/local/bin/logosctl daemon stop
   Restart=always
   RestartSec=10
   StandardOutput=journal
   StandardError=journal

   [Install]
   WantedBy=multi-user.target
   EOF
   ```

1. Create the bootstrap script:

   ```sh
   cat > /usr/local/bin/logos-node-bootstrap <<'EOF'
   #!/bin/bash
   # Load and start the Blockchain, Storage and Delivery modules once the
   # Logos node daemon answers. Safe to run again: skips what already runs.
   set -u
   export HOME=/var/lib/logos-node
   cd /var/lib/logos-node
   L=/usr/local/bin/logosctl
   log() { echo "logos-node-bootstrap: $*"; }
   loaded() { $L module ls --loaded 2>/dev/null | grep -q "\"name\":\"$1\",\"status\":\"loaded\""; }

   for i in $(seq 1 120); do $L daemon status >/dev/null 2>&1 && break; sleep 5; done
   $L daemon status >/dev/null 2>&1 || { log "daemon not answering"; exit 1; }
   log "daemon up"

   # Blockchain
   loaded blockchain_module || $L module load blockchain_module
   if $L call blockchain_module get_cryptarchia_info 2>/dev/null | grep -q '"success":true'; then
     log "blockchain already running"
   else
     # After a restart the call can time out or say 'RPC call failed' while
     # stored blocks replay; the node still starts.
     # A panicked node answers get_cryptarchia_info with success:false but refuses
     # start with 'The node is already running.', so release it first.
     $L call blockchain_module stop >/dev/null 2>&1
     $L call blockchain_module start /var/lib/logos-node/user_config.yaml "" || log "blockchain start returned non-zero; node still starting"
   fi

   # Storage
   loaded storage_module || $L module load storage_module
   if ! $L call storage_module isRunning 2>/dev/null | grep -q '"result":true'; then
     $L call storage_module loadConfigOrDefault | jq ".result.value | fromjson" > /var/lib/logos-node/storage-config.json
     $L call storage_module init @/var/lib/logos-node/storage-config.json
     $L call storage_module start
   fi
   for i in $(seq 1 60); do
     $L call storage_module isRunning 2>/dev/null | grep -q '"result":true' && { log "storage running"; break; }
     sleep 5
   done

   # Delivery
   loaded delivery_module || $L module load delivery_module
   if $L call delivery_module getNodeInfo IsRunning 2>/dev/null | grep -q '"value":"true"'; then
     log "delivery already running"
   else
     $L call delivery_module createNode @/var/lib/logos-node/delivery-module/config.json
     $L call delivery_module start
   fi
   log "done"
   EOF
   chmod 755 /usr/local/bin/logos-node-bootstrap
   ```

   - The script waits up to 10 minutes for the daemon, then loads and starts each module, skipping any that is already running.
   - Storage starts with the configuration it saved when you started it in Step 6.
   - The script does not start mining, because mining needs the node to be `Online`. After every restart, run `pow_start_mining` again once the node is `Online`, as in [Fund the node by mining](#fund-the-node-by-mining).

1. Create the unit that runs the bootstrap script:

   ```sh
   cat > /etc/systemd/system/logos-node-bootstrap.service <<'EOF'
   [Unit]
   Description=Load and start the Logos node modules
   After=logos-node.service
   Requires=logos-node.service
   PartOf=logos-node.service

   [Service]
   Type=oneshot
   RemainAfterExit=yes
   User=logos
   Group=logos
   WorkingDirectory=/var/lib/logos-node
   Environment=HOME=/var/lib/logos-node
   Environment=LOGOSCTL_CONFIG_DIR=/var/lib/logos-node/.logosctl
   ExecStart=/usr/local/bin/logos-node-bootstrap
   TimeoutStartSec=30min

   [Install]
   WantedBy=logos-node.service
   EOF
   ```

   - `WantedBy=logos-node.service` runs the bootstrap whenever the Logos node starts, and `PartOf=` stops and restarts it with the node.

1. Cap the disk space the journal uses:

   ```sh
   mkdir -p /etc/systemd/journald.conf.d
   cat > /etc/systemd/journald.conf.d/logos-node.conf <<'EOF'
   [Journal]
   SystemMaxUse=200M
   SystemKeepFree=1G
   MaxRetentionSec=7day
   MaxFileSec=1day
   EOF
   systemctl restart systemd-journald
   ```

1. Stop the Logos node you started in Step 4, so that only one daemon uses the session, and wait for its module processes to exit:

   ```sh
   runuser -u logos -- env HOME=/var/lib/logos-node logosctl daemon stop
   for i in $(seq 1 60); do pgrep -u logos -x logos_host >/dev/null || break; sleep 2; done
   ```

1. Enable and start both units:

   ```sh
   systemctl daemon-reload
   systemctl enable --now logos-node.service logos-node-bootstrap.service
   ```

   - The command returns once the bootstrap script has finished, which can take a few minutes.

1. Check that both units are active:

   ```sh
   systemctl is-active logos-node.service logos-node-bootstrap.service
   journalctl -u logos-node-bootstrap.service -n 20
   ```

   - `systemctl is-active` prints `active` twice, and the bootstrap log ends with `logos-node-bootstrap: done`.
   - Run the checks in [Step 8](#step-8-verify-the-full-node-is-healthy) to confirm every module is up. The units start the node again after every reboot.

Use the `INFO` log level for unattended operation; use `DEBUG` only for short troubleshooting windows.

## Troubleshooting

### The node stops with `AllPeersFailed`

If no bootstrap peer answers when the node starts, the node stops itself, and `result.error` reads `The node is no longer running, most likely because one of its services panicked`. The node log shows `Initial Block Download failed: AllPeersFailed`.

Check that outbound UDP traffic is allowed and that the bootstrap peers are current. Update the peer lists in `/var/lib/logos-node/user_config.yaml`:

- `network.backend.initial_peers` holds the full multiaddrs.
- `cryptarchia.network.bootstrap.ibd.peers` holds their peer IDs, the part of each multiaddr after `/p2p/`.

Do not run `generate_user_config` again to do this. Then restart the module:

```sh
logosctl call blockchain_module stop
logosctl call blockchain_module start /var/lib/logos-node/user_config.yaml ""
```

## Appendix: Full Blockchain node configuration

The Logos Docs repository includes a complete, annotated [sample `user_config.yaml` file](https://github.com/logos-co/logos-docs/tree/main/resources/configs/sample_blockchain_user_config.yaml) for `blockchain_module` version `0.4.4`. It holds every setting with its default value, and the values the node otherwise reads from `keystore.yaml`, as they would be for the `user_config.yaml` and `keystore.yaml` that `generate_user_config` writes. Use it to look up the full path, meaning, and default value of a setting.

:::danger
The keys below are sample values from a throwaway keystore. Never use them for a node: anyone can read them here and spend funds held by these keys. Your own keys are in your `keystore.yaml`.
:::

- Keep your `user_config.yaml` short. Add only the settings you change, under their full path, and let the node fill in the rest.
- Do not copy the `node_key`, `kms`, `wallet`, key ID, or `funding_pk` values into `user_config.yaml`. The node reads them from `keystore.yaml`, which `kms.keystore` points to.
- To print the configuration your own node runs with, run the standalone node binary from the [`0.4.4` release](https://github.com/logos-blockchain/logos-blockchain/releases/tag/0.4.4), the node release that `blockchain_module` `0.4.4` runs. It loads the configuration the same way the module does, and prints secret keys as `<secret>`:

  ```sh
  logos-blockchain-node /var/lib/logos-node/user_config.yaml --show-config
  ```

## Next steps

- [Expose Logos node metrics to Prometheus](./expose-logos-node-metrics-to-prometheus.md)
