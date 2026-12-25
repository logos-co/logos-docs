---
title: About what private LEZ transactions reveal
doc_type: concept
product: lez
topics: [lez, privacy]
authors: kashepavadan
owner: logos
doc_version: 1
slug: about-what-private-lez-transactions-reveal
sidebar_position: 1
---

# About what private LEZ transactions reveal

#### Understand which parts of a private LEZ transaction are published, and what an observer can learn from each of them.

:::info
This document reflects the state of this Logos component as it will exist on mainnet. Some features described here may not be available on the current testnet.
:::

A private transaction on the [Logos Execution Zone](../../get-started/glossary.md#logos-execution-zone) ([LEZ](../../get-started/glossary.md#lez)) hides what happens inside its private [actors](../../get-started/glossary.md#actor), but not everything about the transaction. The sequencer still has to run the public handlers, verify the proof, and charge a fee, so the transaction publishes what those need. This page goes through each published part and what an observer learns from it, so that [program](../../get-started/glossary.md#program) authors and wallet users can tell what their design hides and what it doesn't.

How a private transaction is executed is described in [About the LEE program model](../concepts/about-the-lee-program-model.md#how-programs-update-account-state).

## The basics

- Every message that crosses between a private actor and a public one is published in full, so anything a private actor says to a public actor is public, and only who said it can be hidden.
- Each private account a transaction touches publishes a nullifier, a commitment, and an encrypted note, none of which names the account or links it to earlier updates.
- Validity windows, program claims, signatures, and the fee all publish information that can narrow down who sent a transaction and what it does.
- Timing, network origin, and reused pseudonyms can link transactions that their contents don't.

## The boundary

The boundary is the list of messages that crossed between private and public actors, and it's published in the clear. For each crossing, an observer sees:

- The destination actor.
- The sender, at the address it presented.
- The full message bytes.
- The [grants](../../get-started/glossary.md#grant) and PDA seeds that came with the message.

This is the main leak, and it's by design: the sequencer runs the public handler, so it must see the message. What the private sender controls is the address it presents. It can present a [blinded address](../../get-started/glossary.md#blinded-address) instead of its account ID, so the public side sees a pseudonym rather than the account. Anything a private actor says to a public actor is public, and only who said it can be hidden.

## The public context and root

The transaction publishes the public actors it declares, the accounts it authorises, and which asynchronous messages it asked to deliver within the transaction. When the root targets a public actor, it also publishes the root and the private actors it holds grants over, at the addresses they presented. So an observer learns which public actors the transaction was prepared to reach, even ones it never reached. A root that targets a private actor isn't published.

## Private actions

For each private account the transaction touched, one *private action* is published:

- A nullifier, which marks an old version of the account as spent.
- A commitment to the account's new version.
- An encrypted note with the new contents.

None of the three names an account or links to earlier entries. Each action also carries the root of the commitment tree that it was proven against, which shows roughly when the proof was built.

The LEZ wallet pads every private transaction it builds to seven private actions, and every note to at least 512 bytes, so an observer can't tell a transaction with one private action from one with seven. A Zone transaction can have at most eight, so a count of eight is the only one that shows as itself. The count covers more than the accounts the transaction updates: it also includes a message being collected, any pending credits the wallet claimed alongside it, and a fee payer brought in from outside the transaction.

A proof that pays its own fee can carry a [fee fallback](../../get-started/glossary.md#fee-fallback) only when the payer's balance before the transaction covers the fee reserve by itself, so a fallback shows that the payer held at least the reserve. The fallback repeats the payer's nullifier, which picks out the payer's action within the transaction, but links nothing across transactions.

## Stored messages

An asynchronous message that a transaction stores for a private address is published in one of two forms:

- **Sealed**: sent by a private actor, and published as a commitment and an encrypted note. Its sender, destination, and contents are hidden. An observer learns only that the transaction sent a sealed message, and its padded size.
- **Clear**: sent by a public actor, which always publishes in the clear, or by a private actor that chose to. Its destination, contents, and sender, as the sender presented itself, are published in full.

When a public account pays a private one, everyone sees the amount and the destination address. A payment to the account ID publishes that ID. A payment to a fresh blinded address doesn't, but every payment to the same address is linked. The LEZ wallet CLI never publishes a private sender's message in the clear: it seals every message from a private actor.

A newly registered receiving address is also published, with its [recovery binding](../../get-started/glossary.md#recovery-binding). An observer learns that an address was registered, and by which transaction.

## Validity windows

The [validity windows](../../get-started/glossary.md#validity-window) of a transaction's private handlers are published. A tight window narrows down when the transaction was built, and can hint at what it does, such as meeting a deadline or voting within a voting period.

## Program claims

The proof says which program code each private handler ran, in a *claim*. A disclosed claim names the program and its code. An undisclosed claim only says that the code was one of the immutable programs on chain, but a private actor that sends a message to a public one still shows its program as the sender's, because a blinded address hides an actor's account and not its program.

The native token and the program loader run as part of the protocol and are never claimed, and the LEZ wallet's prover claims only the programs a proof actually ran. So a wallet-built proof with no claims ran only protocol code or a program that was never deployed, which in practice marks a native token transfer or collection.

## Signatures and fees

A public account that signs the transaction has its account ID and nonce published, which links it to everything else the transaction shows.

A private transaction pays its fee in one of two ways, and both publish something:

- Through a reserve proven inside itself, which crosses to the fee inbox. The reserve amount is public, and the payer is that crossing's sender, presented like any boundary sender: at a blinded address by default. The reserve is an upper bound, not the fee, because a surplus is refunded. The refund target is published too: by default the payer's blinded address, or a public account that the prover names, which links that account to the transaction.
- Through a fee declaration by one of its public signers, which links that signer to the transaction as any signature does.

## What isn't published

A private transaction doesn't publish the following:

- The contents and account IDs of private accounts.
- Messages between private actors that were delivered inside the transaction.
- The inputs and responses of private handlers.
- Events emitted by private handlers, which are dropped.

## Metadata outside the transaction

Some information leaks around a transaction rather than from it:

- **Timing**: when a transaction lands, and how that correlates with other transactions.
- **Network**: who submitted it, unless the user takes care to hide that.
- **Patterns**: a pseudonym used twice is linkable to itself.

## Examples

In the first example, Dana holds a ballot in a private actor and votes in a public election. An observer sees the following:

| Part | What an observer sees |
|:-----|:----------------------|
| Boundary | One message to the public tally, voting yes on proposal 7, from a blinded address of the voting program. |
| Private actions | Seven entries that name no account. |
| Program claim | The voting program, disclosed. |
| Signatures | None. |

The observer learns that a valid ballot voted yes on proposal 7, but not that it was Dana's.

In the second example, a public company account pays a native token credit of 3,000 to an employee's blinded address, as an asynchronous message. An observer sees the following:

| Part | What an observer sees |
|:-----|:----------------------|
| The company's transaction | The company's account, the amount, and the destination address. |
| The stored message | The same, stored on chain. |
| The employee's later collection | Seven private actions that name no account. Only timing ties it to the stored message. |

The observer learns that the company paid 3,000 to an address, but not who owns the address, or when or whether the employee collected it. To hide the amount as well, the company would pay from a private account, which seals the message.
