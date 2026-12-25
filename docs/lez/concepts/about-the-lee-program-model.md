---
title: About the LEE program model
doc_type: concept
product: lez
topics: lez
authors: kashepavadan
owner: logos
doc_version: 1
slug: about-the-lee-program-model
sidebar_position: 1
---

# About the LEE program model

#### Understand how LEE programs store state in accounts and update it by passing messages between actors, and how programs are deployed, upgraded and identified.

:::info
This document reflects the state of this Logos component as it will exist on mainnet. Some features described here may not be available on the current testnet.
:::

The [Logos Execution Environment](../../get-started/glossary.md#logos-execution-environment) ([LEE](../../get-started/glossary.md#lee)) is the virtual machine that runs [programs](../../get-started/glossary.md#program) on the [Logos Execution Zone](../../get-started/glossary.md#logos-execution-zone) ([LEZ](../../get-started/glossary.md#lez)). LEE programs are stateless: all persistent data is stored in [accounts](../../get-started/glossary.md#account), which can be either public or private, and the same program bytecode runs over both. Programs update account state through a modified version of the [actor model](https://en.wikipedia.org/wiki/Actor_model).

## The basics

- All persistent data is stored in accounts, which can be either public or private.
- Account data is updated by *[actors](../../get-started/glossary.md#actor)*—(account, program) pairs that operate on their own state or send messages to other actors.
- Authorised execution is scoped to individual actors through *[grants](../../get-started/glossary.md#grant)*, which are passed between actors only explicitly.
- A program has two identities: its image ID, a hash of its binary, and its account ID, the address it is deployed at.
- A program that isn't marked immutable can be upgraded, so its new code has to read the state and messages that its old code wrote.
- A private transaction proves which program it ran either by naming it, or by proving only that it was one of the immutable programs on chain.

## Accounts Model

To achieve separation between public and private state while allowing for full programmability, the LEE uses a stateless program model. Under this model, all persistent data is stored in accounts, which can be either public or private. Public accounts are stored on-chain as a map between the account ID and its associated state (such as a token balance). A [public account](../../get-started/glossary.md#public-account) owner’s private key signs transactions and authorises executions, while the derived account ID is publicly visible on-chain.

Public account keys rotate: the owner signs each transaction with a new key pair derived from the account's secret and its current nonce. This nonce increments with every transaction the account signs. Every signature also commits to the key the owner will use next, so no one else can substitute a different next key, and the account stores a commitment to its current key on chain. The account ID is derived from the account's initial key rather than its current one, so it stays the same as the key rotates. Every signature also covers the ID of the [Zone](../../get-started/glossary.md#zone) it's for, so a transaction signed for one Zone can't be replayed on another.

[Private accounts](../../get-started/glossary.md#private-account), by contrast, are stored locally in the account holder’s wallet. Whenever the account state is updated, a [commitment](https://en.wikipedia.org/wiki/Commitment_scheme) to it is published on chain. The latest commitment binds the current account state to the chain without revealing its data, while nullifiers for previous commitments ensure that old commitments are not used for program execution. Regular private accounts are created with three types of associated keys:

- [Nullifier keys](../../get-started/glossary.md#nullifier-keys): The [nullifier secret key](../../get-started/glossary.md#nullifier-secret-key) is used inside the ZK proof to produce the nullifier that marks the previous state commitment as spent. Together with the [viewing secret key](../../get-started/glossary.md#viewing-secret-key) (or decrypted account state), a holder of the nullifier secret key can effect account updates where authorisation is not required. The [nullifier public key](../../get-started/glossary.md#nullifier-public-key), together with the viewing public key, derives the account ID.
- [Viewing keys](../../get-started/glossary.md#viewing-keys): The [viewing public key](../../get-started/glossary.md#viewing-public-key) is used by anyone updating the account to encrypt its new state for the owner. The viewing secret key lets its holder decrypt and read that state. Together with the nullifier secret key, its holder can effect account updates where authorisation is not required.
- [Authorisation secret key](../../get-started/glossary.md#authorisation-secret-key): The authorisation secret key allows the account owner to effect authorised updates to the account state. The nullifier secret key is derived from the authorisation secret key, so its holder also holds the nullifier secret key, but not the reverse. The authorisation secret key is never used to sign: the owner supplies it to the ZK proof, which derives the nullifier public key from it and, with the viewing public key, the account ID, and so proves the owner holds it. Whether an update requires authorisation is determined by the program that executes the change, and the owner chooses which programs the key authorises in each transaction, as described in [Authorisation and grants](#authorisation-and-grants).

A private [Program Derived Address](../../get-started/glossary.md#program-derived-address) (PDA), an account derived from a program's address, a seed, and the holder's public keys, has no authorisation secret key. Its holder uses the nullifier secret key to update it, but only the program can authorise changes to it, by attaching the seed as described in [Authorisation and grants](#authorisation-and-grants).

:::info
The owner of a private account can selectively share their nullifier secret key and viewing secret key (or decrypted account state) with other parties to delegate certain tasks, while keeping the authorisation secret key private. For example, heavy proving of account updates can be outsourced to third parties, while important updates, such as native token transfers, will not be executable except by the account owner.
:::

### Blinded addresses

A private account can receive and send under a *blinded address* instead of its account ID: a hash of the account ID and a secret 32-byte factor. Each factor gives a different address, and from the addresses alone, it is infeasible for an observer to link two of them to each other or to the account. The owner proves inside the zero knowledge proof that an address opens to their account. A blinded address works in both directions:

- **Receiving**: an asynchronous message sent to the address is collected by the account behind it.
- **Sending**: a private [actor](#how-programs-update-account-state) can present an address instead of its account ID as the sender, so the receiver sees a stable pseudonym that it can reply to.

A blinded address hides the account from observers and public senders, but not from private senders. To seal a message to the address, a private sender needs the owner's public keys and the factor, and the public keys give the account ID.

## How programs update account state

When an LEE program executes, it updates its own state on one or more accounts, which can be public or private. In either case, the program is executed using the same bytecode, the main difference being whether the user who runs a program will generate a zero knowledge proof. The sequencer executes public handlers transparently, like any standard RISC-V VM call. Private handlers run on the user's machine instead, which generates zero knowledge proofs of their execution via Risc0, and the sequencer verifies those proofs.

The LEE uses a modified version of [Erlang's](https://en.wikipedia.org/wiki/Erlang_(programming_language)) [actor model](https://en.wikipedia.org/wiki/Actor_model) to effect state updates. In the LEE, updates are executed via *actors*, each of which is a pairing of a program's address and an account. Each actor behaves as defined by the program's code, and maintains its own state relevant to that program (for example, the account's custom token balance for a token contract). This state is stored together with the account the actor belongs to (on-chain for public accounts and locally for private accounts) rather than with the program.

Every transaction lists every public actor its execution may reach (known as its *declared actors*) and the sequencer runs public handlers only for those. Applying a transaction to the live state in a block, running its public handlers, recording its private updates, and charging its fee, is known as *settlement*.

#### Messages

Actors receive instructions for execution in the form of *messages*, which could originate from the transaction itself or from another actor. To read or make updates to state belonging to other actors, an actor must send a message asking the other actor to report or change its state, and that actor decides whether to do so. An actor processes the messages it receives via its program's *message handler* function. Each time an actor receives a message, the handler sees the actor's current state, the message, the actor that sent it (if any), and the [*grants*](#authorisation-and-grants) it holds: the actors it has authority over (for example, through the account owner's signature). It returns the following:

1. The actor's updated state (if relevant).
1. Synchronous messages to other actors, which are processed within the same transaction.
1. Asynchronous messages to other actors, which can be processed in a later transaction.
1. Events for off-chain consumers, such as explorers and bridges.
1. The range of blocks or times in which the transaction is valid.

Synchronous messages are processed in the order they are sent, and each message finishes, together with every message it spawns, before the next one starts. If any handler fails, the whole transaction fails and none of its state changes take effect, so a chain of synchronous messages either takes effect entirely or not at all. A failed transaction can still pay its fee: a public one always does, and each signer's nonce still advances, while a private one pays only when its proof carries a fee fallback or a public signer declares the fee. A handler does not receive return values: to read another actor's state, an actor must send it a message asking for the state, and the answer arrives as a new message back to the sender.

Asynchronous messages let one transaction hand off work to another. A message sent to a public actor that the transaction declares is processed in the same transaction, and so is a message to one of the transaction builder's own private actors when the builder chooses to deliver it at once. A message to any other private address is stored on chain, and the recipient claims it later in its own private transaction, producing a nullifier so the message cannot be claimed twice. A private sender can seal a stored message so that only the recipient can read it, or publish it in the clear, and a public sender always publishes it in the clear. A message published in the clear requires a recovery binding for the recipient's address: an encrypted note on chain that tells the owner which of their accounts the address belongs to. Only private addresses can hold stored messages, so an asynchronous message to a public actor that the transaction doesn't declare fails the transaction. For example, an exchange program can compute a payout from live public state, and the recipient can claim it privately afterwards. This asynchronous claim does not require the recipient to stay online and always be ready to generate a ZK proof for the private transaction. Instead, the recipient can create a proof to execute the private claim whenever they come online.

Because a program can only modify the state of actors keyed with its ID, and must message other actors to change their state, a malicious program cannot unilaterally modify data that does not belong to it. Each handler also works from its own actor's live state rather than from a value that a caller passes in, so callers cannot supply an outdated or forged version of it. Another actor's state reaches a handler only inside a message, as that sender's claim, so a handler that reads it must check which actor sent the reply. Importantly, the LEE actor model handles public and private accounts the same way, allowing one transaction to mix both.

### Authorisation and grants

A grant represents authority over a single actor. A handler checks that the message it is processing carries a grant over its own actor before making a change that needs authorisation, such as debiting a native token balance. Grants are created at the following points:

- **Public account signature**: a transaction lists every public actor it involves and marks the ones the account owner chose to authorise. The account's signature grants authority over the marked actors only, and only to the message that starts the transaction.
- **Private account authorisation secret key**: when proving a transaction, the account owner names the actors it authorises, and the message that starts the transaction receives grants over those actors only.
- **[Program Derived Address](../../get-started/glossary.md#program-derived-address) seed**: a program sending a synchronous message to an account derived from its own address and a seed can attach that seed, which grants authority over the destination actor for that message only.
- **Fee paid inside a proof**: when a private transaction pays its fee inside its proof, the fee transfer receives a grant over the fee payer's native token balance, and nothing else. A public transaction's fee is reserved and settled outside its messages, so it involves no grant.

After that, grants must be passed to other actors. An actor can attach the grants it holds to the synchronous messages it sends, for example a router program forwarding a user's grant to a pool program, which forwards it in turn to the token program that debits the user. An actor cannot create a new grant or attach one it does not hold, and the transaction fails if it tries. Asynchronous messages never carry grants, because they were written by someone other than the actor that claims them. A grant over a private actor that reaches a public program can be published under a blinded address, so the public program can pass it along without learning which account it belongs to.

When proving a transaction, the user supplies a regular private account's key at one of three strengths:

- **Authorised**: the authorisation secret key, which lets the account authorise actors in the transaction, for example to spend from it.
- **Nullifying**: the nullifier secret key only, which is enough to update the account and receive messages, but authorises nothing.
- **Fee only**: the authorisation secret key, used to authorise only the transaction's fee, for a fee payer that the transaction doesn't otherwise involve.

### Input echoes

A zero knowledge proof of a program run proves what the program output, not what it was given. In a private transaction the handler runs on the user's machine, so without further checks the user could run it on a made-up state, sender or grant set.

The LEE closes this gap with an *input echo*. A handler's output carries its whole input next to its response. On the sequencer, the LEE compares the echoed input with the input it supplied, and in a private transaction, the privacy circuit requires a proof for exactly the input the LEE computed. This way, a program handler never needs to check that its input is genuine, only that it's acceptable.

:::warning
An input echo assumes the program's code is honest: a program with a hand-written entry point could echo an input it didn't use. Input echoes only ensure that a prover cannot feed a program a false input.
:::

## Program deployment and upgrades

### Program identity

A program is a RISC Zero guest binary with one entry point, its message handler. Its *image ID* is a hash of its binary. Its *account ID* is the address it's deployed at, and it's the program half of every actor that the program handles. The same binary can be deployed at several addresses, and each deployment is a separate program, with its own actors and its own PDAs.

### Deployment

Programs are deployed through the *program loader*, a built-in program that runs as part of the execution engine, with no bytecode of its own, at a fixed address. The loader stores two things as its own actor state:

- A header at the program's address, which holds the program's image ID, the first of its bytecode accounts, and whether the program is immutable. The loader computes the image ID from the bytecode itself and never takes it on trust. Once a header is marked immutable, it can never change.
- The bytecode, split over a chain of segment accounts. A program can have at most 20 segments. The LEZ wallet splits a program into segments of 96 KiB, but the loader itself bounds a segment only by the largest transaction a block can carry.

Loader messages are allowed only in transactions that carry no proof. So a change to a program's code can never land inside a transaction whose proof already relied on particular program code.

### Upgrades

A program whose header isn't immutable can be pointed at new bytecode. This has two consequences for its author:

- **State layout**: the new code reads the actor states that the old code wrote. A program needs a versioned state layout from its first release.
- **Old messages**: an asynchronous message that the old code sent may wait in a recipient's mailbox for months, and be collected after the upgrade. The new handler has to decode and accept every message the old version could have sent.

Marking a program immutable removes both problems, and makes an [undisclosed claim](#program-identity-in-a-private-transaction) possible for it.

### Built-in programs

The LEZ seeds six system programs at genesis. The `system_upgrader` program and the signature program are seeded immutable. The clock, fee, bridge, and sequencer stake programs live at account IDs derived from their names, which are public PDAs of `system_upgrader`, and they can be upgraded only through it, with the approval of the sequencer committee. The native token has a reserved account ID and no bytecode: the execution engine and the privacy circuit compute it directly, so a native token transfer needs no inner proof.

### Where a program keeps its state

A program keeps its state in up to three places, and most programs use more than one:

- **Users' accounts**: one actor per user, for balances, holdings, seats, or badges.
- **PDAs**: shared state that the program controls, such as vaults, pools, registries, and configuration.
- **Fixed accounts**: for built-in programs, such as the clock account or the fee state.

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

Every boundary entry names an actor, and a [blinded address](#blinded-addresses) hides the actor's account but not its program. So a message across the boundary, in either direction, publishes the private actor's program account ID, and the undisclosed claim then hides nothing.

Staying off the boundary is necessary but not enough. The claim proves membership of the set of immutable programs, and every deployment is public, so an observer only has to guess among as many programs as are immutable on chain.

An undisclosed claim is also not a property of the program. It's a choice the prover makes for each transaction, and the default is a disclosed claim. The LEZ wallet CLI always discloses the program, while the wallet's C interface lets a caller choose for each program. Marking a program immutable makes an undisclosed claim possible for a prover who wants one. It doesn't hide the program, and the program's author can't make the choice for its users.
