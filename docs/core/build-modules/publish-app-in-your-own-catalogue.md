---
title: Publish your app in your own catalogue
doc_type: procedure
user_type: developer
product: core
topics: core, basecamp
steps_layout: sectioned
authors: kashepavadan
owner: logos
doc_version: 1
slug: publish-app-in-your-own-catalogue
sidebar_position: 5
---

# Publish your app in your own catalogue

#### Sign your Basecamp app, list it in a catalogue you host on GitHub, and install it from Logos Basecamp.

:::tip[Version]
This document is accurate for **Testnet v0.4.0**.
:::

This procedure shows how to publish a signed Logos Basecamp [app](../../get-started/glossary.md#app) in a [catalogue](../../get-started/glossary.md#catalogue) of your own, so that anyone can add it in Basecamp and install the app from it. Basecamp's default catalogue is curated, so a catalogue of your own is how you get people to try an app.

You sign the app's [package](../../get-started/glossary.md#package) with `lgx` from [`logos-package`](https://github.com/logos-co/logos-package), host the `.lgx` file as a GitHub release asset, and list it in an `index.json` that `index.py` from [`logos-modules-release-tool`](https://github.com/logos-co/logos-modules-release-tool/tree/v1.5) builds. A `logos-repo.json` file names the catalogue and points Basecamp at the index. For every field of the two files, see the [catalogue format specification](https://github.com/logos-co/logos-modules-release-tool/blob/v1.5/docs/catalog-format.md).

:::info[Prerequisites]

- A portable `.lgx` package of your app, built with `nix build '.#lgx-portable'`. A module from [Build a Logos C++ UI module](./build-a-logos-cpp-ui-module.md) exposes that output through `mkLogosQmlModule`; see the [Module builder Nix API reference](../reference/module-builder-nix-api-reference.md). Build one on each platform you want to support.
- [Logos Basecamp installed](../../basecamp/install-logos-basecamp.md), version 0.4.1 or later.
- **Nix** with flakes enabled. Nix does not run on Windows itself, so on Windows, run this page's commands inside WSL2.
- Python 3.10 or later, to run `index.py`.
- Git, and a public GitHub repository for the catalogue. This page uses `https://github.com/<your-user>/<repo>`: replace `<your-user>` with your GitHub user or organisation, and `<repo>` with the repository's name.

:::

## What to expect

- You can install your app in Basecamp from a catalogue that you host yourself.
- You can sign the app so that Basecamp shows who published it before anyone installs it.
- You can build and validate the catalogue's files with the same tool that builds the official catalogue.

## Step 1: Build `lgx` and create a signing key

You create the signing key once and sign every release of the app with it, so that installers can tell its releases come from the same publisher.

1. Build `lgx` from source. `logos-package` has no release binaries.

   ```bash
   nix build github:logos-co/logos-package#lgx
   ```

   The binary is at `./result/bin/lgx`.

1. Create a signing key. Replace `<key-name>` with a name for the key, for example `my-key`:

   ```bash
   ./result/bin/lgx keygen --name <key-name>
   ```

   **Expected result:** the command prints the key's identifier, which starts with `did:jwk:`, and writes three files to `~/.config/logos/keys/`: the secret key `<key-name>.jwk`, the public key `<key-name>.pub`, and the identifier `<key-name>.did`.

   - Keep `<key-name>.jwk` private and back it up. Anyone with this file can sign packages as you, and without it you can't sign later releases with the same key.

## Step 2: Sign the package

1. Copy the package out of the build output, because `lgx sign` writes to the file in place and the build output is read-only. Replace `<app-module>` with your module's directory, and `<app>-<version>.lgx` with the file name you want to publish, for example `hello_ui-1.0.0.lgx`:

   ```bash
   cp -L <app-module>/result/*.lgx ./<app>-<version>.lgx
   chmod u+w ./<app>-<version>.lgx
   ```

   - To support more than one platform, copy the package you built on each platform, then combine them into one package, for example `./result/bin/lgx merge hello_ui-linux.lgx hello_ui-darwin.lgx -o hello_ui-1.0.0.lgx`. Merge before you sign: merging changes the package, and the merged package needs its own signature.

1. Sign the package. Replace `<your name>` with the publisher name that people should see, and `<your-url>` with a page about you, for example `https://github.com/<your-user>`:

   ```bash
   ./result/bin/lgx sign <app>-<version>.lgx --key <key-name> --name "<your name>" --url "<your-url>"
   ```

   **Expected result:**

   ```text
   Package signed: <app>-<version>.lgx
   Signer DID: did:jwk:…
   ```

1. Check the signature:

   ```bash
   ./result/bin/lgx verify <app>-<version>.lgx
   ```

   **Expected result:**

   ```text
   Package structure is valid: <app>-<version>.lgx
   Signature is valid
   Signer DID: did:jwk:…
   Signer name (self-asserted): <your name>
   Signer URL (self-asserted): <your-url>
   ```

   - Your name and URL are self-asserted: anyone can sign with any name. People decide to trust your key, not your name.

## Step 3: Upload the package as a GitHub release asset

1. Create a release in your GitHub repository and attach the package to it, for example `v1.0.0`. With the [GitHub CLI](https://cli.github.com/):

   ```bash
   gh release create v1.0.0 <app>-<version>.lgx --repo <your-user>/<repo> --title v1.0.0 --notes "<app> <version>"
   ```

   You can also create the release and attach the file on GitHub, under **Releases > Draft a new release**.

1. Note the asset's download URL. For a release tagged `v1.0.0`, it's:

   ```text
   https://github.com/<your-user>/<repo>/releases/download/v1.0.0/<app>-<version>.lgx
   ```

## Step 4: Build the index

`index.json` lists every package in the catalogue. `index.py` downloads each package from its URL, checks it, and records the fields Basecamp verifies before it installs the package.

1. Clone the release tool at its `v1.5` tag:

   ```bash
   git clone --branch v1.5 https://github.com/logos-co/logos-modules-release-tool
   ```

1. Put `lgx` on your `PATH`, because `index.py` uses it to read the package:

   ```bash
   export PATH="$PWD/result/bin:$PATH"
   ```

1. Clone your GitHub repository and navigate into it:

   ```bash
   git clone https://github.com/<your-user>/<repo>
   cd <repo>
   ```

1. Write the package's URL from Step 3 to a file, one URL per line:

   ```bash
   echo "https://github.com/<your-user>/<repo>/releases/download/v1.0.0/<app>-<version>.lgx" > urls.txt
   ```

1. Build the index. Replace `<catalogue-name>` with a short, lowercase name for the catalogue, for example `my-catalog`. Use the same name in `logos-repo.json` in Step 5:

   ```bash
   ../logos-modules-release-tool/index.py build urls.txt -o index.json --name <catalogue-name>
   ```

   **Expected result:** `==> wrote index.json — 1 package(s)`. If the app has an icon, the command also writes it to an `icons/` folder next to `index.json`.

1. Check the index against the uploaded package:

   ```bash
   ../logos-modules-release-tool/index.py validate index.json --full
   ```

   **Expected result:** `index.json: OK (1 package(s), full check)`.

## Step 5: Describe the catalogue and publish it

`logos-repo.json` is the file people add in Basecamp. It names the catalogue and points at the index.

1. Create `logos-repo.json` in your GitHub repository's root folder:

   ```json
   {
     "schemaVersion": 1,
     "name": "<catalogue-name>",
     "displayName": "<Catalogue display name>",
     "description": "Apps by <your name>.",
     "homepage": "https://github.com/<your-user>/<repo>",
     "indexUrl": "https://raw.githubusercontent.com/<your-user>/<repo>/main/index.json",
     "trustedSigners": [{"did": "did:jwk:…", "name": "<your name>"}]
   }
   ```

   | Field | Value |
   |---|---|
   | `name` | The `<catalogue-name>` you passed to `index.py build`. Keep it stable: renaming it makes a new catalogue. |
   | `displayName` | The name Basecamp shows for the catalogue. |
   | `indexUrl` | The raw URL of `index.json` on your `main` branch. |
   | `trustedSigners` | Your key's identifier, from `~/.config/logos/keys/<key-name>.did`. Basecamp 0.4 doesn't act on it, as Step 6 explains, but it records who signs the catalogue's packages. |

1. Check the file:

   ```bash
   ../logos-modules-release-tool/index.py validate-repo logos-repo.json
   ```

   **Expected result:** `logos-repo.json: OK`.

1. Commit `logos-repo.json`, `index.json` and the `icons/` folder, and push them to the `main` branch:

   ```bash
   git add logos-repo.json index.json icons
   git commit -m "Publish <app> <version>"
   git push origin main
   ```

   - `index.py build` always writes `icons/` for an app, because `lgx` requires an icon for a `ui_qml` package at manifest version 0.4.0 or later.
   - Keep `index.json` and `icons/` together. Basecamp looks for each icon at a path relative to `index.json`, so an index hosted elsewhere, for example as a release asset, shows no icons.

## Step 6: Install the app from your catalogue

Anyone who wants your app follows these steps in their own Basecamp.

1. At the bottom of the sidebar, click **Package Manager**, then click **Manage Repositories**. Basecamp opens **Settings > Package Repositories**. Basecamp 0.4 calls catalogues package repositories.
1. Under **Add a repository**, paste the raw URL of `logos-repo.json`, then click **Add**:

   ```text
   https://raw.githubusercontent.com/<your-user>/<repo>/main/logos-repo.json
   ```

   **Expected result:** the catalogue appears in the list under its `displayName`, with its URL and description.

1. Click **Package Manager** and find your app. Its **Details** panel shows `Repository: <Catalogue display name>`.
1. Click **INSTALL** on the app's row.

   **Expected result:** the **Install Package?** dialogue says `Not everything here is from a publisher you trust.` and shows the signer's name and key.

1. Click **Trust & install**. The dialogue also offers **Install**, which installs the package this once without trusting the key, so the next package you sign asks again.

   - Trusting is per person: the first install from your key asks each person to trust it, in their own Basecamp. Listing the key in `trustedSigners` doesn't trust it for them. After that, packages signed with the same key install without asking.
   - To stop trusting a key, delete it in **Settings > Trusted Publishers**.

## Troubleshooting

### The app is listed, but installing it fails

The package has no variant for this platform. Basecamp still lists the app and offers to install it, then fails at install ([logos-package-manager-ui#125](https://github.com/logos-co/logos-package-manager-ui/issues/125)). Build the package on every platform you want to support, merge the packages, and sign and publish the merged one, as in [Step 2](#step-2-sign-the-package).

### Installing stops with `This can't be installed.`

The dialogue adds `Uses the name of a Logos package but isn't signed by Logos: <app>`. A release build of Basecamp reserves every package name that Logos's own catalogue holds, and the backend name that goes with it (`<app>_backend`), for packages Logos signed, so **Install** stays disabled. Give your package a name that the official catalogue doesn't publish, in its `metadata.json`, then rebuild, sign and publish it again. A development build doesn't reserve those names, so the block first shows up for the people installing your app.

### The catalogue shows `Unreachable` in Settings > Package Repositories

Basecamp couldn't fetch or read `logos-repo.json`, or the file lacks `name`, `displayName` or `indexUrl`. The error appears under the catalogue. Check that the URL opens in a browser, run `index.py validate-repo logos-repo.json`, and check that `indexUrl` opens too.

### The app shows no icon before it's installed

The icon is missing next to `index.json`. Commit the `icons/` folder that `index.py build` wrote, in the same folder and branch as `index.json`.

### `index.py validate --full` reports a mismatch

The file at the URL isn't the one the index was built from, for example because you signed the package again after building the index. Signing changes the package. Upload the signed package, then run `index.py build` again.
