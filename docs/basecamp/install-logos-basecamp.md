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
| [Prebuilt release (AppImage, macOS app or Windows installer)](#install-from-a-prebuilt-release) | End users | None |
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

1. From the [latest release page](https://github.com/logos-co/logos-basecamp/releases/latest), download `SHA256SUMS.txt` and the AppImage for your processor:

    - `logos-basecamp-x86_64.AppImage` for Intel and AMD
    - `logos-basecamp-aarch64.AppImage` for ARM

1. In the folder that holds both files, check the download against `SHA256SUMS.txt`:

    ```bash
    sha256sum -c SHA256SUMS.txt --ignore-missing
    ```

    It prints the file name followed by `OK`.

1. Grant execute permission to the AppImage and launch it:

    ```bash
    chmod +x logos-basecamp-*.AppImage
    ./logos-basecamp-x86_64.AppImage  # or ./logos-basecamp-aarch64.AppImage
    ```

    - Each time it starts, Basecamp adds itself to your desktop's app menu as **Logos Basecamp** and registers itself to open `basecamp://` links. Both point at the AppImage located where you first ran it, so make sure to put the file where you want it to remain, such as `~/Applications`, before running it. If you move it later, the menu entry will stop working until you run the moved file once.
    - The AppImage mounts itself with FUSE 3 and uses the graphics and font libraries of your system. A desktop install of Ubuntu 24.04 already has them. On a minimal install, such as WSL or a server image, install them first:

        ```bash
        sudo apt-get install -y fuse3 libegl1 libglx0 libopengl0 libvulkan1 libx11-xcb1 libfontconfig1 libharfbuzz0b
        ```

### macOS

1. From the [latest release page](https://github.com/logos-co/logos-basecamp/releases/latest), download `logos-basecamp-aarch64-unsigned.app.tar.gz` and `SHA256SUMS.txt`.

1. In the folder that holds both files, check the download against `SHA256SUMS.txt`:

    ```bash
    shasum -a 256 -c SHA256SUMS.txt --ignore-missing
    ```

    It prints the file name followed by `OK`.

1. Unpack the archive. Then open Terminal in the folder that holds `LogosBasecamp.app` and run:

    ```bash
    chmod -R u+w LogosBasecamp.app && xattr -cr LogosBasecamp.app && open LogosBasecamp.app
    ```

    - This build isn't signed by Apple yet, so without these commands macOS reports that the app is damaged and can't be opened. **The app isn't damaged**: `chmod` makes its files writable and `xattr` removes the flag that macOS adds to downloaded files. Only run them for a download whose checksum matched.
    - To keep Basecamp in `/Applications`, move `LogosBasecamp.app` there first and run the commands in `/Applications`.

### Windows

1. From the [latest release page](https://github.com/logos-co/logos-basecamp/releases/latest), download `SHA256SUMS.txt` and the file ending in `-x86_64-setup.exe`, for example `logos-basecamp-0.4.1-x86_64-setup.exe`.

    :::note
    Microsoft Edge may hold the installer back with a warning that it `isn't commonly downloaded`, followed by a Microsoft Defender SmartScreen prompt that names an unknown publisher and offers **Delete** as its main button. The installer is not code-signed yet. To keep it, open the **...** menu on the download, click **Keep**, then click the arrow next to **Delete** and choose **Keep anyway**.
    :::

1. Check the download against `SHA256SUMS.txt`:
    1. Open PowerShell in the folder that holds both files: on Windows 11, right-click an empty area of the folder in File Explorer and choose **Open in Terminal**. File Explorer hides the `.exe` and `.txt` endings by default, so the files show as `logos-basecamp-<version>-x86_64-setup` and `SHA256SUMS`.
    1. Run:

        ```powershell
        Get-FileHash .\logos-basecamp-*-x86_64-setup.exe
        ```

    1. Compare its `Hash` with the value listed for that file in `SHA256SUMS.txt`, ignoring letter case.

1. Run the downloaded `logos-basecamp-<version>-x86_64-setup.exe`. It doesn't require administrator rights.
    - The installer is not code-signed yet, so Microsoft Defender SmartScreen may show **Windows protected your PC**. Click **More info**, then **Run anyway**.
    - Choose **Install (recommended)** to install for your user under `%LOCALAPPDATA%\Programs\Logos Basecamp`, with a Start menu entry, an optional desktop shortcut, and an uninstaller in **Settings > Apps**. Choose **Portable (extract only)** to only extract the files to a folder of your choice.

1. Launch **Logos Basecamp** from the Start menu, or run `bin\LogosBasecamp.exe` from the portable folder.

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

Basecamp doesn't tell you when a new release is out, so check the [latest release page](https://github.com/logos-co/logos-basecamp/releases/latest) for a version newer than the one you run. AFter an update, your profile carries over to the new version, including installed apps and settings, and Basecamp opens straight to the home screen.

1. Quit Basecamp from its system tray icon: right-click the icon and choose **Quit**. Closing the window only hides Basecamp in the tray, and while it runs there, starting the new version brings the old one forward instead, and the Windows installer stops with `Logos Basecamp is still running`. On Windows, the icon may be under the arrow that shows hidden icons.

1. Download the new release and check it against its `SHA256SUMS.txt`, as in the first two steps for your OS in [Install from a prebuilt release](#install-from-a-prebuilt-release).

1. Replace the old version, depending on your OS:
    - On Linux and WSL, every release has the same file name, so your browser saves the new one next to the old one under another name, such as `logos-basecamp-x86_64(1).AppImage`. Delete the old AppImage, rename the new one to `logos-basecamp-x86_64.AppImage` (or `logos-basecamp-aarch64.AppImage`), and run `chmod +x` on it again, since a download never keeps execute permission. Then start it. Starting it points the app menu entry at the new file.
    - On macOS, unpack the archive and replace the old `LogosBasecamp.app` with the new one, then run the `chmod` and `xattr` commands from [macOS](#macos) on it. Each download carries the flag that macOS adds to downloaded files again, so without the commands macOS reports the new copy as damaged.
    - On Windows, run the new `logos-basecamp-<version>-x86_64-setup.exe` and choose **Install (recommended)**. It upgrades the installed copy in place.

    **Expected result:** Basecamp opens to its home screen with your apps still installed.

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

### macOS says that Basecamp is damaged and can't be opened
macOS shows this for the unsigned build while the app still carries the flag that macOS adds to downloaded files. Run the `chmod` and `xattr` commands from [macOS](#macos) in the folder that holds `LogosBasecamp.app`.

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
- [Run a Blockchain node from Basecamp](../blockchain/get-started/run-blockchain-node-from-basecamp.md)
- [Run the LEZ wallet app and initiate native token transfers](../lez/get-started/run-lez-wallet-app-initiate-native-token-transfers.md)
- [Register an RLN membership from Basecamp](../messaging/rln/register-rln-membership-from-basecamp.md)
- [Send 1:1 messages with the Logos Chat app](../messaging/get-started/send-1-1-messages-logos-chat.md)
- [Send group messages with the Logos Chat app](../messaging/get-started/send-group-messages-logos-chat.md)
- [Run a Storage Node from Basecamp](../storage/get-started/run-storage-node-from-basecamp.md)
