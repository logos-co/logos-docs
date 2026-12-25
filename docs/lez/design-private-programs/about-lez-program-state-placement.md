---
title: About LEZ program state placement
doc_type: concept
product: lez
topics: [lez, programs, privacy]
authors: kashepavadan
owner: logos
doc_version: 1
slug: about-lez-program-state-placement
sidebar_position: 4
---

# About LEZ program state placement

#### Understand how the kind of account an LEZ program keeps state on decides who can read it, who can change it, and who has to be online.

:::info
This document reflects the state of this Logos component as it will exist on mainnet. Some features described here may not be available on the current testnet.
:::

Every piece of state that a [program](../../get-started/glossary.md#program) on the [Logos Execution Zone](../../get-started/glossary.md#logos-execution-zone) ([LEZ](../../get-started/glossary.md#lez)) keeps is an [actor](../../get-started/glossary.md#actor) on some [account](../../get-started/glossary.md#account). The kind of account decides who can read the state, who can run the handler that changes it, and who has to be online for it to change. Choosing where each piece of state lives is the first design decision for a program that mixes public and private state.

## The basics

- State that anyone must be able to move forward, such as a pool, a tally, or anything with a deadline, belongs on a public account.
- One person's secret belongs on a private actor on their own account, and a group's secret on a private PDA owned by the group.
- Value in transit to someone is a stored asynchronous message, not a field in someone's state.
- Many programs use a public actor for shared state and a private actor for each participant, connected by messages.

## Placements

The table below compares the places a program can keep state:

| Placement | Who reads it | Who can run the handler | Who authorises | How it's reached |
|:----------|:-------------|:------------------------|:---------------|:-----------------|
| Public account owned by a key | Everyone | The sequencer, in any transaction that declares it | The owner's signature | A synchronous or asynchronous message from any transaction that declares it |
| Public [PDA](../../get-started/glossary.md#pda) | Everyone | The sequencer, in any transaction that declares it | The program, by seed | A synchronous or asynchronous message from any transaction that declares it |
| Regular private account | The owner | The owner, in their own proof | The owner's [authorisation secret key](../../get-started/glossary.md#authorisation-secret-key) | A synchronous message from the owner's own transaction, or an asynchronous message from anyone |
| Private PDA | The key holder | The key holder | The program, by seed | As a regular private account |
| Private PDA owned by a group | Every group member | Any group member | The program, by seed | As a regular private account |
| Stored messages | Everyone when clear, the recipient and sender when sealed | No one: the messages wait to be collected | Not applicable | An asynchronous message |

## Choosing a placement

A few questions decide where a piece of state belongs:

- **Must anyone be able to move it forward?** Then it's public. Pools, tallies, auctions, referees, and anything with a deadline belong on a public PDA.
- **Is it one person's secret?** Then it's a private actor on their account. Balances, ballots, badges, hands of cards, or a game piece's position.
- **Is it a group's secret?** Then it's a private PDA owned by the group, such as a hidden treasury or a shared ledger.
- **Is it in transit?** Then it's a message. Value on its way to someone is a stored asynchronous message, not a field in somebody's state.

## Mixed placements in one program

Many designs use two placements and connect them with messages:

- **Public hub, private spokes**: a public actor holds the shared state, and each participant holds a private actor of the same program. The spokes send the hub proof-carrying messages, and the hub sends the spokes asynchronous messages. Voting, credentials, and hidden-information games have this shape.
- **Private hub, any spokes**: a private PDA owned by a group holds the shared state. Participants send it asynchronous messages, and one member at a time collects them. A hidden multisig has this shape.

The same program can support both shapes, if its participants always communicate by asynchronous message and its hub never assumes that it's public. The patterns named here are described in [About LEZ program design patterns](./about-lez-program-design-patterns.md).

## Who can read state

Reading works differently for each kind of state:

- Reading a public actor from off chain is free. Reading it from a program takes a request and a reply.
- A private actor is read by the wallets that hold its [viewing key](../../get-started/glossary.md#viewing-keys): its owner's, or every member's for a PDA owned by a group. Another program sees its state only when its handler sends it, and a reply to a public actor is public.
- A sealed message is read by its recipient's wallet before any handler runs. The recipient chooses what to collect, though the LEZ wallet also claims pending native token credits on its own when it builds a private transaction.
