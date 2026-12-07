---
title: Run a decentralised LEZ sequencer
doc_type: procedure
user_type: node_operator
product: lez
topics: lez, sequencer, staking
steps_layout: sectioned
authors: schouhy, kashepavadan
owner: logos
doc_version: 1
slug: run-decentralised-lez-sequencer
sidebar_position: 1
---

# Run a decentralised LEZ sequencer

#### Stake a channel signing key into the LEZ sequencer committee and produce blocks on your round-robin turn.

:::tip[Version]
This document is accurate for **Testnet v0.4.0**.
:::

Zone sequencers order mempool transactions into blocks and inscribe them on the Zone's [channel](../../get-started/glossary.md#channel) on [Bedrock](../../get-started/glossary.md#bedrock). The LEZ is sequenced by a committee of sequencers who take turns doing this in a round-robin schedule. Anybody who meets the minimum stake can join the committee, and membership in the committee is granted automatically, without explicit approval.

This procedure shows how to build the sequencer from the [`v0.4.1`](https://github.com/logos-blockchain/logos-execution-zone/releases/tag/v0.4.1) release, set up a node home, stake its channel signing key, and confirm the node produces blocks on its turn. It's for operators who want to run a committee member, on a local network first or on the public testnet.

The stake is what makes misbehaviour costly. A member that inscribes an invalid or misplaced block is slashed, and slashing burns the key's whole stake. Being offline isn't slashed.

:::info[Prerequisites]

- A supported OS:
  - Linux
  - macOS

  The service setup in [Step 7](#step-7-run-the-node-as-a-service) is for Linux with systemd only.
- The [Rust toolchain](https://www.rust-lang.org/tools/install). `rustup` installs the pinned 1.98.1 on the first build.
- [`just`](https://github.com/casey/just), Python 3.
- For the public testnet:
  - A [Logos Blockchain node](../../blockchain/get-started/run-blockchain-node-from-cli.md) running blockchain module `0.4.0`, in `Online` mode.
  - A funded key in that node's wallet, such as the key funded by [mining](../../blockchain/get-started/run-blockchain-node-from-cli.md#step-4-mine-tokens-to-fund-your-node).
  - A [public account](../../get-started/glossary.md#public-account) holding at least the network's minimum stake plus a transaction fee, in an [LEZ CLI wallet](../get-started/run-lez-wallet-via-cli.md) from LEZ v0.4.1.
- For a local network:
   - [Docker](https://docs.docker.com/get-docker/).
:::

## What to expect

- You can run a sequencer that the committee accredits and that publishes LEZ blocks on its round-robin turn.
- You can check accreditation by finding your node's channel signing key in the channel's `accredited_keys`.
- You can leave the committee cleanly and get your stake back once the exit delay has passed.

## Step 1: Build the sequencer from the release tag

Run every command in this procedure from the repository root.

1. Clone the repository and check out the release:

   ```bash
   git clone https://github.com/logos-blockchain/logos-execution-zone.git
   cd logos-execution-zone
   git checkout v0.4.1
   ```

1. Build the wallet and the sequencer:

   ```bash
   cargo build --release -p wallet -p sequencer_service
   ```

   - This builds `sequencer_service` and `wallet` into `target/release`. `sequencer_service` sets up a node home, runs the node, and stakes its key and releases the stake.

1. Put the binaries on your `PATH`. Repeat this in every new terminal you open during the procedure:

   ```bash
   export PATH="$PWD/target/release:$PATH"
   ```

## Step 2: Choose the network to join

Join the public testnet, or start a local network to try the flow first. You only need one of the options below. Each one sets the shell variables that the rest of the procedure uses, so run the later steps in the same terminal.

### Option A—Join the public testnet

:::warning
The joining sequencer config for the public testnet isn't published with the v0.4.1 release. `lez/sequencer/service/networks/testnet.json` names channel `0101…01`, but the testnet runs on channel `0404…04`. Every node on a channel has to agree on its genesis and `channel_params`, so ask the LEZ team on the [Logos Discord](https://discord.gg/logosnetwork) for the current config before you continue.
:::

1. Set the variables for the testnet. Replace `<your-bedrock-node>` with your Logos Blockchain node's API address, and `<joining-config>` with the path to the testnet joining config:

   ```bash
   NODE_HOME=~/.logos-execution-zone/sequencer
   NODE_URL=http://<your-bedrock-node>
   CHANNEL_ID=0404040404040404040404040404040404040404040404040404040404040404
   CONFIG=<joining-config>
   NODE_RPC=http://127.0.0.1:3040
   SEQUENCER_RPC=https://testnet.lez.logos.co
   WALLET_HOME=~/.lee/wallet
   START_ARGS=(--bedrock-node-url "$NODE_URL")
   ```

   - `NODE_HOME` is a new directory that [Step 3](#step-3-set-up-the-node-home) creates. It holds the node's channel signing key, so it must not exist yet.
   - `SEQUENCER_RPC` is any committee member's RPC. `WALLET_HOME` is your LEZ CLI wallet, which must point at the testnet.
   - You can read the channel ID from the public sequencer with the `getChannelId` RPC method.

1. Set `FUNDING_KEY` to the public part of the funded key in your Logos Blockchain node's wallet:

   ```bash
   FUNDING_KEY=<bedrock-wallet-public-key>
   ```

### Option B—Start a local network

You need four terminals for this option. Run [Step 1](#step-1-build-the-sequencer-from-the-release-tag)'s `export PATH` in each one.

1. **In terminal 1**, clear the previous local run and start Bedrock. It stays in the foreground:

   ```bash
   just clean
   just run-bedrock
   ```

1. **In terminal 2**, start the first sequencer:

   ```bash
   just run-sequencer
   ```

   - On its first run, this sets up a home in `lez/sequencer/service/sequencer_home` from `lez/sequencer/service/networks/local.json`, with `--create-channel`. Creating the channel stakes this node's key at genesis.

   **Expected result:** the log shows `Channel does not exist yet; starting it as channel creator`, then `Published block` lines.

1. **In terminal 3**, import the accounts that the local genesis funds into the debug wallet:

   ```bash
   just wallet-import-test-accounts
   ```

   - The first import creates the debug wallet, so it asks for a new wallet password. Later wallet commands ask for it again.

   **Expected result:** the output lists two `Public/…` accounts. Record one of them: it pays the stake.

1. Still in terminal 3, check that the joining node's home doesn't exist yet. `just clean` doesn't remove it:

   ```bash
   ls ~/.logos-execution-zone/sequencer
   ```

   **Expected result:** `No such file or directory`. If the directory is left over from a previous local run, remove it. If it belongs to another node, such as a testnet one, keep it and use a different path for `NODE_HOME` in the next action.

1. Set the variables for the local network. Run the rest of the procedure in terminal 3, except where a step says otherwise:

   ```bash
   NODE_HOME=~/.logos-execution-zone/sequencer
   NODE_URL=http://localhost:18080
   CHANNEL_ID=0101010101010101010101010101010101010101010101010101010101010101
   CONFIG=lez/sequencer/service/networks/local.json
   NODE_RPC=http://127.0.0.1:3041
   SEQUENCER_RPC=http://127.0.0.1:3040
   WALLET_HOME=lez/wallet/configs/debug
   START_ARGS=(--rpc-listen-address 127.0.0.1:3041 --metrics-listen-address 127.0.0.1:9001)
   FUNDING_KEY=2e03b2eff5a45478e7e79668d2a146cf2c5c7925bce927f2b1c67f2ab4fc0d26
   ```

   - The first sequencer already holds ports 3040 and 9000, so the joining node takes 3041 and 9001.
   - `FUNDING_KEY` is the funded key of the local Bedrock node, the same one `just run-sequencer` uses.

## Step 3: Set up the node home

`sequencer_service setup` creates the node home. It submits nothing, so it doesn't need funds.

1. Create the node home:

   ```bash
   sequencer_service setup "$NODE_HOME" --config "$CONFIG" --funding-public-key "$FUNDING_KEY"
   ```

   - Without `--create-channel`, the node joins the channel instead of creating it.
   - A home that is already set up is refused. If the command fails, delete `$NODE_HOME` before you run it again.

   **Expected result:** the command prints `<NODE_HOME> is set up`, then `channel signing public key` followed by the key in hex, then `Pass that key to` `` `stake --sequencer-key` ``. The home contains:

   | File | Contents |
   |:---|:---|
   | `sequencer_config.json` | A copy of `$CONFIG`, with `home` set for this node and without the genesis. |
   | `channel_signing_key` | The key the node signs the channel with, which the stake accredits. |
   | `bedrock_funding_public_key` | `$FUNDING_KEY`, the Bedrock wallet key that pays the node's inscriptions. |

   :::danger
   `channel_signing_key` is the staked identity. If you lose it, you lose the seat. Back it up, restrict its permissions, and never run two nodes with the same key: two nodes inscribing for one key produce misplaced blocks, which are slashed.

   ```bash
   chmod 700 "$NODE_HOME"
   ```
   :::

1. Read the channel signing public key from the output into a variable for the next steps:

   ```bash
   SEQUENCER_KEY=<channel-signing-public-key>
   ```

## Step 4: Start the node and let it catch up

The node follows the chain as soon as it starts, and starts producing once the committee accredits its key. Start it in its own terminal, terminal 4 on a local network, and set `NODE_HOME`, `START_ARGS`, and `PATH` there too.

:::warning
Your Logos Blockchain node must be in `Online` mode before you can begin this step: `curl -s $NODE_URL/cryptarchia/info` must report `"state":"Online"`. While it's still `Bootstrapping`, the sequencer can't backfill the channel.
:::

1. Start the node:

   ```bash
   RUST_LOG=info,kameo=warn sequencer_service start "$NODE_HOME" "${START_ARGS[@]}"
   ```

   - The RPC listens on `127.0.0.1:3040` by default, and has no caller authentication. Only bind it to a public address with `--rpc-listen-address` if a firewall protects the port.

   **Expected result:**

   ```text
   Channel already exists; joining as a non channel creator
   ```

   If the node stops because the channel doesn't exist, the `channel_id` in its config is wrong or, on a local network, the first sequencer hasn't created the channel yet; see [Troubleshooting](#the-node-cant-find-the-channel).

1. Back in your working terminal, compare your node's last block ID with a committee member's. Repeat until they match:

   ```bash
   for rpc in "$NODE_RPC" "$SEQUENCER_RPC"; do
     curl -s -X POST -H 'Content-Type: application/json' \
       --data '{"jsonrpc":"2.0","method":"getLastBlockId","params":[],"id":1}' "$rpc"
     echo
   done
   ```

   - The node's RPC only starts listening once it has caught up on the channel. Until then, the line for `$NODE_RPC` is empty.

## Step 5: Stake the node's key

`sequencer_service stake` pays the stake from an account in your LEZ wallet, creates a new ownership account in the same wallet to hold it, and stakes the minimum unless you pass `--amount`. The ownership account holds the stake and receives the producer rewards, and the same wallet is needed to unstake.

1. Stake the key. Replace `<funded-account>` with the public account that pays the stake, such as one of the accounts imported in Option B:

   ```bash
   sequencer_service stake --wallet-home "$WALLET_HOME" \
       --sequencer-key "$SEQUENCER_KEY" --from Public/<funded-account>
   ```

   - The wallet asks for its password, or reads it from `LEE_WALLET_PASSWORD`.
   - The paying account needs the minimum stake plus the transaction's fee. On the public testnet, the minimum stake is `25000000000`. The local network's is `149`.

   **Expected result:** `Staking <amount> from <funded-account> into <ownership-account>: <tx hash>`, then `Included in block <n>`.

## Step 6: Confirm the key is accredited

The committee only changes on finalised state, and the change needs a member's turn plus co-signatures from two thirds of the members, so accreditation can take several minutes.

1. Check the channel until your key appears in `accredited_keys`:

   ```bash
   curl -s "$NODE_URL/channel/$CHANNEL_ID"
   ```

   **Expected result:** `{"accredited_keys":["<SEQUENCER_KEY>", ...], ...}`, with the value of `$SEQUENCER_KEY` in the list.

   - On a local network, `just committee-watch --sequencer "$NODE_RPC"` shows the stake config and the committee side by side.

1. Watch the node's log. From now on, it produces blocks on its turn, and logs a `Published block` line with the `block_id` for each one.

   - A turn can take up to one full rotation of the committee to come round.

## Step 7: Run the node as a service

On the public testnet, run the node under systemd so that it survives reboots. The node shuts down cleanly on `SIGTERM`. Skip this step on a local network.

1. Stop the foreground node from [Step 4](#step-4-start-the-node-and-let-it-catch-up) with `Ctrl-C`.

1. Write the service unit:

   ```bash
   sudo tee /etc/systemd/system/lez-sequencer.service >/dev/null <<EOF
   [Unit]
   Description=LEZ sequencer
   Wants=network-online.target
   After=network-online.target

   [Service]
   User=$USER
   Environment=RUST_LOG=info,kameo=warn
   ExecStart=$PWD/target/release/sequencer_service start $(realpath "$NODE_HOME") --bedrock-node-url $NODE_URL
   Restart=on-failure
   TimeoutStopSec=60

   [Install]
   WantedBy=multi-user.target
   EOF
   ```

1. Enable and start the service, then follow its log:

   ```bash
   sudo systemctl daemon-reload
   sudo systemctl enable --now lez-sequencer
   journalctl -u lez-sequencer -f
   ```

1. Confirm the node is producing blocks:

   ```bash
   journalctl -u lez-sequencer | grep "Published block"
   ```

   **Expected result:** one `Published block` line for each block your node produced on its turn.

## Step 8: Leave the committee

Stopping the process doesn't remove the node from the committee. Request the unstake first, and stop the node only once the key has left `accredited_keys`.

1. Request the unstake. Replace `<destination-account>` with the public account that receives the stake:

   ```bash
   sequencer_service unstake --wallet-home "$WALLET_HOME" \
       --sequencer-key "$SEQUENCER_KEY" --destination Public/<destination-account>
   ```

   - Run it with the wallet you staked from: it holds the ownership account's key.
   - Without `--amount`, the whole stake is released. A partial release must leave at least the minimum.

   **Expected result:** `Releasing <amount> to <destination-account>: <tx hash>`, then `Included in block <n>`.

1. Check the channel until your key is no longer in `accredited_keys`:

   ```bash
   curl -s "$NODE_URL/channel/$CHANNEL_ID"
   ```

1. Stop the node. On the public testnet:

   ```bash
   sudo systemctl disable --now lez-sequencer
   ```

   On a local network, press `Ctrl-C` in terminal 4.

   **Expected result:** after the exit delay, a sequencer includes the `FinalizeUnstake` transaction and the destination account receives the stake.

## Troubleshooting

### The key never appears in `accredited_keys`

Either the stake reverted, or the committee can't land the change yet.

- The stake reverts if it's below `minimum_sequencer_stake` or if the paying account can't cover it and the fee. `sequencer_service stake` checks both before it sends, and refuses a key that is already staked.
- The committee follows finalised state and needs a member's turn plus two thirds of the members' co-signatures, so offline members, or another change in flight, hold it back.

Check the paying account's balance:

```bash
LEE_WALLET_HOME_DIR="$WALLET_HOME" wallet account get --account-id Public/<funded-account>
```

If the funds are still there, the stake reverted: stake again with at least the minimum. Otherwise, wait for the change to settle.

### The node can't find the channel

The `channel_id` in the node's config is wrong or, on a local network, the node started before the first sequencer created the channel. Without `--create-channel`, the node doesn't create a channel itself.

Correct `channel_id` in `$NODE_HOME/sequencer_config.json`, or pass `--channel-id`, or wait for the first sequencer's first block. To keep a local joining node waiting for the channel instead of stopping, start it with `--wait-for-channel`.

### The node can't pay Bedrock fees

The log shows `Failed to fund channel transaction`. The funding key isn't a key in the Bedrock node's wallet, or that key holds no funds. Restart the node with `--funding-public-key` set to a funded key from that node's wallet, or set up a new home with it.

### Known constraints

- **Reachability:** members share mempool transactions and co-sign committee changes over gossip. A node that no member can connect to still produces on its turn, because its blocks go through Bedrock, but it only includes transactions sent to its own RPC, and it counts as offline for committee changes. Pass the members' gossip addresses with `--gossip-bootstrap-peer`.
- **Downtime:** being offline isn't slashed and doesn't remove the node from the committee. A missed turn passes to the next member after `posting_timeout` idle slots, and the node earns no rewards for it. Slashing covers only invalid or misplaced blocks.
- **Clock:** turns follow Bedrock slots, not the local clock, but block timestamps come from the producing node's system clock and nothing checks them. Keep the clock synced with NTP.
