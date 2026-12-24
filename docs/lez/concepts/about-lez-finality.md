---
title: About LEZ finality
doc_type: concept
product: lez
topics: [lez, finality]
authors: kashepavadan
owner: logos
doc_version: 1
slug: about-lez-finality
sidebar_position: 7
---

# About LEZ finality

#### Understand when an LEZ transaction can no longer be undone, and why that depends on the Logos Blockchain rather than on the LEZ itself.

:::info
This document reflects the state of this Logos component as it will exist on mainnet. Some features described here may not be available on the current testnet.
:::

A transaction on the [Logos Execution Zone](../../get-started/glossary.md#logos-execution-zone) ([LEZ](../../get-started/glossary.md#lez)) passes through two states. It's *included* when the [sequencer](../../get-started/glossary.md#sequencer) settles it into a Zone block, running its public part against the live state. It's *final* when the [Logos Blockchain](../../get-started/glossary.md#logos-blockchain) block that carries that Zone block has itself become immutable. Only the second state is irreversible, so a client that treats an included transaction as final will sometimes show a user something that is later taken away.

The LEZ doesn't decide its own finality. It's a [Zone](../../blockchain/concepts/about-zones.md) whose blocks are written to a [channel](../../get-started/glossary.md#channel) on the Logos Blockchain, so it inherits that chain's ordering, and with it the chain's notion of immutability.

## The basics

- An LEZ transaction is included when the sequencer settles it into a Zone block, and final when the Logos Blockchain block carrying that Zone block is immutable.
- The Logos Blockchain treats a block as immutable once it is a set number of blocks deep, its security parameter, which is 120 on the testnet.
- The sequencer reports finality as a single watermark: every Zone block at or below the last finalised block ID is irreversible.
- Programs can't observe finality, so waiting for it is the job of the clients and services that show results to users.

## Where finality comes from

The Logos Blockchain runs [Cryptarchia](../../blockchain/concepts/about-cryptarchia.md), a proof of stake consensus whose finality is probabilistic rather than absolute. No block becomes mathematically irreversible: depth buys confidence, and the *security parameter* of the consensus, `k`, is the depth at which a node treats a block as immutable. The node's latest immutable block is the first block, walking towards the tip, that the tip is no more than `k` blocks ahead of.

`k` is read from the era schedule at the block's own slot, so it isn't a single constant and it can differ between eras of a chain. Its starting values are:

| Deployment | `security_param` |
|:-----------|:-----------------|
| Node default | 30 |
| Local Logos Blockchain stack used by the LEZ repository | 3 |
| Testnet | 120 |

The local stack has 4-second slots and expects a block in half of them, so a local block is final after about half a minute. On the testnet, a block has to be 120 blocks deep.

The LEZ channel also has a `finality_depth` parameter, but it doesn't decide when a Zone block is final. It's the number of Logos Blockchain blocks that must sit on top of the block where the sequencer stake program stopped listing a sequencer key before that key's stake can be released. It's fixed at genesis: 180 on the testnet.

## How a Zone block becomes final

The sequencer writes each Zone block into the LEZ channel as an [inscription](../../get-started/glossary.md#inscription) that references the previous one, so the channel is itself a chain. When the Logos Blockchain finalises channel messages, the Zone blocks they carried become final too. The sequencer takes the highest block ID among them, and everything at or below that height is irreversible, so finality is a single watermark rather than a flag on each block. The sequencer's `getLastFinalizedBlockId` method returns it. That method is newer than LEZ v0.4.1, the release the testnet runs, so the testnet sequencer doesn't serve it yet.

Before its channel message is final, a Zone block can still be replaced. The Logos Blockchain can settle on a different sequence of inscriptions, and the Zone blocks on the other one leave the chain. The sequencer returns their user transactions to its pool of pending transactions, so an included transaction can disappear and come back in a later block, or not come back at all.

## What a final block guarantees

A final Zone block has a fixed place in the channel, but it hasn't been checked by the Logos Blockchain, which orders the channel's inscriptions without running them. Each inscription is signed by one sequencer key from the committee, and every LEZ node re-runs final blocks itself:

- A node accepts a bridge deposit in a block only if it rebuilt that deposit from one it saw finalise on the Logos Blockchain.
- A final block that doesn't apply is skipped. The final tip stays at the last block that applied, and the next valid block at the following height extends it.
- When the fault is the block producer's, its key is reported for slashing.

So an invalid block in a final channel message changes no state, and only wastes that channel message.

## Finality for clients and programs

For anything with value attached, a client can show a transaction once it's included, label it as pending, and treat it as done only once its block ID is at or below the finalised watermark. The wait is `k` Logos Blockchain blocks, plus however long the channel takes to carry the Zone block, which is substantial on the testnet. For a transaction with no value attached, inclusion is usually enough.

Nothing in a program's handler can observe finality. A handler sees one message and one actor's state, and runs on the sequencer or inside a proof, and in neither case does it know how deep its block is. The bridge is the one place where finality matters inside the LEZ: a deposit paid out in a block is permanent only once that block is final, and until then the payout can be undone along with its block.

## Settlement and finality

Settlement and finality answer different questions. A private transaction's effects on public accounts are applied by the sequencer at settlement, against the live state, after its proof is verified, which is why a private transaction proven now can still settle correctly later. Settlement decides whether a transaction takes effect at all, and finality decides whether that effect can still be undone. Only finality involves the Logos Blockchain.
