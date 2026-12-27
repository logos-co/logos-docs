---
title: Install and load a module in Basecamp
doc_type: procedure
user_type: gui_user
product: core
topics: core
steps_layout: sectioned
authors: iurimatias, cheny0
owner: logos
doc_version: 1
slug: install-and-load-module-in-basecamp
sidebar_position: 2
---

import YouTube from '@site/src/components/YouTube';

# Install and load a module in Basecamp

#### Access features and functionalities through modules in Logos Basecamp.

:::tip[Version]
This document is accurate for **Testnet v0.4.0**.
:::

In Logos [Basecamp](../get-started/glossary.md#basecamp), you can install and load modules that provide features like chat, storage, or wallets from the online [catalogue](../get-started/glossary.md#catalogue) or local `.lgx` files.

There are two types of modules in Logos Basecamp. [Core modules](../get-started/glossary.md#core-module) are the headless background services that provide capabilities like messaging or storage, while [UI modules](../get-started/glossary.md#ui-module) are the visual front-ends users interact with. Both kinds of modules are packaged and distributed as [packages](../get-started/glossary.md#package).

:::info[Prerequisites]

- [Basecamp installed and running](./install-logos-basecamp.md), version [0.4.0](https://github.com/logos-co/logos-basecamp/releases/tag/0.4.0) or later.
- Internet access for online catalogue install.
- [An `.lgx` file](../core/reference/lgx-package-format-and-bundling-reference.md) for local install. Make sure that the archive contains a variant matching your platform.
:::

## What to expect

- You can install a [module](../get-started/glossary.md#module) from the online catalogue or from a local `.lgx` file.
- You can choose where Basecamp downloads packages from: the [Logos Storage](../get-started/glossary.md#logos-storage) network, GitHub, or both.
- You can load or unload a module from **Settings**: core modules under **Module Inspector**, UI modules under **Apps Inspector**.
- You can read a loaded module's status, CPU, and memory in **Settings > Module Inspector**. **Apps Inspector** shows a UI module's status and version, without live resource usage.

:::tip
An introduction to modules in Logos Basecamp is available in video form:
<YouTube id="yZ_93uAAY9A" title="Understanding .lgx modules on Logos Basecamp" />
:::

## Step 1: Install the module package

When installing a module, Logos Basecamp extracts the variant for your platform into your user modules directory (core modules) or user plugins directory (UI modules).

### Install from the online catalogue

1. At the bottom of the sidebar, click **Package Manager**.
1. Browse and locate the module you want. Use the **Categories** and **Types** filters or the search box. The **Type** column shows `core` for core modules and `ui_qml` for UI modules. Click a row to open its **Details** panel on the right. To install an older version, select it in the row's **Available** column first.
1. Click **INSTALL** on the module's row. An **Install Package?** dialogue opens, says who signed the package, and lists any dependency changes. Click **Install** to confirm.

    :::note
    Current packages in the official catalogue are signed by Logos, which a new Basecamp profile trusts, so the button reads **Install**. When something in the list isn't from a publisher you trust, the dialogue warns `Not everything here is from a publisher you trust.` and the button reads **Install anyway**. When a package is signed by a publisher you don't trust yet, the dialogue also offers **Trust & install**, which adds that publisher to **Settings > Trusted Publishers**. While other packages in the list still aren't from a publisher you trust, that button reads **Trust & install anyway**.
    :::

1. Wait until the row's **Action** column reads `INSTALLED`. Core modules then appear in **Settings > Module Inspector**. UI modules appear in the sidebar and in **Settings > Apps Inspector**.

:::tip
To browse and install apps rather than individual packages, click **Applications** at the bottom of the sidebar. Click an app, then click **Install** in its **Details** panel.
:::

### How Basecamp downloads a package

Basecamp ships with the `storage_module` module, which runs a Logos Storage node. A catalogue can publish a package version on Logos Storage with a `logos:` address, as well as over HTTPS. The official catalogue publishes its HTTPS downloads on GitHub, and most of its current releases have no `logos:` address yet.

- When a package with the desired version is available on the Logos Storage network and the Storage node is running, Basecamp downloads the package from Logos Storage.
- When the Storage node is stopped, `storage_module` is not loaded, or the node is on another network than the catalogue, Basecamp downloads the package from the HTTPS URL.
- If the Logos Storage download takes too long, Basecamp stops it and downloads the package from the HTTPS URL.

The **Source** column of **Package Manager** shows where a package comes from. For a package that is not installed, it shows an icon for each source from which the package is available for download. For an installed package, it shows the source it was downloaded from. Hover over an icon to see the name of the package source.

![The Source column in Package Manager](./assets/install-and-load-a-module-in-logos-basecamp/package-manager-source.png)

### Choose the download source

1. At the bottom of the sidebar, click **Settings** ![](./assets/install-and-load-a-module-in-logos-basecamp/settings-icon.png), then click **Package Repositories**.
1. Under **Download source**, pick one value:
    - **GitHub and Logos Storage**: Logos Storage when possible, the HTTPS URL otherwise. This is the default.
    - **Logos Storage only**: only Logos Storage.
    - **GitHub only**: only the HTTPS URL.

    ![The Download source selector in Package Repositories](./assets/install-and-load-a-module-in-logos-basecamp/download-source.png)

If the selected source cannot serve the version picked in a row, the row's **Action** column reads `NOT AVAILABLE` and you cannot install it. A package that the source cannot serve in any version is left out of **Package Manager**, unless you click the filter icon in the toolbar and tick **Show unavailable**. With **Logos Storage only**, this applies to most current releases in the official catalogue.

### Install from a local `.lgx` file

1. At the bottom of the sidebar, click **Package Manager**.
1. Click **Install Local Package**.
1. Select the `.lgx` file, click **Open**, then click **Install anyway** in the **Install Package?** dialogue. The button has this label for a package that isn't signed by a publisher you trust, such as one you built yourself.
1. Core modules appear in **Settings > Module Inspector**. UI modules appear in the sidebar and in **Settings > Apps Inspector**.

## Step 2: Load the module

Loading a module turns an installed module into a running service you can actually use. Each loaded Logos module runs in its own `logos_host` process, so memory usage increases with the number of loaded modules.

1. At the bottom of the sidebar, click **Settings** ![](./assets/install-and-load-a-module-in-logos-basecamp/settings-icon.png), then click **Module Inspector**, or **Apps Inspector** for a UI module.
1. Find the module in the list. Its **Status** column reads `NOT LOADED`.
1. Click **Load** next to the module. The status changes to `LOADED` and the **CPU** and **Memory** columns start reporting.

To open a UI module, click its icon in the sidebar.

:::info
You can click **Unload** in **Settings > Module Inspector** or close the tab of a module to unload it. Unloading stops the module's host process but not its dependencies, which may still be in use by other modules or UI Apps. If loaded modules depend on the one you unload, the **Unload Dependent Modules?** dialogue lists them, and **Unload All** stops them too. The modules that Basecamp itself runs on, such as `package_manager`, can't be unloaded.
:::

## Troubleshooting

### The installed module doesn't appear in Module Inspector or Apps Inspector

Confirm the module actually installed: check its status in **Package Manager**.

- If installing from the online catalogue: if a package's row shows `NOT AVAILABLE` instead of **INSTALL**, or the package isn't listed until you tick **Show unavailable** in the filter menu, it has no build for your platform, build type (dev, portable, or release), or architecture, or the [download source](#choose-the-download-source) you selected cannot serve it.
- If installing from a local `.lgx` file: Basecamp reports an error if the archive has no variant for your platform.

Either way, confirm the archive includes a variant matching your platform before reinstalling. If the package shows as installed in Package Manager but still doesn't appear in the relevant inspector, its manifest `type` may not match where you're looking—core modules only appear in Module Inspector, and UI modules (`ui_qml`) only appear in Apps Inspector.

### A package downloads over HTTPS instead of Logos Storage

Basecamp uses Logos Storage only when the Logos Storage node can serve the package.

1. In **Package Manager**, check that the package's **Source** column shows the Logos Storage icon, labelled `Storage` when you hover over it. A version that has no `logos:` address, as most current releases in the official catalogue don't, always downloads over HTTPS.
1. Open **Settings > Package Repositories** and check that **Download source** is not **GitHub only**.
1. Open **Settings > Module Inspector** and check that **Storage Module** (`storage_module`) reads `LOADED`. If it doesn't, click **Load**.

    ![Storage Module loaded in Module Inspector](./assets/install-and-load-a-module-in-logos-basecamp/module-inspector-storage.png)

1. If you installed the **Storage** app, open it and check that the node is running. A package download will not begin if your Storage node is stopped.

### A QML-based UI App cannot reach the network

By design, QML UI Apps run inside a sandboxed QML engine with a deny-all QNetworkAccessManager and a URL interceptor that whitelists only the app's own directory. To make network calls, route them through a Logos Module, which runs in its own unsandboxed process. Give the app a backend module (`"backend": "module"` in `metadata.json`) that makes those calls, as in [Build a Logos C++ UI module](../core/build-modules/build-a-logos-cpp-ui-module.md). Basecamp 0.4 still accepts `logos.callModule("<module>", "<method>", [args])` from QML, but logs that this access is deprecated and will be removed in its next breaking release.
