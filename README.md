# Bloodson

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/header-dark.png">
  <img src="docs/header-light.png" alt="Bloodson, a desktop remote for Sonos">
</picture>

A small, native desktop controller for the Sonos speakers on your network. For macOS, Linux and Windows, written in [Blood](https://github.com/anomalyco/blood).

**[Website](https://vanderveer.be/bloodson/)** · **[▶ Watch the film (1:00)](https://vanderveer.be/bloodson/#film)** · **[Download](https://github.com/roderik/bloodson/releases/latest)**

[![Play the 60-second Bloodson film. Now Playing with the demo album Soundings.](docs/bloodson-watch.jpg)](https://vanderveer.be/bloodson/#film)

[Download the film (1080p MP4)](film/renders/bloodson.mp4) · [Social editions and source](film/)

Bloodson is an independent project. It is not made, endorsed or supported by Sonos, Inc., and contains none of its code or artwork. The pictures show its demo mode, with invented music.

## What it does

### Edit the queue

Play, move, remove, play next, clear, or save the queue as a playlist. Drag anywhere on a track, or use the keyboard. Removed a track, or cleared the whole queue? ⌘Z brings it back within ten seconds, in the same order and at the same track.

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/queue-dark.png">
  <img src="docs/queue-light.png" alt="The queue, with the actions of the selected track">
</picture>

### Sing along

The speech bubble on Now Playing swaps what comes next for the lyrics. The line that is sung lights up and stays in view; click a line to play from there. Lyrics without times just scroll. They come from [LRCLIB](https://lrclib.net), a free collection that anyone can add to, and are asked for only while you have them open.

### Never run out of music

Switch on **Keep playing** on the Queue page. When fewer than three tracks are left, Bloodson adds about ten Apple Music songs: some by the artists at the end of your queue, some from the same genre, and none twice. A note says what was added, and ⌘Z takes it out again. It works only while Bloodson runs, waits while repeat is on, and needs Apple Music on your speakers.

### Edit playlists and favorites

In the queue or an open playlist, Shift-click a range or Cmd-click individual tracks (Ctrl on Linux and Windows). Drag them together, move them with Option ↑ ↓, remove them or add them to a playlist. One Cmd Z takes the change back. Try it with `--demo selection`.

Open a playlist to move, remove, rename or delete. Press **+** on any song, album or station, also on the track or the radio station that plays, to add it to a playlist or to your favorites. The changes are on your speakers, so every app shows them. ⌘Z takes back a removal.

### Search Apple Music, radio and the services you add

Songs, albums and TuneIn stations in one search, with your own music folders when your speakers have any. Apple Music plays through the account that is already on your speakers.

The Services page lists what your speakers support, in three kinds:

| Kind | Examples | What you do |
|---|---|---|
| Open to everyone | SomaFM, Radio France, Hype Machine, Relisten | Press **Add**. The service is then on your speakers, for every app, and in the search. You can also play from it first |
| With your own account | Spotify, TIDAL, Deezer | Add it once in the Sonos app, because speakers take such accounts only from there. What you saved from it then plays here. To search it, sign in on its own page |
| Closed to other apps | YouTube Music, SoundCloud, Sonos Radio | Saved items play from Favorites and Playlists |

Which services you added is kept on the speakers, so every computer with Bloodson shows the same. A sign-in stays on your computer: in the Keychain on a Mac, encrypted for your account on Windows, and in a file that only your account can read on Linux. **Sign out** removes it.

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/search-dark.png">
  <img src="docs/search-light.png" alt="Search results: songs, albums and radio">
</picture>

### Open an artist or an album

Click the artist or the album under the title on Now Playing, or select a search result and press **Open artist** or **Open album**. An artist's page has the most played songs and the albums, newest first. An album's page has every track in order: play all of it, add it to the queue or keep it in a playlist. Esc goes back.

The pages come from Apple Music's public catalog. Music from other services is looked up there by name, and Bloodson says so when nothing matches. Playing from a page uses the Apple Music account on your speakers.

### Control every room

Use − and + beside the main volume slider to change it by one. A volume and a mute button for each room. Tick the rooms that should play together, read what will happen, then apply it. The room this window controls is outlined, and Bloodson never switches to another one by itself.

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

### Let scripts and agents do it

The same program works without a window:

```sh
bloodson play jazz in the kitchen at 20
bloodson search miles davis
bloodson now
bloodson say dinner is ready in all rooms at 25%
bloodson help
```

`bloodson mcp` serves an agent over the Model Context Protocol. It can see what plays, search, play, add to the queue, announce something, and set the volume and the sleep timer. For Claude Code:

```sh
claude mcp add bloodson -- bloodson mcp
```

The Homebrew and the Linux install put `bloodson` on your path. In a downloaded Mac app it is `Bloodson.app/Contents/MacOS/Bloodson`. On Windows only `mcp` and output to a file or a pipe are shown.

### Call everybody to dinner

**Announce…** on the Rooms page says a sentence in one room, a group or the whole house, at its own volume. The music goes on. The voice is the one of your computer, so the words go to no service. On Linux it needs the package `espeak-ng`.

The speakers fetch the sound from your computer. Bloodson listens for them only during those seconds, so a firewall may ask you to allow it the first time. Before it sends anything, each speaker has to prove with its maker's certificate that it is that speaker.

### Play what your computer plays

Pick **This computer's sound** in the room menu at the bottom left, and every sound of the computer comes out of the speakers: a video call, a game, a browser tab. It arrives about a second late, so it suits music better than films. On a Mac the computer itself is silent meanwhile, and the bars of the menu bar item show the real sound. Stop it, and the room goes back to its queue.

macOS asks once for permission to record the sound. On Linux it needs `parec`, from the package `pulseaudio-utils`. Like announcements, it listens for the speaker only while it runs.

### Keep the nights quiet

Give a room a highest volume, always or in quiet hours on the days you choose, under **Quiet hours** on the Rooms page or in the sound settings of a room. The volume slider shows the limit. Everything Bloodson sends keeps to it: sliders, keys, scenes, announcements, the command line and agents. An alarm over the limit is saved as you set it, with a warning.

This works while Bloodson runs. When somebody makes a room you control louder elsewhere, Bloodson turns it down slowly. Other rooms are checked once, when their quiet time starts. When it ends, the volume stays as it is. Limits stay on this computer.

### Set the whole evening with one click

A scene keeps which rooms play together, how loud each one is, and what should play. A room that gets louder does so slowly. Scenes stay on this computer.

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/scenes-dark.png">
  <img src="docs/scenes-light.png" alt="Three scenes with their rooms, volumes and music">
</picture>

### Look back at what played

**History** lists what played while Bloodson ran, day by day, with the time and the room. Play a song again or add it to the queue. On top are the hours, artists and songs of the last 7 or 30 days. A song counts after 30 seconds, or after half of a short one. On the radio every song is noted, and playing it again starts the station.

Bloodson controls one room or group at a time, so the history has what that room played. It keeps the last 20,000 plays in one file on this computer. Clear it, or switch it off, on the page itself.

### Keep it small

On a Mac, swap the window for a mini player that stays on top and takes its colours from the cover. The menu bar item plays, pauses and skips.

<img src="docs/mini.png" width="436" alt="The mini player: cover, title, position, controls and volume">

### Tune the sound, wake up, fall asleep

Bass, treble, loudness and crossfade. Night sound, clearer speech, surround and subwoofer where a room has them. Alarms per room and day. A sleep timer.

**Speaker settings…** in the same panel gives a room another name, switches the status light and the buttons on the speaker, plays the line-in where there is one, and says whether the speaker software is up to date. A speaker is asked for these only when you open the panel. Bloodson never installs speaker software.

| | |
|---|---|
| <img src="docs/sound-light.png" alt="Bass, treble, loudness and crossfade for one room"> | <img src="docs/alarm-dark.png" alt="Editing an alarm: time, days, room and volume"> |

### At home on your desktop

- Light or dark, as your system is. On macOS the window is glass: your desktop shines through, most of all in the sidebar. The display settings for less transparency and more contrast are followed.
- Media keys and the system's own "now playing" work: Control Center on macOS, the media controls of Windows, and on Linux every desktop and tool that knows MPRIS, such as GNOME, KDE and `playerctl`. Other apps can pause the music through them.
- Opens with your last view and covers from disk while it reconnects.

## Compared with the official app

Both apps ran on the same Mac with the same music playing. [Watch the comparison at 0:46](https://vanderveer.be/bloodson/?t=46#film).

| | Bloodson 0.1 | Sonos 17.2.5 |
|---|---:|---:|
| Memory | **93 MB** | 1.8 GB |
| Highest memory | **293 MB** | 2.0 GB |
| Size on disk | **3.5 MB** | 130 MB |
| Threads | **8** | 38 |
| Processor time in 30 s | **0.030 s** | 0.095 s |

<sub>Apple M5 Max, macOS 27.3 with the firewall on (polling, no inbound port), 31 December 2026. Memory is the physical footprint after five minutes of playback (95 MB when idle); the peak reflects Metal’s transient driver heap while rendering, which drops back once calm. Processor time was measured side-by-side with the screen locked (pausing the 1 Hz seek-bar overlay, which adds ~0.023 s when visible; with the firewall off, UPnP events drop polling CPU to ~0.003 s). **The memory rows are not a like-for-like test:** the official app had been open for 14 days and 20 hours, Bloodson for five minutes. A fresh start of the official app was not measured.</sub>

## Install

On a Mac, with [Homebrew](https://brew.sh):

```sh
brew tap roderik/bloodson https://github.com/roderik/bloodson
brew install --cask bloodson
```

Or download it from the [latest release](https://github.com/roderik/bloodson/releases/latest): `macos-arm64.zip`, `linux-x86_64.tar.gz`, `linux-aarch64.tar.gz` or `windows-x86_64.zip`.

- **macOS 15 or later, Apple silicon.** Unzip and move `Bloodson.app` to Applications. Allow access to the local network when macOS asks. The app is signed with the project's own certificate and not notarized by Apple, so macOS blocks the first start until you allow it in System Settings, Privacy & Security.
- **Linux, x86-64 or ARM.** Unpack and run `./install.sh`, which installs for your user only. Needs Wayland or X11, and Vulkan.
- **Windows 11, x86-64.** Unzip and run `Bloodson.exe`. Keep `symbols.ttf` beside it.

### Updates

On every system Bloodson looks for a new version each hour, checks its signature and offers a restart. Choose in **Settings**:

- **Stable**: finished releases.
- **Nightly**: every change on `main`, right after it is built. Switching back to Stable returns you to the last release.

## Keys

On macOS the Controls and View menus list playback and page shortcuts. On Linux and Windows, use Ctrl for Cmd and Alt for Option.

| Key | Action |
|---|---|
| Space | Play or pause, on every page |
| Cmd ← → | Previous, next |
| Cmd ↑ ↓ | Volume |
| Cmd Shift M | Mute or unmute on macOS |
| ↑ ↓, Return | Pick a track, play it |
| Option ↑ ↓ | Move selected tracks |
| Delete | Remove selected tracks |
| Cmd Z | Undo the last change to the queue or playlist |
| Cmd K | Type what should happen |
| Cmd F | Search |
| Cmd 1 to 9 | The pages, from Now Playing to Services |
| Cmd , | Settings |
| Esc | Back |

## Privacy

Bloodson talks to your speakers directly, on your own network. It has no account, no server and no telemetry. It contacts others only for this:

| To | What | When |
|---|---|---|
| Apple | Search words, track numbers and your country | You search, or covers of Apple Music tracks load |
| Apple | The number of a track, album or artist, or their names, and your country | You open an artist or album page |
| Apple | The last songs and artists of the queue, their genre and your country | **Keep playing** is on and the queue runs low |
| TuneIn | Search words | You search |
| A music service | Search words, what you open, and the number of your speaker system | You open it, or search after you added it or signed in |
| LRCLIB | Title, artist, album and length of the playing track | The lyrics are open, once per track. Replies stay on your computer |
| GitHub | A request for the latest version | Every hour |

The listening history stays on this computer, in a file that only your account can read. Bloodson sends it nowhere, and opening the page asks no service for anything. Searching for a song from it is a search like any other.

## Good to know

- Bloodson is new. On 31 December 2026 every control was tried on one real stereo pair: playback, queue, search, Apple Music, radio, playlists, sound, sleep timer, alarms, scenes and keys. Not tried on real speakers: grouping several rooms, home cinema sound, line-in, and other models.
- Linux and Windows builds pass all tests. Their windows were seen with the demo only, not with real speakers, and their media keys were not yet tried on a real desktop.
- Favorites that only point to a page of a service, such as those of Sonos Radio, cannot be played. Bloodson says so.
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
