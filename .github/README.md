# Nunchi (눈치)

> **Unofficial fork.** Nunchi is a personal fork based on the [T3 Code](https://github.com/pingdotgg/t3code) source code. It is not affiliated with, endorsed by, or maintained by T3 Tools, Inc. "T3 Code" is a trademark of T3 Tools, Inc. (see [TRADEMARK.md](../TRADEMARK.md)). The source code is used under the [MIT License](../LICENSE).

_Nunchi_ is the Korean art of sensing what the room needs without being told — what you'd hope for from a good agent.

## What this fork is

The `custom` branch is upstream `pingdotgg/t3code` at a stable release tag, plus a small set of interface changes for personal use. It is rebased on each new stable release.

No binaries are published. The app is built locally under its own name (Nunchi), with its own data folder (`~/.nunchi`), next to an untouched official install.

## Changes on top of upstream

- Phosphor icons in place of Lucide in the web client.
- Compact sidebar rows: provider logo on one-line rows, status shown as a colored icon, Archive on hover.
- Folder icon on the sidebar Projects button, in place of the filter icon.
- Plus icon on the composer's attach button.
- No voice input button or dictation shortcut in the composer, comment fields and browser annotations.
- Menus and dropdown lists fade in and out like popovers.
- Own app icon: a sidelong glance (source in `nunchi/icon.svg`).

## Upstream

For everything else (features, development guide, license), see the upstream [README](../README.md) and [pingdotgg/t3code](https://github.com/pingdotgg/t3code).
