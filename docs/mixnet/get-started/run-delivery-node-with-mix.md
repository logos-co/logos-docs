---
title: Run a Logos Delivery node with Mix
doc_type: procedure
user_type: cli_user
product: mixnet
topics: [mix, messaging, RLN, delivery]
steps_layout: sectioned
authors: jm-clius, kashepavadan
owner: logos
doc_version: 1
slug: run-delivery-node-with-mix
sidebar_position: 3
---

# Run a Logos Delivery node with Mix

#### Start a Logos Delivery node with Mix on the testnet, get its two RLN memberships, send a message anonymously through the mixnet, and forward other nodes' mix traffic.

:::tip[Version]
This document is accurate for **Testnet v0.4.0**.
:::

[Mix](../../get-started/glossary.md#mix) hides who sent a message. Each message travels through several mix nodes, and no node on the path knows both the sender and the recipient. Mix and [Logos Delivery](../../get-started/glossary.md#logos-delivery) ship as one [module](../../get-started/glossary.md#module), `delivery_module`, because each needs the other. Mix uses Delivery against spam: every hop publishes its Rate-Limiting Nullifier (RLN) proof metadata on Delivery's [Relay](../../get-started/glossary.md#relay) network, so nodes can spot a membership being reused. Delivery uses Mix to publish with sender anonymity, through one setting, `anonymityLevel`.

This procedure runs a Delivery node with `logosctl` on the `logos.test` network, sending through Mix only. The node holds two RLN memberships on the [Logos Execution Zone](../../get-started/glossary.md#logos-execution-zone) (LEZ): a Relay membership for Delivery's messages, and a Mix membership for mix traffic. It gets both from a membership allocator on the testnet, so you need no LEZ tokens. The [mixnet](../../get-started/glossary.md#mixnet) is only as strong as its pool of mix nodes, so every [Core node](../../get-started/glossary.md#core-node) that runs Mix makes it stronger. This procedure is intended for operators who want to send anonymously or add a mix node to the testnet.

:::info[Prerequisites]

- Linux (x86-64).
- [`logosctl`](https://github.com/logos-co/logos-logoscore-cli/releases/tag/0.4.0) 0.4.0 or later.
   - Install it by running `curl -fsSL https://raw.githubusercontent.com/logos-co/logos-docs/main/resources/scripts/install-logosctl.sh | sudo sh`
- `jq`.
- Outbound access to the `logos.test` fleet on TCP port `30303`, and to `testnet.lez.logos.co` (HTTPS).
- To forward other nodes' traffic as an intermediate or exit hop: a publicly reachable address with inbound TCP open to the node's listening port. A node that isn't reachable isn't chosen as a hop.
- 1 vCPU, 1 GB of RAM, and about 500 MB of free disk space.

:::

## What to expect

- You can run a Core Delivery node on `logos.test` that sends only through Mix and forwards other nodes' mix traffic.
- You can get the node's RLN Relay and Mix memberships from an allocator, without holding LEZ tokens.
- You can send a message through the mixnet and read the node's mix counters to see the roles it played.

## Step 1: Set up a session directory

The node runs in its own `logosctl` session, which holds its configuration, modules, data, and logs.

1. Set the session directory, create it, and change into it:

   ```bash
   export LOGOSCTL_CONFIG_DIR=$HOME/mix-node
   mkdir -p $LOGOSCTL_CONFIG_DIR && cd $LOGOSCTL_CONFIG_DIR
   ```

   - Every shell that talks to this node needs `LOGOSCTL_CONFIG_DIR` set to the same path.

## Step 2: Install the modules and start the daemon

1. Start the daemon:

   ```bash
   logosctl daemon start --detach
   ```

   **Expected result:** `Daemon started (pid N)` and the path of its log, `$LOGOSCTL_CONFIG_DIR/logs/daemon.log`.

1. Install the [delivery module](../../get-started/glossary.md#delivery-module) and the modules it uses from the official [catalogue](../../get-started/glossary.md#catalogue):

   ```bash
   logosctl package install delivery_module rln_module rln_lez_module \
     membership_allocation_client_module libp2p_module -y
   ```

   **Expected result:** `delivery_module` 0.4.0 or later is installed, with the other four modules.

   | Module | Role |
   |:---|:---|
   | `delivery_module` | The Delivery node, with Mix built in. |
   | `rln_module` | RLN memberships and proofs. |
   | `rln_lez_module` | Reads the RLN registries on LEZ and registers memberships. |
   | `membership_allocation_client_module` | Asks membership allocators for memberships. |
   | `libp2p_module` | Peer and service discovery. |

1. Load the delivery module:

   ```bash
   logosctl module load delivery_module
   ```

   **Expected result:** the module loads with its dependencies:

   ```json
   {"dependencies_loaded":["rln_module","membership_allocation_client_module","libp2p_module","rln_lez_module"],"module":"delivery_module","status":"ok","version":"0.4.0"}
   ```

## Step 3: Create the node

1. Capture the node's events in the background. The watcher only sees events emitted after it attaches, so start it first:

   ```bash
   logosctl --json watch delivery_module >> events.jsonl 2>&1 &
   ```

1. Create a Core node on `logos.test` that sends only through Mix:

   ```bash
   logosctl call delivery_module createNode '{"mode":"Core","preset":"logos.test","messagingOverrides":{"anonymityLevel":"Required"}}'
   ```

   **Expected result:** `"success":true`.

   | Key | Values | This procedure |
   |:---|:---|:---|
   | `mode` | `Core`, `Edge` | `Core`. Only Core nodes forward mix traffic. |
   | `preset` | `logos.dev`, `logos.test` | `logos.test`, the testnet, which runs Mix and RLN. |
   | `messagingOverrides.anonymityLevel` | `None`, `Preferred`, `Required` | `Required`. |

   | Anonymity level | What a send does |
   |:---|:---|
   | `None` | Publishes directly. Mix isn't mounted. |
   | `Preferred` | Publishes through Mix when a mix path is available, and directly otherwise. The default on `logos.test`. |
   | `Required` | Publishes through Mix only. A send fails if there's no mix path, and never falls back. |

## Step 4: Get the RLN memberships

Creating the node starts the RLN module on the two registries that the `logos.test` preset names. The RLN module first asks the membership allocators it finds through discovery. If an allocator with capacity is running, it registers both memberships for the node, usually within a few minutes.

1. Read the RLN state, and keep the registry IDs and RLN identifiers it names:

   ```bash
   S=$(logosctl --json call delivery_module rlnState)
   echo "$S" | jq .result.value
   ```

   **Expected result:** `"state":"Ready"`, with a relay registry and a Mix registry:

   ```text
   "mixRateLimit": 100, "mixRegistryId": "logos:testnet:2756ac22…", "mixRlnIdentifier": "6d69782d…",
   "rateLimit": 600, "registryId": "logos:testnet:e7224061…", "rlnIdentifier": "5e269b6a…", "state": "Ready"
   ```

   - `Ready` means that the RLN backend started, not that the node holds a membership.

1. Check the Relay membership:

   ```bash
   logosctl call rln_module get_membership_state \
     "$(echo "$S" | jq -r .result.value.registryId)" "str:$(echo "$S" | jq -r .result.value.rlnIdentifier)"
   ```

1. Check the Mix membership:

   ```bash
   logosctl call rln_module get_membership_state \
     "$(echo "$S" | jq -r .result.value.mixRegistryId)" "str:$(echo "$S" | jq -r .result.value.mixRlnIdentifier)"
   ```

   **Expected result:** repeat both calls until each reports `"state":"active"`. The Relay membership has a `rate_limit` of `600` and the Mix membership one of `100`:

   ```json
   {"leaf_index":33,"membership_hash":"<hash>","rate_limit":100,"registry_id":"logos:testnet:2756ac22…","state":"active"}
   ```

   - While the membership is being registered, `state` is `unknown` or `pending`.

1. Check which allocator registered each membership:

   ```bash
   grep 'provision' $LOGOSCTL_CONFIG_DIR/logs/daemon.log
   ```

   **Expected result:** one line for each registry:

   ```text
   provision logos:testnet:…: allocator 12D3KooW… (discovered) registered a registry-wide membership at rate 100
   ```

   - If no allocator grants a membership, the node falls back to registering it from its own LEZ wallet, and the log says `waiting for <account> to hold N native` instead. Fund that account as in [Fund the node's payer account](../../messaging/rln/register-rln-membership-on-lez-with-delivery-node.md#step-5-fund-the-nodes-payer-account), and the node registers by itself once the funds land.

## Step 5: Start the node

1. Start the node, and wait until it reports `nodeStarted`:

   ```bash
   logosctl call delivery_module start
   until grep -q nodeStarted events.jsonl; do sleep 1; done
   ```

   - `start` returns before the node is running. A `subscribe` sent before `nodeStarted` fails with `node is not started`.

1. Subscribe to a [content topic](../../get-started/glossary.md#content-topic):

   ```bash
   logosctl call delivery_module subscribe /my-app/1/hello/proto
   ```

   **Expected result:** `"success":true`.

1. Check the connection status:

   ```bash
   logosctl call delivery_module getConnectionStatus
   ```

   **Expected result:** repeat the call until it returns `"Connected"`. With `anonymityLevel` set to `Required`, the node reports `Disconnected` until it knows at least four mix nodes and one that serves [Light push](../../get-started/glossary.md#light-push) as an exit.

## Step 6: Send a message through Mix

1. Send a message:

   ```bash
   echo "hello through the mixnet" > msg.txt
   logosctl call delivery_module send /my-app/1/hello/proto @$PWD/msg.txt
   ```

   **Expected result:** `"success":true`, with the message's request ID as the value.

1. Check the node's events for the outcome:

   ```bash
   grep -E '"message(Propagated|Sent|Error)"' events.jsonl
   ```

   **Expected result:** `messagePropagated`, then `messageSent`, each carrying the request ID. A `messageError` event means the send failed; its data carries the reason. See [Troubleshooting](#troubleshooting).

1. Read the node's mix counters:

   ```bash
   logosctl call delivery_module getNodeInfo Metrics | grep -oE 'mix_(pool_size|messages_(forwarded|recvd)_total\{[^}]*\}) [0-9.]+'
   ```

   **Expected result:**

   ```text
   mix_pool_size 12.0
   mix_messages_forwarded_total{type=\"Entry\"} 1.0
   ```

   `mix_pool_size` is how many usable mix nodes this node knows, at least four. The `Entry` counter counts the mix packets this node sent into the mixnet. As other nodes' traffic passes through, the counters show this node's other roles too:

   | Counter | This node's role |
   |:---|:---|
   | `mix_messages_forwarded_total{type="Entry"}` | Sender: built a mix packet and sent it to the first hop. |
   | `mix_messages_forwarded_total{type="Intermediate"}` | Intermediate hop: forwarded another node's packet. |
   | `mix_messages_recvd_total{type="Exit"}` | Exit: received a packet at the end of its path and published the message to Relay. |
   | `mix_messages_forwarded_total{type="Reply"}` | Exit: sent the acknowledgement back to the sender through the mixnet. |

   Each message's hops are chosen at random from the pool, so on a large network the intermediate and exit counters grow slowly. To see them sooner, run a second node on another host and send from it.

## Monitor the node

**RLN quota.** The node spends its Mix membership for every mix proof it makes: one when it sends, and one for each hop it forwards. It spends its Relay membership for ordinary messages and for each hop's proof metadata. To see what's left in the current epoch of each membership:

```bash
S=$(logosctl --json call delivery_module rlnState)
NOW=$(date +%s)
logosctl call rln_module get_epoch_quota "$(echo "$S" | jq -r .result.value.mixRegistryId)" "str:$(echo "$S" | jq -r .result.value.mixRlnIdentifier)" "str:$NOW"
logosctl call rln_module get_epoch_quota "$(echo "$S" | jq -r .result.value.registryId)" "str:$(echo "$S" | jq -r .result.value.rlnIdentifier)" "str:$NOW"
```

Each call returns `{"epoch_index": …, "rate_limit": …, "remaining": …}`. The Mix epoch is 10 seconds and the Relay epoch is 600 seconds.

**Log lines.** These lines show how Mix is doing:

```bash
grep -E 'Mounting mix protocol|Mix cannot publish yet|Mix pool too small|No mix pool member|SPAM_' $LOGOSCTL_CONFIG_DIR/logs/daemon.log
```

**Restarts.** The daemon doesn't remember the node. To change settings, or after a reboot, stop the daemon with `logosctl daemon stop`, start it again, and repeat Step 2 to Step 5 except the installation. The memberships are kept, so nothing is registered again.

## Troubleshooting

### `getConnectionStatus` stays `Disconnected`

With `Required`, Mix needs at least four mix nodes and one that serves Light push as an exit. The log names which is missing: `Mix pool too small: N < 4`, or `No mix pool member serves lightpush`. Wait a few minutes for discovery to fill the pool.

### A membership stays `unknown` or `pending`, and the log says `waiting for … to hold … native`

No allocator granted the membership, so the node fell back to registering it from its own wallet. Fund the account the log names, as in [Step 4](#step-4-get-the-rln-memberships), or restart the daemon later to ask the allocators again.

### A send ends with `messageError` and `Unable to send within the delivery window`

The node sent the message into the mixnet but got no acknowledgement in time. Check that `getConnectionStatus` is `Connected`, then send again. If the daemon log contains `ENR carries no reachable host, so peers cannot dial this node`, the node isn't publicly reachable; run it on a host with a public address and an open listening port.

### `subscribe` fails with `node is not started`

`subscribe` was sent before the node finished starting. Wait for the `nodeStarted` event, as in [Step 5](#step-5-start-the-node), and subscribe again.

### Messages aren't delivered to a subscribed topic

A `subscribe` sent straight after `start` may not take effect. Subscribe again once `getConnectionStatus` is `Connected`.

### The node has no connections after a second `createNode`

Creating a node again inside a running daemon doesn't reconnect it to its peers. Stop the daemon with `logosctl daemon stop`, start it again, and run `createNode` once.

### The log shows `Proof generation time exceeds sampled sender delay`

Making a mix proof can take longer than the random delay chosen for that hop. This is expected on the testnet; no action is needed.

### `mix_messages_error_total{error="SPAM_…"}` grows

A packet arrived with an RLN proof that didn't validate. Report it, with the log lines around it, in the [`logos-delivery-module`](https://github.com/logos-co/logos-delivery-module/issues) repository.

### Known constraints

- A node that isn't publicly reachable, or runs as `Edge`, is never chosen as an intermediate or exit hop. Such a node can still send messages via Mix, but its acknowledgements can't reach it, meaning each send ends in `messageError`.
