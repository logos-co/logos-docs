# Concept template: logos-docs

This template describes the structure of a concept page: a page that explains what a part of
the Logos stack is, how it works, and why it's designed the way it is. Give this whole file to
an AI model together with source text in any format (a specification, a research post, a README,
loose notes, etc.) and ask it to rewrite that text as a concept page matching this structure.

Reference pages this was built from: *Introduction to the Logos Blockchain*, *About Bedrock*,
*About Cryptarchia*, *About Mantle*, *About the Blend Network*, *About Zones*, and
*Introduction to the Logos Execution Zone*.

A concept page has one of two forms:

- An **About page** explains one component, protocol, or idea, for example *About Mantle*. It
  lives in its section's `concepts/` folder.
- An **Introduction page** is the landing page of a top-level docs section, for example
  *Introduction to the Logos Blockchain*. It explains what the section's product is and how its
  parts fit together, and links to an About page for each part. It lives at the root of its
  section folder.

Both forms follow the same structure. Rules that apply to only one form say so.

---
title:
doc_type: concept
product: # blockchain | storage | messaging | mixnet | peer-discovery | core | basecamp | lez
topics: # the page's subject, e.g. Mantle; a list if it covers several
authors: # GitHub username(s), comma-separated
owner: logos
doc_version: # increased by one after every update
slug: # about-<subject> for an About page; /<section> for an Introduction page
sidebar_position: # 0 for an Introduction page
---

## Template overview

| Section                  | Format                                          | Required  | ID                |
|:-------------------------|:------------------------------------------------|:----------|:------------------|
| Title                    | H1                                              | Yes       | `CON-TITLE`       |
| Subtitle                 | H4 (single sentence)                            | Yes       | `CON-SUBTITLE`    |
| Status callout           | Admonition (mainnet notice or `:::tip[Version]`) | Yes      | `CON-STATUS`      |
| Admonitions              | `:::type ... :::` (note/tip/info/warning/danger) | No       | `CON-ADMON`       |
| Intro                    | Paragraph(s)                                    | Yes       | `CON-INTRO`       |
| The basics               | H2 `The basics` + 3–4 item list                 | Yes       | `CON-BASICS`      |
| Body sections            | H2 per topic, H3 per part                       | Yes       | `CON-SECTION`     |
| Component overview       | H2 with one H3 per component (1)                | No        | `CON-COMPONENTS`  |
| Process walkthrough      | Numbered list inside a body section (2)         | No        | `CON-PROCESS`     |
| Diagram                  | Image, Mermaid block, or `Figure` (3)           | No        | `CON-DIAGRAM`     |
| Comparison table         | Markdown table inside a body section            | No        | `CON-TABLE`       |
| Use cases                | H2 `Use cases` as the last section              | No        | `CON-USECASES`    |
| Extra guidelines         |                                                 | Yes       | `CON-EXTRA`       |
| Forbidden content        |                                                 | Forbidden | `CON-FORBID`      |

(1) Required on an Introduction page, where it is usually titled `Architecture`. Optional on an About page.
(2) Use a numbered list only for a sequence of events the system performs, never for reader actions.
(3) Use a diagram when a structure or flow is easier to see than to read.

## Title <!-- group: CON-TITLE -->

- Use a Markdown H1 heading that matches the `title` front matter. <!-- CON-STRUCT-TITLE-H1 -->
- On an About page, use "About {subject}", e.g. "About Mantle", "About the Blend Network". <!-- CON-BEHAV-TITLE-ABOUT -->
- On an Introduction page, use "Introduction to {product}", e.g. "Introduction to the Logos Blockchain". <!-- CON-BEHAV-TITLE-INTRODUCTION -->
- Name the thing being explained, not a task: concept titles are noun phrases, not imperatives. <!-- CON-BEHAV-TITLE-NOUN -->
- Use sentence case; component and protocol names are proper nouns and keep their capitals (Bedrock, Blend Network, Zones). <!-- CON-BEHAV-TITLE-SENTENCE-CASE -->
- Don't use punctuation marks such as colons, semicolons, or dashes in the title. <!-- CON-BEHAV-TITLE-NO-PUNCT -->

Examples from the repo:

