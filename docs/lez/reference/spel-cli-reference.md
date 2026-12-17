---
title: SPEL CLI reference
doc_type: reference
product: lez
owner: logos
mdx:
  format: md
sidebar_position: 100
description: Look up every spel command, option and spel.toml setting.
custom_edit_url: https://github.com/logos-co/spel/blob/main/docs/reference/cli.md
source_repo: logos-co/spel
source_version: v0.8.1
---

# SPEL CLI reference

#### Look up every spel command, option and spel.toml setting.

:::note[Mirrored page]
This page mirrors [`docs/reference/cli.md`](https://github.com/logos-co/spel/blob/v0.8.1/docs/reference/cli.md) from
`spel` v0.8.1, and is regenerated automatically after each release. To change it, edit
the source in [`logos-co/spel`](https://github.com/logos-co/spel), not this page.
:::

`spel` is an IDL-driven command-line client for programs on LEZ's actor model. It generates
IDLs from a program's core crate, sends messages to actors through LEZ's wallet, reads and
decodes actor state, and deploys programs.

For a guided walkthrough, see the [Tutorial](https://github.com/logos-co/spel/blob/v0.8.1/docs/tutorial.md). The IDL format is in
[idl.md](spel-idl-reference.md).

---

## Invocation

```bash
spel [GLOBAL OPTIONS] <COMMAND> [ARGS]
spel [GLOBAL OPTIONS] -- <COMMAND> [ARGS]
```

Global options may appear anywhere before `--`. Everything after `--` belongs to the command
(for `send`, the message and its fields), so a message field never collides with a global
option. Without `--`, a global option after the message name is still the global one; when the
message has a field of that name (`--data`, `--program`, …), `send` and `encode` stop and ask
for the `--` instead of taking the field as the option.

### Global options

| option | meaning |
| --- | --- |
| `-i, --idl <FILE>` | the IDL (v2). Overrides a `spel.toml` IDL. |
| `-p, --program <NAME\|ADDRESS>` | a `spel.toml` program name (also loads its IDL), or a program address in base58 or hex |
| `--fee-payer <ACCOUNT>` | the account that pays the fee (`send`, `deploy`, `upgrade`, `finalize`); for a private call, an owned private account, or a public one that signs for an actor in the call. The loader commands take an id, not a label |
| `--binary <FILE>` | a program's binary (the R0BF `.bin`), repeatable. A private call uses each one whose ImageID matches a program it runs, instead of loading that program from the chain. `deploy` and `upgrade` take one, which overrides the `spel.toml` `binary`; `program-info --verify` uses the first |
| `-t, --type <TYPE>` | `inspect`: decode as this IDL type instead of the state type |
| `-d, --data <HEX>` | `inspect`: decode these bytes offline instead of fetching |
| `--format <text\|hex\|json>` | `program-id` output format; `program-info` and `tx` take `text`/`json`. Also `--format=<F>` |

### Wallet

Commands that touch the chain open LEZ's wallet from `LEE_WALLET_HOME_DIR`
(`LEE_WALLET_PASSWORD` for encrypted storage). The wallet's config names the sequencer.

### Accounts and programs

- **Accounts** are base58 or hex ids, with an optional `Public/` or `Private/` prefix, or
  **wallet labels** (`wallet account new public --label alice`). Labels resolve in `send`'s
  `--root`, `--actor`, `--signer`, `--co-signer`, `--seal`, `--recover` and `--fee-payer`, in
  `inspect`, `transfer`, `pda --owner`, `account:` seeds and `blind`, and in account-typed
  message fields; not in `encode`, nor in the loader commands' `--fee-payer`. A
  message field (or a `Vec<account_id>` element) also takes `keys:<FILE>`: a private account
  known by its keys (`wallet account show-keys` output), whose id they derive.
  An account is **private** when it has the `Private/` prefix, when its label names a private
  account, or when it's a bare id the wallet witnesses as private. That makes `send` use a
  [private call](#private-calls).
- **Programs** are addressed by their header account (the address `spel deploy` prints), not
  their ImageID. A `spel.toml` name works wherever a program is expected. `native` is the native
  token program: an account's actor under it is its balance.
- **Actors** are written `ACCOUNT@PROGRAM`: `alice@token`, `vault@native`.

---

## Configuration: `spel.toml`

`spel` walks up from the current directory to the first `spel.toml`. Paths in it are relative
to the file.

```toml
[programs.token]
address = "B6Es5QgFbbB47PLmrBW7qnFzATpXeRrBG2P3XdKQs86C"   # the deployed header account
idl     = "artifacts/token-idl.json"
binary  = "target/guest/token.bin"                          # deploy default; a local copy for private calls

[programs.nft]
address = "9Afg4tSzEQJAiWF2WoQXonY8Chqg4k2njXsy8ywyz69b"
idl     = "artifacts/nft-idl.json"
```

- `--program <name>` selects an entry: its `address` becomes the default program and its
  `idl` the IDL.
- `ACCOUNT@<name>` names an entry's program; `inspect ACCOUNT@<name>` also loads that entry's
  IDL (an explicit `--idl` wins).
- With exactly one `[programs.<name>]`, or a single unnamed `[program]` table, it is selected
  without `--program`. With several, pass `--program`.
- `[program]` and `[programs]` are mutually exclusive. A `[program]` table has no name of its
  own: it goes by its IDL's `name` in output (`send`, `tx`) and in `send`'s `ACCOUNT@NAME`;
  `--program <name>` takes only `[programs.<name>]` names.
- Each deployment gets a fresh address. `spel deploy` records it in the entry whose `binary` it
  deployed (see [`deploy`](#deploy)).

**IDL generation settings:** a program's `core` crate and an `[idl-gen]` table let
`spel generate-idl --program <name>` run with no other arguments (see
[`generate-idl`](#generate-idl)):

```toml
[programs.token]
idl  = "artifacts/token-idl.json"
core = "programs/token/core"           # the crate generate-idl reads

[programs.token.idl-gen]
message = "Message"
state   = "TokenState"                 # or a list: ["PriceObservations", "OraclePrice"]
events  = "event"
# namespace = "token"                  # defaults to the crate name without `_core`
```

Unlike the program keys, a misspelled key in `[idl-gen]` is an error.

**IDL/program check:** when a program has a `spel.toml` name, `send` and `inspect` refuse an
IDL whose `name` differs from it. Layouts of different programs can line up, so a token IDL
would otherwise "decode" an NFT actor into plausible nonsense. With a raw program id the IDL
you pass is trusted.

---

## `send`

Send one message to an actor.

```bash
spel [GLOBAL OPTIONS] send --root <ACCOUNT>[@<PROGRAM>] [SEND OPTIONS] [--] <MESSAGE> [--<field> <value>]...
```

| option | meaning |
| --- | --- |
| `--root <ACCOUNT>[@<PROGRAM>]` | **required.** The actor that receives the message. |
| `--actor <ACCOUNT>[@<PROGRAM>]` | declare one more actor (repeatable). `PROGRAM` defaults to the root's. |
| `--signer <ACCOUNT>[@<PROGRAM>]` | authorize this account's declared actors, or with `@PROGRAM` only that actor, declaring it if needed (repeatable): a public account signs, a private one uses this wallet's authorization key. The wallet must hold the key. |
| `--co-signer <ACCOUNT>` | a public account that signs in another wallet (repeatable); needs `--export`. See [Signing in several wallets](#signing-in-several-wallets) |
| `--export <FILE>` | write the public transaction to `FILE`, signed by this wallet's signers, instead of sending it |
| `--seal <DEST>` | a credit the call sends from private execution, sealed to its private recipient (repeatable; not a public account, which is declared with `--actor`). Makes the call private |
| `--recover <DEST>` | a credit the call sends from public execution to a private recipient, published with a recovery binding (repeatable). Makes the call private, unless the recipient's binding is already on chain |
| `--no-auto-actors` | declare only the root, the `--actor`s and the signers; a private call infers nothing |
| `--gas-limit <N>` | execution gas limit (a wallet config override for this call) |
| `--dry-run`, `--dry-run=json` | print the transaction and send nothing |

The message name is the IDL variant in kebab-case, snake_case or as written (`new-definition`,
`new_definition`, `NewDefinition`). Fields are `--<field>` in kebab-case; unknown fields are
refused. `spel --idl <IDL> -- <message> --help` lists a message's fields and documentation (a
message named like a spel command, such as `transfer`, reaches that command instead).

### The root's program

From `@PROGRAM` on `--root`; else `--program`; else the `spel.toml` program selected without
`--program` (the only one); else the `spel.toml` program named like the IDL (`token` for the
token IDL). Without any of these `send` stops.

### The access list

LEZ loads only the actors a transaction declares; a message to an undeclared actor fails the
whole transaction. `send` declares, in order:

1. the root;
2. each `--actor`;
3. unless `--no-auto-actors`: an actor on the root's program for each message field of type
   `account_id` or `Option<account_id>` (a `none` adds nothing), except for accounts that
   already have an actor in the list (so an explicit `--actor` replaces the default);
4. an actor on the root's program for each signer whose account has none yet.

Each actor is declared once. Ids nested in structs or vectors don't add actors, and neither
do actors a conversation reaches through state alone; declare those with `--actor`. Example:
a token `burn` reaches the holding's definition, which is not a message field:

```bash
spel --program token send --root bob --signer bob --actor usdc -- burn --amount 20
```

Declaring an actor that nothing reaches is harmless.

### Signers

Signers are never inferred. Authority is per **actor**: `--signer ACCOUNT` authorizes that
account's actors in the access list, under every program, for every message in the
transaction; `--signer ACCOUNT@PROGRAM` authorizes that one actor. Another actor of a signing
account isn't authorized (the guardrail marks it `not authorized: its account signs for other
actors`). Before sending, `send` prints the access list and what each signature authorizes:

```text
transfer (tag 2, 49 bytes) to (alice (J3q2…), token)
Access list:
  (alice (J3q2…), token)   root, signs
  (bob (rdey…), token)     field `to`
alice (J3q2…) signs. In this transaction that authorizes:
  (alice (J3q2…), token)   root
```

A signer whose key the wallet doesn't hold is refused before anything is sent.

### Fees

`--fee-payer` names the paying account; it may be outside the access list, and authorizes only
the fee: its actors in the call stay unauthorized unless it's also a `--signer`. The wallet must
hold its key, which `send` checks before sending. A public call's payer is a public account,
which co-signs; without `--fee-payer` the wallet picks a funded signer. A private call's fee is
paid in the proof by an owned private account (not a PDA), or declared outside the proof by a
public `--fee-payer`. A public payer's signature is the one that authorizes its actor in the
call, so it must be a `--signer` there (`--signer ACCOUNT@PROGRAM` authorizes one actor); `send`
refuses it otherwise. That authority isn't scoped to the fee: the programs the call runs can act
for the actor, so authorizing `PAYER@native` lets them spend the payer's balance. Authorize an
actor the call is meant to act for, or pay from a private account. Without `--fee-payer` the
wallet picks an authorized private account (a private `--signer`), or failing that one of its
own that can pay, and the guardrail says so. If none can, `send` fails
and suggests `--signer` or `--fee-payer`.

### Signing in several wallets

When a call needs a signature from an account whose key is in another wallet, the wallet that
starts it exports the transaction instead of sending it, the signers' wallets sign the file, and
anyone submits it. On LEZ v0.4 a public account's key rotates with every nonce, and each
signature covers every signer's next key, so signing takes two rounds: each signer's wallet adds
its next key, then, once all are in, each signs. `spel sign` does whatever its wallet can, so
with two wallets:

```bash
# Wallet A: alice signs in wallet B; A's account pays. Adds the payer's next key.
spel send --root alice --co-signer alice --fee-payer <A-ACCOUNT> --export increment.json -- increment --by 4
# Wallet B: check what it does, add alice's next key; every next key is in, so alice signs
spel sign increment.json
# Wallet A: the payer signs
spel sign increment.json
# Anyone, once every signer signed
spel submit increment.json
```

With three or more wallets, the file goes round once for the next keys and once more for the
signatures; the last wallet to add a next key signs in the same step. Each step prints who's next.
An export whose wallet holds every signer is signed right away.

A co-signer authorizes its actors like a `--signer`; only the signature comes later. The export
fixes everything the signatures cover: the chain's zone (LEZ v0.4.1 binds every signature to it,
so `sign` and `submit` refuse a file exported on another chain), each signer's nonce, the
authorized actors, and the fee,
measured as `send` measures it (simulated with every signer authorized, priced at the base fees
the wallet's fee headroom could reach). The payer is `--fee-payer`, else the first signer; it
signs too. A call that reverts in simulation isn't written (exit `2`). Only public calls export:
a co-signer is a public account, and not also a `--signer`. `--export` doesn't combine with
`--dry-run`.

`spel sign FILE [--yes]` checks the signatures already in the file against the signers' keys on
chain, prints the exporter's summary and, decoded from the message bytes, what the signatures
cover: the root, the message (with the root program's IDL from `spel.toml`, or `--idl`), the
actors, the fee and each signer's state (signed, next key in, or missing). It then adds this
wallet's signers' next keys and, once every signer's is in, their signatures, after a prompt
(`--yes` or `-y` skips it; without a terminal, it is required). A file every signer signed is
left as it is. It refuses (exit `1`) a file whose signature doesn't verify (the message or a next
key changed after it signed), a stale one (a signer's nonce moved), one this wallet holds no
signer's key for or has nothing to add to (its next keys are in, others' aren't), and a declined
prompt. `spel submit FILE` refuses a file a signer hasn't signed or whose signature doesn't
verify, then sends it and waits for its block: exit `0` included, `2` included but reverted, `1`
otherwise. Submitting it again finds the same inclusion.

The file is JSON: `version` (3), `summary`, `message` (the Borsh-encoded
`public_transaction::Message`, hex) and `witnesses`: one row per signer whose next key is in, in
account order, with `account`, `next` (its next key) and, once it signed, `auth_data`. Each
signature covers the message's hash with every signer's next key. The file goes stale when a
signer's nonce moves or the fee no longer covers the base fees; export it again.

### Private calls

A call is sent as a **privacy-preserving transaction** when an actor's account is private, or
when it has a `--seal` credit, or a `--recover` credit whose recipient has no recovery binding on
chain yet. The wallet runs the call locally, against the
decrypted states it holds, and proves it. Only the proof, nullifiers, encrypted notes and
whatever crosses into public execution are published.

**The programs it runs** are loaded for the wallet's simulation and proof: every program a
declared actor is on, then each program the simulation reaches (`program nft: from the chain`).
A program comes from a local binary whose ImageID matches the deployed header's (`--binary`, any
`spel.toml` `binary`), else from the chain, where its bytecode is stored. A local binary that
isn't the deployed code is never used, since its proof would claim the wrong ImageID; a
`--binary` that matched nothing is reported after sending. The native token program is the
protocol's own and needs nothing. A program not deployed through the program loader (a builtin)
can't be loaded.

**Private accounts take part through the wallet's keys**, not signatures:
- an account of the wallet's own key tree;
- a private PDA keyed by one of them, or by a wallet group's secret, which must be registered
  first with [`pda --register`](#pda).

**Authority comes only from `--signer`**, as in a public call. A private signer authorizes with
this wallet's authorization key, the private counterpart of a signature, and covers its
account's declared actors (or, with `@PROGRAM`, one of them). A private account declared with
`--root` or `--actor` alone takes part
with only its nullifier key: it can be credited, but not debited. A private PDA's keys never
authorize it, so `--signer` refuses one; only its program's seed grant can.

**The access list is inferred from simulation**, not from the message's fields: a field may name
a private account no one in the transaction can witness. The wallet simulates the call before
proving it. When the simulation reaches an actor that isn't declared, `send` adds it **without
authority** (resolved through the wallet: private if registered, else public) and simulates
again, up to 8 times:
- a private account comes in with only its nullifier key, a public one unsigned, so the program
  can only do what it allows any account (such as crediting it). If it needs more, the next
  simulation refuses the call, and you declare the actor yourself.
- An actor of an account the call already authorizes (a signer) is added the same way: LEZ
  scopes authority to the actors that carry it, so the new actor isn't authorized.
- A ninth undeclared actor stops the send the same way (exit `2`): `send` lists the actors it
  added and the next one, and prints the command that declares them all. That command still
  infers, so a call that reaches more continues from there.

Each added actor is printed with its authority:

```text
pay (tag 3, 33 bytes) to (seat (9Wj…), payroll), as a privacy-preserving transaction
Access list:
  (seat (9Wj…), payroll) root, private: authorized by this wallet's keys
Credit sealed to emp1
seat (9Wj…) authorizes with this wallet's key. In this transaction that authorizes:
  (seat (9Wj…), payroll) root
  program payroll: from the chain
  + (treasury (8bw…), payroll) reached in simulation, private PDA: only its program's seed grant can authorize it
```

When anything was inferred, `send` also prints the call with every actor declared
(`--no-auto-actors`). The simulation finds the actors a call reaches by sync messages. It
doesn't find the destination of an **async** credit, so declare a witnessed account's balance
(`--actor seat@native`) for its credit to apply in the transaction.

**Credits to a private recipient** need the recipient's keys:

| `DEST` | |
| --- | --- |
| a private account of this wallet (label, `Private/<id>`) | its keys; the credit still waits for it, and isn't applied in the transaction |
| `keys:<FILE>` | keys from `wallet account show-keys` output (two lines: npk, then vpk), for someone else's account |

Naming a recipient in a message field (`--employee keys:emp1.keys`) only gives the program its
id; the credit still needs its `--seal` or `--recover`. A call can carry several, one per
recipient: the wallet matches each credit to the seal of its destination, and a seal no credit
uses is ignored. When private execution sends an async message that no `--seal` covers, the
wallet refuses the call, and `send` names the destination and prints the command with the
`--seal` added: the `keys:<FILE>` a field named it by, `Private/<id>` for an account of this
wallet, else a `keys:<FILE>` placeholder (or, for a public account, `--actor <id>@<PROGRAM>`).

A credit from private execution is **sealed** (`--seal`): only the recipient reads it, and it
comes from a blinded alias. A credit from a public actor can't be sealed, so it goes with a
**recovery binding** (`--recover`): its amount and sender are public. The recipient collects
either with `wallet pending receive`.

An address has one recovery binding, published by the first credit that needs it and reused by
every later one. So before planning, `send` asks the sequencer for each `--recover` recipient's
binding, as the wallet does before sending. A recipient already bound adds nothing private, and
the guardrail says so. If nothing else in the call is private (no private actor, no `--seal`, no
binding left to publish), it's sent as a **public** transaction: its fee is paid by a public
account (`--fee-payer`, else the first signer), and a private `--fee-payer` is refused. The dry
run shows the same decision, with the bound recipients under `recover_bound`; without a wallet
it can't ask, and counts every `--recover` as unbound.

**A public recipient** is never sealed: `--seal` and `--recover` refuse one. Declare it under the
program its credit goes to (`--actor bob@token`, `--actor bob@native` for a native balance), and
the credit applies publicly in the transaction. The private sender shows up there as a fresh
blinded alias; the recipient's change, and so the amount, is public. A public recipient must
already exist on chain, or the call is refused (`UnadmittedPublicActor`).

```bash
spel --program token send --root alice --signer alice --actor bob@token -- transfer --to bob --amount 300
```

With credits, only the listed ones are delivered in the transaction. Without them, every async
message to a witnessed account is.

After inclusion, `send` waits for the block, fails with exit `2` if the transaction reverted
there (its fee is still charged), syncs the wallet's private accounts, and prints what changed,
with private states read from the wallet's decrypted copies. If that sync fails, the transaction
still landed: `send` prints the hash, warns, and skips the diff (exit `0`); run `wallet account
sync-private`. `spel transfer` does the same. A dry run of a private call shows
the declared actors only: inference needs the wallet's simulation, which runs only when sending.

```bash
# Payroll: the treasury is a private PDA keyed by the seat; the payee's credit is sealed.
spel --program payroll pda account:seat --owner seat --register --label treasury
spel --program payroll send --root seat --signer seat -- open --treasury treasury --period-ms 60000
spel --program payroll send --root seat --signer seat --seal emp1 -- pay --employee emp1
spel --program payroll send --root seat --signer seat --seal keys:bob.keys -- pay --employee keys:bob.keys
spel --program payroll send --root seat --signer seat --actor seat@native -- withdraw --amount 500000
```

### Outcome and exit codes

The wallet simulates the transaction before sending it. If it would be refused, by the program
or by LEZ's rules (an undeclared actor, say), the wallet doesn't send it, since a refused
transaction still pays its fee, and `send` prints the reason and exits `2`. Otherwise `send` reads every declared actor before and after the
transaction and prints the ones that changed, decoded through the IDL where it describes their
program:

```text
Submitted af5b…, waiting for a block...
Fee charged: 1840 (base 1840 + tip 0; gas 230 execution + 0 storage), 260 refunded
Included in block 356. Changed:
  (alice (J3q2…), token)
    before: {"Holding":{"balance":"1000","definition_id":"2hiv…"}}
    after:  {"Holding":{"balance":"700","definition_id":"2hiv…"}}
  (bob (rdey…), token)
    before: {"Holding":{"balance":"0","definition_id":"2hiv…"}}
    after:  {"Holding":{"balance":"300","definition_id":"2hiv…"}}
```

| exit | meaning |
| --- | --- |
| `0` | included; at least one declared actor changed |
| `2` | nothing changed: refused in simulation (not sent; the reason is printed), reverted after inclusion (the fee is charged; a call that passed simulation can still revert when the state it ran on changed before its block), or it was included and changed no declared actor (a no-op, like a second `initialize-holding`) |
| `1` | not sent or not included: bad arguments, unknown message or field, unresolvable account or program, a signer without a key in the wallet, an IDL that doesn't match the root's program, a wallet error, or a timeout |

`Fee charged` is the block's receipt for the transaction: the base fee and tip it paid, the gas
they were charged for, and what came back from the reserve its declared maximum held. `submit`
and `transfer` print it too. stdout carries only the transaction hash (or the `--dry-run=json`
plan); the guardrail, progress, fee and diff go to stderr. [`spel tx
HASH`](#tx) looks the transaction up later.

### Dry run

`--dry-run` prints the guardrail and the encoded message (`Message: <hex>`) on stderr and sends
nothing. `--dry-run=json` prints a machine-readable plan on stdout (keys in alphabetical order):

```json
{
  "actors": [
    { "account": "J3q2…", "authorizes": true,  "pda": false, "private": false, "program": "B6Es…", "reason": "root" },
    { "account": "rdey…", "authorizes": false, "pda": false, "private": false, "program": "B6Es…", "reason": "field `to`" }
  ],
  "fee_payer": null,
  "message": { "hex": "02…", "name": "Transfer", "tag": 2 },
  "private": false,
  "recover": [],
  "recover_bound": [],
  "root": { "account": "J3q2…", "program": "B6Es…" },
  "seal": [],
  "signers": ["J3q2…"]
}
```

A dry run works without a wallet (raw ids only; labels don't resolve and keys aren't checked).

### Examples

```bash
# Token: create, initialize, transfer, mint (definition is its own authority)
spel --program token send --root usdc --signer usdc --signer alice -- \
  new-definition --name USDC --total-supply 1000 --mint-authority usdc --holding alice
spel --program token send --root bob --signer bob -- initialize-holding --definition usdc
spel --program token send --root alice --signer alice -- transfer --to bob --amount 300
spel --program token send --root usdc --signer usdc -- mint --definition usdc --to bob --amount 50

# NFT: a struct field as a JSON object
spel --program nft send --root art --signer art --signer alice -- new-definition \
  --name Art --printable-supply 3 \
  --metadata '{"standard":"Simple","uri":"ipfs://…","creators":"me"}' --master alice

# Script-friendly: the hash on stdout, the outcome in the exit code
if TX=$(spel --program token send --root alice --signer alice -- transfer --to bob --amount 1); then
  echo "changed state in $TX"
elif [ $? -eq 2 ]; then
  echo "refused or a no-op: nothing changed"
fi
```

---

## `tx`

```bash
spel tx <HASH> [--wait] [--format text|json]
```

Looks up a transaction by its hash (64 hex characters, optionally `0x`: what `send`, `submit`
and `transfer` print) and shows what it did:

```text
$ spel tx 3f9c…e2a1
tx        3f9c…e2a1
status    applied in block 356 (Bedrock: Pending)
kind      public
call      (alice (J3q2…), token)
message   Transfer {"amount":"300","to":"rdey…"} (the token IDL)
actors
          (alice (J3q2…), token), authorized
          (rdey…, token)
signers
          alice (J3q2…) (nonce 4)
fee       paid by alice (J3q2…), at most 2100 (gas limit 300, tip 0)
charged   1840 (base 1840 + tip 0; gas 230 execution + 0 storage), 260 refunded
```

- **Status:** `applied`, or `reverted`: included and charged its fee, with nothing else applied.
  The Bedrock status is the block's settlement on the base layer.
- **Charged** is the block's receipt for it: the fee it paid (base fee and tip), the execution
  and storage gas that was charged (a proof's verification is execution gas), and the refund. A
  reverted transaction is charged too. `fee` is what the transaction declared.
- **The call** is decoded through the IDL of the `spel.toml` program it calls, else `--idl`
  (not used when the call is to another `spel.toml` program than the IDL names, as in
  [`send`](#send)); without one the message is shown as hex.
- **A privacy-preserving transaction** shows what its proof makes public: its public root call,
  if it starts with one (a private call shows none), its public actors and signers, its fee's
  refund account, and how many private actions, sealed messages, recovery bindings and boundary
  crossings it carries. Their contents are encrypted.
- **`--wait`** waits for a transaction that isn't included yet; without it, one that isn't in a
  block fails.

`--format json` prints an object with `hash`, `block`, `status`, `bedrock`, `kind` (`public` or
`private`), `root` (`account`, `label`, `program`, `program_name`, `message_hex`, and `message`:
`name`, `fields` and `idl`, or `error`, or `null`), `actors` (`account`, `label`, `program`,
`program_name`, `authorized`), `signers` (with `nonce`), `fee` (`account`, `label`, `max_fee`,
`gas_limit`, `tip`; for a private transaction only `refund_to`; `null` when fee-exempt),
`charged` (`total`, `fee_base`, `tip`, `gas_exec`, `gas_stor`, `refund`, as decimal strings, and
`text`; `null` when the block has no receipt for it), and `private` (`actions`, `sealed_messages`, `recovery_bindings`, `boundary_crossings`, or `null`).

| exit | meaning |
| --- | --- |
| `0` | included and applied |
| `2` | included but reverted |
| `1` | not in any block (not included yet, or unknown to this sequencer), or an error |

---

## `inspect`

Read an actor's state and decode it through the IDL.

```bash
spel [--idl <IDL>] [--program <P>] inspect <ACCOUNT>[@<PROGRAM>] [--type <TYPE>]
spel --idl <IDL> inspect <anything> --data <HEX> [--type <TYPE>]
```

- **With a program** (`@PROGRAM`, else `--program`, else the `spel.toml` program selected
  without `--program`, else the `spel.toml` program named like the IDL): prints the actor's
  state decoded as the IDL's state type, or as `--type`. An actor with
  no state prints `null` (and "no state" on stderr). Without an IDL the state is printed as hex.
  An IDL with several `state_types` prints hex too, listing them on stderr:
  the bytes don't say which one the actor holds, so pick one with `--type`.
- **Without a program** (none of the above; a `spel.toml` with one program always gives one):
  lists every program holding state on the account, keyed by `spel.toml` name or program id, as
  hex:

  ```bash
  $ spel inspect alice
  {
    "nft": "01a25f…",
    "token": "01194a…"
  }
  ```

- **`--data <HEX>`** decodes bytes offline; no wallet or sequencer needed.
- **A private account** is read from the wallet's decrypted copy, after syncing the wallet's
  private accounts. Only a wallet that witnesses it can read it.
- **`ACCOUNT@native`** prints the account's balance: `{"balance": "1000"}`.

Decoding consumes every byte: leftover bytes are an error, so a wrong type doesn't decode
silently. The JSON follows the core types' serde form, with two differences: `u64`/`u128`
(and `i64`/`i128`) are strings so JSON readers keep their precision, and byte arrays (`[u8; N]`
and `Vec<u8>`) and `program_id` are hex. Account ids are base58. Enums are `{"Variant": value}`
(a unit variant is just `"Variant"`); a tuple variant with one field holds that value, with
several an array.

```bash
$ spel --program token inspect alice
{
  "Holding": {
    "balance": "700",
    "definition_id": "2hivK471mcXpSnfRiKDhKjEKCqsD4wQ88BpBLoZyy3Xn"
  }
}
```

---

## `encode`

Print a message's Borsh encoding as hex: the variant tag, then each field in declaration order.

```bash
spel --idl token.json encode transfer --to <ACCOUNT_ID> --amount 300
# 02<32-byte to><u128 LE amount>
```

Fields take the same values as in `send`, except that wallet labels and `keys:<FILE>` don't
resolve.

---

## `init`

Scaffold an actor program: a counter to start from.

```bash
spel init <PROJECT> [--lez-tag <TAG> | --lez-rev <REV>] [--spel-tag <TAG> | --spel-rev <REV> | --spel-path <DIR>] [--spel-git <URL>]
```

| option | meaning |
| --- | --- |
| `<PROJECT>` | the directory to create; its name (`my-counter`) gives the crate names (`my_counter_core`, …) |
| `--lez-tag` / `--lez-rev` | the LEZ version the crates depend on; default: the tag this spel links (`v0.4.1`) |
| `--spel-tag` / `--spel-rev` | the spel version of `spel-attrs`; default: the commit this spel was built from |
| `--spel-git <URL>` | the spel repository; default: logos-co/spel |
| `--spel-path <DIR>` | a local spel checkout instead of git |

It writes:

| path | contents |
| --- | --- |
| `<snake>_core/` | the `Message` enum and `CounterState`, marked for `generate-idl` behind the `idl` feature ([idl.md](spel-idl-reference.md#markers)) |
| `<snake>_program/` | `handle_message`: the counter's logic, with host tests |
| `guest/` | the risc0 guest, `lee_core::actor_entrypoint!(handle_message)`; its own workspace, built in Docker |
| `spel.toml` | the program's `idl`, `binary` and `core`; `spel deploy` fills in `address` |
| `Makefile` | `build` (`cargo risczero build`), `idl`, `deploy FEE_PAYER=<account>`, `test` |

```bash
spel init my-counter && cd my-counter
make build idl
make deploy FEE_PAYER=<funded account>
spel send --root alice --signer alice -- increment --by 2
spel inspect alice@my_counter
```

The guest needs Docker and `cargo risczero` (`rzup`). Proving a private call, and the LEZ
sequencer, need the r0vm 3.1 server (`rzup install`).

---

## `generate-idl`

Generate an IDL v2 from a program's core crate. The program needs no annotations.

```bash
spel generate-idl [<CRATE_DIR>] [--message <ENUM>] [--state <TYPE>]... [--events <MODULE>] [--namespace <NAME>]
```

| option | meaning |
| --- | --- |
| `<CRATE_DIR>` | the core crate (with `Cargo.toml` and `src/lib.rs`); else the program's `core` in `spel.toml` |
| `--message <ENUM>` | the external message enum; its variant order gives the Borsh tags. Without it (or `message` in `[idl-gen]`), the enum the crate marks `#[message]` ([idl.md](spel-idl-reference.md#markers)) |
| `--state <TYPE>` | the actor state type, written to the IDL's `state_types`. Repeat it for a program that stores several untagged state types. Without it (and without `state` in spel.toml), the types the crate marks `#[state]` ([idl.md](spel-idl-reference.md#markers)) |
| `--events <MODULE>` | the module holding the events (`event`, or nested `a::b`). Without it (or `events` in `[idl-gen]`), the impls of the trait the crate marks `#[event]` ([idl.md](spel-idl-reference.md#markers)); with neither, no events |
| `--namespace <NAME>` | the IDL name and event namespace; defaults to the crate name without `_core` |

```bash
spel generate-idl programs/token/core --message Message --state TokenState --events event > token-idl.json
```

**From `spel.toml`:** values not given on the command line come from the program's `core` and
its [`[idl-gen]` table](#configuration-speltoml). That program is the one `--program <name>`
names, or, when no `<CRATE_DIR>` is given, the default program. A crate directory without
`--program` uses only the command line. Each flag wins over its key; `--state` replaces the
configured list. spel prints what it took on stderr.

```bash
spel generate-idl --program token > artifacts/token-idl.json
```

What it reads, and the failures it reports, are described in [idl.md](spel-idl-reference.md#generation).
The IDL goes to stdout.

---

## `idl`

```bash
spel --idl <IDL> idl
```

Prints the loaded IDL. `spel --idl <IDL>` with no command prints help with the IDL's messages
and their flags. IDLs of version 1 (instruction-based) are refused with a message to
regenerate.

---

## `deploy`

```bash
spel deploy [BINARY] --fee-payer <ACCOUNT> [--immutable] [--no-save]
```

Deploys a program through LEZ's `program_loader`: creates a fresh header account and the
segment accounts the binary needs in the wallet, uploads the binary, and prints the program's
address (the header account) on stdout; progress goes to stderr, so
`ADDR=$(spel deploy … )` works. `BINARY` defaults to the `spel.toml` program's `binary`.
`--fee-payer` must be a funded account in the wallet, given by its id (base58 or hex, not a
label), since the new accounts hold nothing.
`--immutable` marks the program as one that can't be upgraded later.

Before anything is sent, `deploy` (and `upgrade`) refuses a binary that `program_loader` can't
load: one over 20 segments, or a user ELF with more than 8 `PT_LOAD` segments or more than 4 MiB
of loadable memory (LEZ v0.4.1). The loader itself would only refuse it when it writes the
header, after every segment is paid for.

Once its transactions are included, `deploy` reads the header back: if it isn't there (the
header transaction reverted) or doesn't hold the binary's ImageID and the asked-for mutability,
`deploy` fails with exit `1` and records nothing.

Each deploy produces a new address, which `deploy` records in `spel.toml`: in the entry whose
`binary` is the file it deployed (the default binary's entry, or the one whose `binary` names
the `BINARY` given). It replaces that entry's `address`, or the scaffold's commented
`# address = ""` placeholder, and leaves the rest of the file as it is. When several entries
have that binary, `--program <name>` picks one; when none has it, nothing is written.
`--no-save` leaves `spel.toml` alone.

The header's key stays in the wallet: it is what [`upgrade`](#upgrade) and
[`finalize`](#finalize) sign with.

---

## `upgrade`

```bash
spel [--program <NAME|ADDRESS>] upgrade [BINARY] --fee-payer <ACCOUNT> [--immutable]
```

Uploads new code for a deployed program and keeps its address: the binary goes to a fresh
segment chain (segments are write-once), then the header is rewritten to point at it. Actor
state, PDAs and the program's address are unchanged; the ImageID is the new code's.

The program is `--program`, else the `spel.toml` program's `address`; `BINARY` defaults to its
`binary`. Before anything is paid, `upgrade` refuses:
- a program that isn't deployed through the program loader, or is immutable;
- a program whose header key this wallet doesn't hold: only the wallet that deployed it can
  upgrade it;
- a binary that is the code already deployed (same ImageID).

`--immutable` makes the upgraded program immutable. The address goes to stdout, progress and
the old and new ImageIDs to stderr. The old segments stay on chain.

A group private PDA derives from the program's ImageID: one registered before the upgrade
keeps working, but deriving it afresh afterwards gives another address (see
[Private PDAs](#private-pdas)).

---

## `finalize`

```bash
spel [--program <NAME|ADDRESS>] finalize --fee-payer <ACCOUNT>
```

Makes a deployed program immutable without changing its code: the header is rewritten with
its current segment chain and `immutable` set. No upgrade is possible afterwards. The program
is `--program`, else the `spel.toml` program's `address`. The same checks as `upgrade` apply (a
mutable program, its header key in this wallet). It takes no binary. The address goes to stdout,
progress to stderr.

---

## `program-info`

```bash
spel program-info [<NAME|ADDRESS>] [--verify [BINARY]] [--format text|json]
```

Shows what is deployed at a program's address: its ImageID, whether it is immutable, its
bytecode segments, and whether this wallet holds the header's key, which [`upgrade`](#upgrade)
and [`finalize`](#finalize) need. The program is `NAME|ADDRESS` (a `spel.toml` name or an
address), else `--program`, else the `spel.toml` program.

```text
$ spel program-info counter --verify
program   5bXusXMi76XfVMKkWaeXFitczwbCp6zy3waFRVFNmDdz (counter)
ImageID   d9df97df07409630a8b431eef43ec7cae8d2adb39b54253b51587b6b61faa1ea
code      155948 bytes in 2 segments
          SaD1gvMpUyMSc17hXw78qfa4dV1xCCr9QpCz6ZNuj9U (98304 bytes)
          5Q1QMGg4uhxi69r9YczhAeLSMrSnMyk7PtwPCwjRuN8x (57644 bytes)
upgrades  mutable; this wallet holds the header's key
verify    ✅ guest/target/riscv32im-risc0-zkvm-elf/docker/counter.bin is the deployed code
```

`--verify` compares the deployed ImageID with a local binary's: `BINARY`, else `--binary`, else
the `binary` of the `spel.toml` program at that address. The argument after `--verify` is
`BINARY` unless it names a program (a `spel.toml` name or an address, and no such file), so
`program-info --verify counter` verifies `counter`. It exits `2` when they differ: a stale
build, or one that hasn't been upgraded to yet. `--format json` prints the same as an object
(`address`, `name`, `image_id`, `immutable`, `segments` with each one's `account` and `bytes`,
`bytecode_bytes`, `upgradable_by_this_wallet`, and `verify` with `binary`, `image_id` and
`matches`, or `null`).

---

## `program-id`

```bash
spel program-id <BINARY>... [--format text|hex|json]
```

Prints the ImageID of a packaged guest binary (the R0BF `.bin`, not the raw ELF beside it; a
raw ELF is recognised and reported). The ImageID identifies the code; it is **not** the
program's address, which `spel deploy` prints.

`text` (the default) prints, per binary, its path, the ImageID as eight `u32`s in decimal and in
hex, and as 64 hex characters (the little-endian bytes of the words). `hex` prints only the
64 hex characters, one line per binary. `json` prints an object per binary (an array of them
for several) with `path`, `program_id_decimal`, `program_id_hex` and `image_id_hex`. A file
that can't be read or isn't a program binary is reported on stderr and skipped, and the command
then exits `1` after printing the others.

---

## `pda`

```bash
spel --program <NAME|ADDRESS> pda <SEED> [SEED]...
```

Derives a public PDA of the program (`--program`, else the `spel.toml` program):
`AccountId::for_public_pda(program, seed)`. Each seed is 64 hex characters (32 bytes,
optionally `0x`), `account:<ACCOUNT>` (that account's id; a label resolves through the wallet),
or a string of at most 32 bytes, zero-padded. One seed is used as is; several are combined as
`SHA-256(seed1 ‖ seed2 ‖ …)`. Programs document their own seeds; the IDL has none.

### Private PDAs

```bash
spel --program <P> pda <SEED>... --owner <ACCOUNT> [--register [--label <LABEL>] [--rescan]]
spel --program <P> pda <SEED>... --group <GROUP> [--register [--label <LABEL>] [--rescan]]
```

A private PDA, `AccountId::for_private_pda(program, seed, npk, vpk)`, with the keys of:
- **`--owner`**: a private account of this wallet's key tree. Only its owner can put the PDA in a
  transaction.
- **`--group`**: a wallet group's secret (`wallet group new | join`), derived for the program's
  ImageID, read from its deployed header (so a stale local build can't derive another
  address). Every holder of the secret derives the same PDA and can put it in a transaction.
  Upgrading a mutable program changes its ImageID: a PDA registered before still works, but
  deriving it afresh afterwards gives another address.

The wallet can't find a PDA from what it stores, so `--register` records it, labelled `--label`
if that label is free; `send` can then witness it, and syncs follow it. `--rescan` then
rediscovers private accounts from genesis, for a PDA that already has history on chain. The
address goes to stdout either way.

Seeds are as for a public PDA.

---

## `blind`

```bash
spel blind <BASE> <FACTOR> [--hex]
```

Prints `AccountId::blinded(base, factor)` in base58 (or `0x` hex with `--hex`): the
domain-separated SHA-256 LEZ uses for blinded addresses, which programs also use to derive
seeds and pseudonyms. `BASE` and `FACTOR` are 64 hex characters (optionally `0x`), base58 ids,
wallet labels, or `le64:N` (N as 8 little-endian bytes, zero-padded to 32). Blinds compose:

```bash
SEED=$(spel blind 0x$CREATE_KEY le64:1 --hex)                          # a generation's seed
PSEUDONYM=$(spel blind seat $(spel blind 0x$SECRET 0x$CREATE_KEY))     # a self-named member
```

---

## `transfer`

```bash
spel [--program <P>] transfer --from <ACCOUNT> --to <ACCOUNT | keys:FILE | pda:SEED[,SEED...]> --amount <N>
```

Moves native balance between any two accounts the wallet can act for (public, private, or a
registered private PDA, including a group's), or to a private account known by its keys, whose
credit waits for its owner.

`pda:SEED` is a public PDA of `--program` (else the `spel.toml` default), with seeds as in
[`pda`](#pda), comma-separated. LEZ credits a public account that doesn't exist yet only with
evidence that someone controls it, and a PDA has no key: so its first deposit has to name it by
program and seed, which is what `pda:` does. By its bare id the deposit is refused (the account
is "declared public but not admitted"). Program custody accounts are funded this way:

```bash
spel --program payroll transfer --from alice --to pda:account:boss --amount 1000
```

Private sides make it a privacy-preserving transaction. It waits for the block, then prints the
hash on stdout; a revert exits `2`.

---

## Value formats

| IDL type | CLI value |
| --- | --- |
| `u8` … `u128`, `i8` … `i128` | decimal |
| `bool` | `true` / `false` (also `1`/`0`, `yes`/`no`; a bare flag means `true`) |
| `string` | as is |
| `account_id` | base58 or hex, optionally `Public/`/`Private/`; in `send` also a wallet label or `keys:<FILE>` |
| `program_id` | eight comma-separated `u32`s, 64 hex characters, or base58 |
| `[u8; N]` | 2N hex characters (optionally `0x`), or a string of at most N bytes (right-padded) |
| `[u32; N]` | N comma-separated `u32`s |
| `Vec<u8>` … `Vec<u128>`, `Vec<i8>` … `Vec<i128>`, `Vec<bool>` | comma-separated: `1,2,3`; every element must parse |
| `Vec<[u8; 32]>`, `Vec<account_id>` | comma-separated base58 or hex ids (in `send`, `Vec<account_id>` also labels and `keys:<FILE>`) |
| `Vec<[u8; N]>` | comma-separated, 2N hex characters each |
| `Vec<string>` | repeat the flag: `--tag a --tag b` |
| `Option<T>` | the value, or `none` (or `null`) |
| struct | JSON object keyed by field name; a tuple struct takes a JSON array |
| enum | the variant name for a unit variant, or `{"Variant": {…fields}}` |

Only a `Vec<string>` flag repeats; any other field given twice is an error rather than the last
value winning.

Inside JSON, strings are given as JSON strings and everything else in its JSON form:
`'{"kind":"B","uri":"ipfs://x","owner":"none"}'`.
