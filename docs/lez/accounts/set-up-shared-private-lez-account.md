---
title: Set up a shared private account
doc_type: procedure
user_type: cli_user
product: lez
topics: lez
steps_layout: sectioned
authors: moudyellaz, kashepavadan
owner: logos
doc_version: 1
slug: set-up-shared-private-lez-account
sidebar_position: 1
---

# Set up a shared private LEZ account

#### Get started with group-owned private accounts where every member independently derives the same keys.

:::tip[Version]
This document is accurate for **Testnet v0.4.0**.
:::

This procedure covers how to create a shared [private account](../../get-started/glossary.md#private-account) (regular or [PDA](../../get-started/glossary.md#pda)) on the [LEZ](../../get-started/glossary.md#lez) that is jointly controlled by multiple members. From one 32-byte [Group Master Secret](../../get-started/glossary.md#group-master-secret) ([GMS](../../get-started/glossary.md#gms)), every member independently derives the same [account](../../get-started/glossary.md#account) keys ([NSK](../../get-started/glossary.md#nsk), [VSK](../../get-started/glossary.md#vsk), [NPK](../../get-started/glossary.md#npk), [VPK](../../get-started/glossary.md#vpk)), so any member can view and spend the shared balance without an interactive key exchange at spend time. It is intended for developers on the testnet who need multi-party custody of a private balance or a private PDA.

This feature is 1-of-n at the key layer: any GMS holder can derive every key and spend the account. Threshold gating must be implemented at the [program](../../get-started/glossary.md#program) layer. View-only membership is not supported—any GMS holder gets both viewing and spending capability.

Every member sees everything in a shared account, and a member can't be removed from a group. To exclude someone, move the funds to an account of a new group with a new GMS.

:::warning[Keep the GMS]
The GMS is random, not derived from your wallet's recovery phrase, so `wallet restore-keys` doesn't restore groups or their shared accounts. Back up the wallet's `storage.json`, in the wallet directory, which holds each group's GMS. It's encrypted under the wallet password if you set one.
:::

:::info[Prerequisites]

- A supported OS:
   - Linux x86_64 or aarch64
   - macOS arm64 or x86_64 (requires full Xcode with the Metal toolchain for the Risc0 guest build)
- An [LEZ CLI wallet](../get-started/run-lez-wallet-via-cli.md) from LEZ v0.4.1.
:::

## What to expect

- You can create a shared private account from a single GMS so that every invited member independently derives the same NPK, VPK, NSK, and VSK without an interactive key exchange at spend time. (Members must agree on the same `--derivation-id` for a regular account, or the same `--seed` and `--program-id` for a PDA; see Step 4.)
- You can admit new members by sealing the GMS to their sealing public key and having them unseal it locally, with no shared secrets transmitted in the clear.
- You can create group-owned private PDAs, each distinguished by its seed and program ID.

## Step 1: Generate a sealing key pair for each member

Each member who will join a group needs a one-time [sealing key](../../get-started/glossary.md#sealing-keys) pair before the owner can invite them. The sealing key uses ML-KEM-768 and is kept separate from account [viewing keys](../../get-started/glossary.md#viewing-keys).

1. Each joining member generates their sealing key pair:

   ```sh
   wallet group new-sealing-key
   ```

   - This prints the sealing public key. Each member shares the public key with the group owner.
   - Run this once per wallet. The secret key is stored locally and never shared.
   - Save the printed public key, which follows `Public key:`. A wallet holds exactly one sealing key: running the command again
     returns `Sealing key already exists. Each wallet has one sealing key.`, and there is no command to print the existing
     public key again.

## Step 2: Create the group and the shared account

The group owner creates a local group with a fresh random GMS, then derives a shared account from it. Accounts derived from the same group with the same derivation ID, or for a PDA the same `--seed` and `--program-id`, have identical keys for every member who holds the GMS.

1. Create the group with a fresh random GMS:

   ```sh
   wallet group new test-group
   ```

   - The group is registered locally and visible in `wallet group list` (alias `ls`).

1. Create the shared account derived from the group. Pick a 32-byte derivation ID and record it: the other members need exactly this value in Step 4 to derive the same account.

   ```sh
   wallet account new private-gms test-group \
     --derivation-id <32-byte-hex> --label shared-acc
   ```

   - This prints the `AccountId`, `NPK`, and `VPK` of the shared account.
   - If you omit `--derivation-id`, the wallet picks a random one and doesn't print it, so other members can't derive the same account. Set it explicitly for a shared account.
   - For a shared private PDA, use the PDA form instead, and record the `--seed` and `--program-id` values:

     ```sh
     wallet account new private-gms test-group --pda \
       --seed <32-byte-hex> --program-id <program-id-hex> --label shared-pda
     ```

     :::warning
     In LEZ v0.4.1, the PDA form derives the account ID as if the program's account ID were the bytes of its image ID, which holds only for programs built into a test state. For a program deployed with `wallet program-loader`, the account ID that the wallet prints doesn't match the program's PDA on chain. Every member still derives the same keys.
     :::

## Step 3: Invite a new member by sealing the GMS

The owner seals the GMS to each new member's sealing public key using ML-KEM-768. Nobody else can read the sealed GMS, but nothing in it proves who sent it, and an owner who seals to a swapped public key gives the GMS to someone else. Exchange the public key and the sealed GMS over a channel where you know who you're talking to.

1. Seal the group's GMS for the new member using their sealing public key:

   ```sh
   wallet group invite test-group --key <joining-member-sealing-pubkey-hex>
   ```

   - Share this hex string with the new member over that channel. Repeat this step for each additional member.

## Step 4: Join the group and derive the shared account

The new member unseals the GMS using their local sealing secret key and derives their instance of the shared account. With the same PDA parameters the owner used, the derived keys are identical to those held by every other member.

1. Unseal the GMS and store it under a local group name:

   ```sh
   wallet group join my-copy --sealed <sealed-gms-hex-from-owner>
   ```

   - The GMS is now stored locally under `my-copy`. Both the owner and this member now hold the same GMS.

1. Derive the shared account from the joined group, with the same derivation ID the owner used in Step 2:

   ```sh
   wallet account new private-gms my-copy --derivation-id <32-byte-hex>
   ```

   - With the same `--derivation-id`, this produces the same account ID, NPK, VPK, NSK, and VSK as the owner's account derived in Step 2.
   - The account may have received funds before this wallet existed, so adding a shared account from a joined group moves the wallet's sync position back to the first block. The next `wallet account sync-private` reads the whole chain, which can take a while.
   - For a shared private PDA, run the PDA form with the owner's `--seed` and `--program-id` values instead:

     ```sh
     wallet account new private-gms my-copy --pda \
       --seed <32-byte-hex> --program-id <program-id-hex>
     ```
