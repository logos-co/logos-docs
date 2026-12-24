---
title: Basecamp link reference
doc_type: reference
product: core
topics: core, basecamp, intents
authors: kashepavadan
owner: logos
doc_version: 1
slug: basecamp-link-reference
sidebar_position: 5
---

# Basecamp link reference

#### Look up the basecamp:// link forms, the intents a link can reach, and how an app publishes an intent to links.

:::tip[Version]
This document is accurate for **Testnet v0.4.0**. It describes Logos Basecamp [0.4.2](https://github.com/logos-co/logos-basecamp/releases/tag/0.4.2).
:::

A `basecamp://` link turns into an [intent](#intents-a-link-can-reach): a request that Logos [Basecamp](../get-started/glossary.md#basecamp) resolves to an app and confirms with the person before anything happens. For what someone sees when they click one, see [Open basecamp links in Basecamp](./open-basecamp-links.md).

## Link forms

Basecamp accepts exactly these three forms. Anything else is refused, and Basecamp shows `Link could not be opened`.

| Form | Meaning |
| --- | --- |
| `basecamp://` | Brings the Basecamp window to the front. Submits nothing. |
| `basecamp://app/<name>` | The same as `basecamp://intent/basecamp.apps.launch` with `{"app": "<name>"}`: opens the app, or offers to install it from a catalogue. `<name>` is the package name from the app's `metadata.json`, such as `chat_ui`, one path segment of at most 128 characters. |
| `basecamp://intent/<intent>?p=<payload>` | Submits `<intent>` with the parameters in `<payload>`. |

For `basecamp://intent/`:

- `<intent>` follows the intent name rules: 2 to 4 dot-separated segments, 3 to 64 characters in all, lowercase letters, digits and single underscores.
- `p` is the only query key, and it can appear once. An unknown key, such as `?params=`, makes the link invalid.
- `<payload>` is a JSON object, encoded as base64url ([RFC 4648 §5](https://datatracker.ietf.org/doc/html/rfc4648#section-5)). It isn't a list of query pairs, because query values are strings and the app checks the type of each parameter: `?amount=12.5` would arrive as the string `"12.5"`. Leave out `?p=` for an intent that takes no parameters.
- The payload must be plain data: at most 8 levels deep and 1000 values, strings of at most 64 KB, keys of at most 64 characters, and integers within ±(2⁵³−1).

To build an intent link from a shell:

```bash
INTENT=basecamp.apps.launch
PAYLOAD='{"app":"chat_ui"}'
echo "basecamp://intent/$INTENT?p=$(printf '%s' "$PAYLOAD" | basenc --base64url | tr -d '\n')"
```

This prints `basecamp://intent/basecamp.apps.launch?p=eyJhcHAiOiJjaGF0X3VpIn0=`, which does the same as `basecamp://app/chat_ui`. `basenc` comes with GNU `coreutils`; on macOS, use `base64 | tr '+/' '-_'` instead.

## Intents a link can reach

A link reaches two kinds of intents.

### Basecamp's own intents

Basecamp answers these itself, without a chooser. They only navigate: none of them installs, removes or sends anything.

| Intent | Parameters | What it does |
| --- | --- | --- |
| `basecamp.apps.launch` | `app` (string) | Opens the named app. If it isn't installed, offers to install it. |
| `basecamp.apps.open` | none | Opens **Applications**. |
| `basecamp.packages.open` | none | Opens **Package Manager**. |
| `basecamp.settings.open` | none | Opens **Settings**. |
| `basecamp.repositories.manage` | none | Opens **Settings > Package Repositories**. |

Basecamp's install, uninstall and upgrade confirmations are intents too, but a link can't reach them.

### Intents that apps publish

An app's intent is reachable from a link only when the app opts in. In the app's `metadata.json`, set `"web": true` on the `provides` entry:

```json
"provides": [
  {
    "intent": "wallet.send",
    "web": true,
    "params": [
      { "name": "to",     "type": "string", "required": true },
      { "name": "amount", "type": "number", "required": true }
    ]
  }
]
```

- Without `"web": true`, a link to the intent fails, even when the app is installed. A value that isn't a boolean, such as `"true"`, is refused.
- The person still picks the app in Basecamp's **Use this app?** or **Choose an app** dialogue, and can cancel. A link never skips that step.
- When no installed app provides the intent, but a catalogue package whose manifest carries `"web": true` does, Basecamp offers to install that package. After the install, the person has to click the link again.
- Treat every parameter as written by a stranger. Whoever wrote the link chose them, and Basecamp can't tell your app which page the link came from. Show the values in your app and let the person confirm them.

## What a web page can't do

- **Find out whether Basecamp is installed.** Browsers don't tell a page whether a link scheme has a handler. Next to a `basecamp://` link, link to [Install Logos Basecamp](./install-logos-basecamp.md) for people who don't have it.
- **Get a result back.** Nothing is reported to the browser. Failures show in Basecamp, as `Link could not be opened`, and in its log.
- **Queue requests.** Basecamp handles one link request at a time and drops further links until it finishes.

## How the link reaches Basecamp

The first start of Basecamp registers it as the handler for `basecamp://`:

| OS | Registration |
| --- | --- |
| Linux | `~/.local/share/applications/logos-basecamp.desktop`, with `MimeType=x-scheme-handler/basecamp` and the path of the AppImage it was started from. Basecamp rewrites it at each start when the path changes. |
| macOS | `CFBundleURLTypes` in the app's `Info.plist`, registered by macOS when the app is first opened. |
| Windows | `HKCU\Software\Classes\basecamp`, with no administrator rights needed. |

On Linux and Windows, the system starts a new Basecamp process for each click. If Basecamp is already running for the same data directory, the new process hands it the link and exits. When the link starts Basecamp, Basecamp holds the link until it knows which apps are installed, then acts on it.

Set `LOGOS_NO_SCHEME_REGISTER=1` to stop a Basecamp build from registering itself, for example in CI or for a throwaway development build.
