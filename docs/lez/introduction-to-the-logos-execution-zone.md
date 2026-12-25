---
title: Introduction to the Logos Execution Zone
doc_type: concept
product: blockchain
topics: lez
authors: kashepavadan
owner: logos
doc_version: 1
slug: /lez
sidebar_position: 0
---

# Introduction to the Logos Execution Zone

#### Understand how the Logos Execution Zone runs general-purpose applications with selective privacy.

:::info
This document reflects the state of this Logos component as it will exist on mainnet. Some features described here may not be available on the current testnet.
:::

The [Logos Execution Zone](../get-started/glossary.md#logos-execution-zone) ([LEZ](../get-started/glossary.md#lez)) is the primary execution layer for applications built on the Logos stack. It is implemented as a [Zone](../blockchain/concepts/about-zones.md) on the [Logos Blockchain](../get-started/glossary.md#logos-blockchain) and uses zero knowledge proofs to ensure the correctness of its operations. The LEZ runs a Risc0-based virtual machine, the [Logos Execution Environment](../get-started/glossary.md#logos-execution-environment) ([LEE](../get-started/glossary.md#lee)), which separates state into public and private components that LEE programs can use and modify seamlessly. This selective privacy lets developers write generic programs while the LEE enforces privacy and correctness.

The LEE is the state machine, the program interface, and the privacy circuit: the part that decides what a program is and what a proof must show. The LEZ is the Zone built on it, with the sequencer, the wallet, the block explorer, and most of the built-in programs. Program developers work almost entirely with LEE types, from the `lee_core` crate.

## The basics

- The LEZ is the flagship Zone for general-purpose applications on Logos, with built-in support for private execution.
- The LEE is the state machine that the LEZ runs.
- The LEE separates state into public and private accounts. Public executions are validated by re-execution, and private executions are proven with zero knowledge proofs.
- The LEZ supports applications with high transaction throughput, and inscribes its state updates on the Logos Blockchain through the LEZ [channel](../get-started/glossary.md#channel).
- An LEZ transaction is irreversible once the Logos Blockchain block that carries it is final, not as soon as the LEZ includes it.

## Accounts Model

To achieve separation between public and private state while allowing for full programmability, the LEE uses a stateless [program](../get-started/glossary.md#program) model. Under this model, all persistent data is stored in accounts, which can be either public or private. Public accounts are stored on-chain as a map between the [account](../get-started/glossary.md#account) ID and its associated state (such as a token balance). A [public account](../get-started/glossary.md#public-account) owner’s private key signs transactions and authorises executions, while the derived account ID is publicly visible on-chain.

[Private accounts](../get-started/glossary.md#private-account), by contrast, are stored locally in the account holder’s wallet. Whenever the account state is updated, a [commitment](https://en.wikipedia.org/wiki/Commitment_scheme) to it is published on chain. The latest commitment binds the current account state to the chain without revealing its data, while nullifiers for previous commitments ensure that old commitments are not used for program execution.

For more information about the LEE program model, see [About the LEE program model](./concepts/about-the-lee-program-model.md).

## LEZ Node Architecture

The LEZ operates as a Zone, with updates to its state (both public and private) inscribed on the Logos Blockchain through the LEZ channel on [Mantle](../blockchain/concepts/about-mantle.md). Deposits from the Logos Blockchain cross into the LEZ through the same channel. Withdrawals back to the Logos Blockchain are disabled in the current version.

The LEZ is sequenced by a committee of staked keys. Any key whose stake in the sequencer stake program reaches the channel's minimum becomes a member, and members take turns inscribing blocks in a round-robin schedule. Members share pending transactions with each other over gossip, and pass on approvals for slashing and system upgrades the same way.

Every node re-executes final blocks, re-running public handlers and verifying the zero knowledge proofs of private updates. A node that finds an invalid block reports the key that signed it. A slash, approved by two thirds of the committee and never fewer than two members, burns that key's whole stake, and a slashed key can never stake again. Being offline isn't slashed.

## Transaction Finality

An LEZ transaction is *included* when the [sequencer](../get-started/glossary.md#sequencer) settles it into a Zone block, and *final* when the Logos Blockchain block that carries that Zone block becomes immutable. The Logos Blockchain runs [Cryptarchia](../blockchain/concepts/about-cryptarchia.md), which treats a block as immutable once it is a set number of blocks deep: 120 on the testnet.

Until then, the Logos Blockchain can settle on a different sequence of Zone blocks. The transactions in a replaced block return to the sequencer's pending pool, and may or may not be included again. Once a Zone block is final, so is every Zone block before it. The Logos Blockchain orders Zone blocks without running them, so a final block can still be invalid: LEZ nodes skip it, and it changes no state.

Programs can't observe finality, so waiting for it is up to the clients and services that show results to users. When a transaction moves value, show it as pending once it's included, and as done only once its block is final. The same applies to bridge deposits, whose payout can be undone until its block is final.

## Use Cases

The LEZ is a ready-made execution environment for privacy-preserving applications built using the Logos stack. Since the same LEE program can be executed over both public and private accounts, computationally costly private executions can be used only when necessary to speed up execution. This makes the LEZ well suited to applications that need both high throughput and private application state.

As an example, the LEZ could be used by users to run private DeFi applications. With support for privacy built-in, the LEZ could be used to build protocols where transaction details, user balances, or trading strategies are kept private by default, only revealing necessary information to authorised parties. This is especially so when high volumes of transactions are expected by these applications. Examples may include:

- Private Exchanges: Trading platforms where order books or individual trades are obscured.
- Private Lending/Borrowing Protocols: Financial services where loan details or collateral information are private.
- Private Transfers: Securely sending and receiving digital assets with transaction details kept private using zero knowledge proofs, ensuring financial privacy for individuals and businesses.
