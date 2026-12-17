---
title: Run a Logos delivery node with libp2p service discovery
doc_type: procedure
user_type: node_operator
product: messaging
topics: [messaging, peer-discovery]
steps_layout: sectioned
authors: NagyZoltanPeter, kashepavadan
owner: logos
doc_version: 1
slug: run-logos-delivery-node-with-libp2p-service-discovery
sidebar_position: 3
---

# Run a Logos delivery node with libp2p service discovery

#### Start a Logos Delivery node on the Logos testnet that advertises itself and finds other delivery nodes through the shared libp2p module.

:::tip[Version]
This document is accurate for **Testnet v0.4.0**.
:::

This procedure shows how to run a [Logos Delivery](../../get-started/glossary.md#logos-delivery) node that hands [peer discovery](../../get-started/glossary.md#peer-discovery) to `libp2p_module`, the libp2p host that Logos [modules](../../get-started/glossary.md#module) share. Instead of running its own discovery, the node advertises the `/logos/delivery` service on one Kademlia DHT and looks up other delivery nodes through it. It is intended for node operators and module developers who want to try plugin-hosted discovery on the `logos.test` network.

You use `logosctl` to run the daemon that hosts the modules, then install and load `delivery_module` 0.4.1 with `libp2p_module` 1.1.2, create a node with the `pluginKadDiscovery` setting turned on, and confirm that it finds other delivery nodes.

The node does not survive a daemon restart, and without a `nodekey` in its config it gets a new identity on every start. `logos.test` rate-limits sends with RLN: the node discovers peers and joins Relay without an RLN membership, but cannot send until it holds one.

:::info[Prerequisites]

- A supported OS:
   - macOS (Apple Silicon)
   - Linux (x86-64 or aarch64)
   - Windows is not supported: `libp2p_module` has no Windows build.
- `curl` and `jq`
- Network access to `github.com` for the catalogue and to Logos Storage for the package downloads, and outbound TCP to the `logos.test` hosts on ports `30303` (entry nodes and Relay) and `30304` (DHT bootstrap)
- About 1 GB of free disk space
- [`logosctl`](https://github.com/logos-co/logos-logoscore-cli/releases/tag/0.4.0) 0.4.0 installed.
   - On macOS, run `mkdir -p ~/.local && curl -fsSL https://raw.githubusercontent.com/logos-co/logos-docs/main/resources/scripts/install-logosctl.sh | sh`, then open a new shell. Don't use `sudo`: the script installs into your home directory.
   - On Linux, run `curl -fsSL https://raw.githubusercontent.com/logos-co/logos-docs/main/resources/scripts/install-logosctl.sh | sudo sh`. The installed `logosctl` is an AppImage and needs FUSE. On Ubuntu 24.04, run `sudo apt install fuse3 libfuse2t64`. Without FUSE, every command fails with `No suitable fusermount binary found on the $PATH`.
:::

## What to expect

- You can run a `delivery_module` node on `logos.test` that uses `libp2p_module` for service discovery.
- You can confirm from a trace file that discovery runs on `libp2p_module` and repeats every 60 seconds.
- You can list the other `logos.test` delivery nodes your node discovered through the DHT.

## Step 1: Start the daemon

The daemon passes its environment to the modules it hosts, so set any module variables on the `daemon start` command.

1. Create a working directory, and run every command in this procedure from it:

   ```bash
   mkdir -p ~/logos-disco && cd ~/logos-disco
   ```

1. Start the daemon with a discovery trace file and raised `libp2p_module` connection limits:

   ```bash
   LIBP2P_MODULE_CONFIG='{"maxConnections":100,"maxInConnections":50,"maxOutConnections":50}' \
   LD_DISCO_TRACE=$PWD/disco.trace \
     logosctl daemon start --detach
   ```

   - `LIBP2P_MODULE_CONFIG` is optional. It raises the `libp2p_module` connection limits from their defaults (50 in total, 25 outgoing), so that lookups return a fuller list of nodes. See [Troubleshooting](#lookups-time-out-or-return-few-nodes).
   - `LD_DISCO_TRACE` is optional. When set, `delivery_module` writes every call it makes to `libp2p_module` to that file, which you read in [Step 4](#step-4-check-that-discovery-runs-on-libp2p_module).

   **Expected result:** `Daemon started (pid N)` and the path of its log, `~/.logosctl/logs/daemon.log` (or `$LOGOSCTL_CONFIG_DIR/logs/daemon.log`). The command returns once the daemon is ready.

## Step 2: Install and load the modules

1. Refresh the [catalogue](../../get-started/glossary.md#catalogue):

   ```bash
   logosctl catalog refresh
   ```

   **Expected result:** `{"success":true}`.

1. Install the [delivery module](../../get-started/glossary.md#delivery-module) from the official catalogue, together with its optional dependencies:

   ```bash
   logosctl package install delivery_module --version 0.4.1 --yes
   ```

   - The download can take 10 minutes or more, and prints no progress.

   **Expected result:** `"status":"ok"`, with `"installed":["rln_lez_module","membership_allocation_client_module","rln_module","delivery_module","libp2p_module"]`, in any order. `libp2p_module` is listed under `optional_packages` with version `1.1.2` or later.

1. Load the delivery module:

   ```bash
   logosctl module load delivery_module
   ```

   **Expected result:** `"status":"ok"`, `"version":"0.4.1"`, with `libp2p_module`, `rln_module`, `rln_lez_module`, and `membership_allocation_client_module` listed in `"dependencies_loaded"`, in any order.

## Step 3: Create and start the delivery node

1. Capture the node's events in the background. The watcher only sees events emitted after it attaches, so start it first:

   ```bash
   logosctl --json watch delivery_module > events.jsonl 2>&1 &
   ```

   - Each run overwrites `events.jsonl`, so old events can't be mistaken for new ones. The watcher exits when you stop the daemon.

1. Write the node config:

   ```bash
   cat > node.json <<'EOF'
   {"preset": "logos.test", "messagingOverrides": {"pluginKadDiscovery": true}}
   EOF
   ```

   | Field | Purpose |
   |:------|:--------|
   | `preset` | `logos.test` brings the network settings (cluster 2, sharding, entry nodes, RLN) and the DHT bootstrap peers. |
   | `messagingOverrides` | Per-layer settings. Keep extra keys inside it: a bare top-level key switches parsing to the legacy flat shape and the preset is ignored. |
   | `messagingOverrides.pluginKadDiscovery` | `true` hands service discovery to `libp2p_module`. Leave it out to run the node's internal discovery, with no `libp2p_module` needed. Also accepted as `plugin-kad-discovery`. |
   | `messagingOverrides.kad-bootstrap-node` | Optional. Extra DHT bootstrap peers, added to those the preset brings, as full multiaddrs ending in `/p2p/<peerId>`. |
   | `messagingOverrides.kad-service-lookup-interval` | Optional. Seconds between `/logos/delivery` lookups. Default `60`. |
   | `messagingOverrides.kad-random-lookup-interval` | Optional. Seconds between random DHT walks. Default `0` (off). |
   | `messagingOverrides.tcp-port`, `messagingOverrides.discv5-udp-port` | Optional. Ports of the delivery node itself; the OS assigns them when unset. |

1. Create the node:

   ```bash
   logosctl --json call delivery_module createNode @$PWD/node.json
   ```

   **Expected result:** `"success":true`.

1. Start the node:

   ```bash
   logosctl --json call delivery_module start
   ```

   - `start` returns at once, always with `"success":true`. The node comes up in the background and reports the outcome as an event.

1. Wait about 15 seconds for the node to come up and run its first lookup, then check its events:

   ```bash
   sleep 15
   grep -E 'nodeStarted|connectionStateChanged' events.jsonl
   ```

   **Expected result:** a `nodeStarted` event with `"arg0":true`, and `connectionStateChanged` events, for example:

   ```text
   {"data":{"arg0":"PartiallyConnected",...},"event":"connectionStateChanged",...}
   {"data":{"arg0":true,"arg1":"",...},"event":"nodeStarted",...}
   ```

   - The connection state can move between `PartiallyConnected`, `Connected`, and `Disconnected` while the node runs, and may not reach `Connected` within the first 15 seconds. The Relay check in [Step 5](#step-5-list-the-discovered-delivery-nodes) is the reliable signal.
   - A `nodeStarted` event with `"arg0":false` carries the reason in `arg1` and is followed by `nodeStopped`: the node has stopped itself. See [Troubleshooting](#troubleshooting-libp2p-service-discovery).

## Step 4: Check that discovery runs on libp2p_module

1. Wait until the node has advertised itself, up to 2 minutes after `start`, then read the trace file:

   ```bash
   sleep 120
   cat disco.trace
   ```

   **Expected result:**

   ```text
   [HH:MM:SS] ---- bringing up the libp2p backend ----
   [HH:MM:SS] libp2p createNode        OK  bootstrapNodes=N
   [HH:MM:SS] libp2p PeerId             12D3Koo...
   [HH:MM:SS] libp2p Multiaddrs         ["/ip4/127.0.0.1/tcp/PORT"]
   [HH:MM:SS] libp2p backend ready
   [HH:MM:SS] start                  OK (backend already running)
   [HH:MM:SS] discoRegisterInterest  OK             key=/logos/delivery
   [HH:MM:SS] discoLookup            OK             key=/logos/delivery records=N peers=[...]
   [HH:MM:SS] discoStartAdvertising  ->  key=/logos/delivery dataLen=N recordLen=N advertLen=N
   [HH:MM:SS] discoStartAdvertising  OK             key=/logos/delivery data=...
   [HH:MM:SS] discoLookup            OK             key=/logos/delivery records=N peers=[...]
   ```

   - The first lookup runs a few seconds after `start`, then every 60 seconds.
   - The node holds its first advert for up to 2 minutes, until it knows whether it can act as a [Mix](../../get-started/glossary.md#mix) node. Without a Mix RLN membership it then advertises without Mix. A later `discoStopAdvertising` followed by `discoStartAdvertising` is the node refreshing its record.
   - `peers=[...]` shows the last 8 characters of each [peer ID](../../get-started/glossary.md#peer-id). After the first advert it can include your node's own record.

## Step 5: List the discovered delivery nodes

1. Look up the `/logos/delivery` service, filter out your own node, and keep only `logos.test` (cluster 2) records:

   ```bash
   ME=$(logosctl --json call delivery_module getNodeInfo MyPeerId | jq -r '.result.value')
   logosctl --json call libp2p_module discoLookup /logos/delivery "" \
     | jq --arg me "$ME" '[.result.value[]
         | select(.peerId != $me)
         | select(.services[] | select(.id == "/logos/delivery")
                  | .data | @base64d | @base64d | explode | (.[1] * 256 + .[2]) == 2)
         | .peerId]'
   ```

   **Expected result:** a non-empty array of peer IDs: the `logos.test` fleet's delivery nodes, and any other node running this procedure. Each record in `.result.value` carries `peerId`, `addrs`, `seqNo`, and `services`.

   - `MyPeerId` is the delivery node's peer ID, which its DHT record carries. It differs from the `libp2p PeerId` in `disco.trace`, which belongs to the `libp2p_module` host that publishes the record.
   - `logos.test` and `logos.dev` nodes share one DHT, so the raw lookup can also return `logos.dev` (cluster 3) nodes. Bytes 1 and 2 of the `/logos/delivery` service data hold the cluster ID. `delivery_module` drops records of other clusters on its own; the `jq` filter does the same for this listing.

1. Confirm the node also joined [Relay](../../get-started/glossary.md#relay) through the discovery built into the preset:

   ```bash
   logosctl --json call delivery_module getNodeInfo Metrics | jq -r '.result.value' \
     | grep -E '^logos_delivery_connected_peers\{.*relay'
   ```

   **Expected result:** the `direction="Out"` value is above `0`.

1. Stop the daemon when you're finished:

   ```bash
   logosctl daemon stop
   ```

   - This unloads the modules. The installed packages and the downloaded data stay in `~/.logosctl` (or `$LOGOSCTL_CONFIG_DIR`) and take up about 600 MB. To run the node again, start the daemon as in [Step 1](#step-1-start-the-daemon), then repeat `module load`, the event watcher, `createNode`, and `start`.

## Troubleshooting libp2p service discovery

### Lookups time out or return few nodes

An occasional `Failed to lookup: timeout`, in `disco.trace` or from the Step 5 command, is normal: the node retries every 60 seconds, and you can run the command again. If lookups keep returning few nodes, or only your own, and the daemon log shows many `Total outgoing connections limit reached` lines from `libp2p_module`, check that the daemon was started with the raised limits in `LIBP2P_MODULE_CONFIG`, as in [Step 1](#step-1-start-the-daemon). To change them, stop the daemon, start it again, and repeat from `module load`.

If every lookup times out, check that your firewall allows outbound TCP on port `30304`, which the DHT bootstrap peers use.

### `nodeStarted` reports `createNode: expected a result object, got null`

The installed `libp2p_module` is older than this `delivery_module` needs; version 1.0.0 lacks the API the delivery module configures it through. `disco.trace` shows `libp2p createNode REFUSED`, and the node stops itself. Run `logosctl package install libp2p_module --yes`, restart the daemon, and repeat [Step 2](#step-2-install-and-load-the-modules) and [Step 3](#step-3-create-and-start-the-delivery-node).

### `nodeStarted` reports `libp2p_module is not available (not installed or not loaded)`

`libp2p_module` is not installed: `module load delivery_module` reported it under `optional_skipped` with reason `not_installed`. The node stops 15 to 20 seconds after `start`. Install it as in the previous entry, or remove `pluginKadDiscovery` from `node.json` to run internal discovery.

### `jq` prints `Cannot iterate over null` or `disco.trace` does not exist yet

The checks ran before the node came up, or the lookup failed: `.result.value` is `null` whenever `success` is `false`. Wait a few seconds and run them again. If the error persists, run the `logosctl` call without `jq` and read `.result.error`. For a timeout, see [Lookups time out or return few nodes](#lookups-time-out-or-return-few-nodes).

### `disco.trace` stays empty

`LD_DISCO_TRACE` was not set on the `daemon start` command; the modules only see the daemon's environment. Stop the daemon and start it again with the variable set.

### Other nodes find this node's record but cannot dial it

`libp2p_module` listens only on `/ip4/127.0.0.1/tcp/0` by default, so your node can look others up but they cannot reach its discovery host. Add a reachable interface and a fixed port to `LIBP2P_MODULE_CONFIG` on the `daemon start` command, as inline JSON or a path to a JSON file:

```bash
LIBP2P_MODULE_CONFIG='{"addrs":["/ip4/0.0.0.0/tcp/45000"],"transport":"tcp","maxConnections":100,"maxInConnections":50,"maxOutConnections":50}' \
LD_DISCO_TRACE=$PWD/disco.trace \
  logosctl daemon start --detach
```

`delivery_module` always sets `bootstrapNodes`, `mountKad`, and `mountServiceDiscovery` itself, overriding any values in this variable.

### `package install` can't find `delivery_module` or `libp2p_module`

The session's catalogue index is stale. Run `logosctl catalog refresh` and try again.

### Every command fails with `no daemon`

The command isn't using the daemon's session. Check that `LOGOSCTL_CONFIG_DIR` and `TMPDIR` are set the same way as when you started the daemon; the daemon's local socket lives in `TMPDIR`. This procedure sets neither, so the daemon uses `~/.logosctl` and your system's default `TMPDIR`.

On macOS, a long custom `TMPDIR` causes the same error, because socket paths are limited to 104 bytes: `daemon start` reports success, and every later command fails. Use a shorter path, such as `/tmp`.

### Logs and trace files contain identifying data

`~/.logosctl/logs/daemon.log` and the `LD_DISCO_TRACE` file contain peer IDs and IP addresses. Redact them before attaching either to a public issue.

## Next steps

- [Run a Delivery node from the CLI](./run-delivery-node-from-cli.md)
- [Use the Delivery module API in an app](./use-delivery-module-api-in-app.md)
