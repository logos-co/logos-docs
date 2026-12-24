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

:::info
This document reflects the state of this Logos component as it will exist on mainnet. Some features described here may not be available on the current testnet.
:::

Every transaction on the [Logos Execution Zone](../../get-started/glossary.md#logos-execution-zone) ([LEZ](../../get-started/glossary.md#lez)) pays a fee in native tokens, apart from a few special transaction types. The fee pays for the [program](../../get-started/glossary.md#program) cycles a transaction runs and for the bytes it adds to a block, at prices that change block by block with the demand for block space. The sequencer rejects a transaction that doesn't pay instead of running it for free, so every transaction, public or private, names who pays and how much it can be charged.

The sequencer holds a reserve from the payer before it runs a transaction, charges what the transaction actually used, and refunds the rest. A public payer is refunded in the same block. A [private account](../../get-started/glossary.md#private-account) that pays inside a proof is refunded later, through a pending credit to the alias it paid from. By default, the LEZ wallet simulates each transaction before it sends it and builds the fee from the result.

## The basics

- A transaction's fee is its execution gas times the execution base fee, plus its storage gas times the storage base fee, plus an optional tip.
- The sequencer holds a reserve that covers the most the transaction can be charged, runs it, and refunds the difference between the reserve and the actual fee, apart from a private surplus too small to refund.
- A public transaction declares its fee in a signed fee declaration, and a private transaction pays either inside its proof or through a public signer's declaration.
- A transaction that reverts stays in its block and still pays its fee, while every other state change it made is dropped.

## How fees are priced

An LEZ transaction fee includes payment for two different types of *gas* the transaction uses:

- **Execution gas** is the number of program cycles a transaction runs. A native transfer runs no metered cycles, so it pays storage gas only. Deploying a program pays one cycle for each byte of state that the program loader reads.
- **Storage gas** is the transaction's serialised size in bytes. A signed native transfer is about 600 bytes, and a private transaction, which carries a proof, is over 230,000.

### Base fees

Each kind of gas has its own *base fee*, which changes from block to block. To calculate the fee required to execute a program, for example, multiply the execution base fee by the execution gas used in the transaction. Similarly, multiplying the storage base fee by the storage gas yields the storage fee. Adding these fees together, as well as any [tip](#tips) the sender may have included, produces the final transaction fee.

A block can hold `10000000` cycles of execution gas and `1000000` bytes of storage gas, and targets half of each. A block above its target raises the base fee for the next block, and a block below it lowers the base fee, rounded down, so a block just below its target leaves it unchanged. A base fee moves by at most 12.5% per block, and by at least `1` when the previous block was above its target, so near the minimum the climb is a flat `+1` per block. Neither base fee drops below `8`. On a quiet chain, both stay at `8`.

The sequencer's [`getFeeState`](../reference/lez-sequencer-rpc-reference.md#getfeestate) method returns the current base fees, the range each can move to in the next block, and the block maxima.

### Tips

A tip is paid by a transaction's sender to the block producer on top of the base fees. In LEZ v0.4, a tip doesn't change the order of transactions in a block, so it buys nothing yet.

## Fees for public transactions

A public transaction carries a fee declaration, signed with the rest of the transaction. The declaration names four things:

- **Payer**: one of the transaction's signers, which pays the fee.
- **Gas limit**: the most execution gas the transaction can use. It can't exceed the `10000000` cycles one block can hold.
- **Tip**: the amount paid to the block producer.
- **Maximum fee**: the most the payer agrees to pay for the transaction. The sequencer refuses the transaction if its calculated [reserve](#reserve-charge-and-refund) would be higher.

The sequencer rejects a public transaction without a declaration with `MissingFeeDeclaration`.

### Reserve, charge, and refund

The sequencer settles a public transaction's fee in three stages:

1. At admission, the sequencer calculates the *reserve*: the whole gas limit and the storage gas at the current base fees, plus the tip. It checks that the reserve doesn't exceed the maximum fee and that the payer holds that amount of native tokens. Otherwise, it refuses the transaction with `Incorrect fee`, and the payer's [nonce](./about-the-lee-program-model.md#accounts-model) doesn't advance.
1. The sequencer takes the reserve from the payer, priced at the base fees of the block that includes the transaction.
1. The sequencer runs the transaction, metered under the gas limit, and refunds the part of the reserve that the transaction didn't use.

The payer never pays more than the reserve, which can't exceed the maximum fee, and a transaction that succeeds is charged only for the execution gas it used.

The sequencer's [`getTransactionReceipt`](../reference/lez-sequencer-rpc-reference.md#gettransactionreceipt) method reports the outcome: whether the transaction succeeded, the execution and storage gas charged, the fee without the tip, the tip, and the refund. The payer is charged the fee plus the tip.

### How the wallet builds the declaration

By default, the LEZ wallet simulates every public transaction it sends, and fills in the declaration from the result:

- **Gas limit**: the cycles the simulation measured plus a 25% margin, up to the wallet's configured gas limit, `10000000` by default.
- **Maximum fee**: the reserve priced at "worst case" base fees after five blocks of the steepest climb, about 80% above the current quote at the 12.5% cap. From a base fee of `8`, the flat `+1` per block prices it at `13`. This headroom covers base fees that rise between the quote and the block that includes the transaction.
- **Tip**: `0`, unless set with `--tip`.

Because the gas limit includes the margin, a transaction that succeeds is usually refunded about a fifth of its execution reserve. The wallet [reports this cost before sending](../transfer-tokens/transfer-native-tokens-on-lez.md#method-1-transfer-tokens-using-the-recipient-account-id) when asked for a dry run, and refuses to send a transaction whose simulation reverts.

### Reverted transactions

A transaction that fails during execution stays in its block. The payer is charged, every signer's nonce advances, and no other state changes. The receipt shows `success: false` and the fee, but not the reason.

How much a reverted transaction pays depends on how it failed:

- A panic, running out of gas, and most other failures are charged the whole gas limit, so nothing is refunded.
- These failures are charged only the cycles that ran:
  - A program that exits with a non-zero exit code.
  - A block or timestamp outside the transaction's validity window (`OutOfValidityWindow`).
  - An asynchronous message stored for an address that has no recovery binding (`UnboundAsyncDestination`).
- A transaction refused before execution, for example for a bad signature, pays nothing.

The wallet's simulation catches most reverts before sending. It can't foresee every revert: a validity window can close before the transaction is included, for example, and the transaction then pays for the cycles it ran.

## Fees for private transactions

A transaction that touches a private account must also pay a fee in one of two ways:

- **Paid in the proof**: an owned private account pays. The proof debits it privately and sends a reserve to the public fee inbox from a [blinded address](./about-the-lee-program-model.md#blinded-addresses) of the account.
- **Declared by a public signer**: a public account that signs the transaction declares the fee and pays it in the same way as it would for a [public transaction](#fees-for-public-transactions).

Either way, the execution gas includes an additional `409764` for verifying the proof, and the storage gas is the transaction's size in bytes, with the proof charged at a fixed size of `223,047` bytes. A private transaction therefore pays a fee in the millions at the minimum base fees, far more than a public transfer.

### Reserve and refund in the proof

When paying a private transaction's fee via the proof, it is impossible to know the base fees of the block that will include it. Therefore, the payer must reserve enough to cover base fees that rise while the proof is generated. With real proofs on a laptop CPU, that takes one to two minutes. The sequencer checks the reserve at admission and settles the fee.

The wallet sets the reserve to the fee based on "worst-case" base fees after five blocks of the steepest climb, capped at what the payer holds but never below the fee at the current base fees. If base fees rise past the reserve while the proof is generated, the sequencer refuses the transaction because its reserve is below the fee required at the current base fees, and the wallet prices and proves it again, up to two times.

The reserve leaves the private account in full. The surplus, which is the reserve minus the fee and the tip, is refunded only if it is greater than `1,000,000` and has somewhere to go: the proof names a public account for the refund, or the blinded address the fee was paid from has a *recovery binding*. A recovery binding is an encrypted note on chain that tells the account's owner that the address belongs to them, so the owner can claim what is sent to it. Otherwise, the surplus is added to the tip and goes to the block producer.

If no public account is named for the refund, the wallet publishes a recovery binding for the payer's blinded address by default in every proof that pays a fee, so a surplus above `1,000,000` is refunded. In that case, the sequencer publishes the refund to the blinded address the fee was paid from, as a pending credit, and the next transaction the account takes part in claims it before it runs. The wallet can instead send the refund straight to a public account, which makes it immediate but links that account with the transaction.

### How the wallet picks the payer

When a transaction doesn't name a payer, the wallet takes the first of these that applies:

1. A private account of the transaction that authorises it and holds the reserve.
1. Another owned private account that holds the reserve.
1. An owned private account of the transaction that doesn't hold the reserve yet, paying out of what the transaction credits it.
1. A public signer of the transaction, through a declared fee.

The third option applies only where nothing in the transaction's public part can fail. Where it can fail, the payer must already hold the fee before the transaction is sent, so an empty private account can't pay for the transaction that first funds it. In a shield into a new private account, for example, the public account that sends the tokens must pay the fee.

### Fee fallback

A private transaction can modify private accounts or change public state, or both. This public part of the transaction can fail at settlement, for example because a public balance has dropped since the proof was made, or because the reserve doesn't pay for enough cycles. The private work and the public part are applied together or not at all. So if the fee is paid in the proof, a failure without a fallback would make the whole transaction invalid: it would be dropped, and nobody would pay the fee.

A fee fallback prevents this. It is a second, smaller outcome that the proof includes: the fee payment on its own. If the public part fails, the sequencer applies the fallback instead of the failed transaction: the payer pays the fee and no other account changes. If the failure is one that charges a [public transaction](#reverted-transactions) its whole gas limit, such as a panic or running out of gas, the fee covers every cycle the reserve can pay for, or all the execution gas left in the block if that is less. The payer therefore usually loses the whole reserve. After a failure that is charged only for the cycles that ran, the surplus is refunded as usual. The transaction stays in its block as a failed transaction, in the same way as a reverted public transaction.

When a fallback is needed:

- If the fee is paid in the proof and the public part can fail, the transaction must carry a fallback, or the sequencer refuses it. The proof can include a fallback only if the payer already held the reserve before the transaction.
- If the only public work is delivering the fee to the fee inbox, nothing can fail, so no fallback is needed.
- If a public signer declares the fee, no fallback is needed. When the public part fails, the signer pays, as for a reverted public transaction.

The wallet's simulation can miss a failure. The wallet simulates the public part with a budget of up to 32M cycles, but a block holds at most 10M. Public work that needs between 10M and 32M cycles passes the simulation and then runs out of gas at settlement, where the fallback, or the public signer's declaration, pays the fee.

### What fees reveal

How a private transaction pays decides what an observer learns from it:

- A fee paid in the proof hides the payer behind a blinded address by default, but not the amounts: the reserve and the refund are public.
- A fee fallback repeats the payer's nullifier, which picks out the payer's action within the transaction but links nothing across transactions.
- A refund sent to a public account links the transaction to that account, unless the transaction credits that account anyway.
- A public payer is visible next to the transaction, and paying for several private transactions from the same public account links them together.

## Transactions that pay no fee

Some transactions are part of how the LEZ runs, and pay nothing: genesis transactions, sequencer injections such as [bridge deposits](../../blockchain/concepts/about-mantle.md#token-bridging), system upgrades, slashes, and stake releases, and the clock and fee-distribution transactions that the sequencer adds to each block. Other sequencer-stake operations, such as staking, requesting an unstake, or voting on channel parameters, pay a fee like any other transaction.
