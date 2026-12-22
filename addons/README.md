# What goes in here

Two free add-ons, too big to keep in git. `tools/get_addons.sh` fetches them, each in one exact version, and
checks that they are what they should be before unpacking them.

| Folder | What it is | License |
|---|---|---|
| `godot_cef` | [Godot CEF](https://github.com/dsh0416/godot-cef) 2.2.1: a real web browser (Chromium 156) that can be shown on anything | MIT; Chromium and CEF: BSD and others |
| `nobodywho` | [NobodyWho](https://github.com/nobodywho-ooo/nobodywho) 14.0.0: runs a small language model on this computer | EUPL 1.2 |

The game also starts without them. Then the computer only shows the time, and the animals go by instinct.

**About safety.** This way of putting Chromium in a game runs without Chromium's own sandbox, so it's less shielded than the
browser you use every day. That is why the animals only open safe addresses, nothing can be downloaded, no page gets the camera,
microphone, location or files, ad and tracking servers are blocked (`web/no_ads.txt`), and searching is always in strict mode.
Don't use it for banking or anything private, and update it when a new version comes out: change the version and checksum
in `tools/get_addons.sh`.
