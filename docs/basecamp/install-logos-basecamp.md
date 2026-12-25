---
title: Install Logos Basecamp
doc_type: procedure
user_type: gui_user
product: core
topics: core
steps_layout: flat
authors: iurimatias, cheny0
owner: logos
doc_version: 1
slug: install-logos-basecamp
sidebar_position: 1
---

import YouTube from '@site/src/components/YouTube';

# Install Logos Basecamp

#### Get Logos Basecamp running on your desktop.

:::tip[Version]
This document is accurate for **Testnet v0.4.0**.
:::

Logos [Basecamp](../get-started/glossary.md#basecamp) is a local-first launcher for peer-to-peer apps built on Logos. You can discover, install, and run Logos [modules](../get-started/glossary.md#module) and [apps](../get-started/glossary.md#app) using its graphical interface as an alternative to the command line.

You can install Logos Basecamp in two ways:

| Method | When to use it | Tooling required |
|:--|:--|:--|
| [Prebuilt release (AppImage, macOS disk image or Windows installer)](#install-from-a-prebuilt-release) | End users | None |
| [Build from source with Nix](#build-and-run-logos-basecamp-from-source) | Contributors, custom builds, unsupported platforms | Nix with flakes enabled |

:::info[Prerequisites]

- A supported OS:
    - Linux x86_64 or aarch64 with glibc 2.39 or later, such as Ubuntu 24.04 or later
    - macOS 14 or later on Apple silicon
    - Windows 10 or 11 x86_64 (native installer; see the "Apps available on Windows" note under [Windows](#windows))
    - WSL2 with Ubuntu 24.04 or later on Windows 11 (or Windows 10 21H2+ with WSLg for GUI support) is also supported
- 4 GB RAM minimum (8 GB recommended) and ~2 GB free disk space.
- For the source build only: **Nix** with flakes enabled.
    - Install from [nixos.org](https://nixos.org/download.html), then enable flakes:

    ```bash
    mkdir -p ~/.config/nix
    echo 'experimental-features = nix-command flakes' >> ~/.config/nix/nix.conf
    ```
:::

## Install from a prebuilt release

Follow the steps below to download Basecamp from the [latest release page](https://github.com/logos-co/logos-basecamp/releases/latest), check it, and launch it. Navigate to the subsection that matches your OS.

### Linux or WSL

1. From the [latest release page](https://github.com/logos-co/logos-basecamp/releases/latest), download the checksum file, `LogosBasecamp-Desktop-v<version>-<commit>.sha256`, and the AppImage for your processor:

    - `LogosBasecamp-Desktop-v<version>-<commit>-x86_64.AppImage` for Intel and AMD
    - `LogosBasecamp-Desktop-v<version>-<commit>-aarch64.AppImage` for ARM

    For example, release 0.4.2 ships `LogosBasecamp-Desktop-v0.4.2-12e350-x86_64.AppImage` and `LogosBasecamp-Desktop-v0.4.2-12e350.sha256`.

1. In the folder that holds both files, check the download against the checksum file:

    ```bash
    sha256sum -c LogosBasecamp-Desktop-*.sha256 --ignore-missing
    ```

    It prints the file name followed by `OK`.

1. Grant execute permission to the AppImage and launch it:

    ```bash
    chmod +x LogosBasecamp-Desktop-*.AppImage
    ./LogosBasecamp-Desktop-v<version>-<commit>-x86_64.AppImage  # or the -aarch64.AppImage on ARM
    ```

    - Each time it starts, Basecamp adds itself to your desktop's app menu as **Logos Basecamp** and registers itself to open `basecamp://` links. Both point at the AppImage located where you first ran it, so make sure to put the file where you want it to remain, such as `~/Applications`, before running it. If you move it later, the menu entry will stop working until you run the moved file once.
    - The AppImage mounts itself with FUSE 3 and uses the graphics and font libraries of your system. A desktop install of Ubuntu 24.04 already has them. On a minimal install, such as WSL or a server image, install them first:

        ```bash
        sudo apt-get install -y fuse3 libegl1 libglx0 libopengl0 libvulkan1 libx11-xcb1 libfontconfig1 libharfbuzz0b
        ```

### macOS

1. From the [latest release page](https://github.com/logos-co/logos-basecamp/releases/latest), download the disk image, `LogosBasecamp-Desktop-v<version>-<commit>-aarch64.dmg`, and the checksum file, `LogosBasecamp-Desktop-v<version>-<commit>.sha256`.

1. In the folder that holds both files, check the download against the checksum file:

    ```bash
    shasum -a 256 -c LogosBasecamp-Desktop-*.sha256 --ignore-missing
    ```

    It prints the file name followed by `OK`.

1. Open the `.dmg` file and drag `LogosBasecamp.app` into the `Applications` folder.

1. Launch **LogosBasecamp** from the `Applications` folder, from Launchpad (the **Apps** view on macOS 26), or by searching for it with Spotlight. The app is signed and notarised by Apple, so macOS only asks you to confirm that you want to open an app downloaded from the internet.

### Windows

1. From the [latest release page](https://github.com/logos-co/logos-basecamp/releases/latest), download the file ending in `-x86_64-setup.exe`, for example `logos-basecamp-0.4.2-x86_64-setup.exe`.

    :::note
    Microsoft Edge may hold the installer back with a warning that it `isn't commonly downloaded`, followed by a Microsoft Defender SmartScreen prompt that names an unknown publisher and offers **Delete** as its main button. The installer is not code-signed yet. To keep it, open the **...** menu on the download, click **Keep**, then click the arrow next to **Delete** and choose **Keep anyway**.
    :::

1. Check the download against the checksum in the release notes:
    1. Open PowerShell in the folder that holds the installer: on Windows 11, right-click an empty area of the folder in File Explorer and choose **Open in Terminal**. File Explorer hides the `.exe` ending by default, so the file shows as `logos-basecamp-<version>-x86_64-setup`.
    1. Run:

        ```powershell
        Get-FileHash .\logos-basecamp-*-x86_64-setup.exe
        ```

    1. Compare its `Hash` with the value listed for the installer at the end of the release notes, ignoring letter case. The `.sha256` file covers only the macOS and Linux downloads.

1. Run the downloaded `logos-basecamp-<version>-x86_64-setup.exe`. It doesn't require administrator rights.
    - The installer is not code-signed yet, so Microsoft Defender SmartScreen may show **Windows protected your PC**. Click **More info**, then **Run anyway**.
    - Choose **Install (recommended)** to install for your user under `%LOCALAPPDATA%\Programs\Logos Basecamp`, with a Start menu entry, an optional desktop shortcut, and an uninstaller in **Settings > Apps**. Choose **Portable (extract only)** to only extract the files to a folder of your choice.

1. Launch **Logos Basecamp** from the Start menu, or run `bin\LogosBasecamp.exe` from the portable folder.
    - The first start can take a few minutes before any window appears, and the window may then open behind other windows. Nothing is shown in the meantime. Later starts take seconds.

:::note[Apps available on Windows]

Not every module in the catalogue has a Windows build yet. Of the apps covered in these docs, only **Storage** runs on native Windows: the `storage_ui` [package](../get-started/glossary.md#package), with the `storage_module` module that comes with Basecamp. See [Run a Storage Node from Basecamp](../storage/get-started/run-storage-node-from-basecamp.md).

The other apps, such as Chat, the blockchain node, or the LEZ wallet, have no Windows build of the app or of a module it needs, such as `delivery_module`. Run the Linux AppImage under WSL2 for them.

:::

When Basecamp starts for the first time, continue with [Set up Basecamp on first launch](#set-up-basecamp-on-first-launch).

## Build and run Logos Basecamp from source

1. Clone the repository and enter it:

    ```bash
    git clone https://github.com/logos-co/logos-basecamp.git
    cd logos-basecamp
    ```

1. Build Basecamp with Nix flake:

    ```bash
    nix build '.#bin-appimage'
    ```

1. Run the resulting binary:

    ```bash
    ./result/logos-basecamp.AppImage
    ```

## Set up Basecamp on first launch

The first time it starts, Basecamp asks where to download apps from: GitHub, the [Logos Storage](../get-started/glossary.md#logos-storage) network through a Storage node on your computer, or both. If you used an earlier release of Basecamp, it skips this screen and keeps your download source.

1. On the **Welcome to Basecamp** screen, click **Let's go**. Basecamp downloads apps from both GitHub and Logos Storage.

    - To choose for yourself, click **Advanced setup** instead. **GitHub** and **Logos Storage** both start ticked, so clear the one you don't want. With **Logos Storage** ticked, click **Continue**, wait until the page reads `Logos Storage is running`, then click **Start Basecamp**. With **GitHub** alone, click **Start Basecamp**.
    - Keep **GitHub** ticked. Most current app releases in the official catalogue are published on GitHub only, so with Logos Storage alone Basecamp can't install them. You can change the download source later in **Settings > Package Repositories**.

    - On Windows, Windows Security may then ask whether `logos_host` (Publisher: Unknown) may use public and private networks. `logos_host` is the process that Basecamp runs its modules in. Choosing **Cancel** doesn't stop Basecamp from starting.

    **Expected result:** the Basecamp home screen shows **Discover Applications** and **Manage Packages**.

## Upgrade Basecamp

Basecamp doesn't tell you when a new release is out, so check the [latest release page](https://github.com/logos-co/logos-basecamp/releases/latest) for a version newer than the one you run. After an update, your profile carries over to the new version, including installed apps and settings, and Basecamp opens straight to the home screen.

1. Quit Basecamp. Closing the window only hides Basecamp, and while it runs hidden, starting the new version brings the old one forward instead, and the Windows installer stops with `Logos Basecamp is still running`.
    - On Linux and Windows, right-click the Basecamp icon in the system tray and choose **Quit**. On Windows, the icon may be under the arrow that shows hidden icons.
    - On macOS, click the Basecamp icon in the menu bar and choose **Quit**, or press Cmd+Q while the Basecamp window is in front.

1. Download the new release and check it against its checksum, as in the first two steps for your OS in [Install from a prebuilt release](#install-from-a-prebuilt-release).

1. Replace the old version, depending on your OS:
    - On Linux and WSL, the AppImage file name of each release includes its version and commit. Move the new AppImage to the folder that holds the old one, delete the old one, and run `chmod +x` on the new one, since a download never keeps execute permission. Then start it. Starting it points the app menu entry at the new file.
    - On macOS, open the new `.dmg` and drag `LogosBasecamp.app` into `Applications`. When Finder asks, choose **Replace**. Finder may then ask for your Mac account password to remove the old copy, for example when it has read-only files; **Cancel** leaves the old version in place.
    - On Windows, run the new `logos-basecamp-<version>-x86_64-setup.exe` and choose **Install (recommended)**. It upgrades the installed copy in place.

    **Expected result:** Basecamp opens to its home screen with your apps still installed.

## Update installed apps

Basecamp doesn't tell you when an app you installed has a new version: the home screen and the sidebar show nothing. **Applications** shows it instead.

1. At the bottom of the sidebar, click **Applications**, then click the **Installed** tab.

    - An app with a newer version in its catalogue shows an **UPGRADE** badge.
    - If the list shows no catalogue apps yet, the catalogue is still loading. Click **Reload** in the toolbar.

1. Click the app, then click **Upgrade** in its **Details** panel. When only the app itself changes, the panel names the versions, for example `Token Lists will be upgraded from 0.2.0 to 0.2.1.`

1. In the **Upgrade App?** dialogue, check who signed the new version and what else it upgrades, then click **Upgrade**.

    - If the app is open, the dialogue lists the modules that the upgrade unloads. Upgrading the Blockchain app, for example, stops its node until you open the app again.
    - The button reads **Upgrade anyway** when something in the upgrade isn't from a publisher you trust.

    **Expected result:** the badge shows the download, then goes away, and **Open** starts the new version.

To update a module that isn't an app, such as `delivery_module`, use **Package Manager** at the bottom of the sidebar: a package with a newer version reads `Status: Upgrade Available` in its **Details**, and its row offers **UPGRADE**.

## Troubleshooting Basecamp

### The Windows installer reports `Logos Basecamp is still running`
Basecamp is still running in the system tray: closing its window only hides it. Right-click the Basecamp icon in the tray (it may be under the arrow that shows hidden icons), choose **Quit**, then run the installer again. Nothing was changed by the aborted run.

### Basecamp in the Linux app menu doesn't start
The app menu entry points at the AppImage where you last ran it from. If the file has since been moved, renamed or deleted, run the AppImage once from its current location to point the entry at it again.

### Experimental Nix feature 'nix-command' when building the AppImage
The following error might appear while building the AppImage:

```text
error: experimental Nix feature 'nix-command' is disabled; add '--extra-experimental-features nix-command' to enable it
```

in which case the command should be changed to enable flakes:

```bash
nix build --extra-experimental-features 'nix-command flakes' '.#bin-appimage'
```

### The AppImage reports `Cannot mount AppImage, please check your FUSE setup`
The AppImage mounts itself with FUSE 3. When the system has no `fusermount3` binary, it prints `No suitable fusermount binary found on the $PATH` followed by this message. Install FUSE 3:

```bash
sudo apt-get install -y fuse3
```

Where FUSE isn't available at all, for example in a container, run the AppImage with `--appimage-extract-and-run` instead. It unpacks itself into a temporary folder every time it starts.

### The AppImage reports ``version `GLIBC_2.38' not found``
The Linux release needs glibc 2.39 or later and a matching C++ runtime, as in Ubuntu 24.04 or later. On an older distribution, such as Ubuntu 22.04, the AppImage stops with this error, followed by similar ones for `GLIBCXX_3.4.32` and `CXXABI_1.3.15`. Upgrade to a supported distribution to run Basecamp.

### I see an `error while loading shared libraries` error when trying to launch the AppImage on Linux?
The AppImage relies on a few graphics and font libraries from your system. On a minimal Ubuntu install, such as WSL or a server image, some of them may be missing, for example `libEGL.so.1`, `libGLX.so.0`, `libOpenGL.so.0`, `libvulkan.so.1`, or `libharfbuzz.so.0`. Install them with:

```bash
sudo apt-get install -y libegl1 libglx0 libopengl0 libvulkan1 libx11-xcb1 libfontconfig1 libharfbuzz0b
```

## Next steps

- [Install and load a module in Basecamp](./install-and-load-module-in-basecamp.md)
- [Set up a Keycard as your signer in Basecamp](./set-up-keycard-as-signer.md)
- [Install apps from another catalogue in Basecamp](./install-apps-from-another-catalogue.md)
- [Run a Blockchain node from Basecamp](../blockchain/get-started/run-blockchain-node-from-basecamp.md)
- [Run the LEZ App and initiate native token transfers](../lez/get-started/run-lez-app-initiate-native-token-transfers.md)
- [Register an RLN membership from Basecamp](../messaging/rln/register-rln-membership-from-basecamp.md)
- [Send 1:1 messages with the Logos Chat app](../messaging/get-started/send-1-1-messages-logos-chat.md)
- [Send group messages with the Logos Chat app](../messaging/get-started/send-group-messages-logos-chat.md)
- [Run a Storage Node from Basecamp](../storage/get-started/run-storage-node-from-basecamp.md)
- [Publish your app in your own catalogue](../core/build-modules/publish-app-in-your-own-catalogue.md)
