---
title: About the limits of private LEZ programs
doc_type: concept
product: lez
topics: [lez, privacy, programs]
authors: kashepavadan
owner: logos
doc_version: 1
slug: about-limits-of-private-lez-programs
sidebar_position: 2
---

# About the limits of private LEZ programs

#### Understand what an LEZ program can't do with private state, and the designs that work around each limit.

:::info
This document reflects the state of this Logos component as it will exist on mainnet. Some features described here may not be available on the current testnet.
:::

The same [program](../../get-started/glossary.md#program) code runs over public and private accounts on the [Logos Execution Zone](../../get-started/glossary.md#logos-execution-zone) ([LEZ](../../get-started/glossary.md#lez)), but private state behaves differently in ways that matter for a program's design. A private handler runs only inside a proof that a holder of the account's keys generates, and whatever it says to the public side is published. Several designs that are easy with public state are therefore impossible with private state, and each has a known workaround. This page lists those limits. The patterns it refers to are described in [About LEZ program design patterns](./about-lez-program-design-patterns.md).

## The basics

- No one but the holder of a private account's keys can make its actors act, so nothing can be forced on private state.
- A transaction can run private handlers only for one owner's accounts, so two parties' private accounts can't act together atomically.
- Whatever a private actor sends to a public actor is public, and a public actor's reply to a private one is fixed when the proof is generated.
- The usual workaround is a public actor that holds what must be enforceable, such as a bond, a deadline, or an escrow, while participants keep their own state private.

## Limits on who can act

### No one can make a private actor act

A private handler runs only inside a proof made by a holder of the account's keys. A stored message that the owner never collects never runs. So "anyone can trigger this" can't be built on private state: a liquidation, a timeout, or a penalty can't reach into a private account.

The workaround is to put what must be enforceable in a public actor. A private participant posts a bond to it, and the public actor acts on a deadline: the participant answers in time, or loses the bond. This is the public referee pattern.

### One owner's private accounts per transaction

A transaction can run private handlers only for accounts whose keys the submitter holds, so two people's private accounts can't both act in one transaction. There is no atomic private-to-private exchange between two parties.

The workaround is a public escrow actor in the middle, with a timeout. When the parties trust each other with visibility, a private account owned by the group works too.

### A synchronous message can't reach someone else's private actor

Only an asynchronous message can reach another person's private actor, and it waits until that person collects it. So a program can't ask whether Bob's private account holds a badge and get an answer in the same transaction.

The workaround is for Bob to prove it himself, in his own transaction, to a public actor.

### Private state belongs to its key holders

There is no private state that two parties who don't trust each other can both update. A [Group Master Secret](../../get-started/glossary.md#group-master-secret) gives a group shared private accounts, at three costs:

- Every member sees everything in the account.
- Membership can't shrink without moving to a new group secret.
- Any member can stall the others: each update replaces the account's commitment, so a member who keeps updating it makes everyone else's pending transactions stale.

## Limits on what stays hidden

### Whatever crosses to public is public

A private actor's message to a public actor is published in full, as described in [About what private LEZ transactions reveal](./about-what-private-lez-transactions-reveal.md). For example, a private bidder's bid to a public auction is visible, unless the message carries only a commitment to the bid.

The workaround is to commit now and reveal later, and to hide the sender behind a [blinded address](../../get-started/glossary.md#blinded-address).

### A public sender's stored message is in the clear

A public actor that sends an asynchronous message to a private address publishes it. The workaround is to route value through a private actor first, so that the message is sealed.

### Private events are dropped

A private handler's events aren't published. If something off chain must see an event, the private actor sends a message to a public actor that emits it.

### Linking is the user's responsibility

Some links come from how a design is used rather than from the protocol:

- A blinded address that is reused is linkable to itself.
- A signature links its account to the whole transaction.
- Timing links transactions that look related.

## Limits on reading and timing

### A public reply to a private actor is fixed at proving time

The prover never reads public state as part of the proof. When a public actor replies to a private one inside a private transaction, the wallet predicts the reply from the public state it reads while building the transaction, the proof commits to that prediction, and the sequencer checks the live reply against it. If the state the reply depends on changes before the transaction lands, the reply differs and the transaction fails. So a private actor can't reliably read fast-changing public state, such as the clock at a fine granularity or the reserves of a busy pool.

The workaround is to read coarse or slow-moving values. Or not to read at all: assert a range in a [validity window](../../get-started/glossary.md#validity-window), and let the transaction fail if the range no longer holds.

### No randomness or oracles

A handler is deterministic, and sees only its input and the replies it gets. There is no randomness beacon and no price feed. The built-in programs answer two questions: the clock gives the block ID and timestamp, and the native token gives an account's balance. Neither brings in anything from outside the chain.

The workaround for randomness is a commit and reveal between participants. For external data, it's a public actor fed by a trusted signer.

## Limits on stored messages

### Collecting costs a proof

One transaction can collect several stored messages: one as its root, and others as claims queued ahead of it, within the Zone's cap of eight private actions per transaction. The LEZ wallet claims only native token credits this way, up to four into a private transaction it builds for the receiving account, and collects any other message as the root of its own transaction. So with the LEZ wallet, collecting N native token credits takes about N/5 proofs, and collecting N other messages takes N. Designs that send many small messages to a private actor are expensive for the receiver.

The workaround is to accumulate on the public side and send one message, or to let the sender batch.

### A stored message is never returned

A stored message isn't delivered in the transaction that sent it, so nothing that happens to it later can change that transaction. If the recipient never collects it, or its handler refuses it, the protocol returns nothing to the sender.

The workaround is for a handler that receives value to accept every legitimate message, or to offer the owner a way to repair a refused one. A sender who may want value back needs a return path in the program: a deadline after which they may reclaim it, enforced by a public actor.

## What works

Within these limits, the following designs work:

- Paying a private account at its keys, or at an address it gave out, while its owner is offline.
- A private actor acting on a public program under a pseudonym.
- A public program trusting a statement about private state, when the statement comes from the program's own code.
- Mixing public and private actors of the same program in one transaction, when the submitter owns the private ones.
- Keeping a whole application's state in a private account owned by a group.
