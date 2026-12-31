# Bloodson

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/header-dark.png">
  <img src="docs/header-light.png" alt="Bloodson, a desktop remote for Sonos">
</picture>

A small, native desktop controller for the Sonos speakers on your network. For macOS, Linux and Windows, written in [Blood](https://github.com/anomalyco/blood).

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/now-dark.png">
  <img src="docs/now-light.png" alt="Now Playing: a large cover, the track and its controls, and what comes next">
</picture>

Bloodson is an independent project. It is not made, endorsed or supported by Sonos, Inc., and contains none of its code or artwork. The pictures show its demo mode, with invented music.

## What it does

### Edit the queue

Play, move, remove, play next, clear, or save the queue as a playlist. Drag a track, or use the keyboard. Removed something by mistake? Undo it within ten seconds.

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/queue-dark.png">
  <img src="docs/queue-light.png" alt="The queue, with the actions of the selected track">
</picture>

### Search Apple Music and radio

Songs, albums and TuneIn stations in one search. Apple Music plays through the account that is already on your speakers, so Bloodson never asks you to sign in. What you saved from other services plays from Favorites and Playlists; searching inside those services is not built.

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/search-dark.png">
  <img src="docs/search-light.png" alt="Search results: songs, albums and radio">
</picture>

### Control every room

A volume for each room. Tick the rooms that should play together, read what will happen, then apply it. The room this window controls is outlined, and Bloodson never switches to another one by itself.

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/rooms-dark.png">
  <img src="docs/rooms-light.png" alt="Rooms with their own volume, and buttons to join or leave">
</picture>

### Type what should happen

Press ⌘K, or Ctrl K, and write it: `jazz in the kitchen at 20`, `bedroom 12`, `sleep 45`. It finds favorites, rooms, scenes, pages and player controls.

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/command-dark.png">
  <img src="docs/command-light.png" alt="The command field, with the words “harbor in the bedroom at 15” understood as playing a favorite">
</picture>

### Set the whole evening with one click

A scene keeps which rooms play together, how loud each one is, and what should play. Scenes stay on this computer.

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/scenes-dark.png">
  <img src="docs/scenes-light.png" alt="Three scenes with their rooms, volumes and music">
</picture>

### Keep it small

On a Mac, swap the window for a mini player that stays on top and takes its colours from the cover. The menu bar item plays, pauses and skips.

<img src="docs/mini.png" width="436" alt="The mini player: cover, title, position, controls and volume">

### Tune the sound, wake up, fall asleep

Bass, treble, loudness and crossfade. Night sound, clearer speech, surround and subwoofer where a room has them. Alarms per room and day. A sleep timer.

| | |
|---|---|
| <img src="docs/sound-light.png" alt="Bass, treble, loudness and crossfade for one room"> | <img src="docs/alarm-dark.png" alt="Editing an alarm: time, days, room and volume"> |

### At home on your desktop

- Light or dark, as your system is. On macOS the sidebar is real glass, and the display settings for less transparency and more contrast are followed.
- On macOS, media keys and Now Playing in Control Center work, and other apps can pause the music through them.
- Opens with your last view and covers from disk while it reconnects.

## Compared with the official app

Both apps ran on the same Mac with the same music playing.

| | Bloodson 0.1 | Sonos 17.2.5 |
|---|---:|---:|
| Memory | **278 MB** | 1.7 GB |
| Highest memory | **284 MB** | 2.0 GB |
| Size on disk | **6.6 MB** | 130 MB |
| Threads | **11** | 38 |
| Processor time in 30 s | 0.10 s | 0.10 s |

<sub>Apple M5 Max, macOS 27.3, 31 December 2026. Memory is the physical footprint that `footprint` reports. **The memory rows are not a like-for-like test:** the official app had been open for 14 days and 20 hours, Bloodson for under a minute. A fresh start of the official app was not measured.</sub>

## Install

The repository is private for now, so downloads go through the [GitHub CLI](https://cli.github.com), signed in to an account with access. This fetches the newest build:

```sh
tag="$(gh release list --repo roderik/bloodson --limit 1 --json tagName --jq '.[0].tagName')"
gh release download "$tag" --repo roderik/bloodson --pattern '*macos-arm64.zip'    # or linux-x86_64, linux-arm64 (.tar.gz), windows-x86_64 (.zip)
```

- **macOS 15 or later, Apple silicon.** Unzip and move `Bloodson.app` to Applications. Allow access to the local network when macOS asks. The app is signed with the project's own certificate and not notarized by Apple: if you downloaded it with a browser, macOS blocks the first start until you allow it in System Settings, Privacy & Security.
- **Linux, x86-64 or ARM.** Unpack and run `./install.sh`, which installs for your user only. Needs Wayland or X11, and Vulkan.
- **Windows 11, x86-64.** Unzip and run `Bloodson.exe`. Keep `symbols.ttf` beside it.

### Updates

On macOS Bloodson looks for a new version every hour, checks its signature and offers a restart. Choose in **Settings**:

- **Stable**: finished releases.
- **Nightly**: every change on `main`, right after it is built. Switching back to Stable returns you to the last release.

On Linux and Windows, download new versions yourself.

## Keys

On Linux and Windows, use Ctrl for Cmd and Alt for Option.

| Key | Action |
|---|---|
| Space | Play or pause |
| Cmd ← → | Previous, next |
| Cmd ↑ ↓ | Volume |
| ↑ ↓, Return | Pick a track, play it |
| Option ↑ ↓ | Move the picked track |
| Delete | Remove the picked track |
| Cmd F | Search |
| Cmd 1 to 8 | The pages, from Now Playing to Services |
| Cmd , | Settings |
| Esc | Back |

## Privacy

Bloodson talks to your speakers directly, on your own network. It has no account, no server and no telemetry. It contacts others only for this:

| To | What | When |
|---|---|---|
| Apple | Search words, track numbers and your country | You search, or covers of Apple Music tracks load |
| TuneIn | Search words | You search |
| GitHub | A request for the latest version, through your `gh` | Every hour, macOS only |

## Good to know

- Bloodson is new. Reading from real speakers is tested on one stereo pair. Commands are tested against recorded and simulated replies, not yet on real speakers, and that includes starting Apple Music from search.
- Linux and Windows builds pass all tests. The Linux window was tested with the demo only, and the Windows window has not been looked at yet.
- Lists show their first 200 entries.
- Finds no speakers? Check that the local network permission is on and that a firewall does not block replies. When none arrive, Bloodson also tries the other addresses of your own /24 network.

## Build it

```sh
scripts/install-blood.sh                  # the pinned compiler, into ~/.blood
export PATH="$HOME/.blood/bin:$PATH"
blood run                                 # control your speakers
blood run -- --demo                       # an invented household; contacts nothing
blood test
```

macOS needs the Xcode Command Line Tools. On Debian and Ubuntu, `scripts/setup-linux.sh` installs the rest. Windows needs LLVM and Git Bash.

## Found a problem?

Give your coding agent [CONTRIBUTING.md](CONTRIBUTING.md). It finds the cause, fixes it, and opens an issue with the finished patch. Pull requests are turned off.

## Thanks

Protocol references: [svrooij/sonos-api-docs](https://github.com/svrooij/sonos-api-docs), [SoCo](https://github.com/SoCo/SoCo) and the [FrankenSonos protocol notes](https://github.com/Dicklesworthstone/frankensonos/blob/main/docs/PROTOCOL.md). Symbols on Linux and Windows are from [Lucide](https://lucide.dev), under the [ISC license](assets/symbols/LICENSE).

[MIT license](LICENSE)
