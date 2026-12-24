---
title: About LEZ program design patterns
doc_type: concept
product: lez
topics: [lez, programs, privacy]
authors: kashepavadan
owner: logos
doc_version: 1
slug: about-lez-program-design-patterns
sidebar_position: 3
---

# About LEZ program design patterns

#### Understand the recurring designs that LEZ programs use to write correct handlers, connect public and private actors, and handle time and custody.

:::info
This document reflects the state of this Logos component as it will exist on mainnet. Some features described here may not be available on the current testnet.
:::

[Programs](../../get-started/glossary.md#program) on the [Logos Execution Zone](../../get-started/glossary.md#logos-execution-zone) ([LEZ](../../get-started/glossary.md#lez)) are built from [actors](../../get-started/glossary.md#actor) that pass messages, as described in [About the LEE program model](../concepts/about-the-lee-program-model.md). The same few designs come up again and again in those programs. This page names eighteen of them, in three groups: patterns for writing a correct handler, patterns for where public and private actors meet, and patterns for time, custody, and doing something exactly once. It ends with designs to avoid. Each pattern works around one or more of the limits described in [About the limits of private LEZ programs](./about-limits-of-private-lez-programs.md).

## The basics

- A handler changes only its own actor, and decides what to accept by checking who sent a message before it decodes it.
- A private actor that sends a message to a public actor of the same program proves a fact about hidden state without revealing which account it holds.
- Anything that must happen without a particular person acting belongs on a public actor that anyone can send a message to.
- Funds that only a program may move live on a PDA, which the program authorises by attaching the seed of the PDA.

## Writing a correct handler

### 1. Tell, don't write

A handler changes only its own actor. To change another actor, it sends that actor a message and lets the other actor's handler decide. For example, a native token transfer doesn't write the recipient's balance: it debits its own and sends the recipient's balance actor a credit.

### 2. Route on the sender first

Before decoding a message, a handler looks at its sender, decides which messages that sender may send, and then decodes the message as that type. Messages are plain bytes with no type attached, so a reply format and a request format can collide, and the sender is the one field that a caller can't forge.

### 3. Internal messages

A message that only the program's own actors may send is guarded by checking that the sender runs the same program, with `input.from_own_program()`. For example, the native token's credit message accepts only senders from the native token program. Without the check, anyone could create tokens.

### 4. Know who is speaking

An operation that only an account's owner may start checks both `input.is_authorized()` and that the message has no sender, with `input.from.is_none()`. The first check alone says that the owner's credential is in the transaction, not that the owner sent this message.

When a shared actor needs to know which participant is speaking, each participant gets an actor of the same program on their own account, called a *seat*. The participant talks to their seat, which makes the owner check above, and the seat talks to the shared actor, which checks that the sender runs its own program and has the seat's account ID. A sender's account ID proves nothing by itself, because any program can run on any public account without its owner, but a seat is a sender whose code the program's author wrote.

### 5. Reply with context

To read another actor's value, a handler sends a request that carries its own context, and the other actor replies with the value and the context back. The asking handler runs twice, once to ask and once to continue, and the returned context saves it from storing intermediate state. It always checks that the reply comes from the actor it asked.

The built-in readers don't return context: the clock and the native token reply with only the value. A handler that reads them keeps its context in its own state.

### 6. Receive without failing

A handler that receives value by asynchronous message must accept every legitimate message, because a stored message is never returned to its sender. For example, the native token's credit treats an empty balance as zero, so the first credit creates the balance. It refuses only a credit that no native token transfer sent, and an overflow.

## Where public and private actors meet

### 7. The proof-carrying message

A private actor of a program sends a message to a public actor of the same program, which checks that the sender runs its own program. Because the private handler ran inside the proof, the public actor now knows a fact about hidden state: an actor running its code, in a state its code allowed, decided to send this message. It doesn't know which account the actor is on. Anonymous votes, hidden multisig members, credentials, and honest hidden-information games all use this pattern.

### 8. Pseudonym

A private actor presents a [blinded address](../../get-started/glossary.md#blinded-address) as its sender. The public side sees a stable name that it can store, count, and reply to, plus the program and the message, but not the account.

- One address per relationship can be linked within that relationship, but not across relationships.
- A fresh address per action can't be linked by address, though timing, amounts, and fees can still link actions.

The proof-carrying message says what kind of actor spoke, and a pseudonym says which one, under a name of its choosing. The name hides the account from observers and public actors, but not from a private party who sends a message to that address, because sealing a message needs the recipient's public keys, which reveal the account.

### 9. Asynchronous messages for other people

A program sends value and notifications to other people with asynchronous messages, not synchronous ones. The same code then serves public recipients, which receive the message straight away, and private ones, which collect it later.

### 10. Accept by answering

A request is an asynchronous message that asks for something: to pay, to sign, or to swap. It carries no authority and can't act. The recipient accepts by sending a transaction of their own that authorises the actors the answer needs, and declines by doing nothing.

The handler has two halves. The asking message is unauthenticated and only records the request. The answering message arrives as the transaction's root, so it checks for authorisation and no sender, then attaches the [grant](../../get-started/glossary.md#grant) it received to whatever it has to send. Collecting a request isn't consent: a collected message carries no grants, so a design that waits for collection to authorise something never receives that authority.

### 11. Anyone may poke

A public actor accepts a message that anyone can send and that only moves the actor forward by its own rules: release what is due, close what has expired, or pay what is owed. A program runs only when a transaction reaches it, so poke messages let any interested party, or a paid keeper, supply that transaction.

### 12. The public referee

A private participant can't be forced to act, so a public actor holds a bond and a deadline. The participant answers a challenge in time with a proof-carrying message, or the referee pays the bond to the other side. This suits games, disputes, and any protocol where a participant has to make the next move.

## Time, custody, and exactly once

### 13. Custody authorised by seed

Funds live in the native balance actor of a [Program Derived Address](../../get-started/glossary.md#program-derived-address) (PDA), and only the program can move them, by attaching the seed of the PDA to a synchronous message. Deriving the seed from the instance's identity keeps instances from spending each other's funds. If a caller supplies a seed that the program stores, the program checks on that first write that the seed derives its own account. A stored seed that doesn't derive the account locks the funds permanently, because every later payout fails.

### 14. The receipt actor

To make something happen exactly once, a program sends the message to an actor whose account is derived from the thing's unique ID. The handler requires an empty state and writes a marker, so a second delivery fails. The bridge's deposit receipts work this way.

### 15. Write once

Configuration that must never change is written with `write_once`, which accepts the first value and any identical repeat, and refuses anything else.

### 16. Windows for expiry

A handler that must not run before a period starts or after a deadline returns a [validity window](../../get-started/glossary.md#validity-window). It needs no message, no clock, and no state.

### 17. Clock assertion

A handler that depends on time passing either returns a validity window, which covers most deadlines, or reads the clock and handles the reply. A read uses the coarsest granularity that is precise enough, because a private transaction stays valid only while the rounded value it read still holds.

### 18. Private PDA owned by a group

Shared hidden state lives on a private PDA whose keys come from a [Group Master Secret](../../get-started/glossary.md#group-master-secret). Any member can update it, and only the program can authorise spending from it. Combined with custody authorised by seed, this gives a hidden vault.

## Designs to avoid

The following designs cause problems in LEZ programs:

- **Authorising more actors than a call needs**: the program that receives the root message holds every grant the transaction gives it, and can pass any of them on.
- **Replying to a private actor with fast-changing data**: the proof goes stale as soon as the value changes.
- **One message type for everything a program sends and receives**: it forces handlers for messages that should never arrive.
- **State that grows without bound**: nothing prunes it, and every later run pays to load it.
- **Deriving meaning from an address**: an address is a name. A handler checks the sender and the state instead.
