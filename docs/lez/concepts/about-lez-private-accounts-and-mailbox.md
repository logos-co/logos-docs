---
title: About LEZ private accounts and the mailbox
doc_type: concept
product: lez
topics: [lez, private accounts]
authors: kashepavadan
owner: logos
doc_version: 1
slug: about-lez-private-accounts-and-mailbox
sidebar_position: 4
---

# About LEZ private accounts and the mailbox

#### Understand how private LEZ accounts are recorded on chain, and how messages to them wait in a mailbox until their owner collects them.

:::info
This document reflects the state of this Logos component as it will exist on mainnet. Some features described here may not be available on the current testnet.
:::

A [private account](../../get-started/glossary.md#private-account) on the [Logos Execution Zone](../../get-started/glossary.md#logos-execution-zone) ([LEZ](../../get-started/glossary.md#lez)) keeps its state on its owner's machine, and the chain holds only enough to prove that each update is valid. Only a holder of the account's keys can update it, so a message that someone else sends to a private account can't be applied straight away. It's stored on chain instead, in what this page calls the account's *mailbox*, until the owner collects it in a transaction of their own.

The account keys, and the [blinded addresses](../../get-started/glossary.md#blinded-address) a private account can receive at, are introduced in [About the LEE program model](./about-the-lee-program-model.md#accounts-model). This page describes what the chain records, how a sender reaches a private account, and how the owner collects what was sent.

## The basics

- The chain holds no readable state for a private account, only commitments to its versions, nullifiers for the versions it replaced, and encrypted notes that its owner can read.
- A message to a private account that isn't delivered in the sender's own transaction is stored on chain, either sealed to the recipient or published in the clear.
- A message published in the clear can reach an address only once a recovery binding for that address is on chain, so that the owner can find it.
- The owner collects a stored message in a private transaction that publishes a nullifier for it, so it can be collected only once, and an uncollected message never expires and is never returned.

## What the chain holds

For a private account, the chain holds the following:

- **Commitments**: one for each version of the account, a hash of the account ID and its state.
- **Nullifiers**: one for each version that a later update replaced.
- **Encrypted notes**: the state of each new version, encrypted to the owner's [viewing key](../../get-started/glossary.md#viewing-keys).

An update spends the old version, by publishing its nullifier, and creates a new one, by publishing a commitment and a note. An observer can't link a nullifier to the commitment it spends, so they can't follow one account from update to update.

### Kinds of private account

There are two kinds of private account:

- **Regular**: the account ID is derived from the owner's public keys, and the [authorisation secret key](../../get-started/glossary.md#authorisation-secret-key) authorises spending from it.
- **Private PDA**: the account ID is derived from a [program](../../get-started/glossary.md#program), a seed, and the holder's public keys. It has no authorisation secret key, so only the program can authorise spending from it, by attaching the seed. The holder can update it but can't spend from it alone.

## Reaching a private account

A sender can address a private account by its account ID, or at one of its blinded addresses. Each blinded address is a hash of the account ID and a secret factor, so the owner can give a different address to each counterparty, campaign, or conversation, and an observer can't link them.

A blinded address hides its owner from observers and from public senders, which see only the address. It doesn't hide the owner from a private sender. To seal a message to an address, a private sender needs the owner's public keys and the address's factor, and the public keys give the account ID. So a private counterparty that the owner hands an address to knows which account it belongs to, and can link every address of that owner it was given.

### Recovery bindings

A [recovery binding](../../get-started/glossary.md#recovery-binding) is an address paired with a note encrypted to the owner's viewing key. The note tells the owner which of their accounts the address belongs to, and with which factor. This is how a wallet restored from its recovery phrase finds the messages sent to its addresses.

A message published in the clear can be stored for an address only if a recovery binding for it is already on chain, or is introduced by the same transaction:

- A binding is built from the recipient's public keys and the factor, so the recipient, or anyone holding those, can publish it. Once it's on chain, every later sender reuses it.
- Only a private transaction can carry a binding. So when a public account sends to a recipient's keys whose address has no binding yet, the wallet builds a private transaction and pays for a proof, instead of failing.
- A message published in the clear to an address with no binding, and none introduced alongside it, fails the transaction with `UnboundAsyncDestination`.
- A sealed message needs no binding, because its own note tells the recipient which address it was sent to.

## The mailbox

An asynchronous message that isn't delivered in the transaction that sends it becomes a *publication*, in one of two forms:

- **Clear**: sent by a public actor, which always publishes in the clear, or by a private actor that chose to. The sender, the destination address, and the message bytes are readable by everyone. The owner finds it through the address's recovery binding.
- **Sealed**: sent by a private actor. The chain holds a commitment and an encrypted note that only the recipient and the sender can read.

Every publication is added to the chain's commitment tree, at a position that identifies it.

### Collecting

The owner's wallet scans the publications, decrypts what it can, and lists the ones addressed to the owner's accounts, with each message's destination, sender, and size. The owner collects a message with a private transaction whose root is the stored message. The receiving actor's handler runs with the original sender as the message's sender, and the proof publishes a nullifier derived from the receiver's [nullifier secret key](../../get-started/glossary.md#nullifier-secret-key), the message's commitment, and its position. The sequencer refuses a nullifier that has already been spent, so a message can't be collected twice.

Collecting has these properties:

- **Voluntary**: a message that is never collected has no effect, and it never expires.
- **Never returned**: the sender's transaction finished when the message was stored, so a message that the recipient never collects doesn't come back to the sender.
- **Not part of a balance**: a native token credit isn't in the recipient's balance until it's collected.
- **Batched**: one message is the transaction's root, and the transaction can claim others before it. The LEZ wallet sweeps up to four pending native token credits into any private transaction it builds, for the private accounts it authorises and for its fee payer, but only when it's synced to within 64 blocks of the latest block.
- **Never authorising**: a collected message arrives with no [grants](../../get-started/glossary.md#grant), so it can't debit its recipient, whatever keys the collection used.

## Shared private accounts

A group can own private accounts together. The group shares one 32-byte secret, the [Group Master Secret](../../get-started/glossary.md#group-master-secret) (GMS), from which every member derives the same keys for either of the following:

- A shared regular account, which every member can spend from.
- A private PDA of a given program deployment and seed, which every member can update and only the program can authorise. Its keys are derived from the program's account ID, so two deployments of the same program give the group different keys.

A new member receives the GMS sealed to their [sealing key](../../get-started/glossary.md#sealing-keys), a separate key pair that each wallet makes once. Every member sees everything in a shared account, and a member can't be removed without moving the group to a new GMS. To set one up, see [Set up a shared private LEZ account](../accounts/set-up-shared-private-lez-account.md).

## What the owner must keep

The chain holds the encrypted notes, so a wallet restored from its recovery phrase finds its own accounts and its mailbox again by scanning. Shared accounts are the exception: their keys come from the GMS, which is random rather than derived from the recovery phrase. The owner must keep the recovery phrase and each GMS.
