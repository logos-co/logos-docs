---
title: Run a Storage node from the CLI
doc_type: procedure
user_type: node_operator
product: storage
topics:
  - storage
  - node
steps_layout: flat
authors: gmega, kashepavadan, arnaud
owner: logos
doc_version: 1
slug: run-storage-node-from-cli
sidebar_position: 2
---

# Run a Storage node from the CLI

#### Get started running a Logos Storage node and uploading your first file to the Logos network.

:::tip[Version]
This document is accurate for **Testnet v0.4.0**.
:::

This procedure covers how to build and run the [Logos Storage Module](https://github.com/logos-co/logos-storage-module/), connect it to the testnet bootstrap nodes, publish a file, and verify that the file can be downloaded. It is intended for node operators on testnet v0.4 who want to contribute storage capacity to the Logos network.

:::info[Prerequisites]

- A supported OS:
    - Linux
    - Mac OS (should work, but not tested)
    - Windows 10 or 11 x86_64. The commands in this guide use POSIX shell syntax, so run them in Git Bash (part of [Git for Windows](https://git-scm.com/download/win)).
- `jq` on your `PATH`.
    - To verify, run: `jq --version`
    - On Windows, install it with `winget install jqlang.jq`.
- [`logosctl`](https://github.com/logos-co/logos-logoscore-cli/releases/tag/0.4.0) installed.
   - Install it by running `curl -fsSL https://raw.githubusercontent.com/logos-co/logos-docs/main/resources/scripts/install-logosctl.sh | sudo sh`
   - On Windows, run `irm https://raw.githubusercontent.com/logos-co/logos-docs/main/resources/scripts/install-logosctl.ps1 | iex` in PowerShell instead, then open a new terminal.
:::

## What to expect

In this tutorial, you will:

- Connect a [Logos Storage](../../get-started/glossary.md#logos-storage) node to the testnet.
- Publish a file to the network.
- Download an existing file - the Logos book, [Farewell to Westphalia](https://logos.co/book) - from the Logos storage network.

## Load the Logos Storage module

`logosctl` ships the Logos Storage [module](../../get-started/glossary.md#module) and loads it when the daemon starts, because the package downloader uses it as an optional dependency to fetch [packages](../../get-started/glossary.md#package). The package downloader may also have started the Storage node already, with the default configuration or the one saved by your last `init`. Stop it first so that you can start it with your own configuration.

1.  Start `logosctl`:

    ```sh
    logosctl daemon start
    ```

1.  In a new terminal window with the same user, confirm that `storage_module` is loaded:

    ```sh
    logosctl module ls
    ```

    - `logosctl` 0.4.0 bundles `storage_module` 3.1.0, so `module ls` lists it even on a new install. Install version 3.2.0 from the [catalogue](../../get-started/glossary.md#catalogue) in its place. The running daemon reloads the module, so there's no need to load it or restart the daemon:

    ```sh
    logosctl catalog refresh
    logosctl package install storage_module --version 3.2.0 --yes
    logosctl module ls
    ```

    - `module ls` must now list `storage_module` with version `3.2.0`.

    - A `module load` sent before the daemon is ready fails with an RPC or missing client config error. If that happens, check `logosctl status` again and retry.

    :::note
    Individual module package versions (for example, Storage module version 3.2.0) are pinned independently and do not necessarily match the testnet version number (0.4.0).
    :::

1.  Check whether the Storage node is already running:

    ```sh
    logosctl call storage_module isRunning
    ```

1.  If the result is `true`, stop the node, wait until `isRunning` returns `false`, then destroy it:

    ```sh
    logosctl call storage_module stop
    # Wait a few seconds, then check that isRunning returns false
    logosctl call storage_module isRunning
    logosctl call storage_module destroy
    ```

    - Don't unload and reload the module instead: the package downloader starts the node again with its own configuration whenever it downloads a package from Logos Storage.

## Configure and start the node

Initialise and start the Storage module with `logosctl`.

Several module calls in this procedure are **asynchronous**: the call returns `"result":true` as soon as the command is accepted, and the real outcome is delivered later as an event (`storageStart`, `storageUploadDone`, `storageDownloadDone`, `storageRemoveDone`, `storageDownloadManifestDone`). These events are emitted to event subscribers (such as the Storage UI); the `logosctl call` client does not subscribe to them, so they do **not** appear in the daemon log (`~/.logosctl/logs/daemon.log`). Each step below instead waits briefly and confirms the outcome with a follow-up query (for example `manifests` or `exists`).

:::tip
To see every method the module exposes (the same methods you can `call`), run `logosctl module-info storage_module`.
:::

1.  Use the Storage module to produce a suitable default configuration:

    ```sh
    logosctl call storage_module loadConfigOrDefault | jq ".result.value | fromjson" > config.json
    ```

    Now edit the configuration and modify:

      * `data-dir`: should point to an absolute path on your disk, to which you have write access. On Windows, use a Windows path such as `C:/Users/<you>/logos-storage-data`: Git Bash converts paths in command arguments, but not inside the JSON file;
      * `listen-port`: should contain a valid TCP port which is currently free on your local machine.

    :::tip
    - The default settings for Logos Storage should be enough to get your node properly connected onto the Logos testnet. In case you want more control over port allocation, or want to learn more about how Logos storage operates, see [Connectivity](../concepts/connectivity.md).
    - If you plan on running a node for longer, consider helping the network by setting up port mapping on your router (see [Connectivity](../concepts/connectivity.md) for details).
    :::

1.  Initialise the Storage module. `init` is synchronous and returns `true` on success (the `@config.json` syntax loads the file's contents as the argument):

    ```sh
    logosctl call storage_module init @config.json
    ```

1.  Start the node. `start` is asynchronous: the return value only confirms the command was accepted; completion is signalled later by the `storageStart` event (delivered to event subscribers, not written to the daemon log):

    ```sh
    logosctl call storage_module start
    ```

1.  Check that the node is running, not just loaded:

    ```sh
    logosctl call storage_module isRunning
    ```

    - `result` must be `true`. If it is `false`, wait a few seconds and run `isRunning` again. Startup can take a few minutes.

1.  Inspect the running node with `debug`. It returns a lot of information about the node, including its `id` ([peer ID](../../get-started/glossary.md#peer-id)) and its `spr`, the signed record other nodes use to connect to you (see [Connectivity](../concepts/connectivity.md)):

    ```sh
    logosctl call storage_module debug | jq .result.value.id
    # "16Uiu2HAmMA4NuQoCHz9p7jUskVjDd8WncwG3p6qBNnhnftUE5Q9C" # Your peer ID
    logosctl call storage_module debug | jq .result.value.spr
    # "spr:CiUIAhIhA35P5KZosVyfWTfIHBVtC_PtI ... H9gX-vA" # Your SPR
    ```

## Publish a file

We will now publish a file to the Logos Storage network. We create a simple file just for this tutorial, but you could publish any file you'd like.

1.  Create a file to publish:

    ```sh
    echo "Hello world from Logos Storage" > "$(pwd)/hello.txt"
    ```

1.  Upload the file to the network with `uploadUrl`. It takes an **absolute** path, a chunk size in bytes, and an `advertise` flag—`true` announces the file and serves it to other nodes. It returns immediately; the upload runs in the background and completes with a `storageUploadDone` event:

    ```sh
    logosctl call storage_module uploadUrl "$(pwd)/hello.txt" 65536 true
    ```

    :::info
    The default chunk size is 65536.
    :::

    :::note
    By default, a node deletes stored blocks 30 days after it stored them, including the blocks of files you published. To keep files longer, set `block-ttl` in `config.json` to a longer time, for example `"365d"`, before you initialise the module and upload them. Uploading a file again before it expires also starts a new period. Don't set `block-ttl` to `0`: blocks then expire at once ([logos-storage-nim#508](https://github.com/logos-storage/logos-storage-nim/issues/508)).
    :::

1.  Extract the content ID ([CID](../../get-started/glossary.md#cid)) from the `manifests` entry of `hello.txt`:

    ```sh
    # Wait a second for the upload to complete first
    logosctl call storage_module manifests \
       | jq -er '[.result.value[] | select(.filename=="hello.txt")][0].cid' > cid.txt
    ```

## Publish a name for your file

We will now associate our file to a name. A _name_ is a stable identifier that points to a file CID that may change over time. It is signed by your node's private key.

1.  First, find out the CID for the file we just published:

    ```sh
    CID=$(logosctl call storage_module manifests | \
        jq '.result.value[] | select(.filename=="hello.txt").cid' --raw-output)
    ```

    this will store it in a local variable named `CID`.

1.  Publishing is an asynchronous operation, so you will need two terminals. On
    one terminal, start an event listener:
    
    ```sh
    logosctl watch storage_module --event storageNamePublishDone
    Watching events from 'storage_module'... (Ctrl+C to stop)
    ```

    On the other, publish the name:

    ```sh
    logosctl call storage_module namePublish 'hello.txt' "$CID"
    ```

    This should print, in the terminal watching the event, a string like:
    ```sh
    arg0: {"cid":"zDvZRwzmAyxWiwk2UScRmFcRGtsK6dFe9mL8xfGzPkEW1acu8bTP","label":"hello.txt","nameKey":"zE2PfUh7J5NijmiFHhrVxFSmPQJuEwD3obwc2zwo5jgnL1sc833S","success":true}
    ```

    The string after `nameKey` is your file's stable name. It can be updated by
    invoking `namePublish` again with different `CIDs`, and it can be resolved with
    `nameResolve` (see [API reference](../reference/storage-module-api-reference.md)).


## Download Farewell to Westphalia

We will now download the Logos book, [Farewell to Westphalia](https://logos.co/book), from the Logos Storage network.

1. We will use `downloadToUrl` to download the file from the network and place it into your local disk. It takes:
    * the CID;
    * an **absolute** destination path;
    * a `local` flag;
    * a chunk size in bytes;
    * an `isPrivate` flag, and;
    * an `advertise` flag.

   We set `local` to `false`, as the flag has no effect here; `isPrivate` to false so we download directly
   from a storage provider instead of using the [Logos mix network](../concepts/mix.md), and `advertise` to false so we do not
   advertise ourselves as providers to the file.

   Like `uploadUrl` it runs in the background and completes with a `storageDownloadDone` event:

    ```sh
    CID="zDvZRwzkzrrYB6sS1rRpRLt4gBhc1pWoyTSjkfszfmj1seaYYLCZ"
    logosctl call storage_module downloadToUrl "$CID" "$(pwd)/farewell-to-westphalia.pdf" false 65536 false false
    ```

    :::note
    - Setting `advertise` to `true` when you run an ephemeral node (a node that runs briefly and is then shut down) can be detrimental to network performance as your node announces itself and then leaves an advertisement pointing to a departed node.
    - When you download over mix (not shown here), you typically also do not want to set `advertise` to `true`, as that would reveal to other nodes that you've downloaded the file, defeating the purpose of the using mix in the first place.
    - The `local` flag has no effect in `downloadToUrl`: the node always fetches the manifest first, from the network if it isn't stored locally.
    :::

1.  The call returns `"success":true` as soon as the download starts, while the file on disk can still be empty. Wait until it holds all 2,276,462 bytes, which usually takes a few seconds:

    ```sh
    for i in $(seq 1 120); do
      [ "$(wc -c < farewell-to-westphalia.pdf 2>/dev/null | tr -d ' ')" = 2276462 ] && break
      sleep 5
    done
    wc -c < farewell-to-westphalia.pdf
    ```

    - The last command prints `2276462` once the download is complete. If it prints less after 10 minutes, the download has stalled. Check that `isRunning` still returns `true`, then delete the file and run `downloadToUrl` again.

1.  Check the downloaded file. You should try to open the pdf, and it should contain the whole book.

    ```sh
    shasum "$(pwd)/farewell-to-westphalia.pdf"
    # 2c6b4dc8e8e4dae336b87b9922c38f3c94217872  farewell-to-westphalia.pdf
    ```

## Remove content and shut everything down

To clear your local storage, destroy the Storage node, and stop the daemon, follow the steps below.

1.  Remove content from local storage by its CID. `remove` returns immediately; the outcome arrives as a `storageRemoveDone` event:

    ```sh
    # Deletes the first file we uploaded.
    logosctl call storage_module remove "$(cat cid.txt)"
    # Deletes the Farewell to Westphalia book.
    logosctl call storage_module remove "zDvZRwzkzrrYB6sS1rRpRLt4gBhc1pWoyTSjkfszfmj1seaYYLCZ"
    ```

1.  Confirm the content is gone:

    ```sh
    # Wait a second for the removal to complete first
    logosctl call storage_module exists "$(cat cid.txt)" | jq '.result.value'
    logosctl call storage_module exists "zDvZRwzkzrrYB6sS1rRpRLt4gBhc1pWoyTSjkfszfmj1seaYYLCZ" | jq '.result.value'
    # false
    ```

1.  Stop the Storage node. `stop` is asynchronous like `start`; completion is signalled by a `storageStop` event (delivered to event subscribers, not written to the daemon log). To start the node again later, call `destroy`, then `init`, then `start`: calling `start` straight after `stop` isn't supported.

    ```sh
    logosctl call storage_module stop
    # Wait a few seconds for the node to stop before destroying it
    ```

1.  Destroy the storage context. `destroy` is synchronous and must be called after the node is stopped:

    ```sh
    logosctl call storage_module destroy
    ```

1.  Stop the daemon:

    ```sh
    logosctl daemon stop
    ```

## Troubleshooting Logos Storage

Connectivity problems (downloads timing out from another machine, no peers, unreachable node) are covered in the [Troubleshooting](troubleshooting.md) and [Connectivity](../concepts/connectivity.md) pages.

## Next steps

- [Run a Mix network of Storage nodes](../../mixnet/get-started/run-mix-network-of-storage-nodes.md)
- [Build a CLI app that uses the Storage API](../build-app/build-cli-app-that-uses-storage-api.md)
