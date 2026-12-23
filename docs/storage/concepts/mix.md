---
title: Mix
doc_type: concept
product: storage
topics: storage, mix, privacy
authors: arnaud
owner: logos
doc_version: 1
slug: mix
sidebar_position: 2
---

# Mix

:::info
This document reflects the state of this Logos component as it will exist on mainnet. Some features described here may not be available on the current testnet.
:::

[Mix](../../get-started/glossary.md#mix) (short for [mix
network](https://en.wikipedia.org/wiki/Mix_network)) is a privacy layer. When
enabled, it makes it harder for observers to figure out who is
downloading a file, which improves the privacy of downloaders.

Normally, when a node searches and downloads content on the network, it reveals
Personally Identifiable Information (PII) such as the node's IP address or
public keys to other peers. Mix provides a way to conceal this information, making it difficult
for other peers to link a node requesting a file to its PII.

:::info
Note that, as of storage v3.0.0, only nodes _downloading_ benefit from the privacy protections of Mix.
Nodes providing content must remain public and identifiable.
:::

## Configuration

Set `mix-enabled` to `true`. Mix needs a few extra options to know which relays it can use:

| Option          | Description                                                       |
| --------------- | ----------------------------------------------------------------- |
| `mix-enabled`   | Turn Mix on (default `false`).                                     |
| `dht-mix-proxy` | Peer records (SPRs) used as proxy destinations for lookups.        |
| `mix-pool`      | Path to a JSON file listing the Mix relays.                        |
| `mix-pool-json` | The relay list as inline JSON. Takes precedence over `mix-pool`.   |

Example:

```json
{
  "mix-enabled": true,
  "mix-pool": "/path/to/mix-pool.json"
}
```

## Enabling private downloads

When Mix is configured (`mix-enabled` true and at least one `dht-mix-proxy`
set), you can set the `isPrivate` flag in download operations like
`downloadToUrl` and `downloadChunks` (see [API
reference](../reference/storage-module-api-reference.md))
so that downloads happen over mix. This in practice makes your download
privacy-preserving; that is, it is difficult for third parties to tell that you
are downloading a file, even if they are serving the file to you themselves.

**Advertisements.** Logos storage's download operations expose a second option,
`advertise`, which controls whether or not a node advertises on the network that
it has a given file so that other peers can download from it. To benefit from the privacy protections provided by the mix network, you should set `advertise=false` every time you set `isPrivate=true`.

:::warning
When using `nat:auto`, the node first needs to get a reachability status,
`Reachable` or `Unreachable`, before it can do private downloads. See
[Connectivity](./connectivity.md) for details.
:::

## What to expect from a private download

A private download travels through several relays, so it behaves differently from a normal one:

- **It takes longer.** A small file can take tens of seconds instead of a few, and a larger one several minutes. Show progress, and don't treat a quiet minute as a failure.
- **It isn't available right after the node starts.** Until the node has connected to enough relays, the call can fail with `Failed to start download.`, sometimes only after 30 seconds. Wait, then try again. The same error also covers other causes, for example a CID that no node provides, so give up after a few tries.
- **It doesn't turn into a normal download.** With Mix off, a private download fails. If your app then offers a normal download, tell the user that it reveals who is asking.
- **You can ask again.** If a download stops before the end, `storageDownloadDone` carries `"success": false`. Call the download again with the same CID, still with `isPrivate=true` and `advertise=false`.
