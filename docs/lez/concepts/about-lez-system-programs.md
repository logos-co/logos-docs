---
title: About LEZ system programs
doc_type: concept
product: lez
topics: [lez, system programs]
authors: kashepavadan
owner: logos
doc_version: 1
slug: about-lez-system-programs
sidebar_position: 6
---

# About LEZ system programs

#### Understand how the built-in LEZ programs keep time, move native tokens, collect fees, pay out bridge deposits, and govern the sequencer committee.

:::info
This document reflects the state of this Logos component as it will exist on mainnet. Some features described here may not be available on the current testnet.
:::

The [Logos Execution Zone](../../get-started/glossary.md#logos-execution-zone) ([LEZ](../../get-started/glossary.md#lez)) runs a small set of built-in [programs](../../get-started/glossary.md#program) that every Zone deployment has from genesis. They're actor programs like any other, as described in [About the LEE program model](./about-the-lee-program-model.md), but the [sequencer](../../get-started/glossary.md#sequencer) calls some of them in every block, and user transactions can't change their accounts. Programs that need the time, the native token, or bridged funds interact with them through messages.

## The basics

- The sequencer adds two transactions of its own at the end of every block: the fee distribution, then the clock tick.
- The native token and the clock are actors that other programs send messages to, for a transfer or to read the time.
- The bridge pays out deposits made on the Logos Blockchain, and withdrawals back to it are disabled in the current version.
- The sequencer stake program holds the committee's stakes and the channel configuration, and the `system_upgrader` program applies upgrades that the committee approves.

## The block

A block is a list of transactions. The sequencer adds two of its own at the end: the fee distribution, then the clock tick. The clock tick must be exactly the transaction expected for the block's ID and timestamp, or the block is invalid.

User transactions can't change the clock account or the three fee accounts: the fee state, the fee escrow, and the fee inbox. The one exception is the fee credit that a private transaction pays into the fee inbox from inside its proof. A transaction that pays a declared fee and would change one of these accounts is reverted and still pays its fee.

## Native token

The native token is a small actor program built into the execution engine rather than deployed. Each account has one native token actor, its native balance, which handles three messages:

- **Transfer**: debits the balance it's sent to, which requires a [grant](../../get-started/glossary.md#grant) that the caller attaches, and sends a credit to the destination as an asynchronous message.
- **Credit**: adds to the balance. It's accepted only from the native token program itself.
- **Read state**: replies to the sender with the balance, and hands back the grant the reader lent, so the reader can act on what it read.

A program that holds native tokens for others keeps them in a [Program Derived Address](../../get-started/glossary.md#program-derived-address) (PDA) and authorises transfers from it by attaching the seed of the PDA.

## Clock

The clock program is one actor at a fixed account, which holds the latest block ID and timestamp. The sequencer sends it a tick as the last transaction of every block, so every other transaction in block N sees the time of block N-1.

A program reads the clock by sending it a message, and the clock replies with a value rounded down to a granularity that the reader chooses:

| Message | Reply | Rounded down to |
|:--------|:------|:----------------|
| `ReadBlockId { granularity }` | The block ID | A multiple of `granularity` blocks |
| `ReadTimestamp { granularity }` | The timestamp, in milliseconds | A multiple of `granularity` milliseconds |

For example, a read with a granularity of 50 at block 57 returns 50.

Reading the clock has these constraints:

- Only an actor can read the clock, so a transaction whose root goes straight to the clock fails.
- The reply arrives as a message from the clock, so the reader must check that the reply came from the clock before trusting it.
- A private transaction that read the clock stays valid only while the rounded value is still the one it read. A granularity of 1 expires almost at once.

Most deadlines don't need a read. A handler's response can carry a [validity window](../../get-started/glossary.md#validity-window) of blocks or timestamps, and a transaction outside its window doesn't take effect. A window needs no reply and can set both an earliest and a latest time, so a program reads the clock only when it has to store the time or act differently depending on it.

## Fee

The fee program holds the state of the fee market, described in [About LEZ transaction fees](./about-lez-transaction-fees.md), and distributes each block's fees. Base fee revenue goes to the fee escrow, and the block's producer receives the tips plus a smoothed payout from the escrow. The program accepts calls only from the node itself, in two places: the block's fee distribution, and the refund step of a transaction that left part of its fee reserve unspent.

## Bridge

The bridge program pays out deposits made on the [Logos Blockchain](../../get-started/glossary.md#logos-blockchain) from its custody PDA. The sequencer injects one transaction per deposit once the deposit is final on the Logos Blockchain, and other sequencers rebuild each injected deposit from their own view of the Logos Blockchain and refuse a block whose deposit they can't rebuild exactly.

Each deposit is paid out at most once:

1. The injected transaction's root goes to a receipt actor, a PDA derived from the deposit's ID.
1. The handler requires the receipt to be empty, writes a marker to it, and pays the recipient from the bridge's custody.
1. A second delivery of the same deposit finds the marker and fails.

A deposit names its recipient by evidence that admits the account, not by a bare account ID: the account's initial public key, or the program and seed of a PDA.

Withdrawals are disabled in the current version: the bridge program refuses them, so value can move onto the LEZ but not yet back to the Logos Blockchain.

## Sequencer stake

The sequencer stake program holds the stakes of the sequencer committee and the configuration of the LEZ [channel](../../get-started/glossary.md#channel). Staking, unstaking, slashing, and changes to the channel's parameters all go through it. Stakes, unstake requests, and votes pay fees like any other transaction. Only the slash and the stake release that the sequencer builds itself are exempt.

- **Slashing**: a slash burns the key's whole stake, and the key can never stake again. Its operator can rejoin with a new key.
- **Parameter votes**: when two thirds of the committee's keys hold a standing vote for the same values, those values replace the current ones in that transaction, and every vote is cleared. A vote for the values already in force is refused, and the finality depth is fixed at genesis.
- **Stake release**: a key's stake is released once the configuration that removed it is as many Logos Blockchain blocks deep as the channel's finality depth.

## System upgrades

The `system_upgrader` program applies upgrades to the other system programs. It's seeded at genesis with the signature, clock, fee, bridge, and stake programs, and it and the signature program are the only ones seeded immutable. Its messages schedule, apply, cancel, and install an upgrade. All except the apply message carry approvals from the committee, and the apply message is valid only in the block at the height that the approved schedule set.

An upgrade needs approvals from two thirds of the committee, and never fewer than two. So a committee of one key can change the channel's parameters, which needs two thirds with a minimum of one, but can't approve a system upgrade on its own. To take part as a sequencer, see [Run a decentralised LEZ sequencer](../sequencing/run-decentralised-lez-sequencer.md).

## What the LEZ doesn't provide

The system programs don't include the following:

- A randomness beacon.
- An oracle. The [`lez-programs`](https://github.com/logos-blockchain/lez-programs/tree/22305f16b9db7dd29d2b17fccd73c0889e3aa5e8/programs/twap_oracle) repository has a time-weighted average price oracle program, outside the built-in set.
- A scheduler. Nothing runs unless a transaction delivers a message to it, so a design that needs something to happen at a given time relies on someone sending a transaction after that time.
