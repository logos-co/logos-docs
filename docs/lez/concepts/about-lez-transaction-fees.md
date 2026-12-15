---
title: About LEZ transaction fees
doc_type: concept
product: lez
topics: [lez, fees, gas]
authors: erhant, kashepavadan
owner: logos
doc_version: 1
slug: about-lez-transaction-fees
sidebar_position: 2
---

# About LEZ transaction fees

#### Understand how the LEZ prices a transaction in execution and storage gas, holds a reserve, and refunds what the transaction didn't use.

:::tip[Version]
This document is accurate for **Testnet v0.4.0**.
:::

Every transaction on the [Logos Execution Zone](../../get-started/glossary.md#logos-execution-zone) ([LEZ](../../get-started/glossary.md#lez)) pays a fee, apart from the few that are part of how the LEZ runs. The fee pays for the [program](../../get-started/glossary.md#program) cycles a transaction runs and for the bytes it adds to a block, at prices that change block by block with the demand for block space. The sequencer rejects a transaction that doesn't pay instead of running it for free, so every transaction, public or privacy-preserving, names who pays and how much it can be charged.

The sequencer holds a reserve from the payer before it runs a transaction, charges what the transaction actually used, and refunds the rest. A public payer is refunded in the same block. A [private account](../../get-started/glossary.md#private-account) that pays inside a proof is refunded later, through a pending credit to the alias it paid from. By default, the LEZ wallet simulates each transaction before it sends it and builds the fee from the result.

## The basics

- A transaction's fee is its execution gas times the execution base fee, plus its storage gas times the storage base fee, plus an optional tip.
- The sequencer holds a reserve that covers the most the transaction can be charged, runs it, and refunds the difference between the reserve and the actual fee, apart from a private surplus too small to refund.
- A public transaction declares its fee in a signed fee declaration, and a privacy-preserving transaction pays either inside its proof or through a public signer's declaration.
- A transaction that reverts stays in its block and still pays its fee, while every other state change it made is dropped.

## How fees are priced

A fee has two parts, each measured in its own kind of gas and priced by its own base fee. A native transfer, which runs no metered cycles, pays for its roughly 600 bytes only, while a privacy-preserving transaction pays for a proof charged at 223,047 bytes.

### Execution gas and storage gas

Execution gas is the number of program cycles a transaction runs. A native transfer runs no metered cycles, so it pays storage gas only. Deploying a program pays one cycle for each byte of state that the program loader reads.

Storage gas is the transaction's serialised size in bytes. A signed native transfer is about 600 bytes, and a privacy-preserving transaction, which carries a proof, is over 230,000.

### Base fees

The sequencer sets a base fee for each kind of gas in every block. A block can hold `10000000` cycles of execution gas and `1000000` bytes of storage gas, and targets half of each. A block above its target raises the base fee for the next block, and a block below it lowers the base fee, rounded down, so a block just below its target leaves it unchanged. A base fee moves by at most 12.5% per block, and by at least `1` when the previous block was above its target, so near the minimum the climb is a flat `+1` per block. Neither base fee drops below `8`. On a quiet chain, both stay at `8`.

The sequencer's [`getFeeState`](../reference/lez-sequencer-rpc-reference.md#getfeestate) method returns the current base fees, the range each can move to in the next block, and the block maxima.

### Tips

A tip is paid to the block producer on top of the base fees. In LEZ v0.4, a tip doesn't change the order of transactions in a block, so it buys nothing yet.

## Fees for public transactions

A public transaction carries a fee declaration, signed with the rest of the transaction. The declaration names four things:

- **Payer**: one of the transaction's signers, which pays the fee.
- **Gas limit**: the most execution gas the transaction can use. It can't exceed the `10000000` cycles one block holds.
- **Tip**: the amount paid to the block producer.
- **Maximum fee**: the most the payer accepts to have reserved. It caps the reserve, not the charge.

The sequencer rejects a public transaction without a declaration with `MissingFeeDeclaration`.

### Reserve, charge, and refund

The sequencer settles a public transaction's fee in three stages:

1. At admission, the sequencer checks that the reserve is within the maximum fee and that the payer holds it. Otherwise it refuses the transaction with `Incorrect fee`, and the payer's nonce doesn't advance.
1. The sequencer takes the reserve from the payer, which covers the whole gas limit at the block's base fees.
1. The sequencer runs the transaction, metered under the gas limit, and refunds the part of the reserve that the transaction didn't use.

The payer so never pays more than the reserve it agreed to, and is charged only for the execution gas the transaction used. The three amounts are:

```text
reserve = gas_limit × base_fee_exec + tx_bytes × base_fee_stor + tip
actual  = min(cycles, gas_limit) × base_fee_exec + tx_bytes × base_fee_stor + tip
refund  = reserve − actual
```

The sequencer's [`getTransactionReceipt`](../reference/lez-sequencer-rpc-reference.md#gettransactionreceipt) method reports the outcome: whether the transaction succeeded, the execution and storage gas charged, the fee without the tip, the tip, and the refund. The payer is charged the fee plus the tip.

### How the wallet builds the declaration

By default, the LEZ wallet simulates every public transaction it sends, and fills in the declaration from the result:

- **Gas limit**: the cycles the simulation measured plus a 25% margin, up to the wallet's own limit of `10000000`.
- **Maximum fee**: the reserve priced at the base fees after five blocks of the steepest climb, about 80% above the current quote at the 12.5% cap. From a base fee of `8`, the flat `+1` per block prices it at `13`. This headroom covers base fees that rise between the quote and the block that includes the transaction.
- **Tip**: `0`.

Because the gas limit includes the margin, a transaction that succeeds is usually refunded about a fifth of its execution reserve. The wallet [reports this cost before sending](../transfer-tokens/transfer-native-tokens-on-lez.md) when asked for a dry run, and refuses to send a transaction whose simulation reverts, because that transaction would still pay.

### Reverted transactions

A transaction that fails during execution stays in its block. The payer is charged, every signer's nonce advances, and no other state changes. The receipt shows `success: false` and the fee, but not the reason.

How much a reverted transaction pays depends on how it failed:

- A panic, running out of gas, and most other failures are charged the whole gas limit, so nothing is refunded.
- A program that exits with a non-zero exit code, and an asynchronous message to a public account that the transaction doesn't declare (`UnboundAsyncDestination`), are charged only the cycles that ran.
- A transaction refused before execution, for example for a bad signature, pays nothing.

The wallet's simulation catches most reverts before sending. A revert the simulation can't foresee, such as a validity window that closes before the transaction is included, pays the simulated cycles plus the margin.

## Fees for privacy-preserving transactions

A transaction that touches a private account must also pay a fee, in one of two ways, never both. The sequencer rejects one that does neither with `MissingPrivateFee`.

- **Paid in the proof**: an owned private account pays. The proof debits it privately and sends a reserve to the public fee inbox from a blinded alias of the account.
- **Declared by a public signer**: a public account that signs the transaction declares the fee and pays it as for a public transaction.

The table below compares the two:

| | Paid in the proof | Declared by a public signer |
|:---|:---|:---|
| Payer seen by observers | No, only a blinded alias | Yes, next to the transaction |
| Reserve | The fee after the headroom, which leaves the account in full | The gas limit at the block's base fees, refunded down to the fee |
| Refund | A pending credit, claimed by the account's next transaction | In the same block |

### Verification gas and proof size

Either way, the execution gas includes a flat `409764` for verifying the proof, and the storage gas is the transaction's size in bytes, with the proof charged at a fixed size. A privacy-preserving transaction therefore pays a fee in the millions at the minimum base fees, far more than a public transfer.

### Reserve and refund in the proof

The proof can't know the base fees of the block that will include it, so the payer reserves enough to cover base fees that rise while the proof is generated. With real proofs on a laptop CPU, that takes one to two minutes. The sequencer checks the reserve at admission and settles the fee:

```text
reserve  ≥ 409764 × base_fee_exec + tx_bytes × base_fee_stor + tip      (checked at admission)
actual   = (409764 + public cycles) × base_fee_exec + tx_bytes × base_fee_stor
surplus  = reserve − actual − tip
refund   = surplus, if it is above 1000000 and has somewhere to go; otherwise the surplus is added to the tip
```

A surplus has somewhere to go when the proof names a public account for the refund, or when the payer's alias is bound to its account so that the account can claim it.

The wallet sets the reserve to the fee at the base fees after five blocks of the steepest climb, capped at what the payer holds and never below the fee at the current base fees. If base fees rise past the reserve while the proof is generated, the sequencer refuses the transaction with `Incorrect fee`, and the wallet prices and proves it again, up to twice.

The reserve leaves the private account in full. Without a named public account, the sequencer publishes the refund to the alias the fee was paid from, as a pending credit, and the next transaction the account takes part in claims it before it runs. Until then, the private balance is lower than the fee alone explains. The wallet can instead send the refund straight to a public account, which makes it immediate but names that account.

### How the wallet picks the payer

When a transaction doesn't name a payer, the wallet takes the first of these that applies:

1. A private account of the transaction that authorises it and holds the reserve.
1. Another owned private account that holds the reserve.
1. An owned private account of the transaction that doesn't hold the reserve yet, paying out of what the transaction credits it.
1. A public signer of the transaction, through a declared fee.

The third option applies only where nothing in the transaction's public part can fail. Where it can fail, the payer must cover the fee from what it already holds, otherwise a public signer pays, so a new private account can't pay for a transaction, such as a shield, that first funds it.

### Fee fallback

A proof that pays its fee can carry a fee fallback. If the transaction's public part fails, or runs out of the cycles the reserve pays for, the sequencer applies the fallback instead of the transaction: the payer pays the fee, no other account changes, and the surplus is refunded as usual. A transaction whose public part can fail must carry a fallback to pay in the proof.

The wallet simulates the public part with up to 32M cycles, but the sequencer allows at most the 10M that one block holds. A public part between the two passes simulation and runs out of gas at settlement, where the fallback charges it, or, without a fallback or a public signer's declaration, the transaction is dropped unpaid.

### What fees reveal

How a privacy-preserving transaction pays decides what an observer learns from it:

- A fee paid in the proof hides the payer behind a blinded alias by default, but not the amounts: the reserve, the refund, and so the fee are public.
- A fee fallback repeats the payer's nullifier, which picks out the payer's action within the transaction but links nothing across transactions.
- A refund sent to a public account links the transaction to that account, unless the transaction credits that account anyway.
- A public payer is visible next to the transaction, and paying for several privacy-preserving transactions from the same public account links them together.

## Transactions that pay no fee

Some transactions are part of how the LEZ runs, and pay nothing: genesis transactions, sequencer injections such as [bridge deposits](../../blockchain/transfer-tokens/bridge-assets-from-logos-blockchain-to-zone-on-basecamp.md) and system upgrades, sequencer-stake operations, and the clock and fee-distribution transactions that the sequencer adds to each block.
