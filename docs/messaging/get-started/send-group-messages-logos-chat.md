---
title: Send group messages with the Logos Chat app
doc_type: procedure
user_type: gui_user
product: messaging
topics: [messaging, de-MLS]
steps_layout: sectioned
authors: osmaczko, kashepavadan
owner: logos
doc_version: 1
slug: send-group-messages-logos-chat
sidebar_position: 2
---

# Send group messages with the Logos Chat app

#### Create a three-member end-to-end encrypted group conversation in the Logos Chat app, invite members by address, and send a message that reaches all of them.

:::tip[Version]
This document is accurate for **Testnet v0.4.0**.
:::

This procedure shows how to use the [Logos Chat](../../get-started/glossary.md#logos-chat) app to form an end-to-end encrypted group conversation between three running instances, here called **Alice**, **Bob**, and **Carol**. Group conversations are encrypted by the [`logos-chat-module`](https://github.com/logos-co/logos-chat-module), and [Logos Delivery](../../get-started/glossary.md#logos-delivery) carries the encrypted messages between instances. Group messages and membership changes travel through [SDS](https://lip.logos.co/anoncomms/raw/sds.html) (Scalable Data Sync): every member gets the messages in causal order, a message no other member has acknowledged is sent again, and a member that missed one fetches it from a store node. Use this procedure to try group creation, invite-by-address, asynchronous membership changes, and messages that reach every member with their sender named.

The app creates an account on its first launch and keeps it, so your address and name stay the same across launches. Conversations from an earlier launch stay readable under **Previous sessions** but can't be sent to, and a group comes back only once a member adds your address again. A group's name and description are fixed when it is created, and in this release membership only grows: members can't be removed and can't leave.

:::info[Prerequisites]

- A supported OS:
   - Linux
   - macOS
- [Logos Basecamp installed and running](../../basecamp/install-logos-basecamp.md), version [0.4.0](https://github.com/logos-co/logos-basecamp/releases/tag/0.4.0) or later.
- Network access, so that the three instances can reach the `logos.test` network and the contact registry.
- A registered RLN membership. This is typically registered automatically by the `rln_module` Chat depends on. If this fails, see [Troubleshooting](#messages-send-but-never-arrive).
:::

## What to expect

- You can send a message to a group conversation and see it arrive in every member's window with the sender's name and avatar.
- You can create a named group and invite several members at once by pasting their addresses.
- You can watch invited members move from **Waiting to join** to full members about two minutes after the invite.
- You can see when another member has received a message you sent.

## Step 1: Run three instances of the Logos Chat app

One Basecamp instance is one chat identity, so use this option when the three participants are on separate machines.

:::tip[Quick install]
If you've opened Basecamp at least once, open [`basecamp://app/chat_ui`](basecamp://app/chat_ui) to go straight to the install. Your browser may ask to open Basecamp, then Basecamp asks **Install an app for this?**. Click **Install**, and Basecamp opens the **Install App?** dialogue for Chat at its newest version. Basecamp also shows `Couldn't Load App`, because Chat isn't installed yet: click **OK** to close it.

After the installation is complete, open the link again to launch Chat. Once Chat is open on all three instances, proceed to [Step 2](#step-2-collect-bobs-and-carols-addresses).
:::

1. In the left bar, select **Package Manager**.
1. Find **Chat** in the [package](../../get-started/glossary.md#package) list and click **INSTALL** in its row. Click **Install anyway** in the **Install Package?** dialogue to confirm, along with the packages Chat needs that aren't installed yet, such as `chat_module`, `delivery_module`, and the RLN modules that `delivery_module` needs.
1. Wait until the **Action** column reads **INSTALLED** for both **Chat** and **Chat Module**.
1. In the left bar, select the chat icon to launch the Logos Chat app.

## Step 2: Collect Bob's and Carol's addresses

**In Bob's and Carol's windows:**

1. Wait until the account card shows **Online**.
1. Click the copy button next to the address on the account card (**Copy my address**).
1. Send the address to Alice through any [out-of-band](../../get-started/glossary.md#out-of-band) communication channel.

## Step 3: Create the group

**In Alice's window:**

1. Click **New chat** at the top of the conversations card, then select **Group** ("Named, with members").
1. Fill in **Group name**, for example `Book Club`, and optionally **Description (optional)**, for example `Weekly sci-fi picks`. Neither can be changed after creation.
1. Click **Create**.

   **Expected result:** the group opens as the current conversation, with Alice as its only member. A right-hand column appears with the **Members** roster and **Add members** at its foot.

   ![Logos Chat showing the new Book Club group with Alice as its only member, and Add members at the foot of the Members roster](../assets/send-group-messages-logos-chat/group-created.png)

## Step 4: Invite Bob and Carol

Membership changes are asynchronous. An add is applied about two minutes after it is made, and the invited members join only then. Until it is applied, another add from the same account fails, so invite Bob and Carol together.

**In Alice's window:**

1. In the **Members** card, click **Add members**.
1. An explainer appears: "Adding members isn't instant. Membership updates apply on a timer, so new members take about two minutes to appear. Until then, adding more fails, so list everyone you want to invite before adding them." Click **Continue**.

   ![The Adding members explainer with the Don't show this again option and the Continue button](../assets/send-group-messages-logos-chat/add-member-explainer.png)

   - Select **Don't show this again** to skip the explainer next time.

1. In the **Add members** dialogue, paste Bob's address and press `Enter` to move it onto the list.
1. Paste Carol's address and press `Enter` again.

   - Click the close button next to an address to take it off the list.

1. Click **Add 2 members**.

   **Expected result:** Bob and Carol appear on Alice's roster as dimmed rows reading **Waiting to join**. About two minutes later, the group appears in Bob's and Carol's conversation lists with the name Alice gave it, and their rows on the roster stop being dimmed.

   ![Alice's Members roster with Bob and Carol as dimmed rows reading Waiting to join](../assets/send-group-messages-logos-chat/member-waiting-to-join.png)

   - Any member can add others, not only the group's creator.

1. Wait until the group appears in Bob's and Carol's conversation lists.

   **Expected result:** all three rosters converge on three members, none of them dimmed or reading **Waiting to join**. The conversation's **Details** panel, opened with the toggle in the thread header, shows **3 joined**.

   ![The Details panel of the Book Club group showing 3 joined above a roster of three members](../assets/send-group-messages-logos-chat/group-details-three-joined.png)

## Step 5: Send a message to the group

1. In Alice's window, select the group, type a message in the composer, and press `Enter` or click the send arrow.

   **Expected result:** the message appears right-aligned in Alice's thread with one tick, meaning it was sent. Within a few seconds to about two minutes, it appears in Bob's and Carol's threads as an incoming, left-aligned message with Alice's avatar and name above it. Sender attribution is what distinguishes a group thread from a direct message.

   - A second tick appears on Alice's message once another member has received it. It means at least one other member has the message, not every member.
1. In Bob's window, reply to the group.

   **Expected result:** Bob's reply reaches both Alice and Carol.

   ![Carol's Book Club thread showing Alice's message and Bob's reply as incoming messages, each with the sender's name and avatar](../assets/send-group-messages-logos-chat/group-messages-received.png)

## Troubleshooting Logos Chat groups

### Messages send but never arrive

- Check that the sending instance has an active RLN membership. Delivery rate-limits sends with RLN on `logos.test`, so without a membership the app connects and receives, but delivery refuses each send. A direct message is sent once: when delivery refuses it, the message is lost, though the thread still shows it as sent. The Delivery module should get an RLN membership from the allocation service. If that fails, [register an RLN membership manually from Basecamp](../rln/register-rln-membership-from-basecamp.md).
- Check that the instance runs **Chat** and **Chat Module** 0.4.0 or later, with `delivery_module` 0.4.0 or later. The 0.4.0 Chat view is built against the `chat_module` 0.4.0 contract and needs matching modules installed.
- Check that the account card shows **Online**, not **Offline**. While the node has no connected peer, a direct message is lost in the same way.

### An invited member stays on the roster as "Waiting to join" for minutes

This is by design, not a hang. Every member applies an add about two minutes after it is made, and the invite only goes out then. Wait a little over two minutes.

If the member disappears from the roster instead of joining, another member's change was applied in place of yours. Add them again.

### Adding a member fails right after another add

An earlier add from your account is still waiting to be applied. Wait about two minutes, until the members it added stop reading **Waiting to join**, then add again. To invite several people at once, list all of them in the **Add members** dialogue before clicking **Add**.

### A message keeps a single tick

The second tick needs another member to acknowledge the message. A member acknowledges it in their next message, or in a sync they send after the group has been quiet for about 30 seconds. In a group of two, a message followed by many more before the other member writes can keep one tick even though it arrived.

### The account card never reaches Online, or the conversations pane shows "Waiting for connection…"

The instance has no route to the `logos.test` fleet or to the contact registry, for example because it is offline, sandboxed, or has its peer-to-peer ports blocked. Run it with real network access. The developer tools, opened with the icon on the account card or with `F12`, list the run's failures under **Errors** and its log files under **Logs**.

### Two instances on one host interfere with each other

They were given the same session directory. Give each instance its own `--user-dir`.
