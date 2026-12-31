# Bloodson · design review

Baseline at 28514c9, before the parallel UI edits. I inspected the supplied 2160 × 1440 demo capture at its logical 1080 × 720 size, then traced the paths in [view.blood](../view.blood), [app.blood](../app.blood), [window.blood](../window.blood) and [demo.blood](../demo.blood). Behaviour below comes from the code. No real household was involved.

The easiest thing to find is Pause. Keep that. Also keep the tabular times, full names behind truncated labels, recognisable symbols, quiet list and one-window workflow. The principal risk is sending a command to the wrong room.

## 1. A room can change under the pointer

**Evidence.** “Living room + 1” and its two children sit far from the unnamed volume 32. Both Rooms and Music show an emerald selection. The plus beside another group invokes AddRoom for *every* member. Minus can remove the coordinator. On loss of the active group, `hear(.Rooms)` picks index zero when possible.

**Impact.** A listener trying to see what is playing in the bedroom can disturb everybody there. Even a correct click can hit a newly selected speaker after a refresh.

**Change.** Pin the named playback target directly to mute and volume. Switching target only inspects. Put grouping in Rooms with a source, checked individual members, immediate per-room volumes and a separate Apply Group action. Retain a missing target offline until explicitly changed. Address actions by stable IDs.

## 2. Selecting music interrupts playback

**Evidence.** Both a row and the playing indicator lead to `.Row(i)` and usually straight to `play_row`. The third row’s full-width tint resembles selection. There is no independent selection, drop position or visible queue action beyond playback.

**Impact.** Clicking to inspect, select or begin a drag can replace what the household hears. Duplicate songs and remote edits make index-only actions unreliable.

**Change.** Single click selects. Return, double-click and Play start music. Separate a playing glyph from selection and keyboard focus. Give the queue multi-select, drag and equivalent Move commands, Play Next, Remove, Clear and Save as Playlist. Revalidate the queue before writing.

## 3. The queue dominates even when listening

**Evidence.** The queue spans 848 pt. Ten rows occupy 400 pt. All playback metadata is constrained to the 112 pt bottom strip. The 80 pt placeholder and “Low Tide Radio” printed twice are correct for this fixture. Real artwork can already load. `show_art` replaces the texture without checking which request produced it.

**Impact.** The largest surface explains list order while the current source, artist and destination are separate. A late cover can identify the wrong song. At the minimum height the strip alone consumes 23% of the window.

**Change.** Start in Now Playing with a large square cover, one title, artist, useful album, scrubber and transport beside Up Next. Deduplicate metadata. Retain a compact player while browsing. Match images to household, target and track before upload. Show station identity and Live for streams.

## 4. The window ignores the Mac’s appearance

**Evidence.** `ink()` always returns dark green-tinted colours. Root, rail and deck are opaque. The standard window leaves the toolbar at its default. The only allowance for native chrome is 34 pt of top padding inside the scrolling rail.

**Impact.** The window stays dark when macOS changes, and adding glass behind the opaque root would produce no visible improvement. Scrolled content can enter the traffic-light area.

**Change.** Drive colours, native chrome, material and motion together from the system. Reserve a fixed unified title area. Reveal one native regular glass backdrop through navigation and toolbar regions. Keep lists, art and editors solid. Retain legible solid materials with Reduce Transparency and stronger outlines with Increase Contrast.

## 5. The tracks look like progress indicators

**Evidence.** `bar` draws a 6 pt fill without a thumb inside a 22 pt hit area. From the declared sRGB tokens, the empty rail against the deck is only **1.27∶1**. Arrow keys step 5% for both controls, so a single press on the 4:11 song skips about 13 seconds. Seek emits changes during drag. Repeat uses colour alone to signal All.

**Impact.** The range and grip are hard to find, precise positioning is difficult and dragging can send many seeks. A single two-second hold masks unrelated player reports.

**Change.** Use thumb sliders with explicit units, 30 pt targets and independent pending values. Preview seek locally and commit once. Send bounded volume updates. Add a dot and accessible state to active modes. Supply an exact value editor and step actions.

## 6. Trouble disappears before it can be fixed

**Evidence.** The dismissible notice expires after 24 ticks of 250 ms. Empty discovery gives advice without a retry. A nonempty host alone enables transport dispatch. On complete room loss `hear` clears the host and coordinator but can leave stale items, metadata and art visible.

**Impact.** Denied access, an unreachable speaker, an empty library and a failed fetch need different remedies. Stale controls can look live.

**Change.** Show the permission purpose before discovery. Distinguish confirmed denial from unknown reachability. Mark last-known data offline and disable writes. Keep failures beside the failed action with Retry or recovery guidance until resolved. Preserve drafts.

## 7. Pointer controls have no complete Mac equivalent

**Evidence.** The root declares transport, four destinations and Back. Rows expose spoken click labels, but there are no context menus or queue navigation commands. Generic range descriptions express elapsed time as a percentage. The reference Mac host lacks native adjustable slider actions.

**Impact.** Selecting, reordering, discovering shortcuts and hearing the current time all require more work than necessary.

**Change.** Preserve the established shortcuts, scope them below text entry and sheets, and expose the same commands in menus. Supply visible focus, keyboard alternatives to every drag, value-specific VoiceOver output and focus restoration. Test the host bridge before claiming accessibility support.

[Build specification and annotated implementation limits](SPEC.md) · [Now Playing](mockups/main-light.png) · [Group editing](mockups/rooms-dark.png)

