---
title: Send 1:1 messages with the Logos Chat app
doc_type: procedure
user_type: gui_user
product: messaging
topics: messaging
steps_layout: sectioned
authors: igor-sirotin, Khushboo-dev-cpp, kashepavadan
owner: logos
doc_version: 1
slug: send-1-1-messages-logos-chat
sidebar_position: 1
---

# Send 1:1 messages with the Logos Chat app

#### Try out end-to-end encrypted private messaging over the Logos network.

:::tip[Version]
This document is accurate for **Testnet v0.4.0**.
:::

This procedure shows how to use the [Logos Chat](../../get-started/glossary.md#logos-chat) app to exchange encrypted 1:1 messages between two running instances. The [app](../../get-started/glossary.md#app) is a QML and C++ UI built on top of the [`logos-chat-module`](https://github.com/logos-co/logos-chat-module), which wraps the [Logos Chat SDK](https://github.com/logos-messaging/logos-chat). It demonstrates the basic private-messaging capabilities of the Logos Chat [Module](../../get-started/glossary.md#module): an account kept on your machine, address-based contact discovery, and encrypted messaging with no central server. Use this procedure to verify the setup works or to explore the messaging flow for development purposes.

The app creates an account on its first launch and keeps it, so your address and name stay the same across launches. Conversations from an earlier launch stay readable under **Previous sessions**, but you can't send to them: open a new conversation to talk to the same person again.

:::info[Prerequisites]

- A supported OS:
   - Linux
   - macOS
- [Logos Basecamp installed and running](../../basecamp/install-logos-basecamp.md), version [0.4.0](https://github.com/logos-co/logos-basecamp/releases/tag/0.4.0) or later.
- Network access, so that both instances can reach the `logos.test` network and the contact registry.
- A registered RLN membership. This is typically registered automatically by the `rln_module` Chat depends on. If this fails, see [Troubleshooting](#messages-send-but-never-arrive).
:::

## What to expect

- You can run the Logos Chat app without building from source by installing it through Logos [Basecamp](../../get-started/glossary.md#basecamp).
- You can exchange encrypted messages between two instances in real time once one instance has opened a conversation with the other's address.
- You can verify delivery by confirming each message appears on the receiving instance within a few seconds.

## Step 1: Run the Logos Chat app

You need two running instances to complete this procedure. Each instance can be started with the instructions below.

:::tip[Quick install]
If you've opened Basecamp at least once, open [`basecamp://app/chat_ui`](basecamp://app/chat_ui) to go straight to the install. Your browser may ask to open Basecamp, then Basecamp asks **Install an app for this?**. Click **Install**, and Basecamp opens the **Install App?** dialogue for Chat at its newest version. Basecamp also shows `Couldn't Load App`, because Chat isn't installed yet: click **OK** to close it.

After the installation is complete, open the link again to launch Chat. Once Chat is open on both instances, proceed to [Step 2](#step-2-start-a-conversation).
:::

1.  In Logos Basecamp, select **Discover Applications**.

    ![Logos Basecamp screenshot](../assets/send-1-1-messages-logos-chat/basecamp-launch.png)

1.  Search **Chat** in the application list and click on it.

    ![Logos Basecamp screenshot](../assets/send-1-1-messages-logos-chat/chat-app-in-applications.png)

1. In the **Details** panel, click **Install**. The **Install App?** dialogue lists the packages Chat needs that aren't installed yet, such as `chat_module`, `delivery_module`, and the RLN modules that `delivery_module` needs. Click **Install anyway** to confirm.

    ![Logos Basecamp package installation screenshot](../assets/send-1-1-messages-logos-chat/chat-app-install.png)

1. Wait until the **Details** panel shows **INSTALLED** for every package under **Required Packages**. Click **Open**.

## Step 2: Start a conversation

The app auto-initialises on launch. The account card in the bottom-left corner shows your account, an **Online** indicator, and your hexadecimal **address** with a copy button next to it. To open a conversation, one instance needs the other's address. The steps below refer to the two instances as **A** and **B**.

![Logos Chat App UI screenshot](../assets/send-1-1-messages-logos-chat/chat-app-screenshot.png)

**On instance B:**

1. Wait until the account card shows **Online**.
1. Optionally, click **Add your name** on the account card, type a name, and click **Save**. Anyone with your address can see this name, and it can be changed later but not removed.
1. Click the copy button next to your address (**Copy my address**).
1. Send the address to instance A through any [out-of-band](../../get-started/glossary.md#out-of-band) [channel](../../get-started/glossary.md#channel).

**On instance A:**

1. Click **New chat**, then select **Direct message** ("One person, by address").
1. In the **New DM** dialogue, paste B's address under **Paste the other user's address**.
1. Click **Create**. A new conversation appears in A's conversation list, titled with B's name, or with the first eight characters of B's address if B set no name.

Instance B does not need to accept anything. The conversation appears in B's list when A's first message arrives, which you send in the next step, and takes A's name or short address as its title.

## Step 3: Send and receive messages

1. On instance A, select the conversation you created in [Step 2](#step-2-start-a-conversation).
1.  Type a message in the message input field, then press `Enter` or click the send button.

    Your messages appear right-aligned in the chat panel; the counterparty's messages appear left-aligned, each with a timestamp.
1.  Observe instance B.

    **Expected result:** the conversation appears in B's list with an unread badge, and the exact message text appears as an incoming (left-aligned) bubble in B's chat panel within a few seconds. Select the conversation on B and reply; the reply appears as an incoming bubble in A.

## Troubleshooting Logos Chat

### Messages never arrive and the left panel shows `Waiting for connection...`

Both instances need to reach a shared bootstrap peer to connect to the peer-to-peer network and discover each other. Ensure that both instances have a stable internet connection for [peer discovery](../../get-started/glossary.md#peer-discovery).

### Messages send but never arrive

- Check that the sending instance has an active RLN membership. Delivery rate-limits sends with RLN on `logos.test`, so without a membership the app connects and receives, but delivery refuses each send. A direct message is sent once: when delivery refuses it, the message is lost, though the thread still shows it as sent. The Delivery module should get an RLN membership from the allocation service. If that fails, [register an RLN membership manually from Basecamp](../rln/register-rln-membership-from-basecamp.md).
- Check that the instance runs **Chat** and **Chat Module** 0.4.0 or later, with `delivery_module` 0.4.0 or later. The 0.4.0 Chat view is built against the `chat_module` 0.4.0 contract and needs matching modules installed.
- Check that the account card shows **Online**, not **Offline**. While the node has no connected peer, a direct message is lost in the same way.

### A conversation can't be replied to

The conversation is from an earlier launch, listed under **Previous sessions**. Opening it replaces the message box with a **From a previous session** notice, because each launch is a new installation of your account and earlier conversations are kept for reading only. Open a new conversation with **New chat** > **Direct message** using the other instance's address, which is the same as before.

The same applies the other way round: if the other instance restarted, messages you send into your side of the earlier conversation don't arrive, and nothing says so. Open a new conversation with their address.

## Next steps

- [Send group messages with the Logos Chat app](./send-group-messages-logos-chat.md)
