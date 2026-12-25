---
title: Install apps from another catalogue in Basecamp
doc_type: procedure
user_type: gui_user
product: core
topics: core
steps_layout: sectioned
authors: kashepavadan
owner: logos
doc_version: 1
slug: install-apps-from-another-catalogue
sidebar_position: 3
---

# Install apps from another catalogue in Basecamp

#### Add a community catalogue to Basecamp, install an app from it, keep it updated, and remove the catalogue when you no longer need it.

:::tip[Version]
This document is accurate for **Testnet v0.4.0**. It describes Logos Basecamp [0.4.2](https://github.com/logos-co/logos-basecamp/releases/tag/0.4.2).
:::

Logos [Basecamp](../get-started/glossary.md#basecamp) lists apps from the official Logos [catalogue](../get-started/glossary.md#catalogue). Anyone can publish their own catalogue, for example a community directory or a starter pack, and you can add it to Basecamp next to the official one. Basecamp calls catalogues **package repositories**.

A catalogue is a `logos-repo.json` file at a public URL. Basecamp can't tell who runs it: its name comes from the file itself, so any catalogue can call itself anything. What Basecamp does check is who signed each package, before you install it.

:::info[Prerequisites]

- [Basecamp installed and running](./install-logos-basecamp.md), version 0.4.1 or later.
- The URL of the catalogue's `logos-repo.json`, from the people who publish it.
:::

## What to expect

- You can add a catalogue in **Settings > Package Repositories** and install an app from it.
- You can check who signed an app before you install it, and choose whether to trust that publisher.
- You can get updates from the catalogue, and remove it again.

## Step 1: Add the catalogue

1. At the bottom of the sidebar, click **Applications**, then click **Manage Repositories** in the toolbar. Basecamp opens **Settings > Package Repositories**.

1. Under **Add a repository**, paste the URL of the catalogue's `logos-repo.json`, then click **Add**. For a catalogue on GitHub, that is the raw file URL:

   ```text
   https://raw.githubusercontent.com/<user>/<repo>/main/logos-repo.json
   ```

   **Expected result:** the catalogue appears in the list under its name, with its URL and description below it. The official catalogue stays in the list, marked **Default**.

   ![A community catalogue added in Package Repositories, below Logos Official](./assets/install-apps-from-another-catalogue/catalogue-added.png)

   - If Basecamp shows `fetch failed: <url> — <reason>` and doesn't add the catalogue, Basecamp couldn't fetch or read the file. Check the URL with the people who publish the catalogue.
   - If Basecamp warns `More than one repository calls itself “<name>”.`, two catalogues in the list use the same name. Both rows get a **Name reused** tag, and Basecamp adds the host to each name, for example **Community Apps (example.com)**. Check the URLs under each to tell them apart before you install anything.

     ![The duplicate-name warning, with both catalogues tagged Name reused](./assets/install-apps-from-another-catalogue/name-reused.png)

## Step 2: Install an app from the catalogue

1. Click **Applications** at the bottom of the sidebar. Each catalogue's apps show in a section under its name, below **Logos Official**.

1. Click the app, then click **Install** in its **Details** panel.

1. Read the **Install App?** dialogue before you confirm. It names the app's version and who signed it and every package that comes with it.
   - **Install**: installs without adding anyone to your trusted publishers. It is the only choice when everything is signed by a publisher you already trust, such as Logos.
   - **Trust & install**: the app is signed by a publisher you don't trust yet. The dialogue shows the publisher's name and key. Clicking it adds the publisher to **Settings > Trusted Publishers**, so later packages they sign install without asking. Check the key with the publisher if you don't know them.
   - **Install anyway**: something in the install isn't signed, or isn't from a publisher you trust. Nobody vouches for an unsigned package.
   - The dialogue blocks the install with `This can't be installed.` when an unsigned app uses the name of a package in the official catalogue.

   ![The Install App? dialogue for an app signed by a publisher you don't trust yet](./assets/install-apps-from-another-catalogue/install-dialog-trust.png)

   **Expected result:** the app's badge shows the download, then **Open** appears in its **Details** panel, and its icon appears in the sidebar.

   ![The Details panel of an installed app, signed by its publisher, with Open and Uninstall](./assets/install-apps-from-another-catalogue/app-installed.png)

## Step 3: Get updates from the catalogue

Basecamp reads every catalogue in the list again when it starts. To check for a new version without restarting:

1. In **Settings > Package Repositories**, click **Refresh**.

   **Expected result:** the page says `Refreshed at <time>.`

   - If a catalogue shows **Unreachable**, Basecamp couldn't fetch it this time, and the error appears in red under it. The page still says `Refreshed at <time>.` Try again later, or check the URL with the people who publish the catalogue.
   - **Reload** in the **Applications** toolbar also fetches every catalogue again.

1. Click **Applications**, then the **Installed** tab. An app with a newer version shows an **UPGRADE** badge. Update it as in [Update installed apps](./install-logos-basecamp.md#update-installed-apps).

   ![An installed app with an UPGRADE badge on the Installed tab](./assets/install-apps-from-another-catalogue/upgrade-badge.png)

## Step 4: Remove the catalogue

1. In **Settings > Package Repositories**, click the trash icon (**Remove**) on the catalogue's row.

   **Expected result:** the catalogue leaves the list, and its apps that you haven't installed leave **Applications**.

   - Apps you installed from it stay installed, under **local** on the **Installed** tab, but get no more updates. To remove one, switch **View** to the list, then click the trash icon on its row.
   - To stop using a catalogue for a while without removing it, turn off the switch on its row instead. The row is tagged **Disabled**, and its installed apps move to **local** without updates until you turn it on again.
   - Removing the **Default** catalogue asks first: without it, Basecamp gets no apps or updates from Logos.

## Next steps

- [Publish your app in your own catalogue](../core/build-modules/publish-app-in-your-own-catalogue.md)