| Usage   | Example                                           |
|:--------|:--------------------------------------------------|
| **Use** | About Cryptarchia                                 |
| Avoid   | How Logos consensus works                         |
| **Use** | About the Blend Network                           |
| Avoid   | Blend Network: privacy for block proposers        |
| **Use** | Introduction to the Logos Execution Zone          |
| Avoid   | Use the Logos Execution Zone                      |

## Subtitle <!-- group: CON-SUBTITLE -->

- Use a Markdown H4 immediately under the H1 (the site renders it as a single description line under the title). <!-- CON-STRUCT-SUBTITLE-H4 -->
- One sentence only; no links, lists, or inline formatting. End it with a period. <!-- CON-BEHAV-SUBTITLE-SINGLE-SENTENCE -->
- On an About page, start with "Understand how {subject} …" and name the one thing the subject does that matters most. <!-- CON-BEHAV-SUBTITLE-UNDERSTAND -->
- On an Introduction page, start with "Learn how …" or "Understand how …" and name what the product gives the reader. <!-- CON-BEHAV-SUBTITLE-LEARN -->
- Don't repeat the H1; the subtitle doubles as the page's meta description, so make it say what the title can't. <!-- CON-BEHAV-SUBTITLE-ADDS-VALUE -->

Examples from the repo:

- **Title**: *About Bedrock* / **Subtitle**: *Understand how Bedrock provides the consensus and shared context that Zones build on.*
- **Title**: *About Cryptarchia* / **Subtitle**: *Understand how Cryptarchia reaches consensus while keeping block proposers private.*
- **Title**: *Introduction to the Logos Blockchain* / **Subtitle**: *Learn how Logos provides a private, resilient foundation for building decentralised applications.*

## Status callout <!-- group: CON-STATUS -->

Every concept page states whether it describes the design or the current Testnet. Use exactly one of these two admonitions:

- If the page describes the component as it will exist on mainnet, including features the current Testnet may not have yet, use the mainnet notice, word for word: <!-- CON-BEHAV-STATUS-MAINNET -->

  ```
  :::info
  This document reflects the state of this Logos component as it will exist on mainnet. Some features described here may not be available on the current testnet.
  :::
  ```

- If the page describes behaviour that was checked against a Testnet release, use the repo-wide version banner, as in *Introduction to Logos SQL*: <!-- CON-BEHAV-STATUS-VERSION -->

  ```
  :::tip[Version]
  This document is accurate for **Testnet v0.3**.
  :::
  ```

- Place it right after the subtitle and before the intro. <!-- CON-STRUCT-STATUS-POSITION -->
- Keep it to that one statement. A difference between the design and the current Testnet that matters to the reader goes in the body, next to the feature it affects, e.g. "Withdrawals back to the Logos Blockchain are disabled in the current version." <!-- CON-BEHAV-STATUS-SCOPE-ONLY -->

## Admonitions <!-- group: CON-ADMON -->

Write admonitions with triple-colon fences, not blockquotes and not GitBook `{% hint %}` tags.

- Valid types: `note` (a small aside), `tip` (a shortcut or best practice), `info` (neutral context or a definition), `warning` (a limitation that has a real cost if missed), `danger` (a security-sensitive consequence). <!-- CON-BEHAV-ADMON-TYPES -->
- Use them sparingly; most concept pages need none beyond the status callout. Don't place two consecutively. <!-- CON-STRUCT-ADMON-NOT-CONSECUTIVE -->
- Use one to head off a likely misreading, typically one the previous section invites, and point to where the full explanation lives. <!-- CON-BEHAV-ADMON-CLARIFY -->

Example (from *About Cryptarchia*, right after The basics):

```
:::note
While Cryptarchia is a fully Proof of Stake protocol, the Logos Blockchain also uses a Proof of Work mechanism to allow users to independently acquire notes. For more information, see [Mining notes](./about-mantle.md#mining-notes).
:::
```

## Intro <!-- group: CON-INTRO -->

