---
title: Build a Logos module that uses the Chat module API
doc_type: procedure
user_type: developer
product: messaging
topics: chat
steps_layout: sectioned
authors: kashepavadan, igor-sirotin
owner: logos
doc_version: 2
slug: build-logos-module-that-uses-chat-module-api
sidebar_position: 1
---

# Build a Logos module that uses the Chat module API

#### Get started with private 1:1 and group end-to-end encrypted messaging in your own Logos module.

:::tip[Version]
This document is accurate for **Testnet v0.4.0**.
:::

This procedure covers how to build a Logos [module](../../get-started/glossary.md#module) that calls the [logos-chat-module](https://github.com/logos-co/logos-chat-module) API (tag `v0.4.1`) to exchange addresses, open private 1:1 (or *direct*) and group conversations, and send and receive end-to-end encrypted messages on the Logos network. It is intended for application developers who want to integrate private messaging without taking direct dependencies on `logos-chat` or `logos-delivery`.

The module keeps its account in the instance directory, so its address and display name stay the same across restarts. Each launch is still a new chat **installation** of that account. Conversations and their messages come back after a restart, but only as read-only history: you can read them, but not send into them.

:::info[Prerequisites]

- A supported OS:
   - Linux
   - macOS
- Network access.
- **Nix** with flakes enabled.
   - Install from [nixos.org](https://nixos.org/download.html), then enable flakes:

   ```bash
   mkdir -p ~/.config/nix
   echo 'experimental-features = nix-command flakes' >> ~/.config/nix/nix.conf
   ```
   - Add the Logos binary cache, so that `nix run` downloads Basecamp and its modules instead of compiling them from source. Nix ignores the cache settings in Basecamp's own flake, so the Nix daemon has to trust the cache through `/etc/nix/nix.conf`:

   ```bash
   sudo tee -a /etc/nix/nix.conf <<'EOF'
   extra-substituters = https://cache.nix.logos.co/public
   extra-trusted-public-keys = public:zaDAOkd+E3cQyFm9J7qejQYd9HoLJc1SJvnk68hNWeI=
   EOF
   ```

   - Then restart the daemon: `sudo systemctl restart nix-daemon` on Linux, or `sudo launchctl kickstart -k system/org.nixos.nix-daemon` on macOS. If `nix.conf` already lists an older `public:` key, put the new key before it: Nix uses only the first trusted key with a given name.
- A registered RLN membership. This is typically registered automatically by the `rln_module` Chat depends on. If this fails, see [Troubleshooting](#why-does-send_message-succeed-but-peers-never-receive-the-message).
- An understanding of [Logos modules](../../core/build-modules/build-a-logos-cpp-ui-module.md)
:::

## What to expect

- You can initialise a chat client, connect to the Logos network, and exchange end-to-end encrypted messages with another instance.
- You can open a private 1:1 conversation by exchanging addresses [out of band](../../get-started/glossary.md#out-of-band) and calling `create_conversation` from the initiating side.
- You can create a group conversation with `create_group_conversation`, grow it with `add_group_members`, and exchange messages with all group members.
- You can give your account a display name that peers can read, and learn when another member has received a message you sent to a group.
- You can read back conversations and messages from earlier sessions as history.
- You can integrate the full chat lifecycle—init, subscribe to events, share your address, open conversations, send, shut down—into any Logos C++ module.

## Step 1: Scaffold a new Logos module

Scaffold a new module using [`logos-module-builder`](https://github.com/logos-co/logos-module-builder). For a full walkthrough, see the [Build a Logos C++ UI module](../../core/build-modules/build-a-logos-cpp-ui-module.md) tutorial.

1. Create and enter the project directory:

   ```bash
   mkdir your-module-name && cd your-module-name
   ```

1. Initialise from the template:

   ```bash
   nix flake init -t github:logos-co/logos-module-builder/0.4.0#ui-qml-backend
   ```

1. Initialise a Git repository and stage all generated files:

   ```bash
   git init && git add -A
   ```

1. Keep the generated files—you build on them, you don't delete them. The template is a working `ui_example` module. Its main files are:

   | File | What it is | Can you edit it? |
   |---|---|---|
   | `src/ui_example_backend.{h,cpp}` | The C++ backend | Yes—your chat code goes here (Steps 3–7) |
   | `src/ui_example.rep` | The interface between the backend and the view | Later—add the slots and properties your view needs |
   | `src/qml/Main.qml` | The example view | Later—replace with your own UI |
   | `metadata.json`, `flake.nix` | Build config | Step 2 only |

   You add your chat code in `UiExampleBackend::onContextReady()`. Leave the example `add` / `status` UI as is for now.

   - The template's `metadata.json` sets `"backend": "module"`, so the backend runs as the core module `ui_example_backend`, which the host loads when the app opens and unloads when it closes. Only this app's own view can call it.

:::info
Keep the module named `ui_example`. The name is referenced in `metadata.json`, `CMakeLists.txt`, the `src/ui_example*` files, and `Main.qml` (`logos.module("ui_example")`)—they must all match, or `nix build` fails. To use a different name, change it in every one of these.
:::

## Step 2: Declare `chat_module` as a dependency

Add `chat_module` to both `metadata.json` and `flake.nix`, pinning to the released tag so your app stays stable as the module's API evolves.

:::info
The flake input name (`chat_module`) must match the dependency name in `metadata.json`. `logos-module-builder` automatically generates the typed `chat_module` wrapper at build time.
:::

1. In `metadata.json`, replace the empty dependencies array with `chat_module` and `delivery_module`:

   ```json
   {
     "name": "ui_example",
     "dependencies": [
       { "name": "chat_module", "version": ">=0.4.0" },
       { "name": "delivery_module", "version": ">=0.4.0" }
     ],
     ...
   }
   ```

1. In `flake.nix`, pin `chat_module`, take its [transport](../../get-started/glossary.md#transport) dependency `delivery_module` from it, then map the delivery input to the `delivery_module` dependency so the builder can resolve its runtime:

   ```nix
   inputs = {
     # Your own builder: the backend runs as a core module ("backend": "module"),
     # which chat_module's release builder predates. The two talk over IPC like
     # any two separately built modules.
     logos-module-builder.url = "github:logos-co/logos-module-builder/0.4.0";
     # Pin chat_module to the released tag so its API can't shift under `nix flake update`.
     chat_module.url = "github:logos-co/logos-chat-module/v0.4.1";
     # Build against the exact delivery_module that chat_module v0.4.1 is built against.
     logos-delivery-module.follows = "chat_module/logos-delivery-module";
   };

   outputs = inputs@{ logos-module-builder, logos-delivery-module, ... }:
     logos-module-builder.lib.mkLogosQmlModule {
       src = ./.;
       configFile = ./metadata.json;
       # Map the delivery input to the `delivery_module` dependency name.
       flakeInputs = { delivery_module = logos-delivery-module; } // inputs;
     };
   ```

:::info
`chat_module` reaches `delivery_module` over IPC, but the builder still resolves each `metadata.json` dependency's runtime from a matching flake input. `delivery_module` therefore needs the `logos-delivery-module` input, mapped in through `flakeInputs`. Without it, `nix build` cannot resolve `delivery_module`. This mirrors how [`logos-chat-ui`](https://github.com/logos-co/logos-chat-ui/blob/v0.4.1/flake.nix) wires the two modules together.
:::

:::info
`delivery_module` requires the RLN modules (`rln_module`, `rln_lez_module`, and `membership_allocation_client_module`), and the build bundles them with it. `logos.test` uses them to rate-limit sends, so each instance that sends there needs an RLN membership.
:::

## Step 3: Subscribe to `chat_module` events

The template's backend derives `LogosModuleContext`, the context every C++ core module derives, which provides `modules()`: typed calls and event subscriptions for each module in `dependencies`. `modules()` is ready only once the framework calls `onContextReady()`, so subscribe there, and subscribe before calling `init()` so you do not miss early events or the first incoming messages.

1. Override `onContextReady()` in the header `src/ui_example_backend.h`:

   ```cpp
   class UiExampleBackend : public UiExampleSimpleSource,
                            public LogosModuleContext
   {
   public:
       int add(int a, int b) override;
       void onContextReady() override;
   };
   ```

1. In `src/ui_example_backend.cpp`, include the generated umbrella header and subscribe to the module's push events. Each `on<Event>` method takes a callback with the event's arguments in the order declared in `chat_module.lidl`:

   ```cpp
   #include "logos_sdk.h"   // generated umbrella—exposes modules().chat_module

   void UiExampleBackend::onContextReady()
   {
       auto& chat = modules().chat_module;

       // A new message arrived in a conversation. sender is the sender's account address.
       chat.onMessage_received([](const QString& convoId, const QString& content,
                                  qlonglong timestampMs, const QString& sender) { });
       // One of your own messages was handed to delivery and recorded.
       // messageId also identifies the message in get_messages and message_delivered.
       chat.onMessage_sent([](const QString& convoId, const QString& content,
                              qlonglong timestampMs, const QString& messageId) { });
       // Another member received a message you sent. Only groups report it.
       chat.onMessage_delivered([](const QString& convoId, const QString& messageId) { });
       // A conversation was created—incoming from a peer, or your own outgoing one.
       // kind is "direct" (1:1) or "group"; name and desc are empty for a direct one.
       chat.onConversation_created([](const QString& convoId, bool isOutgoing,
                                      const QString& peerLabel, const QString& kind,
                                      const QString& name, const QString& desc) { });
       chat.onConversation_updated([](const QString& convoId) { });
       chat.onMembers_changed([](const QString& convoId) { });
       chat.onConversation_deleted([](const QString& convoId) { });
       // Delivery/connection state changed—drives your "connected" indicator.
       // state is "initialising" | "online" | "offline" | "stopped" | "error".
       chat.onDelivery_state_changed([](const QString& state, const QString& detail,
                                        bool deliveryAdopted) { });
       // An account's display name changed, or was read for the first time.
       chat.onDisplay_name_changed([](const QString& address, const QString& displayName) { });

       // Step 4 continues here: init().
   }
   ```

   See the [Chat module API reference](https://logos-co.github.io/logos-chat-module/v0.4.1/pages/api_reference.html) for the exact argument list of every method and event. It is generated from [`rust-lib/chat_module.lidl`](https://github.com/logos-co/logos-chat-module/blob/v0.4.1/rust-lib/chat_module.lidl), the contract this tutorial's client is built from.

## Step 4: Initialise the chat client

Status-bearing methods return their result **synchronously** as a `LogosResult`.
- `res.success` tells you whether the call succeeded;
- `res.getError<QString>()` carries the failure reason;
- `res.getValue<QString>()` carries the returned value (for example, the new conversation's id).

Ongoing activity—incoming messages, new conversations, delivery-state changes—arrives **asynchronously** through the push events you subscribed to in Step 3.

:::info
`init()` starts delivery asynchronously, so the client is not connected the moment `init()` returns. Watch `delivery_state_changed` for the `online` state before creating conversations or sending messages. The state reads `offline` while the started node has no connected peer, as it does for a few seconds after a start.
:::

`init()` takes a single `ChatConfig` record, generated as the `ChatModule::ChatConfig` struct. Both fields are optional:

| Field | Type | Notes |
|---|---|---|
| `delivery_preset` | string | The delivery network to join. Absent or empty means `logos.test`, the Logos test network, where sending needs an RLN membership. Must match across all participants. |
| `log_level` | string | The chat core's own log verbosity: `error`, `warn`, `info`, `debug`, or `trace` (default `info`) |

1. Initialise the chat client, at the end of `onContextReady()`:

   ```cpp
   ChatModule::ChatConfig config;
   config.delivery_preset = QStringLiteral("logos.test");
   config.log_level = QStringLiteral("info");
   const LogosResult res = chat.init(config);
   if (!res.success) {
       qWarning() << "init failed:" << res.getError<QString>();
       return;
   }
   // init succeeded; delivery connects asynchronously.
   // Wait for delivery_state_changed with state == "online" before creating conversations.
   ```

   - `delivery_module` runs one Delivery node per process, shared by every module that uses it. If another module already created that node, `chat_module` uses it as it is, with that module's preset, and reports `deliveryAdopted == true`.
   - The first `init()` creates the module's account and keeps its key in the instance directory. Every later `init()` runs as that account. The key is stored obfuscated, not encrypted, so anyone who can read the instance directory can run as the account.
   - `init()` publishes the account to the contact registry and fails when the registry can't be reached.

1. Share your address:

   ```cpp
   const QString myAddress = chat.get_address();
   // share `myAddress` out of band (the peer pastes it—see Steps 9 and 10)
   ```

   - The address is your account's address. It stays the same across restarts.

1. Optionally, give your account a display name:

   ```cpp
   const LogosResult res = chat.set_display_name("alice");
   // Read any account's name by its address; yours comes back at once.
   const QString myName = chat.get_display_name(myAddress);
   ```

   - The name is public: anyone with the address can read it, and the account keeps every name it has had. A name can be replaced but not removed.
   - `set_display_name` fails for a name that is empty once trimmed, that holds a line break or a control character, or that is over 64 bytes of UTF-8.
   - `get_display_name` answers at once from what the module has already read, so it can be empty for a peer whose name hasn't been read yet. A `display_name_changed` event follows when the name arrives or changes.
   - An account picks its own name, so show it beside something the account can't pick, such as its address.

## Step 5: Direct conversations

A direct conversation is 1:1 - the initiator opens it with the peer's address, and messages flow both ways end-to-end encrypted.

:::info
To create a group conversation, skip this step and proceed to [Step 6](#step-6-group-conversations).
:::

1. Open the conversation as the initiator, or receive it as the recipient:

   ```cpp
   const LogosResult res = modules().chat_module.create_conversation(peerAddress);
   const QString convoId = res.getValue<QString>();
   // On success a conversation_created event (isOutgoing == true) fires with the same convoId.
   ```

   - The initiator calls `create_conversation` with the peer's address (their `get_address()`).
   - The recipient does not call anything; a `conversation_created` push event (`isOutgoing == false`) arrives automatically once the invite lands.

1. Send a message:

   ```cpp
   modules().chat_module.send_message(convoId, "How are you?");
   // On success a message_sent event fires locally; the peer receives a message_received event.
   ```

   - Message content is plain text in both directions—the module handles encoding and end-to-end encryption on the wire.
   - Success means the message was handed to `delivery_module`, not that a peer received it.
   - A direct conversation sends each message once. If `delivery_module` refuses it, for example while the node has no connected peer, the message is lost and nothing reports the failure.

1. Receive messages through the `message_received` event.

## Step 6: Group conversations

A group conversation starts with its creator as the only member. Unlike a [direct conversation](#step-5-direct-conversations), membership changes are asynchronous by design: an add is applied about two minutes after it is made. Group messages and membership changes travel through [SDS](https://lip.logos.co/anoncomms/raw/sds.html), so each member gets the messages in causal order, a message no other member has acknowledged is sent again, and a member that missed one fetches it from a Delivery node with the [store protocol](../concepts/understand-logos-delivery-protocols.md#store) enabled.

1. Create the group:

   ```cpp
   const LogosResult res = modules().chat_module.create_group_conversation("Book Club", "Weekly sci-fi picks");
   const QString groupId = res.getValue<QString>();  // the conversation id every member will share
   ```

   - The group starts with you as its only member. The name and description are shared metadata, carried to every joiner. Note that this metadata is only set once at the moment of group creation and cannot be edited later.

1. Add members, as many as you like in one call:

   ```cpp
   modules().chat_module.add_group_members(groupId, QStringList{bobAddress, carolAddress});
   // Returns once the add is committed; it is applied about two minutes later.
   ```

   - `add_group_members` invites every listed account through one commit. The peers see the group about two minutes later, once the commit is applied.
   - Another add from the same installation fails until the first one is applied, so list everyone you want to invite in one call.
   - An address that is malformed or can't be invited fails the call and adds no one.
   - The invited peer does not call anything; a `conversation_created` event (`kind == "group"`, carrying the group's shared name and description) arrives once the welcome lands.
   - Membership is symmetric: **any** member can add members, not just the creator. If two members add at the same time, only one add is applied and the other is dropped.
   - A `members_changed` event fires when this instance applies a membership change.
   - Members can not be removed.

1. Send a message to the group:

   ```cpp
   modules().chat_module.send_message(groupId, "hello group");
   // One send reaches every member; each receiver gets a message_received event.
   ```

1. Receive group messages through the same `message_received` event.

1. Learn that a message arrived through the `message_delivered` event. It names a message you sent, by the `messageId` that `message_sent` carried, once another member has acknowledged it. In a group, that is the first member to receive it, not the last, and it says nothing about whether anyone read it.

## Step 7: Read state and shut down

1. Read history and conversation state at any time (synchronous reads):

   ```cpp
   auto& chat = modules().chat_module;
   const QList<ChatModule::Conversation> convos = chat.list_conversations();
   const QList<ChatModule::Message> msgs = chat.get_messages(convoId);
   const ChatModule::Status st = chat.status();  // convo_count, delivery_state, detail, delivery_adopted
   ```

   - Optional record fields are `std::optional`—for example, `convo.name.value_or(QString())` or `msg.sender.value_or(QString())`.
   - A `Conversation` names the protocol it runs in `protocol`, such as `DirectV1` or `GroupV3`, and a direct conversation names the other side's address in `peer`. A `Message` you sent to a group has `delivered == true` once another member received it.
   - A conversation from an earlier session has `history_only == true`. You can read it, set its nickname, and delete it, but sending into it or inviting to it fails. A member inviting your account's address back into such a group makes it live again.
   - After a restart, `get_messages` returns a conversation's newest 500 messages.

   :::warning
   Do not make a synchronous module read (`list_conversations`, `get_messages`, `status`) from *inside* an event handler—it re-enters the IPC replica while its read notifier is disabled and stalls until the call times out. Defer the read to the next event-loop turn instead (see `deferToEventLoop` in [`logos-chat-ui`](https://github.com/logos-co/logos-chat-ui/blob/v0.4.1/src/ChatBackend.cpp)).
   :::

1. Read a group conversation roster at any time:

   ```cpp
   const QList<ChatModule::GroupMember> members = modules().chat_module.list_group_members(groupId);
   // Each element: { address, pending }—committed members first, then invites
   // this instance sent and has not applied yet (pending == true).
   ```

   - The `pending` flag clears when this instance applies that add, about two minutes after the call. An unknown conversation id reports an empty roster.

1. Shut down cleanly:

   ```cpp
   modules().chat_module.shutdown();   // disconnects and tears the client down
   ```

   - `shutdown()` ends the installation. The next `init()` runs as the same account, with the same address, and this session's conversations read back as `history_only`.

## Step 8: Build and run

1. Build the module:

   ```sh
   nix build
   ```

1. Preview the module in Logos Basecamp's standalone mode, which hosts only this module and installs its dependencies at the revisions `flake.lock` pins:

   ```sh
   nix run                       # preview in Basecamp's standalone mode
   nix build '.#lgx-portable'    # package as .lgx for installation into a released logos-basecamp
   ```

   `nix build .#lgx` builds the development variant (for example `linux-amd64-dev`), which only a development build of Basecamp accepts.

   - To run the package in a released Basecamp, first install `chat_module` from the online catalogue, as in [Install from the online catalogue](../../basecamp/install-and-load-module-in-basecamp.md#install-from-the-online-catalogue). It brings `delivery_module` and the RLN modules with it. Installing a local `.lgx` file doesn't install the modules the package depends on, so until `chat_module` is installed, clicking your module's icon shows **Missing Dependencies**.

## Step 9: Verify a two-instance direct exchange

A chat is only proven end to end when a message travels between two running instances. Start two copies of your module—each with its own instance directory—and confirm a message lands as a `message_received` event. Per-instance isolation comes from the host's instance directory (for example `nix run . -- --user-dir ~/.local/share/chat_a`).

1. Start both instances on the same `delivery_preset` and wait until each reports `delivery_state == "online"` via `delivery_state_changed`.
1. **In instance A**: call `get_address()` and share the returned address out of band (copy it into instance B).
1. **In instance B**: call `create_conversation(addressFromA)`.
   - Instance B sees a `conversation_created` event (`isOutgoing == true`); instance A should receive one with `isOutgoing == false` once the invite lands.
1. **In instance B**: send the first message: `send_message(convoId, "Hello from B")`.
   - Instance A should receive a `message_received` event carrying `"Hello from B"`.
1. **In instance A**: reply with `send_message(convoId, "Hi B")`.
   - Instance B should receive the matching `message_received` event.

Seeing the `message_received` events on both sides confirms the full round trip: identity, address exchange, key discovery, conversation setup, and end-to-end encrypted delivery.

## Step 10: Verify a three-instance group conversation

Group semantics only show with three or more members. Start three instances (A, B, and C) by following the instructions in [Step 9](#step-9-verify-a-two-instance-direct-exchange) and wait for all three to report `online`. Group joins land asynchronously (see [Step 6](#step-6-group-conversations))—budget about two minutes per membership change.

1. Collect each instance's address via `get_address()`.
1. **In instance A**: call `create_group_conversation("Book Club", "Weekly sci-fi picks")` and keep the returned conversation id.
1. **In instance A**: call `add_group_members(groupId, {addressOfB})`.
   - The call returns immediately; B joins once the add is applied, about two minutes later—B receives a `conversation_created` event (`kind == "group"`, `name == "Book Club"`) under the same conversation id A holds.
1. **In instance B**: Once B has joined, call `add_group_members(groupId, {addressOfC})`.
   - C can join the same way. This shows that a member who isn't the creator can add members; A could also have added B and C in one call.
1. In each instance, call `list_group_members(groupId)` and wait until all three addresses appear with `pending == false` on every member. Each membership change also fires `members_changed`.
1. **In instance A**: call `send_message(groupId, "hello group")`.
   - B and C each receive one `message_received` event whose `sender` is A's address.
1. **In instance C**: post a reply.
   - A and B should receive it, attributed to C's address—the newest member reaches the founding members and vice versa.
   - A's `get_messages(groupId)` now reports `"hello group"` with `delivered == true`, and A received a `message_delivered` event for it.

## Troubleshooting the Logos Chat module

### Why does a method fail?

The method returns a `LogosResult` with `success == false` and a reason in `getError<QString>()`. The most common cause is calling a conversation or message method before `init()` succeeded, or before delivery reached the `online` state. Call `init()` first, check `res.success`, and wait for a `delivery_state_changed` event with `delivery_state == "online"` before creating conversations or sending messages. Sending into or inviting to a `history_only` conversation also fails—see [Why can't I send into a conversation after a restart?](#why-cant-i-send-into-a-conversation-after-a-restart)

### Why do peers not connect or messages not propagate?

The `delivery_preset` differs across instances, or delivery has not reached `online`. All participants must use the same preset (for example `logos.test`) to share a network, and each instance must report `online` via `delivery_state_changed` (or `status()`) before it can exchange messages. If `deliveryAdopted` is `true`, the node was created by another module and runs on that module's preset, not the one you passed to `init()`. Groups also need every participant on `chat_module` 0.4.0 or later: an instance on 0.3.x doesn't know the group protocol this release creates. Each instance must also be able to reach the contact registry at `https://devnet.chat-kc.logos.co` over HTTPS, which `init()` publishes to and which `create_conversation` and `add_group_members` look up. The registry is an API endpoint: opening its root URL in a browser returns `404 Not Found` even when it is working. For delivery-level detail, check the log file named by `get_log_path()`.

### Why does `send_message` succeed but peers never receive the message?

`chat_module` sends through `delivery_module`, which rate-limits with RLN (Rate-Limiting Nullifier) wherever the network preset enables it. `logos.test` runs RLN, so sending there needs an active RLN membership which should be registered automatically; if that fails, you can try to [Register an RLN membership](../rln/register-rln-membership-on-lez-with-delivery-node.md) manually. Without one, the node starts and receives, but `delivery_module` refuses each send.

In a direct conversation a refused message is lost, while your history still shows it as sent. Group messages are sent again until another member acknowledges them.

### Why hasn't an invited member joined the group yet?

This is the designed behaviour, not a hang. An `add_group_members` call commits the add at once, but every member applies a commit only about two minutes later, and the welcome only travels then—so a join lands a little over two minutes after the call over the live network. Until then, the invite shows in `list_group_members` on the instance that sent it, with `pending == true`. Poll `list_conversations` on the invited instance (or wait for its `conversation_created` event) rather than assuming failure.

If another member's commit for the same epoch is applied instead, the whole add is dropped and the invite leaves the roster. Call `add_group_members` again.

### Why does `add_group_members` fail right after another add?

An earlier add from this installation is still waiting to be applied. Wait until its members stop reading `pending`, about two minutes, then add again. To add several members at once, list them in one call.

### Why does a read stall the UI?

You issued a synchronous module read (`list_conversations`, `get_messages`, `status`) from inside an event handler. That re-enters the IPC replica while its read notifier is disabled and blocks until the call times out. Defer such reads to the next event-loop turn.

### Why can't I send into a conversation after a restart?

Each launch is a new installation of your account, and the new installation is not a member of the conversations from before it. Those conversations come back from the instance directory with `history_only == true`: you can read their messages, but not send into them or invite to them. Your address stays the same, so to talk again, open a new direct conversation, or have a group member add your address to the group again. A peer who writes into their side of an earlier direct conversation is not told that those messages don't arrive. Restoring live conversations across restarts is being worked on.

### Why did my address change after upgrading?

An instance directory from `chat_module` 0.3.0 holds no account, so the first `init()` on this release creates one with a new address. From then on the address stays the same. Losing the instance directory's `chat.db` loses the account.
