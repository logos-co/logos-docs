---
title: About LEZ transactions
doc_type: concept
product: lez
topics: [lez, transactions]
authors: kashepavadan
owner: logos
doc_version: 1
slug: about-lez-transactions
sidebar_position: 3
---

# About LEZ transactions

#### Understand how a public LEZ transaction is executed by the sequencer, and how a private one is proven on the user's machine and checked against the public state.

:::info
This document reflects the state of this Logos component as it will exist on mainnet. Some features described here may not be available on the current testnet.
:::

A transaction on the [Logos Execution Zone](../../get-started/glossary.md#logos-execution-zone) ([LEZ](../../get-started/glossary.md#lez)) delivers one message, its *root*, to one [actor](../../get-started/glossary.md#actor), and runs every message that the root triggers in turn. The [programs](../../get-started/glossary.md#program) that handle those messages are described in [About the LEE program model](./about-the-lee-program-model.md), and what a transaction pays is described in [About LEZ transaction fees](./about-lez-transaction-fees.md). This page describes the transaction itself: what it carries, what the sequencer checks before it runs anything, and how one transaction can involve public and private accounts at once.

A public transaction is signed by its accounts and executed by the [sequencer](../../get-started/glossary.md#sequencer). A private transaction involves at least one [private account](../../get-started/glossary.md#private-account): it carries a zero knowledge proof that the private handlers ran correctly, and the sequencer executes only the public handlers.

## The basics

- A transaction delivers one root message and runs everything that message triggers, so it either takes effect as a whole or not at all.
- The sequencer runs a public handler only for an actor the transaction declared, and only after the actor's account is shown to belong to a public key or a program.
- A private transaction is executed three times by the same engine: as a dry run and as a proven private part on the user's machine, and as a public part on the sequencer.
- Messages that cross between private and public actors are written down in the proof, and the sequencer checks the public execution against them.

## Public transactions

A public transaction contains the following parts:

| Part | Content |
|:-----|:--------|
| Root | The actor to deliver to, and the message bytes. |
| [Declared actors](../../get-started/glossary.md#declared-actor) | Every public actor the execution may reach. Each one is marked either to receive a [grant](../../get-started/glossary.md#grant) at the root, when its account signs, or to receive none. |
| Authorised accounts | The accounts that sign the transaction. |
| Signer witnesses | One entry per signer: its signature data and a commitment to the account's next key. |
| Fee declaration | The payer, gas limit, tip, and maximum fee. |
| Admission evidence | Proof that an account ID that doesn't exist yet is a real public address. |

The sequencer checks each signature and nonce, reserves the fee, runs the root and everything it triggers, and applies the result. A transaction that is malformed before execution, for example with a bad signature or an undeclared root, is refused and pays nothing. A transaction that fails during execution is reverted instead: its state changes are dropped, but it stays in the block, the payer still pays, and every signer's nonce still advances. A transaction is also reverted when its effects would write system state that a user transaction may not change, such as the clock or the fee accounts. The transaction receipt reports only that the transaction failed and what it paid, not why.

### Declared actors

The engine runs a public handler only for an actor that the transaction declared. The builder of the transaction decides, by declaring an actor or not, whether a message to it is handled in this transaction:

- A synchronous message to an undeclared actor fails the transaction.
- An asynchronous message to an undeclared private address is stored on chain, to be collected later by the account's owner.
- An asynchronous message to an undeclared public actor fails the transaction, because there is nowhere to store it.

### Admission

Before any public actor receives a message, its account must be *admitted*: shown to derive from a public key or from a [Program Derived Address](../../get-started/glossary.md#program-derived-address) (PDA). An account is admitted if any of these is true:

- It already exists on chain.
- It signed the transaction.
- The transaction carries evidence for it: the public key, or the program and seed, that hashes to its ID.
- The sender attached a grant over a seed that derives it.

Admission stops messages from creating state at IDs that no one can ever control. In practice, the first payment to a new public account must carry that account's initial public key, or the transaction reverts and the payer is still charged. The LEZ wallet simulates each transaction first, so it refuses to send such a payment unless the recipient's key is attached or a revert is explicitly allowed.

### Several transactions from one account

Every signature commits to the key that the account will sign with next, so a queue of transactions from one account is a chain, not a set. Each transaction has to be signed at the next nonce, with the key that the previous one committed to. The sequencer's pool of pending transactions enforces this:

- It holds one pending transaction for each account and nonce, and the first one it sees wins. A second transaction at the same nonce is refused with `Account <account_id>'s nonce <n> is already pending`.
- It admits a transaction whose nonce is ahead of the account's only on top of a pending transaction at the previous nonce, and only if it's signed with the key that the pending transaction commits to.
- It holds at most 16 pending transactions for one account by default, and refuses more with `Account <account_id> already has 16 pending transactions`.

So a batch of transactions from one account has to be built in order, against the key each one rotates to. Transactions submitted out of order are refused rather than queued. The LEZ wallet CLI signs each transaction at the account's current nonce on chain and waits for a block to include it before it returns, so it sends one transaction per account at a time.

## Private transactions

For each private account a private transaction involves, the account's owner hands the prover a *private witness*: the account's keys and the data needed to spend its current version. The private witness never leaves the machine that generates the proof, which for the LEZ wallet is the owner's own. It is a different thing from the witness entries of a public transaction, which are published signature data.

What a private transaction publishes is the following:

| Part | Content |
|:-----|:--------|
| Proof | One receipt of the privacy circuit. |
| Private actions | For each private account touched, a nullifier for its old version, a commitment to its new one, and its new state encrypted for its owner. |
| Boundary | The messages that crossed between private and public actors, in order. |
| Asynchronous messages | Messages that private actors sent to be stored, each sealed to its recipient or published in the clear. |
| [Recovery bindings](../../get-started/glossary.md#recovery-binding) | Receiving addresses registered by this transaction. |
| Public root | The root message, if it targets a public actor. |
| [Validity windows](../../get-started/glossary.md#validity-window) | The intersection of the private handlers' windows. Public handlers' windows are checked at settlement. |
| Program claims | Which program code the proof relied on. |
| Proven fee | When the proof pays the fee: its tip, its refund target, and optionally a [fee fallback](../../get-started/glossary.md#fee-fallback). |

A private transaction can also carry signatures, when one of the public accounts in it must authorise something. A public signer can then pay through a fee declaration in place of the proven fee.

### Three runs of one engine

The same execution engine runs a private transaction three times:

1. On the user's machine, a dry run executes every handler, public and private, so the wallet learns which messages will cross between public and private actors.
1. On the user's machine and inside the privacy circuit, only the private handlers run. Each message that crosses to the public side is written to the boundary instead of being executed.
1. On the sequencer, only the public handlers run. Each time a message crosses, the sequencer compares it with the next boundary entry, and a mismatch fails the transaction.

This lets the two halves check each other:

- A message from a private actor to a public one is a *demand*. The proof says that the private handler sent exactly this message, and the sequencer carries it out.
- A message from a public actor to a private one is an *assumption*. The proof says that it assumed the public side would send exactly this message, and the sequencer confirms that it did.

A demand runs against live state when the transaction settles, not against the state it was proven on. So two private transactions prepared against the same public balance both settle: if a recipient's public balance is 400 when two payments to it are proven, the first payment settles against 400, and the second against the balance the first one left.

The dry run on the user's machine lets the public part run up to 32M cycles, but settlement allows at most the 10M cycles that a block can hold. A public part between the two passes the dry run and fails at settlement for running out of gas.

### An example

In this example, Alice pays 10 tokens from her private balance to Bob's public balance:

1. The root is a transfer of 10 to Bob, sent to Alice's private native balance actor. Because this actor is private, the root isn't published.
1. Inside the proof, Alice's handler debits her balance and sends a credit of 10 to Bob's native balance actor. Bob's actor is public and declared, so the message crosses to the public side.
1. The boundary holds one private-to-public entry with the credit, plus the fee credit into the fee inbox.
1. On the sequencer, the proof is verified. Bob's handler runs with the credit from the boundary, and his balance grows.

An observer sees Bob receive 10 tokens from an unnamed private balance actor, and a new commitment. They don't see Alice's account, her balance, or her other activity.

### Collecting a stored message

A message stored for a private account is collected by a private transaction, either as its root or as a claim made before the root. The proof shows that the message is in the chain's commitment tree, and publishes a nullifier that only the recipient can derive, so the message can be collected at most once. Nothing crosses to the public side unless the receiving handler sends something there.

### Proving cost

The user's machine produces one inner proof for each message delivered to a private actor, and one proof of the circuit that checks them all. Two things keep the count down:

- Public handlers are never proven, because the sequencer runs them.
- The native token needs no inner proof, because the privacy circuit computes it directly.

So collecting a native token credit takes one proof. A token transfer between two of the same user's private accounts takes three when the credit is delivered in the same transaction: one for each handler run and one for the circuit.

## How the form is chosen

A program doesn't choose whether it runs publicly or privately. The wallet builds a public transaction when every account involved is public, and a private transaction otherwise. A program that sends asynchronous messages for payouts and synchronous messages for steps that must happen together works in both forms without changes.