- Place it directly under the status callout, with no heading of its own. <!-- CON-STRUCT-INTRO-NO-HEADING -->
- Write one or two paragraphs. <!-- CON-STRUCT-INTRO-LENGTH -->
- Open with a sentence that names the subject, links it to its glossary entry, and says what it is, e.g. "[Cryptarchia](../../get-started/glossary.md#cryptarchia), the Logos Blockchain's consensus protocol, ensures that …". <!-- CON-BEHAV-INTRO-DEFINE -->
- Place the subject in the stack: say what it is part of, what it builds on, and what builds on it, linking to those pages. <!-- CON-BEHAV-INTRO-POSITION -->
- Say what the subject provides and why that matters, so a reader who stops after the intro knows why the component exists. <!-- CON-BEHAV-INTRO-PURPOSE -->
- On an Introduction page, a second paragraph can draw the line between closely related names the reader will meet throughout the section, e.g. the LEE and the LEZ. <!-- CON-BEHAV-INTRO-DISAMBIGUATE -->

Example (from *About Zones*):

> Zones are customisable, high-performance blockchains for applications built on Logos. A
> [Zone](../../get-started/glossary.md#zone) defines its own state and execution environment,
> while relying on the [Logos Blockchain](../../get-started/glossary.md#logos-blockchain) for
> consensus and data availability. Zones can also use optional [Bedrock](about-bedrock.md)
> features such as token bridging and cross-Zone messaging. A sequencer updates a Zone's state by
> submitting state updates to the blockchain. Zones suit applications that need speed and
> customisation more than they need interoperability.

## The basics <!-- group: CON-BASICS -->

- Use a Markdown H2 with the exact text "The basics", directly after the intro. <!-- CON-STRUCT-BASICS-H2-TEXT -->
- Include one unordered list of three or four items; no code blocks, images, or admonitions inside it. <!-- CON-STRUCT-BASICS-UL -->
- Each item is one complete declarative sentence about the subject, ending with a period. <!-- CON-BEHAV-BASICS-SENTENCE -->
- Each item stands on its own: a reader who reads only this list should come away with the page's main facts. Restating something from the intro is fine. <!-- CON-BEHAV-BASICS-STANDALONE -->
- Order the items from what the subject is, through how it works, to what it enables or requires. <!-- CON-BEHAV-BASICS-ORDER -->
- Glossary and page links are allowed but not needed; terms linked in the intro don't need linking again. <!-- CON-BEHAV-BASICS-LINKS -->

Example (from *About Mantle*):

```
## The basics

- Mantle serves as Bedrock's execution layer, providing operations that allow nodes to participate in Bedrock Services, as well as an execution environment that allows for interactions between Zones and Bedrock.
- Mantle maintains a limited ledger for fee payment, tracking fungible assets called notes with UTXO-based transactions.
- Mantle supports channels, which enforce immediate transaction ordering for Zones and facilitate decentralised sequencing and token bridging.
```

## Body sections <!-- group: CON-SECTION -->

The body explains the subject in as many H2 sections as it needs, after The basics.

- Give each H2 one topic. Titles the repo uses: "How {subject} works", "{Subject} components", "Properties of {subject}", "Objectives", "Additional features", or the name of a mechanism ("Mantle ledger", "Cover traffic", "Logos channels"). <!-- CON-STRUCT-SECTION-H2 -->
- Use H3 headings for the parts of a section: one per component, property, feature, or mechanism. Don't go deeper than H3. <!-- CON-STRUCT-SECTION-H3 -->
- Title sections with nouns or noun phrases, not imperatives or questions; use sentence case. <!-- CON-BEHAV-SECTION-NOUN-TITLES -->
- Open every H2 and H3 with prose, not with a list, table, or image. <!-- CON-STRUCT-SECTION-PROSE-FIRST -->
- Order sections from the outside in: what the subject is for (objectives, properties), then how it works, then the details a reader needs only after that. <!-- CON-BEHAV-SECTION-ORDER -->
- Explain design decisions where the reader would otherwise wonder about them, including the alternative that was rejected and why, as in *About Cryptarchia*'s "Resilience via liveness". <!-- CON-BEHAV-SECTION-WHY -->
- State limitations and trust assumptions plainly in the section they belong to, e.g. "Logos channels can only be relied on if the sequencer is trusted to act honestly." <!-- CON-BEHAV-SECTION-LIMITS -->
- When a part has its own About page, keep its section to a paragraph or two and link to that page instead of repeating it. <!-- CON-BEHAV-SECTION-LINK-DEEPER -->
- A short bullet list inside a section is fine for parallel items (examples, roles, operations); a paragraph per item suits anything that needs explaining. <!-- CON-BEHAV-SECTION-LISTS -->

## Component overview <!-- group: CON-COMPONENTS -->

Use when the subject is made of named parts that the reader needs to tell apart. Required on an Introduction page.

- Use an H2, typically "Architecture" on an Introduction page or "{Subject} components" on an About page, with a short paragraph that says how the parts fit together. <!-- CON-STRUCT-COMPONENTS-H2 -->
- Give each part an H3 titled with its name and one or two paragraphs: what it does, what it provides to the other parts, and who runs it. <!-- CON-STRUCT-COMPONENTS-H3 -->
- Link each part to its own About page the first time it appears. <!-- CON-BEHAV-COMPONENTS-LINK -->
- Order the parts from the foundation up, so each one builds on parts already described. <!-- CON-BEHAV-COMPONENTS-ORDER -->

Example (from *Introduction to the Logos Blockchain*):

```
## Architecture

The Logos Blockchain is implemented as two blockchain layers. Application execution happens on lightweight, permissionless blockchains called [Zones](concepts/about-zones.md), which are built on a Layer 1 foundation called [Bedrock](concepts/about-bedrock.md). …

### Bedrock

Bedrock is a large-scale validator network that serves as the foundational layer of the Logos Blockchain. …

### Blend Network

…

### Zones

…
```

## Process walkthrough <!-- group: CON-PROCESS -->

Use when the subject's behaviour is easiest to follow as a sequence of events, e.g. how a message travels through the Blend Network.

- Introduce the list with a sentence that names the process and its starting point. <!-- CON-STRUCT-PROCESS-LEAD-IN -->
- Use a numbered list (`1.` for every item), one event per item. <!-- CON-STRUCT-PROCESS-OL-ONE -->
- Write each item in the present tense, with the system or a named participant as the subject ("The sender selects a random path of nodes …"). Never address the reader with an instruction: this is a description, not a procedure. <!-- CON-BEHAV-PROCESS-DESCRIPTIVE -->
- Follow the list with a paragraph that explains what the sequence achieves. <!-- CON-BEHAV-PROCESS-EXPLAIN -->
- If a step needs a diagram, nest it under that item. <!-- CON-STRUCT-PROCESS-NESTED-DIAGRAM -->

## Diagram <!-- group: CON-DIAGRAM -->

- Introduce each diagram in the sentence before it, e.g. "These time units are illustrated in the diagram below." <!-- CON-BEHAV-DIAGRAM-LEAD-IN -->
- Put image files under the section's `assets/<page-slug>/` folder and link them relatively, e.g. `../assets/about-mantle/two-channels.png`. <!-- CON-STRUCT-DIAGRAM-ASSETS -->
- Write alt text as a full sentence that says what the diagram shows, including any conventions a reader needs, e.g. "Disseminated Blend Network cover traffic (dotted lines) obscuring a data message (solid lines)." <!-- CON-BEHAV-DIAGRAM-ALT -->
- A flow or layering that can be drawn from text can use a fenced `mermaid` block instead of an image, as in *Introduction to Logos SQL*. <!-- CON-BEHAV-DIAGRAM-MERMAID -->
- When the text refers back to a figure by number, use the `Figure` component (`import Figure from '@site/src/components/Figure';` after the front matter), as in *Introduction to Logos Storage*. <!-- CON-BEHAV-DIAGRAM-FIGURE -->

## Comparison table (optional) <!-- group: CON-TABLE -->

- Use a table when the reader needs to compare parallel items along the same attributes (roles, modes, guarantees). <!-- CON-STRUCT-TABLE-USE-CASE -->
- Introduce it with a sentence, and don't repeat in prose what the table already states. <!-- CON-BEHAV-TABLE-NO-DUPLICATE -->

## Use cases (optional) <!-- group: CON-USECASES -->

- Use an H2 with the text "Use cases", as the last section of the page. <!-- CON-STRUCT-USECASES-POSITION -->
- Open with a paragraph that says what the subject is best suited for, and what it is not suited for. <!-- CON-BEHAV-USECASES-FIT -->
- Give a flagship use case its own H3 with a link to its page, as *About Zones* does for the Logos Execution Zone. <!-- CON-STRUCT-USECASES-H3 -->
- List other examples as bullets that each start with a short label and a colon, then one sentence, e.g. "- Gaming Applications: Games often rely on rapid state changes …". <!-- CON-BEHAV-USECASES-LIST -->
- Describe use cases as possibilities, not shipped products, unless one exists and you link to it. <!-- CON-BEHAV-USECASES-POSSIBLE -->

## Extra guidelines <!-- group: CON-EXTRA -->

- This section is guidance only; do not render a visible heading or body. <!-- CON-STRUCT-EXTRA-GUIDELINES-NO-RENDER -->
- One page, one subject: if a part needs more than a few paragraphs, give it its own About page in the section's `concepts/` folder and link to it. <!-- CON-BEHAV-EXTRA-ONE-SUBJECT -->
- Explain; don't instruct. A concept page has no steps, commands to run, or "you can" outcomes. Where the reader would act on the concept, link to the procedure inline, e.g. "Logos Storage [is provided as a Logos module](./get-started/run-storage-node-from-cli.md)". <!-- CON-BEHAV-EXTRA-EXPLANATORY-VOICE -->
- Write in the third person about the system ("Mantle maintains …", "a sequencer submits …"), not the second person. <!-- CON-BEHAV-EXTRA-THIRD-PERSON -->
- Use the Logos-first product names (Logos Blockchain, Logos Storage, Logos Messaging, Logos Execution Zone/LEZ), not the legacy internal names (Nomos, Codex, Waku, Nescience), unless quoting a repository or binary name that still uses the legacy name. <!-- CON-BEHAV-EXTRA-NAMING -->
- Link the first use of each glossary term on the page with a relative link to its entry, e.g. `[Zone](../../get-started/glossary.md#zone)`, rather than defining it inline. <!-- CON-BEHAV-EXTRA-GLOSSARY-LINKS -->
- Link other docs pages relatively, to their Markdown file, so the build can check them. <!-- CON-BEHAV-EXTRA-RELATIVE-LINKS -->
- Cite external sources (papers, specifications, LIPs) inline where a claim relies on them, e.g. "[computationally infeasible](https://lip.logos.co/…)". <!-- CON-BEHAV-EXTRA-CITE-INLINE -->
- Give concrete parameters (slot length, thresholds, limits) where they help the reader picture the system, and only when they're stable for the version the status callout names. <!-- CON-BEHAV-EXTRA-CONCRETE -->
- Concept pages don't get a `user_type` or `steps_layout` front matter key; those are for procedures. <!-- CON-STRUCT-EXTRA-FRONT-MATTER -->
- An Introduction page uses `slug: /<section>` and `sidebar_position: 0`, so it is the section's landing page. About pages go in the section's `concepts/` folder, whose `_category_.json` labels it "Concepts". <!-- CON-STRUCT-EXTRA-PLACEMENT -->

## Forbidden content <!-- group: CON-FORBID -->

- This section is guidance only; do not render a visible heading or body. <!-- CON-STRUCT-FORBID-GUIDELINES-NO-RENDER -->
- Do not add a Prerequisites block, a "What to expect" section, or numbered `Step {n}` sections; those belong to procedures. <!-- CON-STRUCT-FORBID-PROCEDURE-SECTIONS -->
- Do not add a "Next steps" section; only procedures have one. <!-- CON-STRUCT-FORBID-NEXT-STEPS -->
- Do not include a "Further reading" or "Related documentation" section; link related pages inline where they're relevant. <!-- CON-BEHAV-FORBID-NO-FURTHER-READING -->
- Do not use H5 or H6 headings, and don't use H4 anywhere but the subtitle. <!-- CON-STRUCT-FORBID-HEADINGS -->
- Do not use blockquote-style callouts (`> **Note**`) or GitBook `{% hint %}` tags; use Docusaurus `:::type ... :::` admonitions instead. <!-- CON-BEHAV-FORBID-NO-BLOCKQUOTE-OR-GITBOOK-CALLOUTS -->
- Do not impose a word or character limit on the page as a whole; split it into more About pages when it covers more than one subject. <!-- CON-BEHAV-FORBID-NO-DOC-LENGTH-LIMIT -->
