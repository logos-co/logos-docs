---
title: Run a Storage Node from Basecamp
doc_type: procedure
user_type: gui_user
product: storage
topics: storage
steps_layout: sectioned
authors: gmega, kashepavadan, arnaud
owner: logos
doc_version: 1
slug: run-storage-node-from-basecamp
sidebar_position: 1
---

# Run a Storage Node from Basecamp

#### Get started sharing and downloading files on the Logos Storage network.

:::tip[Version]
This document is accurate for **Testnet v0.4.0**.
:::

The [Logos Storage](../../get-started/glossary.md#logos-storage) app is a file-sharing application built on top of the [Logos Storage Module](https://github.com/logos-co/logos-storage-module). This guide covers running the application through Logos [Basecamp](../../get-started/glossary.md#basecamp), configuring your node through the onboarding wizard, and using the app to share, download, and delete files. It is intended for node operators running the application on Linux, macOS, or Windows through Basecamp.

:::info[Prerequisites]

- A supported OS:
    - Linux
    - Mac OS (should work, but not tested)
    - Windows 10 or 11 x86_64. The commands in this guide use POSIX shell syntax, so run them in Git Bash (part of [Git for Windows](https://git-scm.com/download/win)).
- [Logos Basecamp](../../basecamp/install-logos-basecamp.md) version [0.4.0](https://github.com/logos-co/logos-basecamp/releases/tag/0.4.0) or later, installed and running.
:::

## What to expect

- You can run the Logos Storage app on Basecamp.
- You can configure your node through the onboarding wizard, in guided or advanced mode, and reach a running node.
- You can share files with other nodes and download files shared by others using a Content Identifier ([CID](../../get-started/glossary.md#cid)).
- You can fetch a manifest and download its content privately over Mix, and stop and restart the node without losing your files.
- You can share a file under a name and download a file from a name key.

## Step 1: Run the application

:::tip[Quick install]
If you've opened Basecamp at least once, open [`basecamp://app/storage_ui`](basecamp://app/storage_ui) to go straight to the install. Your browser may ask to open Basecamp, then Basecamp asks **Install an app for this?**. Click **Install**, and Basecamp opens the **Install App?** dialogue for Storage at its newest version. Basecamp also shows `Couldn't Load App`, because Storage isn't installed yet: click **OK** to close it.

After the installation is complete, open the link again to launch Storage, then proceed to [Step 2](#step-2-configure-your-node-through-onboarding).
:::

1. In the left bar of Basecamp, select **Package Manager**.
1. Select `Storage` in `Categories`, then click **INSTALL** in the **Storage** row.
1. In the **Install Package?** dialogue, click **Install anyway**. Basecamp already comes with the `storage_module` [module](../../get-started/glossary.md#module) the app needs, so the dialogue lists no other packages.
1. Wait until the **Action** column of the **Storage** row reads **INSTALLED**. A new **Storage** icon appears in the left bar.
1. In the left bar, select the **Storage** icon to launch the Logos Storage app.

## Step 2: Configure your node through onboarding

On first launch, the [app](../../get-started/glossary.md#app) opens the onboarding wizard and asks how you want to set up your node: **Guided** or **Advanced**.

The Guided option will use the default configuration and start the node automatically.
The Advanced option allows you to edit the configuration before starting the node.

This guide follows the `Guided` setup.

1. Select **Guided** and click **Continue**.

   ![Onboarding](../assets/set-up-and-use-logos-storage-ui/storage-ui-onboarding.png)

1. On the **Select Drives** step, choose the folder where downloaded files will be saved, then click **Continue**.

   ![Select Drives step with the downloads folder field](../assets/set-up-and-use-logos-storage-ui/storage-ui-select-drives.png)

1. Wait for the dashboard to open and the node status icon to be green.

   ![Storage app dashboard with the node running](../assets/set-up-and-use-logos-storage-ui/storage-ui-dashboard.png)

   A red status dot means the node is not running.

   When you start the node, you will see a status `Unknown` with a grey dot blinking. This is the NAT status check, updated every minute.
   A grey dot means the reachability check has not been performed yet.
   A green dot means the node is reachable from the network and can upload and download content.
   An orange dot means the node is not reachable from the network but falls back to the relay network. The node can still upload and download content using a relay with other peers. The speed might be reduced unless both peers were able to create a direct connection (hole punching).

   See [Connectivity](../concepts/connectivity.md).

1. Clicking on the help icon on the right of the NAT status will give you more information about the node's reachability.

   ![NAT status](../assets/set-up-and-use-logos-storage-ui/storage-ui-nat.png)

### Configuration

After onboarding, the settings are saved to a file whose location depends on the OS:

| OS    | Path                                                |
|:------|:-----------------------------------------------------|
| Linux | `~/.config/Logos/LogosBasecamp.conf`                  |
| macOS | `~/Library/Preferences/com.logos.LogosBasecamp.plist` |

## Step 3: Share a file

1. In the **Upload** panel, click **browse**. A file selector opens.

1. Select the file you want to share and click **Open**. The file is uploaded to your node and sharing begins automatically.

1. When the upload completes, the file appears in the **Manifests** list at the bottom of the UI, with its CID, filename, mimetype, and size.

   ![Dashboard after an upload, with the file listed in the Manifests panel](../assets/set-up-and-use-logos-storage-ui/storage-ui-uploaded.png)

1. Click the copy icon next to the CID. Share this string with others so they can download the file.

## Step 4: Download a file

The manifest is the representation of a file on the network: it carries the metadata (filename, size, mimetype). To download a file, you first fetch its manifest by CID, then download the content itself.

1. Paste the file's CID into the **Fetch Manifest** panel and click **Fetch**. The manifest downloads from the network and an entry appears in the **Manifests** list.

1. In the manifest entry's **Actions** column, click the download icon.

1. Watch the download widget at the top: it shows progress in real time and reports **Complete** when the file has been written to the downloads folder you chose during onboarding.

   ![Dashboard after a download, with the download widget reporting Complete](../assets/set-up-and-use-logos-storage-ui/storage-ui-downloaded.png)

:::info
No CID at hand? Try downloading a public file: fetch `zDvZRwzkzrrYB6sS1rRpRLt4gBhc1pWoyTSjkfszfmj1seaYYLCZ`, the [Farewell to Westphalia book](https://logos.co/farewell-to-westphalia). It is available on the network the default configuration connects to.
:::

When the file is downloaded, the download icon turns orange. This means the file is in your downloads folder.

## Step 5: Fetch and download privately with Mix

A private fetch or download goes over the Logos mix network. This makes it much harder to trace back to you. See [Mix](../concepts/mix.md) for how it works.

1. To fetch a manifest privately, turn on the `Private` switch in the `Fetch Manifest` panel, then click `Fetch`.

1. To download a file privately, click the lock icon in the manifest entry's `Actions` column. The icon turns orange. A private download is not advertised to the network.

   ![Private switch and lock icon turned on](../assets/set-up-and-use-logos-storage-ui/storage-ui-private.png)

- By default, fetches and downloads are not private.
- After a private fetch, the lock icon is already on. Click it to download directly.
- Private transfers are slower.

:::warning

When using `nat:auto`, the node first needs to get a reachability status, `Reachable` or `Unreachable`, before it can make DHT queries. See [Connectivity](../concepts/connectivity.md) for details.

:::

## Step 6: Settings

In the top right section, the settings icon on the right of **Manage node** opens the settings popup.

![Settings 1](../assets/set-up-and-use-logos-storage-ui/storage-ui-settings-1.png)

![Settings 2](../assets/set-up-and-use-logos-storage-ui/storage-ui-settings-2.png)

The default configuration should be suitable for most users.

Some settings cannot be updated, such as the `Data directory`.
Most of the editable settings will require a node restart to take effect. You should see a message indicating that on the bottom right:

> `Unsaved changes — the node must restart to apply them.`

After you click `Save`, the message changes to:

> `Saved. Restart the node to apply and save to disk.`

The new configuration is saved to disk only when the node restarts. Close the settings and click `Stop` then `Start` to restart the node.

:::info
The active configuration is saved to `config.json` in the Storage module's folder in your Basecamp profile, where `<id>` is the ID of the module instance:

- Linux: `~/.local/share/Logos/LogosBasecamp/module_data/storage_module/<id>/config.json`
- macOS: `~/Library/Application Support/Logos/LogosBasecamp/module_data/storage_module/<id>/config.json`
- Windows: `%APPDATA%\Logos\LogosBasecamp\module_data\storage_module\<id>\config.json`

If you started Basecamp with `--user-dir <path>`, the folder is under that path instead. Earlier releases of the Storage module saved the configuration to `~/.logos_storage/config.json`; the current module moves it into the profile the first time it starts.

This file should not be edited manually. The settings UI should be used to change the configuration instead. If your configuration is messed up, you can delete this file and restart the node to reset it to the default configuration.
:::

## Step 7: Debug

A debug popup is available on the top right section, next to the settings icon. You can also display it using the `Ctrl+D` keyboard shortcut.

![Debug](../assets/set-up-and-use-logos-storage-ui/storage-ui-debug.png)

While it seems to be oriented toward advanced users, it can be useful to check the node's reachability status and if the relay is running.

## Step 8: Manage the node lifecycle

1. To stop the node, click **Stop** in the **Node** panel. The status indicator turns red, the node reports **Stopped**, and peer connections drop.

1. Click **Start** to start the node again. The status goes back to the reachability check (**Unknown**, then **Reachable** or **Not reachable**) and peers reconnect.

   - Your files survive the restart: the node persists its data in the configured `data-dir`, so previously uploaded files reappear in the **Manifests** list.

1. To stop sharing a file, click the trash icon in the manifest entry's **Actions** column. The file leaves the list and the **Storage** panel returns to **0 B Utilised**: the blocks are actually removed from disk.

   - `.lgx` files have no trash icon: they are module [packages](../../get-started/glossary.md#package) downloaded from the Logos Package Manager in Basecamp.

## Step 9: Share a file under a name

A CID changes when the file changes. A name gives you a name key that stays the same: you share it once, and you can point it to another file later. See [Naming](../concepts/naming.md).

### Publish a name

1. Upload the file you want to share, as in [Step 3](#step-3-share-a-file). This guide uses `catalogue-v1.txt`.

1. In the file's **Actions** column, click the globe icon. The app opens the **Names** tab and the **Publish under a name** popup, with the file already picked.

1. Type a label, for example `catalogue`, and click **Publish**.

   ![Publish under a name popup with the label catalogue and the file picked](../assets/set-up-and-use-logos-storage-ui/storage-ui-name-create.png)

1. Wait for the **Names** tab to list the name. It shows the label, the **Name key** and the file the name points to.

   ![Names tab with the name catalogue and its name key](../assets/set-up-and-use-logos-storage-ui/storage-ui-name-published.png)

1. In the name's **Actions** column, click the copy icon to copy the name key. Share this string with others so they can download the file.

In the **Manifests** tab, the globe icon of a named file turns orange, and the label appears after the filename.

![Manifests tab with the label catalogue after the filename](../assets/set-up-and-use-logos-storage-ui/storage-ui-name-in-table.png)

### Point the name to another file

1. Upload the new version of the file, as in [Step 3](#step-3-share-a-file). This guide uses `catalogue-v2.txt`.

1. Click the globe icon of the new file, then click the name under **Or use one of your names:**. You can also click the **Change dataset** icon of the name in the **Names** tab.

1. Click **Move**. The name points to the new file, and the name key stays the same.

   ![Popup that moves catalogue to catalogue-v2.txt](../assets/set-up-and-use-logos-storage-ui/storage-ui-name-move.png)

### Download a file from a name key

1. Paste the name key into the **Fetch Manifest** panel and click **Fetch**. This field takes a CID or a name key.

   ![Name key pasted in the Fetch Manifest panel](../assets/set-up-and-use-logos-storage-ui/storage-ui-name-fetch.png)

1. Wait for the manifest to appear in the **Manifests** list. While the app looks up the name, the list shows a `Resolving name...` entry.

1. Download the file as in [Step 4](#step-4-download-a-file).

### Stop publishing a name

In the **Names** tab, click the `Unpublish` icon of the name. Your node stops advertising the name. Other nodes can still find it for up to 8 hours.

When you delete a file that has a name, the app stops publishing the name too.

:::warning
Your node must run for the name to stay online. If your node is offline for more than 8 hours, the name key doesn't resolve until your node starts again.
:::

## Troubleshooting Logos Storage

Connectivity problems (no peers, unreachable node, downloads timing out) are covered in the [Troubleshooting](troubleshooting.md) and [Connectivity](../concepts/connectivity.md) pages.
