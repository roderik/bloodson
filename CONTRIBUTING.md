# Contributing

This guide is written for coding agents. If you are a person with a problem, give your agent this
page and describe what goes wrong.

**Bloodson takes finished fixes as issues. Pull requests are turned off.** You find the cause, fix it,
prove the fix, and open one issue that holds all of it. The maintainer applies the patch.

## 1. Set up

You need one of these:

- an Apple Silicon Mac with macOS 15 or later and the Xcode Command Line Tools
- Debian or Ubuntu: run `scripts/setup-linux.sh` first
- Windows 11 with LLVM and Git Bash; set `BLOOD_CC` to `clang.exe`

```sh
git clone https://source.tanstack.com/@roderik/bloodson.git && cd bloodson
scripts/install-blood.sh
export PATH="$HOME/.blood/bin:$PATH"
blood check && blood lint && blood test
```

Read the Blood skill at `~/.blood/default/share/skill/SKILL.md` before you write Blood. Look a
signature up in `std.sig` or `pkg.sig` in that folder instead of guessing.

## 2. Find your way

| Files | Job |
| --- | --- |
| `soap.blood`, `model.blood` | Build requests and read replies. No I/O |
| `player.blood`, `control.blood` | Read from a speaker, and change a speaker |
| `speaker.blood` | The speaker itself: name, status light, buttons, line-in, software |
| `catalog.blood`, `finder.blood` | Search |
| `pages.blood`, `pages_view.blood` | Artist and album pages: looking them up, and drawing them |
| `worker.blood` | The background task that owns speaker traffic |
| `rows.blood`, `batches.blood` | Select tracks and apply checked edits with one undo |
| `ahead.blood` | Choose the next cover for the finder to prepare |
| `volume.blood` | Limit volume orders during a drag |
| `app.blood` | State, and how messages and news change it |
| `scenes.blood`, `command.blood` | Scenes, and what typed words in the command field mean |
| `limits.blood`, `warden.blood`, `limits_view.blood` | Highest volumes and quiet hours: the rules, setting a group within them, and their panel. Every new way to set a volume must go through `limits.allowed` |
| `history.blood`, `view_history.blood` | The listening history: counting, its file, its page |
| `endless.blood` | "Keep playing": which songs go on from the queue, and when |
| `herald.blood`, `trust.blood` | Announcements, and the certificate by which a speaker is known |
| `caster.blood` | The sound of this computer on the speakers |
| `lyrics.blood` | The words of the playing track: looking them up, their times, the line in view |
| `terminal.blood` | The command line, and the server for agents (`bloodson mcp`) |
| `view.blood`, `window.blood`, `look.blood` | Drawing, the main loop, following the system appearance |
| `symbols.blood`, `media.blood` | Icons on each system, media keys and Now Playing |
| `cache.blood`, `memory.blood` | Covers, the last view and settings on disk |
| `update.blood`, `keeper.blood` | Updates |
| `scripts/`, `Casks/` | Packaging, signing, the Homebrew cask |
| `site/` | The web page. `docs/` holds the pictures it shares with the README |
| `png.h` | Writes a cover as a PNG for the media controls of Linux and Windows |
| `mac/`, `linux/`, `win/` | The same C functions for each system. A change to one needs the other two |

`./Bloodson --demo` opens the window with an invented household. Use it for all interface work.

## 3. Rules while you work

- **Never send a command that changes a real speaker without the person's permission for that command.**
  Music that starts at full volume at night is real harm. Test against `http.Client.Stub`, as
  `control_tests.blood` does. `tools/probe.blood` only reads.
- Reproduce the problem first, with a failing test where possible.
- Fix the cause with the smallest change. One problem per issue; no unrelated clean-up.
- Keep the design original. Do not copy screens, artwork or names from another company's app.
- Appearance follows the system. Do not add a setting for it.
- Add no telemetry, and no new network destination without saying so in the issue.
- `blood check` and `blood test` must pass and `blood lint` must report 0 findings on your final tree. Name the failure you expect, or give it a default with `??`; tell the person when something they asked for did not happen. Say which systems you ran them on.

## 4. Open the issue

Search the open and closed issues first. If yours exists, add what is new as a comment.

Commit your work locally, then write the patch against current `main`:

```sh
git fetch origin && git rebase origin/main
git format-patch origin/main --stdout > fix.patch
git switch --detach origin/main && git apply --check fix.patch
```

Create the issue from the template, with the patch in the body:

```sh
gh issue create --repo roderik/bloodson --title "fix: <what now works>" --body-file issue.md
```

GitHub limits an issue body to 65,536 characters. Put a longer patch in comments, in order, and say
in the body how many there are.

Every issue contains:

1. **Problem.** What the person did, what happened, what they expected.
2. **Cause.** The file and line at fault, and why. Say what is proven and what you infer.
3. **Fix.** What changed and why this way. Name an alternative you rejected, if there was one.
4. **Proof.** The commands you ran with their real output, before and after. For a visual change, a
   `--demo` screenshot in light and in dark.
5. **Not verified.** Everything you did not test, such as other speaker models. Never leave this out.
6. **Environment.** Bloodson version, system and its version, speaker model and firmware.
7. **Patch.** The full `git format-patch` output, against a named commit of `main`.

**Remove private data first**: network addresses, `RINCON_` identifiers, household and account
numbers, room names, tokens, and paths that hold a user name.

If you cannot fix it, open the issue anyway with parts 1, 2, 4, 5 and 6, and start the title with
`unsolved:`. A proven cause without a patch is still useful.

A security problem goes through a [private advisory on GitHub](https://github.com/roderik/bloodson/security/advisories/new), not an issue.

By opening an issue with a patch you license that patch under the project's [MIT license](LICENSE).

## Releases (the maintainer's agent)

1. Set the version in `version.blood` and `package.blood`, run `blood check`, `blood lint` and `blood test`, and push to `main`.
2. Push the tag `vX.Y.Z`. GitHub builds, signs, notarizes and publishes it, and updates the Homebrew cask.
3. Write the release notes on GitHub.
4. Run `scripts/release-to-source.sh vX.Y.Z`, which copies the release to source.tanstack.com. Nothing does this by itself.
