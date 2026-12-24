---
title: Logos Blockchain API Reference
doc_type: reference
product: blockchain
topics: blockchain
authors: kashepavadan
owner: logos
doc_version: 1
slug: blockchain-api-reference
---

# Logos Blockchain API Reference

This page describes every HTTP endpoint a [Logos Blockchain](../../get-started/glossary.md#logos-blockchain) node exposes. It's accurate for Logos Blockchain node `0.4.2`.

:::tip
If you have access to a running Blockchain node, you can view the OpenAPI specification at `/api-docs/openapi.json` and a Swagger UI at `/swagger-ui/` on the same port.
:::

## Conventions

- The API listens on `127.0.0.1:8080` by default. To change the address, set `api.backend.listen_address` in the node's configuration.
- Requests and responses use JSON unless an endpoint says otherwise. Send request bodies with the `Content-Type: application/json` header.
- A few successful responses have a JSON body but a `text/plain` content type: [`GET /leader/aged-notes`](#get-leaderaged-notes), [`GET /leader/claim/vouchers`](#get-leaderclaimvouchers), [`GET /wallet/{public_key}/balance`](#get-walletpublic_keybalance), and [`POST /wallet/transactions/transfer-funds`](#post-wallettransactionstransfer-funds). Parse the body as JSON regardless of the content type.
- Hashes, block IDs, transaction IDs, [note](../../get-started/glossary.md#note) IDs, declaration IDs, and ZK public keys are 32-byte values encoded as 64-character hexadecimal strings without a `0x` prefix.
- Peer IDs are libp2p peer IDs encoded as base58 strings. Network addresses and [locators](../../get-started/glossary.md#locator) are libp2p `multiaddr` strings, such as `/ip4/203.0.113.10/udp/3000/quic-v1`.
- [Slots](../../get-started/glossary.md#slot), [epochs](../../get-started/glossary.md#epoch), and token amounts are unsigned integers.
- Path parameters are shown in braces. For example, in `GET /cryptarchia/blocks/{id}`, replace `{id}` with a block ID.

### Access and security

The API has no authentication. Anyone who can reach it can read the node's wallet balances, sign arbitrary transaction hashes with the node's keys, and spend its funds. Keep the API bound to `127.0.0.1`, or put it behind an authenticating proxy, and don't expose it to the public internet.

To keep web pages from using the API through a browser, the node checks two request headers and refuses a request that fails either check with `403`:

- `Host` must be an IP address, `localhost`, or a name listed in `api.backend.allowed_hosts`. If you reach the node by another host name, such as a Docker service name, add that name to the list. You can also pass it with `--http-allowed-host` or the `HTTP_ALLOWED_HOST` environment variable.
- `Origin`, if the request has one, must match the address the request was sent to, or be listed in `api.backend.cors_origins`. Write each origin as a browser sends it, such as `https://app.example`, with no path and no wildcard. You can also pass it with `--http-cors-origin` or the `HTTP_CORS_ORIGIN` environment variable.

Both lists are empty by default. Then the node accepts requests sent to an IP address or `localhost` from clients that send no `Origin` header, such as `curl`, and from pages the node serves itself, such as the Swagger UI.

### Error responses

When the node handles a request and it fails, the response has a non-`200` status code and the following body:

| Field | Type | Description |
| --- | --- | --- |
| `code` | integer | The HTTP status code of the response. |
| `message` | string | A human-readable description of the error. |

Most failures return `500`. Endpoints that look up a single item return `404` when the item doesn't exist. [`GET /cryptarchia/blocks_range`](#get-cryptarchiablocks_range) returns `400` for invalid query parameters, and the [finalised SDP endpoints](#get-mantlesdpfinalizeddeclarationdeclaration_id) return `400` for an invalid path parameter. A request refused by the [host or origin check](#access-and-security) returns `403`.

Some errors don't use this body:

- A malformed path parameter, query string, or request body returns `400`, `415`, or `422` with a plain-text message, such as `Failed to deserialize query string: missing field 'slot_from'`.
- An unknown path returns `404` with an empty body.
- A request that takes longer than the API timeout returns `408` with an empty body. The timeout is 30 seconds by default. To change it, set `api.backend.timeout`, in seconds, in the node's configuration.

### Requests while the node is bootstrapping

While the node is in the `Bootstrapping` state, the following endpoints don't respond until the node is `Online`. Each request waits until the API timeout and then returns `408`:

- [`GET /blend/info`](#get-blendinfo)
- [`GET /blend/transactions/pending`](#get-blendtransactionspending)
- [`GET /pow/status`](#get-powstatus)
- [`GET /pow/rewards/claimable`](#get-powrewardsclaimable)
- [`POST /pow/claim`](#post-powclaim)

[`GET /blend/status`](#get-blendstatus) and [`GET /blend/rewards`](#get-blendrewards) return `500` straight away until the node is `Online`. The other read endpoints on this page respond normally while the node is [bootstrapping](../../get-started/glossary.md#bootstrapping).

## Node

### `GET /version`

Gets the version and build information of the running node.

#### Response fields

| Field | Type | Description |
| --- | --- | --- |
| `version` | string | The version of the node binary, such as `0.4.2`. |
| `commit` | string or `null` | The abbreviated commit the binary was built from. `null` if it wasn't built from a Git checkout. |
| `tag` | string or `null` | The Git tag that points at that commit. `null` if there is none. |
| `target` | string | The target triple the binary was compiled for, such as `x86_64-unknown-linux-gnu`. |
| `profile` | string | The Cargo profile the binary was compiled with, such as `release`. |
| `rustc` | string | The version of the Rust compiler that built the binary. |

### `GET /chain/id`

Gets the ID of the chain the node runs on. The chain ID is fixed by the node's deployment and doesn't change while the node runs.

#### Response fields

| Field | Type | Description |
| --- | --- | --- |
| `chain_id` | string | The chain ID. |

### `GET /chain/fork`

Gets the fork digest that a transaction signed now must carry. The node picks the digest of the era its clock is in, from its deployment.

#### Response fields

| Field | Type | Description |
| --- | --- | --- |
| `fork_digest` | string or `null` | The fork digest, a 32-byte hexadecimal value. `null` in a legacy era, whose transactions carry no fork digest. |

## Consensus

### `GET /cryptarchia/info`

Gets the consensus state information for the node.

#### Response fields

| Field | Type | Description |
| --- | --- | --- |
| `cryptarchia_info` | object | The node's current view of the chain. |
| `cryptarchia_info.lib` | string | The ID of the latest immutable block (LIB), the most recent block that can no longer be reorganised. |
| `cryptarchia_info.lib_slot` | integer | The slot of the latest immutable block. |
| `cryptarchia_info.tip` | string | The ID of the block at the tip of the node's canonical chain. |
| `cryptarchia_info.slot` | integer | The slot of the tip block. |
| `cryptarchia_info.height` | integer | The height of the tip block, which is the length of the canonical chain. |
| `cryptarchia_info.state` | string | The state of the consensus engine: `Bootstrapping` or `Online`. |
| `phase` | string | The phase the chain service is in. See the following table. |

`phase` has one of the following values:

| Value | Description |
| --- | --- |
| `AwaitingGenesisTime` | The genesis time is in the future. The node serves only read-only queries. |
| `InitialBlockDownload` | The node applies blocks while it waits for the Initial Block Download to complete. |
| `ProlongedBootstrapPeriod` | The Prolonged Bootstrap Period is running. |
| `Following` | The node follows the chain in real time. |

### `GET /time/info`

Gets the node's slot and epoch timing information.

#### Response fields

| Field | Type | Description |
| --- | --- | --- |
| `genesis_time` | string | The time the chain started, in RFC 3339 format, such as `2026-11-30T12:00:00Z`. |
| `current_slot` | integer | The current slot. |
| `current_epoch` | integer | The current epoch. |
| `era_timings` | object | The chain's eras. Each key is the epoch an era starts at, as a string, starting with `"0"` for the genesis era. Keys are in era order. |
| `era_timings.<epoch>.slot_duration_ms` | integer | The duration of a slot in the era, in milliseconds. |
| `era_timings.<epoch>.slots_per_epoch` | integer | The number of slots in an epoch in the era. |

### `GET /cryptarchia/headers`

Gets the IDs of the blocks on a branch of the chain, walking from a descendant block back towards an ancestor.

#### Query parameters

| Parameter | Type | Required | Description |
| --- | --- | --- | --- |
| `from` | string | No | The ID of the block to start from. Defaults to the tip of the node's canonical chain. |
| `to` | string | No | The ID of the ancestor block to stop at. Defaults to the latest immutable block. |

#### Response

An array of block IDs, newest first, including both `from` and `to`. The response contains at most 512 IDs.

### `GET /cryptarchia/blocks/{id}`

Gets a block by its ID.

#### Path parameters

| Parameter | Type | Description |
| --- | --- | --- |
| `id` | string | The ID of the block. |

#### Response fields

Returns `404` if the node doesn't store the block.

| Field | Type | Description |
| --- | --- | --- |
| `header` | object | The block header. |
| `header.id` | string | The ID of the block. |
| `header.parent_block` | string | The ID of the parent block. |
| `header.slot` | integer | The slot the block was proposed in. |
| `header.body_root` | string | The root of the block body's Merkle tree. |
| `header.proof_of_leadership` | object | The proposer's [Proof of Leadership](../../get-started/glossary.md#proof-of-leadership). It contains `proof`, `entropy_contribution`, `leader_key`, and `voucher_cm`. |
| `uncle_headers` | array of objects | The signed headers of uncle blocks referenced by this block. Each entry has a `header` object in the same format as `header`, and a `signature` string. |
| `transactions` | array of objects | The transactions in the block, in the format that [`GET /cryptarchia/transaction/{id}`](#get-cryptarchiatransactionid) returns. |

### `GET /cryptarchia/blocks/{id}/events`

Gets the ledger events produced when processing a block, including reward claims and channel deposits.

#### Path parameters

| Parameter | Type | Description |
| --- | --- | --- |
| `id` | string | The ID of the block. |

#### Response

An array of events. Each event is an object with a single key that names the event kind, such as `Tx` for an event produced by a transaction. A `Tx` event contains the `tx_hash` of the transaction, the `op_id` of the operation, and a `payload` object whose single key names the payload type, such as `PoWRewardClaimed`, `LeaderRewardClaimed`, or `Deposit`.

Returns `404` if the node has no events for the block.

### `GET /cryptarchia/blocks`

Gets the immutable blocks in a slot range.

#### Query parameters

| Parameter | Type | Required | Description |
| --- | --- | --- | --- |
| `slot_from` | integer | Yes | The first slot of the range. |
| `slot_to` | integer | Yes | The last slot of the range, inclusive. |

#### Response

An array of blocks in the format that [`GET /cryptarchia/blocks/{id}`](#get-cryptarchiablocksid) returns. The array is empty if the range contains no immutable blocks. To include blocks that aren't immutable yet, use [`GET /cryptarchia/blocks_range`](#get-cryptarchiablocks_range).

### `GET /cryptarchia/blocks_range`

Streams the blocks in a slot range, with the chain state at the time each block was processed.

#### Query parameters

All query parameters are optional.

| Parameter | Type | Description |
| --- | --- | --- |
| `slot_from` | integer | The first slot of the range. For a descending stream, defaults to `0`. For an ascending stream, the node estimates a lower bound that makes the stream end near `slot_to`, so the stream can return fewer than `blocks_limit` blocks. |
| `slot_to` | integer | The last slot of the range, inclusive. Defaults to the slot of the tip, or of the latest immutable block if `block_filter` is `immutable_only`. A value past that slot is lowered to it. |
| `order` | string | `descending` (newest first) or `ascending` (oldest first). Defaults to `descending`. |
| `blocks_limit` | integer | The maximum number of blocks to return, from `1` to `630720000`. Defaults to `630720000` if you set both `slot_from` and `slot_to`, and to `100` otherwise. |
| `server_batch_size` | integer | How many blocks the node fetches at a time, from `1` to `1000`. Defaults to `100`. |
| `block_filter` | string | `immutable_only` to return only immutable blocks, or `mutable_and_immutable` to return all blocks on the canonical chain. Defaults to `mutable_and_immutable`. |

#### Response

A stream of newline-delimited JSON objects, with the content type `application/x-ndjson`. Each line has the following fields:

| Field | Type | Description |
| --- | --- | --- |
| `block` | object | The block, in the format that [`GET /cryptarchia/blocks/{id}`](#get-cryptarchiablocksid) returns. |
| `tip` | string | The ID of the tip when the block was processed. |
| `tip_slot` | integer | The slot of that tip. |
| `lib` | string | The ID of the latest immutable block when the block was processed. |
| `lib_slot` | integer | The slot of that latest immutable block. |

Returns `400` if `slot_from` is greater than `slot_to` or a parameter is out of range. If the node hits an error after the stream has started, the stream ends early without reporting the error.

### `GET /cryptarchia/events/blocks/stream`

Streams each new block the node processes, from the time of the request onwards. The response is a stream of newline-delimited JSON objects in the same format as [`GET /cryptarchia/blocks_range`](#get-cryptarchiablocks_range). The stream stays open until the client closes it.

### `GET /cryptarchia/lib-stream`

Streams each block that becomes immutable, from the time of the request onwards. The response is a stream of newline-delimited JSON objects, with the content type `application/x-ndjson`. The stream stays open until the client closes it. Each line has the following fields:

| Field | Type | Description |
| --- | --- | --- |
| `height` | integer | The height of the block. |
| `header_id` | string | The ID of the block. |

### `GET /cryptarchia/transaction/{id}`

Gets a transaction that's included in a block the node stores.

#### Path parameters

| Parameter | Type | Description |
| --- | --- | --- |
| `id` | string | The hash of the transaction. |

#### Response fields

Returns `404` if the node doesn't store the transaction.

| Field | Type | Description |
| --- | --- | --- |
| `mantle_tx` | object | The unsigned transaction. |
| `mantle_tx.hash` | string | The hash of the transaction. |
| `mantle_tx.fork_digest` | string | The fork digest the transaction was signed for, as returned by [`GET /chain/fork`](#get-chainfork). Absent if the transaction carries no fork digest. |
| `mantle_tx.ops` | array of objects | The operations in the transaction. Each has a numeric `opcode` and a `payload` object whose fields depend on the operation. |
| `ops_proofs` | array of objects | The proofs that authorise each operation, in the same order as `mantle_tx.ops`. Each entry is an object with a single key that names the proof type, such as `ZkSig`. An operation that needs no proof has the entry `{"None": null}`. |

The `opcode` of each operation is one of these numbers:

| `opcode` | Operation |
| --- | --- |
| `0` (`0x00`) | `Transfer` |
| `16` (`0x10`) | `ChannelConfig` |
| `17` (`0x11`) | `ChannelInscribe` |
| `18` (`0x12`) | `ChannelDeposit` |
| `19` (`0x13`) | `ChannelWithdraw` |
| `20` (`0x14`) | `ChannelTransfer` |
| `32` (`0x20`) | `SDPDeclare` |
| `33` (`0x21`) | `SDPWithdraw` |
| `34` (`0x22`) | `SDPActive` |
| `48` (`0x30`) | `LeaderClaim` |
| `64` (`0x40`) | `ClaimPowReward` |

One transaction can hold several operations. A Zone's atomic withdrawal, for example, holds a `ChannelInscribe` followed by a `ChannelTransfer` and a `ChannelWithdraw`, and a transaction the node funded ends with the `Transfer` that pays its fee. Code that reads a channel's inscriptions should pick out the `ChannelInscribe` operations rather than expect one operation per transaction.

## Mantle and mempool

### `GET /mantle/metrics`

Gets metrics about the node's transaction mempool.

#### Response fields

| Field | Type | Description |
| --- | --- | --- |
| `pending_items` | integer | The number of transactions pending in the mempool. |
| `last_item_timestamp` | integer | The time the most recent transaction was added to the mempool, in milliseconds since the Unix epoch. `0` if no transaction has been added. |

### `GET /mempool/view`

Gets the hashes of the transactions in the mempool that can be included on top of the current tip.

#### Response

An array of transaction hashes.

### `POST /mantle/status`

Gets the mempool status of one or more transactions.

#### Request body

An array of transaction hashes.

#### Response

An array with one status per requested hash, in request order. Each status is `Pending` if the transaction is in the mempool, or `Unknown` if it isn't.

### `POST /mempool/add/tx`

Adds a signed transaction to the node's mempool, which then shares it with the network.

#### Request body

A signed transaction, as an object with `mantle_tx` and `ops_proofs` fields in the format that [`GET /cryptarchia/transaction/{id}`](#get-cryptarchiatransactionid) returns.

#### Response

Returns `200` with a `null` body when the node accepts the transaction.

### `GET /mantle/gas-prices`

Gets the gas prices from the ledger state at a block.

#### Query parameters

| Parameter | Type | Required | Description |
| --- | --- | --- | --- |
| `tip` | string | No | The ID of the block to read the ledger state at. Defaults to the current tip. |

#### Response fields

Returns `404` if the node has no ledger state for the block.

| Field | Type | Description |
| --- | --- | --- |
| `tip` | string | The ID of the block the prices were read at. |
| `execution_base_gas_price` | integer | The base price per unit of execution gas. |
| `storage_gas_price` | integer | The price per unit of storage gas. |

### `GET /mantle/limits`

Gets the size limits that blocks and transactions must fit in during the era of a slot.

#### Query parameters

| Parameter | Type | Required | Description |
| --- | --- | --- | --- |
| `slot` | integer | No | The slot whose era the limits apply to. Defaults to the current slot. |

#### Response fields

| Field | Type | Description |
| --- | --- | --- |
| `slot` | integer | The slot the limits were read at. |
| `max_transactions` | integer | The maximum number of transactions in a block. |
| `max_transactions_size` | integer | The maximum combined size of a block's transactions, in bytes. This also limits the size of a single transaction. |
| `max_op_data_size` | integer | The maximum size, in bytes, of the data in a single operation, such as an inscription or a deposit's metadata. |

### `GET /channel/{id}`

Gets the current state of a [channel](../../get-started/glossary.md#channel).

#### Path parameters

| Parameter | Type | Description |
| --- | --- | --- |
| `id` | string | The ID of the channel. |

#### Response fields

Returns `404` if the channel doesn't exist.

| Field | Type | Description |
| --- | --- | --- |
| `accredited_keys` | array | The keys that are authorised to post to the channel. |
| `configuration_threshold` | integer | The number of keys required to change the channel's configuration. |
| `tip_message` | string | The ID of the channel's latest [message](../../get-started/glossary.md#message). |
| `config_tip_hash` | string | The ID of the channel's latest configuration message. |
| `tip_slot` | integer | The slot of the channel's latest message. |
| `tip_sequencer` | integer | The position, in `accredited_keys`, of the key whose turn it is to post. |
| `tip_sequencer_starting_slot` | integer | The slot at which the current sequencer's turn started. |
| `posting_timeframe` | integer | The number of slots in each sequencer's turn. `0` means unlimited. |
| `posting_timeout` | integer | The number of slots a sequencer can stay silent before the turn passes to the next key. `0` means no timeout. |
| `transfer_threshold` | integer | The number of keys required to transfer funds out of the channel. |

### `POST /channel/deposit`

Builds a channel deposit transaction, funds and signs it with the node's wallet, and adds it to the mempool.

#### Request fields

| Field | Type | Required | Description |
| --- | --- | --- | --- |
| `deposit` | object | Yes | The deposit operation. It contains the `channel_id` to deposit into, as a hex string; the `inputs`, an array of the hex IDs of the notes to deposit, as [`GET /wallet/{public_key}/balance`](#get-walletpublic_keybalance) lists them, at most 255; and the `metadata`, as a JSON array of byte values, such as `[1, 0, 0, 107, …]`, not as a hex string. The full value of each input note is deposited. |
| `change_public_key` | string | Yes | The ZK public key that receives any change. |
| `funding_public_keys` | array of strings | Yes | The ZK public keys whose notes the wallet can spend to pay the fee. |
| `max_tx_fee` | integer | Yes | The maximum fee the transaction can pay. The request fails if the fee is higher. |
| `tip` | string | No | Accepted, but ignored. The node always funds the deposit against the current tip. |

The node pays the fee from notes of the `funding_public_keys` other than the deposited ones. If the fee is higher than `max_tx_fee`, the request fails with `500` and the message `tx_fee(<fee>) exceeds max_tx_fee(<max_tx_fee>)`, without submitting anything.

#### Response fields

| Field | Type | Description |
| --- | --- | --- |
| `hash` | string | The hash of the submitted transaction. |

## Service Declaration Protocol

These endpoints read and submit [Service Declaration Protocol](../../get-started/glossary.md#service-declaration-protocol) (SDP) declarations. In `0.4.2`, the only service type is the [Blend Network](../../get-started/glossary.md#blend-network), shown as `BN`.

### `GET /mantle/sdp/declarations`

Gets every declaration in the current SDP registry.

#### Response fields

An object that maps each declaration ID to a declaration with the following fields:

| Field | Type | Description |
| --- | --- | --- |
| `service_type` | string | The service the declaration is for. Always `BN` in `0.4.2`. |
| `provider_id` | string | The provider's public key. |
| `service_note_id` | string | The ID of the note locked for the declaration. |
| `locators` | array of strings | The `multiaddr` addresses where the provider can be reached. |
| `zk_id` | string | The ZK public key of the provider. |
| `created` | integer | The epoch of the block that contained the declaration. |
| `active` | integer | The latest epoch for which the provider sent an activity message. |
| `withdraw_at` | integer or `null` | The epoch at which the declaration is scheduled to be withdrawn. `null` if no withdrawal is scheduled. |
| `nonce` | integer | The declaration's nonce, which increases with each update. For a declaration with `legacy` set to `false`, the high 32 bits hold the epoch the declaration was created in and the low 32 bits count the updates. |
| `legacy` | boolean | Whether the declaration was made under the rules of node releases `0.3.1` to `0.3.6`. A legacy declaration keeps the ID those rules gave it, and its nonce is a plain counter. |

### `GET /mantle/sdp/snapshot`

Gets the SDP declarations in the snapshot for the current epoch, which is the set the network uses during that epoch. The response has the same format as [`GET /mantle/sdp/declarations`](#get-mantlesdpdeclarations).

### `GET /mantle/sdp/finalized/declaration/{declaration_id}`

Gets a declaration from the SDP state at the latest immutable block, so the result can't be reverted by a reorganisation.

#### Path parameters

| Parameter | Type | Description |
| --- | --- | --- |
| `declaration_id` | string | The ID of the declaration, as 64 hexadecimal characters. A `0x` prefix is accepted. |

#### Response fields

The declaration, in the format that [`GET /mantle/sdp/declarations`](#get-mantlesdpdeclarations) uses for each entry.

Returns `400` if the declaration ID is invalid, and `404` if the declaration isn't in the SDP state at the latest immutable block.

### `GET /mantle/sdp/finalized/declarations/{service_type}`

Gets every declaration of one service from the SDP state at the latest immutable block.

#### Path parameters

| Parameter | Type | Description |
| --- | --- | --- |
| `service_type` | integer | The service, as its one-byte number. In `0.4.2`, the only service is the Blend Network, `0`. |

#### Response fields

The response has the same format as [`GET /mantle/sdp/declarations`](#get-mantlesdpdeclarations).

Returns `400` if the service type is unknown, and `404` if the service isn't in the SDP state at the latest immutable block.

### `POST /sdp/declaration`

Builds a declaration transaction, funds and signs it with the node's wallet, and adds it to the mempool.

#### Request fields

| Field | Type | Required | Description |
| --- | --- | --- | --- |
| `service_type` | string | Yes | The service to declare. Must be `BN`. |
| `locators` | array of strings | Yes | The `multiaddr` addresses where the node can be reached. At least one is required. |
| `provider_id` | string | Yes | The provider's public key. |
| `zk_id` | string | Yes | The ZK public key of the provider. |
| `service_note_id` | string | Yes | The ID of the note to lock for the declaration. |

#### Response fields

| Field | Type | Description |
| --- | --- | --- |
| `declaration_id` | string | The ID of the declaration. |
| `tx_id` | string | The hash of the submitted transaction. |

### `POST /sdp/activity`

Submits an activity message that proves the node's service was active during an epoch.

#### Request body

The activity metadata. In `0.4.2`, this is an object with a single `Blend` key that holds a Blend activity proof.

#### Response fields

The response has the same format as [`POST /sdp/declaration`](#post-sdpdeclaration). The request fails if the node hasn't set a current declaration with [`POST /sdp/set-declaration-id`](#post-sdpset-declaration-id).

### `POST /sdp/withdrawal`

Withdraws an SDP declaration.

#### Request body

The ID of the declaration to withdraw, as a JSON string.

#### Response fields

The response has the same format as [`POST /sdp/declaration`](#post-sdpdeclaration). After a successful withdrawal, the node no longer has a current declaration.

### `POST /sdp/set-declaration-id`

Sets the declaration the node uses for its own SDP messages, such as activity messages.

#### Request body

The declaration ID as a JSON string, or `null` to clear the current declaration. The request fails if the declaration doesn't exist.

#### Response

Returns `200` with a `null` body on success.

## Network and Blend

### `GET /network/info`

Gets information about the node's peer connectivity.

#### Response fields

| Field | Type | Description |
| --- | --- | --- |
| `listen_addresses` | array of strings | The addresses the node listens on. |
| `peer_id` | string | The peer ID of this node. |
| `connected_peers` | array of strings | The peer IDs of the peers the node is connected to. |
| `discovered_peers` | array of strings | The peer IDs of the peers the node has discovered through Kademlia. A discovered peer isn't necessarily connected. |
| `n_peers` | integer | The number of connected peers. |
| `n_connections` | integer | The total number of connections, both pending and established. A peer can have more than one connection. |
| `n_discovered_peers` | integer | The number of entries in `discovered_peers`. |
| `n_pending_connections` | integer | The number of connections, incoming and outgoing, that aren't established yet. |

### `POST /network/dial_peer`

Connects the node to a peer.

#### Request fields

| Field | Type | Required | Description |
| --- | --- | --- | --- |
| `addr` | string | Yes | The `multiaddr` address of the peer. |

#### Response

The peer ID of the connected peer, as a JSON string.

### `GET /blend/info`

Gets information about the node's view of the Blend network.

#### Response fields

The response is `null` if the Blend service has no network information to report.

| Field | Type | Description |
| --- | --- | --- |
| `node_id` | string | The peer ID of this node in the Blend network. |
| `core_info` | object or `null` | Peer information for a node that participates in the Blend network as a [core node](../../get-started/glossary.md#core-node). `null` if the node runs as an edge or broadcast node. |
| `core_info.current_epoch_peers` | array | The peers negotiated for the current epoch. Each entry is a two-element array: the peer ID (string) and whether the peer is healthy (boolean). |
| `core_info.old_epoch_peers` | array of strings or `null` | The peer IDs negotiated for the previous epoch while an epoch transition is in progress. `null` if no transition is in progress. |

### `GET /blend/status`

Gets the node's Blend status: its SDP declaration, its activity proof for the epoch being paid out, and its peers if it's a core node.

#### Response fields

| Field | Type | Description |
| --- | --- | --- |
| `sdp` | object | The node's declaration and activity, at the tip. |
| `sdp.current_epoch` | integer | The epoch of the tip. |
| `sdp.declaration_state` | string | Where the declaration is in its lifecycle. See the following table. |
| `sdp.declaration` | object or `null` | The declaration in the ledger. `null` while it isn't in the ledger. |
| `sdp.declaration.id` | string | The ID of the declaration. |
| `sdp.declaration.declaration` | object | The declaration, in the format that [`GET /mantle/sdp/declarations`](#get-mantlesdpdeclarations) uses for each entry. |
| `sdp.declaration.first_epoch_in_snapshot` | integer | The first epoch whose snapshot includes the declaration. |
| `sdp.activity` | object or `null` | The node's activity. `null` while the declaration isn't in the ledger or is `activating`. |
| `sdp.activity.activity_epoch` | integer or `null` | The epoch being paid out. `null` if there's none. |
| `sdp.activity.proof_state` | object | The state of the node's activity proof for `activity_epoch`. `kind` is `pending`, `accepted`, `failed`, or `not_required`. For `failed` and `not_required`, `reason` says why. |
| `sdp.activity.last_active_epoch` | integer | The epoch in which the node's latest activity proof landed. |
| `sdp.activity.last_fee` | integer or `null` | The fee of the last activity proof the node submitted, which may not have landed yet. `null` if it hasn't submitted one. |
| `core` | object or `null` | Peer information for a core node. `null` if the node isn't a core node. |
| `core.epoch_peers.total` | integer | The number of peers negotiated for the current epoch. |
| `core.epoch_peers.healthy` | integer | How many of those peers are healthy. |
| `core.tokens_collected_in_current_epoch` | integer | The blending tokens the node has collected in the current epoch. |

`sdp.declaration_state` has one of the following values:

| Value | Description |
| --- | --- |
| `not_declared` | The node hasn't posted a declaration. |
| `pending` | The declaration is posted but not in the ledger yet. |
| `activating` | The declaration is in the ledger but not in an epoch snapshot yet. |
| `active` | The declaration is in the snapshot of the current epoch. |
| `inactive` | The declaration is past its first snapshot epoch but not in the snapshot of the current epoch. |
| `withdrawn` | A withdrawal is posted. The locked note unlocks the epoch after the withdrawal takes effect. |

`reason` has one of the following values:

| `kind` | `reason` | Description |
| --- | --- | --- |
| `failed` | `no_proof` | The node hasn't submitted a proof. This also shows briefly at the start of an epoch, before the proof is submitted. |
| `failed` | `declaration_not_found` | The node's declaration wasn't found when it submitted the proof. |
| `failed` | `funding_failed` | The funding key couldn't pay the proof transaction's fee. |
| `failed` | `transaction_build_failed` | The proof transaction couldn't be built. |
| `failed` | `mempool_rejected` | The mempool rejected the proof transaction. |
| `not_required` | `first_epoch` | The chain is in its first epoch, so there's no epoch to pay out. |
| `not_required` | `network_below_minimum` | The epoch being paid out had fewer providers than the minimum network size, so the ledger accepts no proofs for it. |
| `not_required` | `not_in_activity_epoch` | The node wasn't a provider in the epoch being paid out, as in its first active epoch. |

Returns `500` if the node isn't `Online`.

### `GET /blend/rewards`

Gets the node's estimated Blend reward for the epoch being paid out.

#### Response fields

| Field | Type | Description |
| --- | --- | --- |
| `zk_id` | string | The ZK public key of the node's declaration. Rewards are paid to it. |
| `estimate` | object or `null` | The reward estimate, based on the activity proofs submitted so far. `null` while no epoch is being paid out. |
| `estimate.activity_epoch` | integer | The epoch the reward is for, when the blending was done. |
| `estimate.network.size` | integer | The number of core nodes in that epoch. |
| `estimate.network.proofs` | integer | The number of activity proofs submitted for that epoch. |
| `estimate.pool` | integer | The Blend income to be split between providers. |
| `estimate.in_activity_epoch` | boolean | Whether the node was a provider in that epoch, and so can earn from it. |
| `estimate.did_submit_proof` | boolean | Whether the node submitted its activity proof. |
| `estimate.is_premium` | boolean | Whether the node earns the double reward. |
| `estimate.estimated_reward` | integer | What the node would be paid. |

Returns `500` if the node isn't `Online` or has no Blend declaration in the ledger.

### `POST /blend/join`

Declares the node as a Blend Network core node by submitting an SDP declaration.

#### Request fields

| Field | Type | Required | Description |
| --- | --- | --- | --- |
| `locator` | string | Yes | The `multiaddr` address where other Blend nodes can reach this node, such as `/ip4/203.0.113.10/udp/3000/quic-v1`. |
| `service_note_id` | string | No | The ID of the note to lock for the declaration. If you omit it, the node locks the smallest unlocked note held by its Blend ZK key that meets the minimum stake. |

#### Response fields

The response has the same format as [`POST /sdp/declaration`](#post-sdpdeclaration).

Returns `404` if you omit `service_note_id` and the wallet doesn't hold the Blend ZK key, or the key holds no unlocked note that meets the minimum stake. The error message says which.

### `POST /blend/transactions/disperse`

Sends a signed transaction through the Blend Network instead of adding it to this node's mempool.

#### Request body

A signed transaction, in the same format as [`POST /mempool/add/tx`](#post-mempooladdtx).

#### Response

The hash of the transaction, as a JSON string.

### `GET /blend/transactions/pending`

Gets the hashes of the transactions waiting for a PoW solution before the node can blend them.

#### Response

An array of transaction hashes.

## Leader rewards

### `GET /leader/aged-notes`

Gets the wallet's notes that are eligible to take part in the leadership lottery. A note is eligible when it's in the aged note snapshot for the current epoch and the wallet holds its key.

#### Query parameters

| Parameter | Type | Required | Description |
| --- | --- | --- | --- |
| `tip` | string | No | The ID of the block to check eligibility at. Defaults to the current tip. |

#### Response fields

| Field | Type | Description |
| --- | --- | --- |
| `tip` | string | The ID of the block eligibility was checked at. |
| `notes` | array of objects | The eligible notes. Empty if the node can't win a slot at `tip`. |
| `notes[].note_id` | string | The ID of the note. |
| `notes[].value` | integer | The value of the note. |
| `notes[].public_key` | string | The ZK public key that holds the note. |
| `count` | integer | The number of eligible notes. |
| `total_value` | integer | The total value of the eligible notes. |

### `GET /leader/claim/vouchers`

Gets the reward vouchers the wallet can claim from proposing blocks.

#### Query parameters

| Parameter | Type | Required | Description |
| --- | --- | --- | --- |
| `tip` | string | No | The ID of the block to check at. Defaults to the current tip. |

#### Response fields

| Field | Type | Description |
| --- | --- | --- |
| `tip` | string | The ID of the block the vouchers were checked at. |
| `vouchers` | array of objects | The claimable vouchers. Each has a `commitment` and a `nullifier` string. |
| `reward_amount` | integer | What a single voucher pays out at `tip`. The reward pool is split evenly across every unclaimed voucher on the chain, so this value changes as other leaders claim. |
| `total_claimable` | integer | `reward_amount` multiplied by the number of `vouchers`. |

### `POST /leader/claim`

Claims one leader reward voucher and adds the claim transaction to the mempool. The request takes no body. To claim several vouchers, call this endpoint once per voucher listed by [`GET /leader/claim/vouchers`](#get-leaderclaimvouchers).

#### Response fields

| Field | Type | Description |
| --- | --- | --- |
| `tx_hash` | string | The hash of the submitted claim transaction. |

Returns `500` if the wallet has no claimable voucher.

## Wallet

### `GET /wallet/{public_key}/balance`

Gets the balance of a key in the node's wallet.

#### Path parameters

| Parameter | Type | Description |
| --- | --- | --- |
| `public_key` | string | The ZK public key to check. |

#### Query parameters

| Parameter | Type | Required | Description |
| --- | --- | --- | --- |
| `tip` | string | No | The ID of the block to read the balance at. Defaults to the current tip. |

#### Response fields

Returns `404` if the key holds no notes at that block. This includes a key that the node's wallet holds but that hasn't received any funds yet, and a funded key whose funding block the node hasn't synced yet.

| Field | Type | Description |
| --- | --- | --- |
| `tip` | string | The ID of the block the balance was read at. |
| `balance` | integer | The total value of the key's notes, excluding notes deposited into channels. |
| `notes` | object | An object that maps each note ID to the note's value. |
| `address` | string | The ZK public key. |

### `POST /wallet/transactions/transfer-funds`

Builds a transfer transaction, funds and signs it with the node's wallet, and adds it to the mempool.

#### Request fields

| Field | Type | Required | Description |
| --- | --- | --- | --- |
| `recipient_public_key` | string | Yes | The ZK public key that receives the funds. |
| `amount` | integer | Yes | The amount to transfer. |
| `change_public_key` | string | Yes | The ZK public key that receives any UTXO change. |
| `funding_public_keys` | array of strings | Yes | The ZK public keys whose notes the wallet can spend to fund the transfer and its fee. |
| `tip` | string | No | The ID of the block to fund the transaction against. Defaults to the current tip. |

#### Response fields

Returns `201` on success.

| Field | Type | Description |
| --- | --- | --- |
| `hash` | string | The hash of the submitted transaction. |

### `POST /wallet/fund`

Adds inputs and a fee payment to an unsigned transaction, using the node's wallet. The node doesn't sign the transaction's own operations or submit it.

#### Request fields

| Field | Type | Required | Description |
| --- | --- | --- | --- |
| `tx_builder` | object | Yes | The unsigned transaction to fund. |
| `change_public_key` | string | Yes | The ZK public key that receives any UTXO change. |
| `funding_public_keys` | array of strings | Yes | The ZK public keys whose notes the wallet can spend to pay the fee. |
| `max_tx_fee` | integer | Yes | The maximum fee the funded transaction can pay. The request fails if the fee is higher. |
| `priority_fee_percent` | integer | No | An extra fee reserve, as a percentage of the mandatory fee, to absorb fee changes before the transaction is included. `0` funds exactly the mandatory fee. The value isn't capped at `100`. Defaults to `0`. |
| `tip` | string | No | The ID of the block to fund the transaction against. Defaults to the current tip. |

#### Response fields

| Field | Type | Description |
| --- | --- | --- |
| `tip` | string | The ID of the block the transaction was funded against. |
| `funded_tx` | object | The funded transaction, with the fee transfer added as the last operation. All operations are still unsigned. |
| `transfer_proof` | object or `null` | The proof for the added fee transfer, signed over the funded transaction's hash. `null` if funding needed no transfer. |

### `POST /wallet/sign/ed25519`

Signs a transaction hash with one of the wallet's Ed25519 keys.

#### Request fields

| Field | Type | Required | Description |
| --- | --- | --- | --- |
| `tx_hash` | string | Yes | The hash to sign. |
| `pk` | string | Yes | The Ed25519 public key whose secret key signs the hash. |

#### Response fields

| Field | Type | Description |
| --- | --- | --- |
| `sig` | string | The signature. |

### `POST /wallet/sign/zk`

Signs a transaction hash with one or more of the wallet's ZK keys.

#### Request fields

| Field | Type | Required | Description |
| --- | --- | --- | --- |
| `tx_hash` | string | Yes | The hash to sign. |
| `pks` | array of strings | Yes | The ZK public keys whose secret keys sign the hash. Up to 32 keys. |

#### Response fields

| Field | Type | Description |
| --- | --- | --- |
| `sig` | object | The ZK signature, as an object with the proof components `pi_a`, `pi_b`, and `pi_c`. |

## Proof-of-Work

The four `PUT` endpoints used for [EmPoWering](../../get-started/glossary.md#empowering) take no request body. On success, each returns status `200` with a `null` JSON body. The response confirms only that the node received the command, so use [`GET /pow/status`](#get-powstatus) to check the resulting state.

### `GET /pow/status`

Gets the runtime state of the PoW service: whether the node is [mining](../../get-started/glossary.md#mining), whether auto-claim is armed, and the balance of each auto-claim target.

#### Response fields

| Field | Type | Description |
| --- | --- | --- |
| `is_mining` | boolean | Whether mining is turned on. This setting isn't persisted, so a restart clears it. |
| `are_rewards_enabled` | boolean | Whether PoW rewards are enabled for the node's deployment. Auto-claim can't start while rewards are disabled. |
| `auto_claim` | object | The runtime state of auto-claim, which claims rewards without operator action. |
| `auto_claim.is_armed` | boolean | Whether auto-claim is running. |
| `auto_claim.tick` | object | How often auto-claim tries to claim, as set in the node's `pow.auto_claim.tick` configuration. |
| `auto_claim.tick.unit` | string | `seconds` to pace claim attempts by wall-clock time, or `slots` to pace them by chain progress. |
| `auto_claim.tick.value` | integer | The number of seconds or slots between claim attempts. Always greater than zero. |
| `auto_claim.targets` | array of objects | The keys auto-claim pays, as set in the node's `pow.auto_claim.targets` configuration. Empty if no targets are configured. |
| `auto_claim.targets[].public_key` | string | The ZK public key the rewards are paid to. |
| `auto_claim.targets[].threshold` | integer | The balance, in tokens, this key should reach. When the key's on-chain balance is at or above this value, auto-claim stops paying it. |
| `auto_claim.targets[].balance` | integer or `null` | The key's current balance. `null` if the node couldn't read the balance from the wallet. |

### `GET /pow/rewards/claimable`

Gets a summary of the PoW rewards the node can currently claim. Each reward corresponds to a winning ticket the node mined. A ticket can be claimed only while it's within the reward window.

#### Response fields

| Field | Type | Description |
| --- | --- | --- |
| `claimable_tickets` | integer | The number of mined tickets that are still within the reward window. |
| `slots_until_expiry` | array of integers | One entry per claimable ticket: the number of slots during which the ticket stays within the reward window, before it can no longer be claimed. |

### `PUT /pow/mining/start`

Starts PoW mining. The setting isn't persisted, so the node stops mining when it restarts. While auto-claim is armed, the node also stops mining when every auto-claim target has reached its threshold.

### `PUT /pow/mining/stop`

Stops PoW mining.

### `PUT /pow/auto-claim/start`

Starts auto-claim. At every tick, the node pays the claimable rewards to the configured target that holds the lowest balance among those still below their threshold.

The node ignores this request if PoW rewards are disabled or if no auto-claim targets are configured. Auto-claim stops itself, and stops mining, when every target has reached its threshold.

### `PUT /pow/auto-claim/stop`

Stops auto-claim. You can still claim rewards manually with [`POST /pow/claim`](#post-powclaim).

### `POST /pow/claim`

Builds and submits a transaction that claims the node's currently claimable PoW rewards.

#### Request fields

The request body is optional.

| Field | Type | Required | Description |
| --- | --- | --- | --- |
| `claim_address` | string | No | The ZK public key the rewards are paid to. If you omit this field or the whole body, the node pays the auto-claim target that holds the lowest balance among those still below their threshold. In that case, the request fails if no targets are configured or every target has reached its threshold. |

:::warning
The node doesn't reject a request body it can't parse. If the body isn't valid JSON, or `claim_address` isn't a valid ZK public key, the node treats the request as if it had no body and pays the auto-claim target instead.
:::

#### Response fields

| Field | Type | Description |
| --- | --- | --- |
| `tx_hash` | string or `null` | The hash of the submitted reward-claim transaction. `null` if there were no rewards to claim. |

## Administration

### `PUT /admin/tracing/filter`

Replaces the node's log filter while the node runs.

#### Request fields

| Field | Type | Required | Description |
| --- | --- | --- | --- |
| `filters` | object | Yes | An object that maps each log target to a level: `trace`, `debug`, `info`, `warn`, or `error`. Use the `*` key to set the default level for every target. |

For example:

```json
{
  "filters": {
    "*": "info"
  }
}
```

#### Response

Returns `200` with a `null` body on success.
