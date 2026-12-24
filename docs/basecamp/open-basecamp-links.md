---
title: Open basecamp links in Basecamp
doc_type: procedure
user_type: gui_user
product: core
topics: core
steps_layout: sectioned
authors: kashepavadan
owner: logos
doc_version: 1
slug: open-basecamp-links
sidebar_position: 4
---

# Open basecamp links in Basecamp

#### Click a basecamp:// link on a web page to open an app in Basecamp, install the app it needs, or hand a request to an app you choose.

:::tip[Version]
This document is accurate for **Testnet v0.4.0**. It describes Logos Basecamp [0.4.2](https://github.com/logos-co/logos-basecamp/releases/tag/0.4.2).
:::

A web page, a chat message or a document can link straight into Logos [Basecamp](../get-started/glossary.md#basecamp) with a link that starts with `basecamp://`. There are three kinds:

| Link | What it asks for |
| --- | --- |
| `basecamp://` | Bring Basecamp to the front. |
| `basecamp://app/<name>` | Open the app named `<name>`, or offer to install it. For example, [`basecamp://app/chat_ui`](basecamp://app/chat_ui) opens Chat. |
| `basecamp://intent/<intent>?p=<payload>` | Ask whichever app handles `<intent>` to do something, with the details in `<payload>`. |

A link can only ask. Basecamp never installs anything, or hands a request to an app, without you confirming it first. Basecamp also can't tell who wrote a link or which page it came from, so judge a link by where you found it.

:::info[Prerequisites]

- [Basecamp installed](./install-logos-basecamp.md), version 0.4.0 or later, and started at least once on this computer. The first start tells your system that Basecamp opens `basecamp://` links.
:::

## What to expect

- You can open an app in Basecamp from a link, whether Basecamp is running or not.
- You can install the app a link needs, from the link.
- You can choose which app answers the request in a link, or cancel it.

## Step 1: Click the link

1. Click the `basecamp://` link.

   - Your browser may ask whether to open the link with Basecamp. Allow it. Some browsers offer to remember the choice for that site.
   - If Basecamp isn't running, the link starts it. Basecamp acts on the link once it has read which apps are installed, which takes a few seconds after the window appears.

   **Expected result:** Basecamp comes to the front, and what happens next depends on the link, as in [Step 2](#step-2-confirm-what-the-link-asks-for).

## Step 2: Confirm what the link asks for

### Option A: An app link, for an app you have

1. Nothing to confirm. Basecamp opens the app.

### Option B: An app link, for an app you don't have

1. Basecamp asks **Install an app for this?**, and says `<app> can handle this, but it is not installed yet.` It also names the catalogue it would install from.
   - Basecamp may also show `Couldn't Load App`, because it tried to open the app first. Click **OK** to close it.
1. Click **Install**. Basecamp opens **Applications** with the app's **Install App?** dialogue. Check who signed it, then confirm as in [Install and load a module in Basecamp](./install-and-load-module-in-basecamp.md#install-from-the-online-catalogue). To leave it, click **Not now** instead.
1. Once the app is installed, click the link again.

   **Expected result:** Basecamp opens the app.

### Option C: An intent link

An intent link asks an app to do something, such as filling in a payment, and leaves the choice of app to you.

1. Basecamp asks **Use this app?** when one installed app can answer, or **Choose an app** when several can. Pick the app, then click **Open**. Click **Cancel** to drop the request: nothing is sent to any app.
   - If no installed app can answer, but one in a catalogue can, Basecamp asks **Install an app for this?**, as in Option B. After the install, click the link again.

1. Check what the app shows before you confirm anything in it. The details came from the link, and whoever wrote the link chose them.

   **Expected result:** the app opens with the request from the link.

## Troubleshooting

### Nothing happens when I click the link

Your system doesn't know that Basecamp opens `basecamp://` links yet. Start Basecamp once, then click the link again.

On Linux, Basecamp registers itself in `~/.local/share/applications/logos-basecamp.desktop` with the path of the AppImage it was started from. If you moved, renamed or replaced the AppImage since, start the new one once to update the path.

### Basecamp shows `Link could not be opened`

The link is malformed, or no app can answer it. A link to an app that doesn't exist in any of your catalogues ends here, and so does an intent link that no app has published to the web. Basecamp writes the reason to its log. If the link came from a web page, tell the page's owner.

### The link opens a second Basecamp, or the wrong one

Only one Basecamp runs for each data directory, and a link goes to the one already running. On Linux and Windows, the system starts Basecamp for a link without `--user-dir`, so links go to the Basecamp that uses the default data directory, not to one you started with `--user-dir`.

## Next steps

- [Install and load a module in Basecamp](./install-and-load-module-in-basecamp.md)
