<img src="assets/icon.svg" width="64" height="64" alt="">

# Bloodson

A native desktop controller for the Sonos speakers on your network, written in [Blood](https://github.com/anomalyco/blood).

Bloodson is an independent project. It is not made, endorsed or supported by Sonos, Inc., and contains none of its code or artwork.

## Run it

```sh
blood run                                # control your speakers
blood run -- --demo                      # a made-up household; contacts nothing
blood build bloodson.main -o Bloodson    # one executable
blood test
blood run bloodson.tools.probe.main      # print what the app can read; changes nothing
```

Needs Blood 0.0.28 and, on macOS, the Xcode Command Line Tools.

## What it does

- Finds speakers, and shows rooms, stereo pairs and groups
- Play, pause, skip, seek, shuffle, repeat, group volume and mute
- Adds rooms to a group and removes them
- Shows and plays the queue, favorites, playlists and the shared music library
- Album art and radio station details

| Key | Action |
|---|---|
| Space | Play or pause |
| Cmd Left, Cmd Right | Previous, next |
| Cmd Up, Cmd Down | Volume |
| Cmd 1 to 4 | Queue, favorites, playlists, library |
| Esc | Back |

Not there yet: search, browsing streaming services, queue editing, alarms, sleep timer, equalizer, per-room volume. Lists show their first 200 entries.

## How it works

Everything is local: SOAP over HTTP to port 1400 of each speaker, with no account or cloud service.

| File | Role |
|---|---|
| `soap.blood`, `model.blood` | Requests and parsing, no I/O |
| `player.blood`, `control.blood` | Finding, reading and commanding speakers |
| `worker.blood` | The background task that owns all network traffic |
| `app.blood`, `view.blood`, `window.blood` | State, drawing, main loop |

Speakers are found with an SSDP search. The macOS firewall can drop the replies, so when none arrive Bloodson tries port 1400 on the other addresses of your own private /24 network.

Protocol references: [svrooij/sonos-api-docs](https://github.com/svrooij/sonos-api-docs), [SoCo](https://github.com/SoCo/SoCo) and the [FrankenSonos protocol notes](https://github.com/Dicklesworthstone/frankensonos/blob/main/docs/PROTOCOL.md).
