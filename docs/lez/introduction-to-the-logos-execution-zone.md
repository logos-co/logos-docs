---
title: Introduction to the Logos Execution Zone
doc_type: concept
product: blockchain
topics: lez
authors: kashepavadan
owner: logos
doc_version: 1
slug: /lez
sidebar_position: 0
---

# Introduction to the Logos Execution Zone

#### Understand how the Logos Execution Zone runs general-purpose applications with selective privacy.

:::info
This document reflects the state of this Logos component as it will exist on mainnet. Some features described here may not be available on the current testnet.
:::

The [Logos Execution Zone](../get-started/glossary.md#logos-execution-zone) ([LEZ](../get-started/glossary.md#lez)) is the primary execution layer for applications built on the Logos stack. It is implemented as a [Zone](../blockchain/concepts/about-zones.md) on the [Logos Blockchain](../get-started/glossary.md#logos-blockchain) and uses zero knowledge proofs to ensure the correctness of its operations. The LEZ runs a Risc0-based virtual machine, the [Logos Execution Environment](../get-started/glossary.md#logos-execution-environment) ([LEE](../get-started/glossary.md#lee)), which separates state into public and private components that LEE programs can use and modify seamlessly. This selective privacy lets developers write generic programs while the LEE enforces privacy and correctness.

## The basics

- The LEZ is the flagship Zone for general-purpose applications on Logos, with built-in support for private execution.
- The LEZ separates state into public and private accounts. Public executions are validated by re-execution, and private executions are proven with zero knowledge proofs.
- The LEZ supports applications with high transaction throughput, and inscribes its state updates on the Logos Blockchain through the LEZ [channel](../get-started/glossary.md#channel).

## Accounts Model

To achieve separation between public and private state while allowing for full programmability, the LEE uses a stateless [program](../get-started/glossary.md#program) model. Under this model, all persistent data is stored in accounts, which can be either public or private. Public accounts are stored on-chain as a map between the [account](../get-started/glossary.md#account) ID and its associated state (such as a token balance). A [public account](../get-started/glossary.md#public-account) owner’s private key signs transactions and authorises executions, while the derived account ID is publicly visible on-chain.

[Private accounts](../get-started/glossary.md#private-account), by contrast, are stored locally on the account-holder’s node, which publishes [commitments](https://en.wikipedia.org/wiki/Commitment_scheme) to the account state onto the chain whenever the state is updated. The latest commitment binds the current account state to the chain without revealing its data, while nullifiers for previous commitments ensure that old commitments are not used for program execution.

For more information about the LEE program model, see [About the LEE program model](./concepts/about-the-lee-program-model.md).

The LEE is the state machine, the program interface, and the privacy circuit: the part that decides what a program is and what a proof must show. The LEZ is the Zone built on it, with the sequencer, the wallet, the indexer, and most of the built-in programs. Program authors work almost entirely with LEE types, from the `lee_core` crate.

## What privacy costs

- **Latency**: a private transaction runs on the user's own machine, which generates a zero knowledge proof of it. Depending on the machine, proving can take minutes.
- **Fees**: every user transaction pays a fee, public or private. A private transaction pays from a reserve proven inside it, or through a declaration by one of its public signers.
- **Reading state**: the chain stores only a commitment and an encrypted note for a private account, so a wallet must scan the chain for notes it can decrypt before it can show the account.
- **Interaction**: a program can't read a private account it doesn't own, and nobody can make a private account act. A message to someone else's private account is stored on chain until its owner collects it in their own transaction, and nothing returns to the sender if they never do.

## What a private transaction shows

| Hidden | Published |
|--------|-----------|
| The contents of a private account | That a transaction happened, and when |
| Which private accounts a transaction touched, unless it names one | Every effect on a public account, in full, including amounts and recipients |
| What private handlers received and replied | The number of private updates, which the reference wallet pads |
| Messages between private actors delivered inside the transaction | Which programs ran, by default |
| Events from private handlers, which are dropped | The validity windows that handlers set |
| How much private work the proof covered | Each stored message, sealed so that only its recipient can read it, or in the clear if the sender chose |
| | The fee, and a public refund account if the transaction names one |

The largest leak in practice is a public effect: if a private transaction pays a public account, the amount and the recipient are public. Timing, correlation with other transactions, and who submitted a transaction at the network level are also outside what the proof hides.

"Is this program private?" has no answer, because the same program serves both kinds of account. Privacy is decided per transaction, by the accounts it touches and the client that builds it. A design can keep all its state private and still leak through its shape. The common mistake is deriving an address from a value that a specific party already knows, then treating the address as private: the issuer of a credential knows which accounts it issued to, and the organiser of a vote knows the option keys they published.

## LEZ Node Architecture

The LEZ operates as a Zone, with updates to its state (both public and private) inscribed on the Logos Blockchain through the LEZ channel on [Mantle](../blockchain/concepts/about-mantle.md). Deposits from the Logos Blockchain cross into the LEZ through the same channel. Withdrawals back to the Logos Blockchain are disabled in the current version.

The LEZ is sequenced by a committee of staked keys. Any key whose stake in the sequencer stake program reaches the channel's minimum becomes a member, and members take turns inscribing blocks in a round-robin schedule. Members share pending transactions with each other over gossip, and pass on approvals for slashing and system upgrades the same way.

Every node re-executes final blocks, re-running public handlers and verifying the zero knowledge proofs of private updates. A node that finds an invalid block reports the key that signed it. A slash, approved by two thirds of the committee and never fewer than two members, burns that key's whole stake. Being offline isn't slashed.

The LEZ also supports read-only indexer nodes that follow the LEZ channel for purposes such as block exploration and development.

## Use Cases

The LEZ is a ready-made execution environment for privacy-preserving applications built using the Logos stack. Since the same LEE program can be executed over both public and private accounts, computationally costly private executions can be used only when necessary to speed up execution. Together with Solana-style parallel execution, this feature makes the LEZ uniquely suited to applications requiring high throughput as well as private application state.

As an example, the LEZ could be used by users to run private DeFi applications. With support for privacy built-in, the LEZ could be used to build protocols where transaction details, user balances, or trading strategies are kept private by default, only revealing necessary information to authorised parties. This is especially so when high volumes of transactions are expected by these applications. Examples may include:

- Private Exchanges: Trading platforms where order books or individual trades are obscured.
- Private Lending/Borrowing Protocols: Financial services where loan details or collateral information are private.
- Private Transfers: Securely sending and receiving digital assets with transaction details kept private using zero knowledge proofs, ensuring financial privacy for individuals and businesses.
