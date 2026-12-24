---
title: About LEZ programs and deployment
doc_type: concept
product: lez
topics: [lez, programs]
authors: kashepavadan
owner: logos
doc_version: 1
slug: about-lez-programs-and-deployment
sidebar_position: 5
---

# About LEZ programs and deployment

#### Understand how LEZ programs are deployed and upgraded, and what a private transaction reveals about the program it ran.

:::info
This document reflects the state of this Logos component as it will exist on mainnet. Some features described here may not be available on the current testnet.
:::

A [program](../../get-started/glossary.md#program) on the [Logos Execution Zone](../../get-started/glossary.md#logos-execution-zone) ([LEZ](../../get-started/glossary.md#lez)) is a RISC Zero guest binary with one entry point, its message handler. How a handler works is described in [About the LEE program model](./about-the-lee-program-model.md). This page describes how a program gets onto the chain, how it changes after that, and how a private transaction proves which program it ran without always saying which one.

## The basics

- A program has two identities: its image ID, a hash of its binary, and its account ID, the address it is deployed at.
- Programs are deployed by the built-in program loader, which stores a header and the program's bytecode in accounts of its own.
- A program that isn't marked immutable can be upgraded, so its new code has to read the state and messages that its old code wrote.
- A private transaction proves which program it ran either by naming it, or by proving only that it was one of the immutable programs on chain.

## Program identity

A program's *image ID* is a hash of its binary. Its *account ID* is the address it's deployed at, and it's the program half of every [actor](../../get-started/glossary.md#actor) that the program handles. The same binary can be deployed at several addresses, and each deployment is a separate program, with its own actors and its own [Program Derived Addresses](../../get-started/glossary.md#program-derived-address) (PDAs).

## Deployment

Programs are deployed through the *program loader*, a built-in program that runs as part of the execution engine, with no bytecode of its own, at a fixed address. The loader stores two things as its own actor state:

- A header at the program's address, which holds the program's image ID, the first of its bytecode accounts, and whether the program is immutable. The loader computes the image ID from the bytecode itself and never takes it on trust. Once a header is marked immutable, it can never change.
- The bytecode, split over a chain of segment accounts. A program can have at most 20 segments. The LEZ wallet splits a program into segments of 96 KiB, but the loader itself bounds a segment only by the largest transaction a block can carry.

Loader messages are allowed only in transactions that carry no proof. So a change to a program's code can never land inside a transaction whose proof already relied on particular program code.

## Upgrades

A program whose header isn't immutable can be pointed at new bytecode. This has two consequences for its author:

- **State layout**: the new code reads the actor states that the old code wrote. A program needs a versioned state layout from its first release.
- **Old messages**: an asynchronous message that the old code sent may wait in a recipient's mailbox for months, and be collected after the upgrade. The new handler has to decode and accept every message the old version could have sent.

Marking a program immutable removes both problems, and makes undisclosed execution, described below, available for it.

## Built-in programs

The LEZ seeds six system programs at genesis. The `system_upgrader` program and the signature program are seeded immutable. The clock, fee, bridge, and sequencer stake programs live at account IDs derived from their names, which are public PDAs of `system_upgrader`, and they can be upgraded only through it, with the approval of the sequencer committee. The native token has a reserved account ID and no bytecode: the execution engine and the privacy circuit compute it directly, so a native token transfer needs no inner proof.

## Program identity in a private transaction

When a private handler runs, the proof has to say which code it ran. It can do this in two ways, called *claims*:

| Claim | What is published | What the sequencer checks |
|:------|:------------------|:--------------------------|
| Disclosed | The program's account ID and image ID. | That this image is deployed at this account ID. |
| Undisclosed | A root of the chain's commitment tree. | That the root is one the chain has had. |

An undisclosed claim proves that the code is one of the immutable programs on chain, without saying which. Every immutable program's header is mirrored into the commitment tree, so the proof can show membership in zero knowledge. Only immutable programs can run this way.

A third form is a *shadow program*: a program that was never deployed, addressed at an account ID derived from its image ID alone. The privacy circuit resolves its code from that ID, and the proof publishes no claim for it. A shadow program can run only on private actors: the sequencer can't load it, so a message that reaches it in public execution fails.

### What an undisclosed claim hides

Choosing between a disclosed and an undisclosed claim is a privacy decision:

- **Disclosed**: observers learn that the private transaction used this program.
- **Undisclosed**: observers learn only that it used some immutable program, and only if that program's actors never send or receive a message across the boundary between private and public execution in that transaction.

Every boundary entry names an actor, and a [blinded address](../../get-started/glossary.md#blinded-address) hides the actor's account but not its program. So a message across the boundary, in either direction, publishes the private actor's program account ID, and the undisclosed claim then hides nothing.

Staying off the boundary is necessary but not enough. The claim proves membership of the set of immutable programs, and every deployment is public, so an observer only has to guess among as many programs as are immutable on chain.

An undisclosed claim is also not a property of the program. It's a choice the prover makes for each transaction, and the default is a disclosed claim. The LEZ wallet CLI always discloses the program, while the wallet's C interface lets a caller choose for each program. Marking a program immutable makes an undisclosed claim possible for a prover who wants one. It doesn't hide the program, and the program's author can't make the choice for its users.

## Where a program keeps its state

A program keeps its state in up to three places, and most programs use more than one:

- **Users' accounts**: one actor per user, for balances, holdings, seats, or badges.
- **PDAs**: shared state that the program controls, such as vaults, pools, registries, and configuration.
- **Fixed accounts**: for built-in programs, such as the clock account or the fee state.
