---
title: Run an RLN membership allocator
doc_type: procedure
user_type: cli_user
product: messaging
topics: [messaging, LEZ, RLN, mix]
steps_layout: sectioned
authors: adklempner, kashepavadan
owner: logos
doc_version: 1
slug: run-rln-membership-allocator
sidebar_position: 3
---

# Run an RLN membership allocator

#### Fund an allocator on the Logos Execution Zone and register RLN Relay and Mix memberships for other nodes on the testnet, so they can publish without holding LEZ tokens.

:::tip[Version]
This document is accurate for **Testnet v0.4.0**.
:::

Every [Logos Delivery](../../get-started/glossary.md#logos-delivery) node needs a Rate-Limiting Nullifier (RLN) membership on the [Relay](../../get-started/glossary.md#relay) registry to publish, and every node that runs [Mix](../../get-started/glossary.md#mix) needs a second membership on the Mix registry to forward mix traffic. Both registries live on the [Logos Execution Zone](../../get-started/glossary.md#logos-execution-zone) (LEZ), and registering costs native LEZ tokens. An allocator pays for these registrations on behalf of the nodes that ask, after checking each request against an authentication rule you choose.

Delivery nodes on the testnet find allocators through service discovery and ask them for memberships before paying for one themselves. This procedure sets up an allocator with `logosctl`: the `membership_allocation_module` [module](../../get-started/glossary.md#module) serves requests, `rln_lez_module` holds the payer account that pays for every registration, and `libp2p_module` runs the libp2p node that other nodes reach the allocator through. It is intended for operators who want to make the testnet easier to join.

:::info[Prerequisites]

- Linux (x86-64), on a CPU with ADX and BMI2 support, such as Intel Broadwell or later, or any AMD Zen. On an older CPU, or in a virtual machine whose CPU model hides these features, `rln_lez_module` crashes with `signal 4` as it loads. Check with `grep -o -w -E 'adx|bmi2' /proc/cpuinfo | sort -u`, which prints both `adx` and `bmi2` on a supported CPU.
- [`logosctl`](https://github.com/logos-co/logos-logoscore-cli/releases/tag/0.4.0) 0.4.0 or later.
   - Install it by running `curl -fsSL https://raw.githubusercontent.com/logos-co/logos-docs/main/resources/scripts/install-logosctl.sh | sudo sh`
- `jq` and `openssl`.
- A public, stable IP address with inbound TCP port `9100` open, and outbound access to `testnet.lez.logos.co` (HTTPS) and to the `logos.test` fleet on TCP port `30304`.
- 2 vCPU, 2–4 GB of RAM, and about 20 GB of free disk space. The daemon and its modules use about 280 MB of memory when idle.
- Native LEZ tokens on the testnet to fund the allocator's payer [account](../../get-started/glossary.md#account), and a [LEZ CLI wallet](../../lez/get-started/run-lez-wallet-via-cli.md) that holds them. Each node that takes both memberships costs about `150000000` to `250000000`.

:::

## What to expect

- You can run an allocator that registers RLN Relay and Mix memberships on LEZ for nodes that ask for them.
- You can fund the allocator's payer account and check its balance as it pays for registrations.
- You can confirm each registration from the daemon log, and choose who may request a membership.

## Step 1: Set up a session directory

The allocator runs in its own `logosctl` session, which holds its configuration, modules, data, and logs.

1. Set the session directory and create it:

   ```bash
   export LOGOSCTL_CONFIG_DIR=$HOME/rln-allocator
   mkdir -p $LOGOSCTL_CONFIG_DIR
   ```

   - Every shell that talks to this daemon needs `LOGOSCTL_CONFIG_DIR` set to the same path.

## Step 2: Install the modules and start the daemon

All three modules come from the official [catalogue](../../get-started/glossary.md#catalogue).

1. Start the daemon:

   ```bash
   logosctl daemon start --detach
   ```

   **Expected result:** `Daemon started (pid N)` and the path of its log, `$LOGOSCTL_CONFIG_DIR/logs/daemon.log`.

1. Install the libp2p, LEZ RLN, and allocator modules:

   ```bash
   logosctl package install libp2p_module rln_lez_module membership_allocation_module -y
   ```

   **Expected result:** `libp2p_module` 1.1.2, `rln_lez_module` 6.3.2, and `membership_allocation_module` 0.1.3, or later.

1. Check the daemon:

   ```bash
   logosctl status
   ```

   **Expected result:** the daemon's entry reads `"status":"running"`.

## Step 3: Find the payer account

`rln_lez_module` keeps a LEZ wallet whose payer account pays for every registration. The wallet stays idle until it knows which network to use.

1. Load the LEZ RLN module and point it at the testnet:

   ```bash
   logosctl module load rln_lez_module
   logosctl call rln_lez_module use_network testnet
   ```

   **Expected result:** `"accepted":true,"network":"testnet"`.

1. Read the wallet status:

   ```bash
   logosctl call rln_lez_module wallet_status
   ```

   **Expected result:**

   ```json
   {"detail":"","network":"testnet","payer":"<payer>","payer_public_key":"<initial key>","ready":true,"state":"ready"}
   ```

   - While the wallet syncs, `state` is `pending`. Repeat the call after a few seconds.
   - `payer` is the payer's account ID in hex. `payer_public_key` is its initial key, which you need to fund an account that has never been used.

## Step 4: Fund the payer account

Every registration pays the registry's price (rate limit × the registry's price per unit) plus a gas fee. The payer must also hold a fee reserve before a registration is submitted, and gets back the part it doesn't spend. The reserve scales with the next block's base fee, so it ranges from about `90000000` to `180000000`. The `insufficient_balance` log line in [Troubleshooting](#the-log-shows-insufficient_balance) gives the exact figure. A registration costs about `70000000` to `130000000`, so a node that takes both memberships costs about `150000000` to `250000000`.

1. From your LEZ CLI wallet, send native tokens to the payer's initial key. Replace `<your-account-id>` with a funded public account of yours, `<initial key>` with `payer_public_key` from Step 3, and `<amount>` with what you want the allocator to spend:

   ```bash
   wallet auth-transfer send \
       --from Public/<your-account-id> \
       --to-initial-key <initial key> \
       --amount <amount>
   ```

   - Fund at least `250000000` so the payer can cover the fee reserve and its first registration.
   - Once the payer has been used, send further top-ups with `--to Public/<base58 account ID>` instead. Read the payer's base58 account ID from the module's wallet:

     ```bash
     jq -r '.key_chain.accounts[0].Public.account_id' $LOGOSCTL_CONFIG_DIR/data/rln_lez_module/*/wallet-home/storage.json
     ```

1. Check the payer's balance. An empty argument means this module's own payer:

   ```bash
   logosctl call rln_lez_module get_native_balance ""
   ```

   **Expected result:** `{"account":"<payer>","balance":"<amount>"}`, with the amount you sent.

## Step 5: Start the allocator's libp2p node

Nodes reach the allocator over libp2p and find it through service discovery on the testnet's Kademlia DHT. The node needs a fixed identity, so that its peer ID survives restarts, and the six `logos.test` Kademlia nodes as bootstrap peers.

1. Generate the node's private key once, and keep it:

   ```bash
   [ -f $LOGOSCTL_CONFIG_DIR/libp2p.key ] || {
     echo "08021220$(openssl rand -hex 32)" > $LOGOSCTL_CONFIG_DIR/libp2p.key
     chmod 600 $LOGOSCTL_CONFIG_DIR/libp2p.key
   }
   ```

1. Write the node's configuration:

   ```bash
   cat > $LOGOSCTL_CONFIG_DIR/libp2p.json <<EOF
   {"addrs":["/ip4/0.0.0.0/tcp/9100"],
    "privKey":"$(cat $LOGOSCTL_CONFIG_DIR/libp2p.key)",
    "mountKad":true,"mountServiceDiscovery":true,
    "bootstrapNodes":[
     {"peerId":"16Uiu2HAmPRGrrnz7MuSedbQhyPcSq3WhcEU8UoEL4i3F2P1n2zah","addrs":["/dns4/node-01.do-ams3.logos.test.status.im/tcp/30304"]},
     {"peerId":"16Uiu2HAkx5NJcdztNbY9PXzkebJczz5hPLMzKxwEPUFT6Qzzxsxt","addrs":["/dns4/node-02.do-ams3.logos.test.status.im/tcp/30304"]},
     {"peerId":"16Uiu2HAmPWyVUVYcMQkfUfUvUf1p41k1juvennoTBdRbYnoRUuPS","addrs":["/dns4/node-01.gc-us-central1-a.logos.test.status.im/tcp/30304"]},
     {"peerId":"16Uiu2HAmNc1nzAbk5kDRXXUMYNDsJmrHampys3c85VxeCCGn7wLL","addrs":["/dns4/node-02.gc-us-central1-a.logos.test.status.im/tcp/30304"]},
     {"peerId":"16Uiu2HAmUPTW6pFsYi77gtaVEcSgnt9YGbFnWveGVoek2F1dXRe1","addrs":["/dns4/node-01.ac-cn-hongkong-c.logos.test.status.im/tcp/30304"]},
     {"peerId":"16Uiu2HAm7fSsQ1Vhp9zyoGgJtiU4HfD8ciLtKiUV7C8W6asHucwq","addrs":["/dns4/node-02.ac-cn-hongkong-c.logos.test.status.im/tcp/30304"]}]}
   EOF
   chmod 600 $LOGOSCTL_CONFIG_DIR/libp2p.json
   ```

   | Key | Purpose |
   |:---|:---|
   | `addrs` | Listen addresses. Port `9100` must be reachable from the internet. |
   | `privKey` | The node's private key, which fixes its peer ID. Without it the node gets a new peer ID on every start. |
   | `mountKad` | Joins the Kademlia DHT. |
   | `mountServiceDiscovery` | Lets the allocator advertise its service, so nodes can find it. |
   | `bootstrapNodes` | The `logos.test` Kademlia nodes the node joins the DHT through. |

1. Load the libp2p module, create the node from the file, and start it:

   ```bash
   logosctl module load libp2p_module
   logosctl call libp2p_module createNode @$LOGOSCTL_CONFIG_DIR/libp2p.json
   logosctl call libp2p_module start
   ```

   **Expected result:** each call returns `"success":true`.

1. Read the node's peer ID:

   ```bash
   logosctl call libp2p_module getNodeInfo PeerId
   ```

   **Expected result:** a peer ID that starts with `16Uiu2HAm`. It stays the same across restarts, because it comes from `libp2p.key`.

## Step 6: Serve the testnet registries

The allocator serves the testnet's RLN Relay registry and its Mix registry. This step accepts one membership per libp2p peer on each registry.

1. Set the registries' config accounts:

   ```bash
   RELAY=e72240617cdefc92c4f7ec302bbc0127e74ea426ec5680fcea4ba3058071c834
   MIX=2756ac22cb2497e09aed09b7a9ff73d433b70218c9d0226291a1650ac23ea185
   ```

1. Write the allocator's configuration:

   ```bash
   cat > $LOGOSCTL_CONFIG_DIR/allocator.json <<EOF
   {"config":"$RELAY",
    "registries":[{"config":"$MIX","maxRateLimit":100}],
    "maxRateLimit":600,
    "authVerifiers":{"peer-any":{}},
    "consumedNullifiersPath":"$LOGOSCTL_CONFIG_DIR/nullifiers.json"}
   EOF
   ```

   | Key | Meaning | This procedure |
   |:---|:---|:---|
   | `config` | The default registry's config account. | The RLN Relay registry. |
   | `registries` | Further registries to serve, each with its own `maxRateLimit`. | The Mix registry, capped at `100`. |
   | `maxRateLimit` | The largest rate limit granted on the default registry. | `600`, the rate Delivery nodes ask for. |
   | `authVerifiers` | The authentication types the allocator accepts. Without it, the allocator is open to anyone. | `peer-any`. |
   | `consumedNullifiersPath` | Where spent credentials are recorded, so each one is used once. | `nullifiers.json` in the session directory. |
   | `advertiseAddrs` | Optional. Multiaddrs to advertise instead of the listen addresses. | Not set. |
   | `confirmBudgetSec` | Optional. How long a registration may take to show on chain before the request is answered unconfirmed. Defaults to `150`. Raising it much past the client's 350-second limit for the whole exchange has no effect. | Not set. |
   | `advertise` | Optional. Whether to publish the served registries through service discovery, so nodes can find the allocator. Defaults to `true`. Setting it to `true` on a node without discovery mounted is an error. | Not set, so the allocator advertises. |

   - If the host's network interface has a private address, the allocator would advertise that address. Add `"advertiseAddrs":["/ip4/<public-ip>/tcp/9100"]`, replacing `<public-ip>` with the host's public IP address.
   - To check the configuration before the payer is funded, add `"advertise":false`. The allocator then serves without publishing itself, so nodes on the testnet don't find it yet. Remove the key and run `serve` again when you're ready.

1. Load the allocator and start serving:

   ```bash
   logosctl module load membership_allocation_module
   logosctl call membership_allocation_module serve @$LOGOSCTL_CONFIG_DIR/allocator.json
   ```

   **Expected result:** the allocator reports that it mounted its protocol and advertised both registries:

   ```json
   {"mounted":true,"advertised":true,"registries":["<relay>","<mix>"],"serviceId":"/logos/paymaster/rln-membership/1.0.0",...}
   ```

## Step 7: Confirm that the allocator registers memberships

Nodes on the testnet find the allocator within a few minutes and ask it for memberships. Each registration takes about half a minute to a minute to land on LEZ.

1. Search the daemon log for registrations:

   ```bash
   grep -E "register_member\(watch\): registered at leaf" $LOGOSCTL_CONFIG_DIR/logs/daemon.log
   ```

   **Expected result:** one line for each membership registered for a requesting node:

   ```text
   [...] [info] [logos] [rln_lez_module] register_member(watch): registered at leaf 16
   [...] [info] [logos] [rln_lez_module] register_member(watch): registered at leaf 15
   ```

   A node that runs Mix gets two memberships, one on the Relay registry and one on the Mix registry.

1. Check that the payer's balance drops with each registration:

   ```bash
   logosctl call rln_lez_module get_native_balance ""
   ```

## Choose who can request a membership

With `peer-any`, a node authenticates with its libp2p peer identity. Any peer ID is accepted, and each peer ID can receive one membership on each registry. Peer IDs cost nothing to create, so anyone can drain the payer one peer ID at a time. That suits a testnet, not a network where the tokens have value.

The allocator verifies these authentication types itself, named `<scheme>-<authoriser>`:

| Scheme | `<authoriser>` values |
|:---|:---|
| `eth`, `lez`, `peer` | `allowlist`, `any` |
| `logos` | `allowlist`, `any`, `pow-claim` |
| `keycard` | `allowlist`, `any`, `attestation` |

Each entry of `authVerifiers` can carry a `config`. For example, `eth-allowlist` with a list of accepted Ethereum addresses:

```json
{"peer-any": {}, "eth-allowlist": {"config": {"allowlist": ["0x…"]}}}
```

The configuration keys of each type are in [`docs/auth-vectors.md`](https://github.com/logos-co/logos-membership-allocation-crates/blob/main/docs/auth-vectors.md) of `logos-membership-allocation-crates`. An entry with a `module` key hands its type to that module, which does the verification instead. For an example of custom authentication, see [Bubble2RLN](https://github.com/vpavlin/bubble2rln), where players earn a proof of work by playing a game and claim an RLN membership when they win. It was built on `rln_gifter_module`, which `membership_allocation_module` supersedes.

## Keep the allocator running

`createNode`, `start`, and `serve` aren't remembered across daemon restarts. After a restart or reboot, start the daemon, then run the `module load` and `call` commands of Step 5 and Step 6 again, for example from a start-up script. `libp2p.key` keeps the same peer ID.

Back up these files under `$LOGOSCTL_CONFIG_DIR`, and keep them across restarts:

| File | What it holds |
|:---|:---|
| `libp2p.key` | The allocator's libp2p identity. |
| `data/rln_lez_module/<id>/wallet-home/` | The payer's secret key. |
| `nullifiers.json` | Which peers have already claimed a membership. Without it, every peer can claim again. |

:::warning
The payer's wallet is stored unencrypted under `wallet-home/` unless `LEE_WALLET_PASSWORD` is set when the daemon starts. Restrict access to the host, and keep the backups private.
:::

## Troubleshooting

### `Error: No client config at …/client/config.yaml`

`LOGOSCTL_CONFIG_DIR` isn't set in this shell, or the daemon isn't running. Export the variable, then run `logosctl daemon start --detach`.

### `wallet_status` stays `pending` with `no network selected`

The LEZ RLN module doesn't know which network to use. Run `logosctl call rln_lez_module use_network testnet`.

### The log shows `insufficient_balance`

The log line reads `register_member: not submitting: insufficient_balance: payer … holds X, a registration needs Y (… price + … fee reserve …)`. The payer can't cover the price plus the fee reserve, so the requesting node falls back to paying for itself. Fund the payer as in [Step 4](#step-4-fund-the-payer-account). The node asks the allocator again after its next restart.

### Nodes stop getting memberships after a restart

The daemon doesn't remember `createNode`, `start`, or `serve`. Run Step 5 and Step 6 again.

### The peer ID starts with `12D3KooW`

`createNode` failed, for example because the `@` path to `libp2p.json` was wrong, and `start` started a default node instead. That node listens only on `127.0.0.1` on a random port, so nodes on the testnet can't reach it. Run `logosctl module unload libp2p_module`, then repeat [Step 5](#step-5-start-the-allocators-libp2p-node) from `module load`.

### `serve` reports `advertisedToPeers: 0`

The node has no peers yet, or can't reach the bootstrap peers. Check outbound TCP port `30304` to the fleet. The allocator places its advertisement again once peers connect.

### Nodes find the allocator but can't connect to it

The allocator advertised an address that other nodes can't reach, such as a private one. Check `logosctl call libp2p_module getNodeInfo Multiaddrs`, and set `advertiseAddrs` to the host's public address as in [Step 6](#step-6-serve-the-testnet-registries). Check that inbound TCP port `9100` is open.

### `libp2p_module` logs `ffi request still in flight … RET_STALE_WARN` every 5 seconds

A request is waiting for its registration to land on chain. This is expected while a registration is pending.

### Known constraints

- Registrations are processed one at a time, and each takes about half a minute to a minute to land. A burst of new nodes is served in turn.
- A request whose outcome is unknown, for example one that timed out, keeps that peer's credential spent and tied to the commitment it asked for. When the peer asks again for the same commitment, the allocator answers that the membership is granted once it is active on chain, and it refuses a request for any other commitment. A registration that the sequencer rejects at once, and that is confirmed absent from the chain, frees the credential instead.
