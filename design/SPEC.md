# Bloodson for macOS · next version

The listener should always know **what’s playing, where, and what the next click will change**. Give the music the largest surface. Keep the named destination and its volume together. Let people browse, select and prepare a group in silence.

This is the target behaviour for the next version. The [review](REVIEW.md) records the baseline. Final sections distinguish what Blood 0.0.28 supplies from work the app and host still need.

| Window study | Light | Dark |
|---|---|---|
| Now Playing and Up Next | [HTML](mockups/main-light.html) · [PNG](mockups/main-light.png) | [HTML](mockups/main-dark.html) · [PNG](mockups/main-dark.png) |
| Search across providers | [HTML](mockups/search-light.html) · [PNG](mockups/search-light.png) | [HTML](mockups/search-dark.html) · [PNG](mockups/search-dark.png) |
| Rooms with a pending join | [HTML](mockups/rooms-light.html) · [PNG](mockups/rooms-light.png) | [HTML](mockups/rooms-dark.html) · [PNG](mockups/rooms-dark.png) |
| Edit Alarm | [HTML](mockups/alarm-light.html) · [PNG](mockups/alarm-light.png) | [HTML](mockups/alarm-dark.html) · [PNG](mockups/alarm-dark.png) |

Static studies, 1080 × 720 at 1×. Open each HTML alongside [window.css](mockups/window.css) and [window.js](mockups/window.js). The fixtures extend the invented demo household. All art is generated geometry and all symbols in the studies are original paths. The wallpaper colours, chrome, shadows and blur are illustrative. Use the real Mac window, standard controls and system effects where available. No browser view ships. The two files per view are reference variants only.

## 1 · Window contract

Keep one resizable standard window, initial **1080 × 720**, minimum **860 × 480** pt. No tab strip. Preserve the last useful size, sidebar visibility and width, section and selected room ID per household. Clamp restored geometry to a connected screen. First successful discovery opens Now Playing. Restoring a window, navigating, switching target or pressing a row once must issue **zero playback commands**. Closing the app leaves speakers alone.

### Frame, sidebar and transport

- Use a unified toolbar from initial creation. Keep the native traffic lights, full-screen behaviour, system shadow, corners and inactive treatment. Reserve the leading 90 × 60 pt for the window controls, with the sidebar button at the trailing edge of the rail. Keep empty title space draggable, including double-click behaviour per system settings. No drag through fields or buttons. In full screen use the actual safe inset. Never draw traffic lights in Blood.
- The fixed 60 pt header aligns with both panes. Detail starts with 24 pt inset, optional Back and Forward, current page title, flexible drag space, a related action group, then Search. Sleep Timer and Sound are the normal pair. Alarms substitutes Add Alarm. Queue exposes Save as Playlist and queue actions in its content header. Use system overflow for actual toolbar items. With a custom row, drop text beside symbols first, then move secondary actions to the page’s existing action menu. Keep Search and Back reachable. Full title in help and accessibility.
- Sidebar inset 10. Under **Music** place Now Playing, Queue with total, Favorites, Playlists and Library. Under **Home** place Rooms, Alarms and Services. One selected destination, semibold with inset selection fill. Search temporarily replaces it. Only the middle list scrolls. Headings have 22 above, 6 below, 8 above the first. Sidebar toggle and output stay pinned. At heights below 520 use 4 above and 2 below with 30 pt rows.
- Reserve the bottom 108 pt for **output**. The upper button names one room, two on successive lines (“Living room” / “and Kitchen”), or the lead and “+ 3 rooms”. Its help lists everyone. A chevron opens a 300 pt chooser with a check beside the current output, group names, now-playing subtitles, then Manage Rooms. Choosing a different group inspects it. No joining. Below, show group mute, master slider and integer level. These always refer to confirmed members, even during a group edit.
- Allow hiding and resizing the rail. Hide moves the toggle after native controls and the named output to the toolbar, with a speaker icon, lead name, extra count and chevron. That popover starts with the same master slider. When space is short collapse Search to a magnifier that expands on focus. Preserve an accessible output name. Double-click the divider resets its width. Persist manual width, clamped to 176–280 and leaving ≥664 pt detail.
- Away from Now Playing, pin a 76 pt opaque player to the bottom of detail. Use 24 pt horizontal insets, a 44 pt cover and title/artist at left, a 148 pt central previous/play/next group and right scrubber with times. Both side columns share the remainder after two 20 pt gaps. Clicking artwork/title returns to Now Playing. Hide this strip when there is no playable source. Volume stays with the target. Never cover the last row.

### Layout by available space

All dimensions in points. Width bands use window width. Calculations use remaining detail width D after the actual sidebar. Centre capped content within D. Heights exclude no chrome unless explicitly stated.

| Rule | 860–959 | 960–1299 | 1300+, including 1600 |
|---|---:|---:|---:|
| Default rail / D at 860, 1080, 1600 | 184 / 676 | 208 / 872 | 244 / 1356 |
| Search resting / focused | 174 / 268 | 210 / 268 | 248 / 268 |
| Now Playing side insets / column gap / preview inset | 24 / 22 / 18 | 32 / 36 / 24 | 48 / 48 / 36 |
| Cover at 720 high, default rail | 333 | 386 | 412 |
| Browse side insets / search gap | 20 / 20 | 30 / 32 | 30 / 32 |
| Queue columns after position and art | Title over artist, time | Title, artist, time | Title, artist, album, time |
| Browse grid columns at default widths | 3 | 4 | 5 |

- At H ≥600, cap Now Playing at 1176 including padding. Split the inner width after the gap in ratio 1.22 to 1. Preview has a leading hairline and its own scroll. First column is centred vertically. Square side = min(first column, H − 308, 386 or 462 in the wide band). Title and seek match the cover width. For long translation or larger text, reserve actual measured controls first and shrink the square. Cap browse content at 1040, Rooms and Alarms at 742, queue at 1160. Grid uses 16 pt gutters and at least 176 pt per item, up to five columns.
- At H <600 use a single horizontal player centred in detail, max inner width 960, 24 pt side insets, two equal columns with a 28 pt gap. Art ≤min(column, H − 112). Place metadata, seek and transport in the second column. Up Next moves to Queue. At 860 × 480 the art is 300 pt. Keep all transport actions. Secondary screens get at least 344 pt between header and player. Scroll content, keeping sheet actions and pending group actions visible. At 1600 × 900 cap the cover at 462 and avoid stretching controls.
- At enlarged text sizes, if either search column falls below 280, stack provider sections. If a room name has <120, move its slider to a second line. If a form label plus value exceeds the row, stack them left-aligned. Never scale the window to fit. Support leading/trailing layout, local number and time formats and the locale’s first weekday. Keep media direction conventional.

## 2 · Colour, type and materials

### Follow macOS live

Read `bloodson.look.read()` before first presentation, at activation and on each existing 250 ms tick while visible. Redraw only on a changed value. `dark` sets palette, `WindowSpec.theme` and glass appearance together. `calm`, `solid` and `contrast` apply independently and cumulatively. Do this for every open surface on the same frame, retaining focus, drafts, selection, scroll and playback. **No settings, menus, shortcuts or persisted overrides for these four values.** Respect explicit system accent choices in standard controls, sidebar icons, selection and focus. Emerald is the brand default. Use system colours there when bridged, validate substituted pairs.

### sRGB tokens

| Semantic role | Light | Dark | Use |
|---|---|---|---|
| Paper | #FCFCFD | #1B1D20 | Detail, sheet |
| Group | #F1F3F5 | #26292D | Form group, compact player, hover |
| Rail | #E9EEEF | #24292D | Solid navigation |
| Raised | #FFFFFF | #303338 | Fields, popovers, plain buttons |
| Selection | #D5EEE3 | #184637 | Selected rows |
| Ink | #191C20 | #F5F7F8 | Primary labels, actions |
| Secondary | #545D66 | #B9C2CB | Metadata, placeholders, hours, counts |
| Emerald | #006849 | #5BE5B0 | Play, selected symbols, links, range fill, focus fallback |
| On emerald | #FFFFFF | #09291E | Only over solid Emerald |
| Error | #AB272E | #FF9D99 | Failure text and destructive verbs with icon or label |
| Attention | #7C4800 | #FFD18B | Warning text with explicit consequence |
| Track | #6B747C | #89949B | Range remainder, check outlines |
| Hairline | #DFE3E7 | #383D42 | Decorative rules only |
| Thumb / edge | #FFFFFF / #4A535A | #FFFFFF / #4A535A | Slider handle, 1 pt edge |
| Modal scrim | #14252A at 21% | #000000 at 40% | Only under modal content |

Measured WCAG contrast ratios, light / dark, for opaque pairs. Decode each channel at 0.04045 using sRGB, weight linear RGB by 0.2126, 0.7152, 0.0722 and divide lighter luminance + 0.05 by darker + 0.05. Rounded to two decimals. Minimum 4.5∶1 for all live text and 3∶1 for essential marks. On emerald over Emerald measures **6.83 / 9.85**.

| Foreground | Paper | Group | Rail | Raised | Selection |
|---|---:|---:|---:|---:|---:|
| Ink | 16.67 / 15.72 | 15.37 / 13.59 | 14.61 / 13.67 | 17.10 / 11.80 | 13.98 / 9.92 |
| Secondary | 6.53 / 9.36 | 6.02 / 8.10 | 5.72 / 8.14 | 6.70 / 7.03 | 5.48 / 5.91 |
| Emerald | 6.66 / 10.68 | 6.14 / 9.24 | 5.83 / 9.29 | 6.83 / 8.02 | 5.58 / 6.74 |
| Error | 6.69 / 8.47 | 6.17 / 7.33 | 5.86 / 7.37 | 6.86 / 6.36 | 5.61 / 5.35 |
| Attention | 7.36 / 11.86 | 6.78 / 10.26 | 6.44 / 10.31 | 7.54 / 8.90 | 6.17 / 7.48 |
| Track | 4.64 / 5.45 | 4.28 / 4.71 | 4.06 / 4.74 | 4.76 / 4.09 | 3.89 / 3.44 |

A real desktop behind glass changes the result. These numbers do not certify native translucent pixels. Test active/inactive over white, black, a bright photo and a saturated desktop. Use opaque Rail behind labels if the floor cannot be met. No text over cover art.

**Increase Contrast** uses opaque surfaces, Ink for secondary text, Track for visible boundaries at 1 pt, 2 pt Emerald selection outlines, 3 pt focus with a 2 pt Paper gap. Use Ink for error and warning copy with distinct icons. **Reduce Transparency** sets glass off, disables vibrancy, frost, gradients and glass shaders, fills the rail with Rail, toolbar with Paper, controls with Raised. Use the 1 pt Track outline on controls and no backdrop blur. Modal dimming may darken the underlying content without making the sheet translucent.

### Material stack

1. Open `.Standard` with `.Unified { sidebar_w }`. Use `Runner.with_window` on the host thread and call `Window.set_glass` on first open and material changes. Regular, glass opacity 1, frost opacity 0, tint alpha 0, tint RGB 0, corner radius 0, explicit Light or Dark. Check the returned bool. Failure uses the solid variant. macOS 26+ can supply NSGlassEffectView. Earlier systems fall back to behind-window NSVisualEffectView.
2. Leave the root transparent. Keep the rail and header as the only exposed regions of that continuous backdrop. Apply a neutral Rail underlay at 78% behind rail text as needed and fade the toolbar into Paper at its bottom. Use an opaque Paper rect behind every other detail pixel. The reference host hides its sidebar effect when whole-window glass is active. Its resize code can show the sidebar effect again, so verify resize and toggle, reapply glass after a changed sidebar width if needed. Never deliberately stack two backdrop effects.
3. Keep content, rows, selection, album covers, progress tracks, player, forms and sheet interiors solid. Prefer native toolbar controls. For custom tools use one shared raised shape per logical group. Optional `.Pill` is shader lighting only. Reserve `overlay: true` with `frost: 0.85` and Raised at 94% for a single transient popover over opaque content. Budget one node, system maximum eight. Disable frost on poor contrast or unavailable capability. No nested glass, clear glass, artwork tint, neon rim or persistent artwork blur.

### Metrics

Use SF Pro via the system face, optical sizing and standard tracking. Use tabular digits for time, volume, counts and queue positions. Keep real text editable, provide full untruncated strings to accessibility and help. Truncate at grapheme boundaries with a trailing ellipsis, preserving extensions, times, checkmarks and action columns. No scrolling marquee.

| Role | Size / line height | Weight |
|---|---:|---|
| Track title | 24 / 29 | Semibold |
| Page title | 20 / 25 | Semibold |
| Section, sheet, empty title | 17 / 22 | Semibold |
| Primary row, sidebar, album metadata | 14 / 19 | Medium or regular, selected semibold |
| Body, field, artist, button | 13 / 18 | Regular, action medium |
| Timestamps, section labels, help | 12 / 16 | Regular, headings semibold |

Base spacing 4. Use 4 for related lines, 8–12 between controls, 16 between groups, 24–32 for section margins. Hairline = one physical pixel. Continuous corners 6 thumbnails, 7 fields, 9 selection, 13 cover, 14 form group, 16 popover, 20 custom sheet. System window owns outer radius. Cover shadow black at 14% light or 36% dark, y 9 blur 22. No row shadows.

Icons 16–18 pt medium, transport 22–24 filled. Use familiar system symbols for standard actions and the original stepped wave for Now Playing. Every standalone symbol gets an action label and help after 600 ms including shortcut. Minimum interactive area 28 × 28, normal 32 × 32, main play 48, compact play 40, field visual height 28, slider hit height 30. Expand 17 pt checks and 34 × 21 switches inward to 30 pt targets without overlap. Sidebar rows 34 with 2 separation. Hover uses Group, pressed uses Selection with Ink, selected keeps fill plus weight, disabled uses Secondary with no hover and a reason. Active mode adds a dot, Repeat One also shows 1. Focus ring 2 pt outside with 2 pt gap. Inactive window keeps legible names and state, drops hover, uses neutral selection with check.

### Motion

One transition links compact and full playback. Crossfade the two representations over 160 ms ease-out at a fixed image ratio. Swap valid artwork over 140 ms. Use 100 ms hover and press release, 120 ms reorder gap and 180 ms sidebar resize, no overshoot. Use native sheet/popover animation where provided. Scrub and volume follow the pointer immediately. No idle waveform animation. Reduce Motion snaps all app transitions including cover swaps and scrolling, uses a static playing mark and “Loading…” text, and preserves the insertion line. Cancel in-flight transitions on preference changes.


## 3 · Interaction and screens

### Shared state rules

Keep navigation, playback and selection independent. Record household ID, confirmed target and members, source type and transport capabilities, playing occurrence, selected occurrence IDs, focus anchor, queue revision, pending edits and per-field confirmations. Address a room by UUID. A coordinator change need not mean a new group. Reconcile by membership. Queue position or URI alone cannot identify duplicate entries. If the service lacks stable IDs use revision plus occurrence within that snapshot and invalidate ambiguous selections after an external edit.

Tag every list, image, timer, search and status response with its source and request generation. Reject stale responses **before** touching the texture or visible state. Clear old artwork immediately on a target change. Retain each section’s navigation path, scroll anchor and selection. Preserve household-wide library browsing when changing room. Refresh target-specific queue, modes, level, track and timer. Cancel drags on target or revision change. On a failed write reread authoritative state. Avoid blanket holds on unrelated controls.

### First launch, discovery and recovery

| Condition | Surface and action |
|---|---|
| No prior discovery request | In detail show “Find your speakers”, “Bloodson uses your local network to find speakers and control playback.” and Continue. Keep Browse unavailable until a household exists. Continue initiates discovery and the system prompt. |
| System request | Supply a matching Local Network usage description in the app bundle. macOS owns the prompt, buttons and timing. Do not imitate the prompt or request access repeatedly. |
| Discovering | “Looking for speakers…” with an indeterminate indicator after 300 ms. Restore a remembered target only after verifying identity. A remembered address is a hint. Never resume playback automatically. |
| Confirmed denial | “Local Network access is off.” Offer Open System Settings and “Privacy & Security → Local Network → Bloodson”. Retry on return and allow manual Try Again. |
| Discovery finished empty or permission unknown | “No speakers found.” Suggest checking the same network, power and Local Network access. Offer Try Again and Help. A timeout is insufficient evidence of denial. |
| No previous target and multiple groups | Show chooser with available names and now-playing subtitles. Choose one to inspect. With one group enter directly. |
| Known room goes offline | Retain it with Offline icon and text. Freeze elapsed time, mark stale values, disable writes. Offer Retry and Choose Another Room. On reconnect refresh before enabling. Never silently switch to another room. |
| Fetch pending or failed | Keep known content during refresh. For initial load reserve rows, show “Loading…” after 300 ms. After 8 s show “Still waiting for Kitchen” with Retry. A retry supersedes the request. Show empty copy only after a successful empty result. |
| Action failed or partial | Show local persistent text such as “Kitchen didn’t join. Living room is still playing.” Give Retry for the failed part and Dismiss. Reconcile first, especially after a write timeout. Keep drafts. Never blindly retry an append or alarm creation. |

Network loss does not disable purely local navigation, viewing cached items, help or drafts. When the selected speaker still works but internet access fails, keep local play, room volume and the shared library available. Keep demo fully isolated, including search, artwork, discovery, updater and alarm writes.

### Rooms, volume and grouping

Rooms opens on the active group. Use a labelled section per group in normal mode, active first, then alphabetical. One 78 pt row per independently controllable room, 62 pt below 600 pt window height. Inset 18 pt, then columns of 20 pt for membership, 1 share for room identity (minimum 140), 1.15 shares for volume (minimum 165) and 30 pt for Sound. Gaps are 16 pt, or 12 in compact width. A bonded stereo pair is one row. Each row contains a room icon, name, playback or offline state, Mute, slider, number and Sound. Click a name to inspect that group. **Edit Group** opens the checklist in the study. Keep the order stable during edits, including when an entry goes offline.

1. Seed checks from the confirmed group. Header “Group with Living room”, trailing selected count. Indicate the playback source with “Group source”. Other checked rooms can leave, unchecked rooms can join. Changes affect only a draft. Show “Will join” or “Will leave” and a summary underneath. Explicitly name an interrupted source if a room already plays other music. Never add siblings implicitly.
2. Preserve at least one member. To remove the source, first select a replacement from confirmed members via Make Group Source. Enable this only when transfer is supported. Otherwise keep the source checked and explain how to choose another group. Unavailable rooms show Offline and retain confirmed membership.
3. Pin Cancel and Apply Group below the scrolling rows. Apply enabled only on a valid delta. A source change or navigation away with edits offers Keep Editing or Discard Changes. Cancel discards membership edits only. While applying, lock membership controls, read back actual topology and show individual failures. On stale topology show “Rooms changed elsewhere” and Reload Group. Keep still-valid deltas available for review. On success keep the chosen group and announce its members.
4. All **room** volumes and mutes are live even during a draft. Display “Volume changes take effect immediately.” The anchored **master** uses group-volume snapshot/set semantics to preserve balance. Never set each member to the master value. If only a group API exists, show unavailable individual levels with an explanation. Never approximate them with the group value.

Volume is integer 0–100 or the reported device limit. Leading minimum, 4 pt track, 14 pt thumb, 24 pt tabular number in a 30 pt hit area. Click the number for exact entry, Return commits a valid value, Escape restores the prior value. At a limit give the real maximum. Mute keeps the last value and changes the icon and spoken name. Do not silently unmute on drag. Update local numbers continuously, send at most once per 100 ms per target and flush the final changed value on release. On cancellation stop sending and reconcile. Only suppress older reports for the edited field until confirmed or for at most 2 seconds, then refresh and explain mismatches.

### Now Playing

Use one 1∶1 artwork allocation. Fit the image without stretching or cutting off titles. Never borrow the previous track’s art. Use a neutral Group square with an original wave or station symbol when missing. The generated covers in the studies are demo assets only. Below, title, artist · album, Favorite and More. Omit missing parts, repeated album/title and orphan separators. The star fills and its accessible verb changes when saved. Omit unsupported mutations.

Scrubber with 11 pt thumb, elapsed left, total right. Use seconds internally and show h:mm:ss for long items. Drag shows a local time preview and pins the thumb. Release issues **one** seek. Cancel restores the reported position. Controls in order Shuffle, Previous, Play/Pause, Next, Repeat Off → All → One. Reflect confirmed state and capability. While starting, show “Connecting…” and prevent duplicate starts. Paused holds time. A stream shows station, current program if present and Live in place of the scrubber. Remove unsupported seeking, skipping and modes. For an unknown finite duration use elapsed and “—”, without seeking.

Up Next shows succeeding queue occurrences in actual order, with 40 pt art, two lines and right-aligned duration on 62 pt rows. Queue opens the full list at the current item. A non-queue source with a saved queue uses “Queue” and “Resume Queue” explicitly. Never imply a radio station will advance into it. At end show “Nothing up next” and Add Music. If idle use “Nothing playing in Kitchen” and Browse Favorites or Search. Keep the target and its level available.

### Queue

Use a sticky content header with count, selected count when applicable, Play Next, Remove, Save as Playlist… and More containing Clear Queue…. Keep the count accurate (“200 of 413 loaded” while partial). Load the next page before the last 20 visible rows when paging exists. With a hard limit explain it and disable actions that require unseen items unless the speaker can operate on the entire queue. Never save a silent prefix.

Rows 48 pt, leading 28 pt position or playing wave, 32 pt cover, flexible titles, 52 pt duration, trailing 32 pt actions. At medium widths give title/artist 60/40 of flexible space. Wide uses 44/30/26 including album. Never sort playback order by column. A solid wave or pause glyph marks the current item. Selection is the inset fill. Keyboard focus is a ring. All three may coincide.

| Intent | Result |
|---|---|
| Click / Command-click / Shift-click | Replace / toggle / extend from anchor. Clicking empty space clears. Double-click or Return plays one occurrence. Never start a drag from a button. |
| Reorder | After 4 pt movement, drag the selected block in queue order. A 2 pt insertion line identifies the gap and a count follows the pointer. Scroll within 24 pt of either edge. Escape cancels. On drop adjust destination for removed rows above it. A drop inside the same block is a no-op. Preserve current playback identity and selection. |
| Move Earlier / Later | Move the block one position, disabled at the boundary. These and Play Next are available without dragging. |
| Play Next | Move selected existing occurrences immediately after the playing item in their original order. Do not duplicate. From browse or search insert new items. With no current queue item, insert at the front without starting. Disable for the currently playing occurrence and nonqueueable sources. |
| Remove | Remove selected occurrences after revision check, descending by position if required. Keep focus on the next surviving row or the previous last. If playback may change, confirm with the known effect before writing. Offer Undo only when an exact inverse is available against the unchanged revision. |
| Clear Queue… | Confirm “Clear 10 tracks from Living room and Kitchen?” State whether playback will stop. Cancel is safe default. Clear Queue is destructive. Verify total after write. |
| Save as Playlist… | Sheet names the entire queue and count. Focus Name. Trim space, reject blank or duplicate names, keep input after failure. Save creates a new playlist, leaving playback and order intact. Offer Show in Playlists after confirmation. |
| Empty or changed remotely | “Queue is empty” with Search and Browse Library. Revision conflict cancels the move, reloads, retains unambiguous selection and announces “Queue changed. Review the new order.” |

### Favorites, Playlists and Library

Shared browse header supports Back, Forward, title, count and List/Grid. Remember the choice per section. Default Favorites to artwork grid, Playlists to list with cover and count, Library to folders and tracks. Use 52 pt list rows, 36 pt thumbnails, a disclosure on containers and a distinct Play control only when playable. Grids put title and subtitle below square art. Folders use a folder symbol. Keep a service shortcut distinct from a playable item.

Single click selects. Open drills into containers and preserves scroll on return. Play on a finite item appends then starts that occurrence, preserving the existing queue. Play Next inserts. Add to Queue appends silently. Radio starts a separate live source while preserving the stored queue. Show the destination in help and in any interrupt confirmation. Provide Add to Favorites or Remove from Favorites where supported. Removing a favorite never deletes its music. Missing permission or an unsupported service opens recovery guidance.

- Favorites empty → “No favorites yet” with Search. Explain the star on a track.
- Playlists empty → “No playlists yet” with Save Queue as Playlist… when the queue has items, otherwise Browse Library. A saved empty playlist says “This playlist is empty.”
- Library empty → “No shared music folders” and setup help. An empty subfolder offers Back. An unreachable share keeps the path and offers Retry. A list failure never becomes an empty folder.

### Search and Services

Use a trailing editable Search field, magnifier, persistent accessible name “Search Apple Music and radio” and Clear when nonempty. On focus remember the previous destination. Show All / Apple Music / Radio as a keyboard-operable single-choice control. Before typing show “Find songs, albums and radio stations” and explain that search words go to the selected providers and the Apple lookup uses the store country. Do not store history by default.

Debounce 300 ms after committed typing, skipping composition and whitespace-only queries. Return submits immediately. Key results by query, country, provider and request number. Ignore obsolete replies and preserve provider ordering. All shows Apple Music songs and albums with explicit type on the left, stations with available genre or location on the right, ratio 1.15∶1. Each section shows its own loading, count when useful, empty and retry states. One scope fills the width. Use 64 pt rows with 42 pt art and More. A focused query owns text shortcuts. Down moves to the first result. Escape clears first and then restores the prior destination.

Offer Play, Play Next, Add to Queue for eligible music, Open for browsable albums and Play Station for radio. Never queue a live stream as a song. Results can exist without playback authorisation. If unlinked, give “Connect Apple Music to play this” and Show Services. If a search fails keep successful results and retry only the failed provider. For no matches show “No results for ‘harbor’” and Clear Search. State provider result limits when known.

**Services** groups rows under Connected, Available to Connect and, when necessary, Status Unknown. Display name, explicit status with symbol, services supported by the household and a trailing Manage…, Set Up… or Check Again. Show “Needs attention” with recovery for expired access. A working public search or a missing account reference alone proves neither connection nor disconnection. Resolve from household evidence, otherwise label uncertainty. Offer Set Up… only with a supported handoff, otherwise show setup instructions and Refresh. Never collect service passwords or display tokens. Preserve the pending search on return. If no connections, explain available sources. If the catalog cannot load, keep last verified state marked stale.


### Alarms

List scheduled alarms by local start time under Morning (before noon), Afternoon (noon to 17:59) and Evening (18:00 onward), omitting empty groups. Each 84 pt row has localised time, room, repeat summary, enabled switch and an Edit action on focus/hover. Switches commit independently, disable while pending and revert with Retry on rejection. Keep disabled schedules readable. “No alarms” offers Add Alarm. If the household clock or alarms cannot be read, show Retry with stale schedules read-only. Do not create local substitutes for speaker alarms.

**Add Alarm / Edit Alarm** is a window-modal sheet, 488 wide, max height H − 32. Insets 24 horizontally, 22 top, 20 bottom. Fix the title and trailing Cancel / Save actions. Scroll only the field group, bringing a focused error into view. Normal rows 48 high, repeat 54. Keep 10 between buttons, minimum 78 wide. Outside clicks do nothing. There is only one sheet. Changes stay local through validation.

| Field | Contract |
|---|---|
| Time | Local hour, minute, period if appropriate. Select a segment, type or step. Respect 12/24-hour settings. For new alarms propose the next full hour in the household time zone. |
| Repeat | Seven localised weekday toggles in locale order with full spoken names. None means Once at the next occurrence, all means Every Day. Show the actual next date. Never silently coerce an unsupported combination. |
| Room | One available room, initially the target’s lead. Preserve unavailable saved choices with a warning. |
| Music | Saved playable favorite or supported built-in chime. Present the picker in place with Back. Preserve the existing source if absent from the latest list. Require a valid choice for a new alarm. |
| Volume | 0–100 subject to speaker limits, default 20 capped to limit. At 0 show “This alarm will be silent.” No preview and no write to live volume. |
| Duration | 15, 30, 45, 60 minutes or Until Stopped when supported. Default 30 minutes. Preserve other existing durations exactly, using a custom minute field within reported limits. |
| Include grouped rooms | Default off. When on explain “Also plays in rooms grouped with Bedroom when the alarm starts.” Show only if supported. |
| Enabled | Default on for new schedules. Preserve existing value. Disabled summary says “Alarm saved turned off.” |

Validate before sending. Footer previews next occurrence, room and time zone when different from the Mac. Use the speaker’s clock and daylight-saving behaviour. If unknown, omit speculative dates. Disable Save on invalid, unchanged or pending forms. Focus the first invalid value with an inline reason. Save once, verify by ID, then restore focus to the row. Keep unsaved input on failure or a conflicting remote edit. Offer Reload or Keep Editing. Dirty Cancel, Escape, close or quit replaces the footer with Keep Editing / Discard Changes. Delete Alarm… is a separate confirmed list action.

### Sleep timer and sound

Use one nonmodal anchored popover at a time, 8 pt from the source, 12 pt internal padding, flip to fit, ≥8 pt from window edges. Escape or outside click closes and restores focus without undoing acknowledged changes. Do not dismiss a draft silently. Close when the target changes. Avoid popovers from popovers.

- **Sleep Timer** opens a 280 pt popover naming the confirmed group, current status, Off, 15, 30, 45, 60, 90 minutes and Custom… (whole minutes within device bounds). Selecting a preset starts or replaces the speaker timer. Custom uses an inline value and Start. Active state gives the remaining time, local end time, Cancel Timer and a dot on the moon. Refresh from the speaker on open, activation and expiry. Never infer expiry from Mac sleep alone. When unavailable, state why. On error retain the last confirmed deadline.
- **Sound** opens a 336 pt popover for a named room. The toolbar version includes a room selector when grouped. A Rooms row preselects its room. Bass and Treble use −10…+10 integer sliders with zero tick and exact value. Respect reported ranges. Loudness and Crossfade use switches. Verify scope before labelling. For transport-level crossfade explicitly show “Crossfade · Living room and Kitchen” and apply only at group scope. Never claim independent room control for a group-only function. Changes are immediate with per-field feedback and rollback. While loading disable unresolved values. Unsupported controls explain why. Reset Sound… confirms the affected room and only resets supported fields to known defaults.
- These are speaker controls. Keep them in context. If global app preferences become necessary use a separate standard Settings window and ⌘, with live changes. Do not ship an empty settings window or duplicate macOS display settings.

### Updates

Show an inline notice below the toolbar only for a verified staged release. “Bloodson {version} is ready” with Restart and Update and Later. Never interrupt listening or discard a draft. Later hides that version for this session. Keep Check for Updates… available in the app menu, with an equivalent Help action when custom menu integration is unavailable. A manual check shows Checking…, current version, up to date, unavailable in this build, access required or a retryable failure. Automatic checks stay quiet when nothing is ready. Block repeated install while replacing. On verification failure retain the current app, report “The update couldn’t be verified” and offer Check Again. Restart only after explicit action and successful replacement. Restore window state without starting playback.

## 4 · Commands and accessibility

### Routing and keyboard map

Dispatch once in order of modal form, open menu/popover, composing or editing field, focused control, active list, window, system. Editors keep native text navigation, selection, undo and spaces. When an editor owns focus, a media shortcut must never steal its arrow keys. Sheet shortcuts cannot reach the parent. Tab / ⇧Tab traverses enabled controls using macOS Keyboard Navigation behaviour. One stop per list and segmented group, arrows within. Use the same command registry for shortcuts, menu enablement and buttons.

| Context | Keys | Result |
|---|---|---|
| App | ⌘Q, ⌘H, ⌥⌘H, ⌘M, ⌘W, ⌃⌘F | Quit, hide, hide others, minimise, close, full screen. Respect unsaved work. |
| Edit | ⌘Z, ⇧⌘Z, ⌘X/C/V/A | Undo/redo when supported, cut/copy/paste/select all in editable text. ⌘A in Queue selects all addressable items. |
| View | ⌃⌘S, ⌘0, ⌘1…4, ⌘5…7 | Toggle sidebar, Now Playing, Queue, Favorites, Playlists, Library, Rooms, Alarms, Services respectively. |
| Navigate | ⌘[ / ⌘], Escape, ⌘R | Back / Forward, dismiss innermost transient or Back, refresh current view. No mutation on refresh. |
| Search | ⌘F, Return, ↓, Escape | Focus and select query, submit, enter results, clear then return. Left/right in the scope group changes provider. |
| Playback | Space, ⌘← / ⌘→, ⌘↑ / ⌘↓ | Play/pause unless a control owns Space, previous/next, master volume ±3. Keep standard window minimise on ⌘M. |
| Playback options | ⇧⌘M, ⇧⌘S, ⇧⌘R, ⌥⌘T, ⌥⌘E | Mute/unmute target, shuffle, cycle repeat, Sleep Timer, Sound. Use only outside editors and modal windows. |
| Controls | Space, Return, Escape | Toggle or press, perform default action, cancel current edit/drag. In a sheet Return saves only when valid and no picker/editor consumes it. |
| Sliders | ←/↓, →/↑, ⇧ with arrow, Home / End | Decrease/increase by 1 volume or tone unit, 5 s seek. Shift uses 5 units, 2 tone units or 30 s. Home/End use bounds except live volume, where exact numeric entry is required for jumps to maximum. |
| List/grid | Arrows, Home/End, Page Up/Down, typing, Return | Move selection, first/last, scroll by viewport, type-ahead, open/play single selection. Sidebar arrows change destination. A room name inspects only. |
| Queue | ⇧↑/↓, ⌘-click, ⇧-click, ⌘A, Escape | Extend, toggle, range, select all, clear. For disjoint keyboard selection use ⌥↑/↓ to move focus only and ⌥Space to toggle the focused row. |
| Queue and music | ⌥⌘↑/↓, ⇧⌘P, ⌘Delete, ⌘S | Move earlier/later, Play Next, remove selection in Queue, Save Queue as Playlist. Clear Queue… requires the menu or visible action. |
| Rooms | Space on member, ⌘Return, Escape | Change check, Apply Group, cancel membership edit. Volume is independent. |
| Alarms | ⌘N, Return, Space on switch, ⌘Delete | Add when in Alarms, edit selection, enable/disable, confirm deletion. In time field ←/→ selects segment, ↑/↓ steps. |
| Menus | ⇧F10 or Actions button, ↑/↓, →/←, Return, Escape | Open contextual actions, navigate, open/close submenu, choose, dismiss. Preserve VoiceOver’s own commands. |

Place About, Check for Updates…, Hide and Quit in Bloodson. Use File for new alarm, Save Queue as Playlist… and Close. Keep Edit standard. View owns destinations, navigation and sidebar. Playback owns transport, volume, timer and sound. Queue owns row actions. Retain Window and Help. Mirror keyboard equivalents, check toggles, disable unavailable menu-bar commands. Ellipsis means further input is required. No custom global hotkeys.

### Secondary click and Control-click

Target the clicked row. Preserve multi-selection if it contains the clicked row, otherwise select that row first. Do not play on menu open. Offer identical actions through a visible More button or the menu bar. Hide inapplicable context actions. Put destructive items last, after a separator.

| Object | Commands in order |
|---|---|
| Playing title, artwork | Show in Queue, Add to Favorites / Remove from Favorites, Sleep Timer, Sound |
| Up Next or queue rows | Play, Play Next, Move Earlier, Move Later, Add to Favorites, Remove from Queue |
| Queue background | Save as Playlist…, Clear Queue… |
| Track, album, playlist, folder | Open when browsable, Play, Play Next, Add to Queue, Add to Favorites / Remove from Favorites |
| Station or service shortcut | Play Station or Show Service, Add to Favorites / Remove from Favorites |
| Room or group | Control This Group, Edit Group, Make Group Source when eligible, Mute / Unmute, Sound, Sleep Timer |
| Volume or tone value | Set Value…, Mute / Unmute for live volume, Reset to Zero for tone |
| Alarm | Edit Alarm…, Turn On / Turn Off, Delete Alarm… |
| Service | Manage… or Set Up…, Check Again |
| Search text | Standard text-edit menu, Clear Search |

### VoiceOver contract

Use native roles and separate name, state, value and action wherever possible. Examples below describe the resulting utterance, not a string to repeat on a second node. Hide ornamental symbols, duplicate cover thumbnails and backgrounds. Keep a single accessible element for each compound row plus separately actionable children. Focus order is toolbar, sidebar destinations, output, content, compact transport. Follow visual reading order within regions. Open a modal at its first field, hide the parent from traversal, wrap focus and return to the invoker on dismissal. Refocus a surviving neighbour after removal. Never move focus on polling.

| Element | Role, example and action |
|---|---|
| Navigation | List “Music”, row “Queue, 10 tracks, selected”. Button “Hide sidebar”. Heading “Rooms”. |
| Target | Pop-up button “Playback destination, Living room and Kitchen, 2 rooms”. Button “Mute Living room and Kitchen”. |
| Room | Row “Workshop, idle”. Checkbox “Include Workshop in Living room group, checked, pending”. Slider “Workshop volume, 18 of 100”. Button “Sound for Workshop”. |
| Music | Image “Artwork for Soundings by The Quiet Mile”. Button “Pause in Living room and Kitchen”. “Shuffle, off”, “Repeat, all”, “Add Low Tide Radio to Favorites”. |
| Seek | Slider “Track position, 1 minute 49 seconds of 4 minutes 11 seconds”. Adjustable in seconds, live streams expose static “Live”. |
| Queue | Row “3 of 10, Low Tide Radio, The Quiet Mile, 4 minutes 11 seconds, playing”. Selected reported separately. Expose Play Next, Move Earlier, Move Later and Remove. |
| Search | Search field “Search Apple Music and radio”. Button “Clear search”. Choice “Radio, selected”. Row “Harbor FM, radio station, Brighton”. “Actions for Harbor FM”. |
| Services | “Apple Music, connection unknown”. Button “Check Apple Music again”. |
| Alarm | “Bedroom, weekdays at 7:15 AM, enabled”. Dialog “Edit Alarm”. “Monday, checked”. “Alarm volume, 22 of 100”. “Include grouped rooms, off”. |
| Sound and timer | “Bass in Kitchen, plus 2, range minus 10 to plus 10”. “Loudness in Kitchen, on”. “Sleep timer for Living room and Kitchen, 23 minutes remaining”. |
| Recovery | “Kitchen offline. Playback controls unavailable.” Button “Retry Kitchen”. “Bloodson {version} is ready”. Button “Restart and update Bloodson”. |

Announce target changes, completed reorder (“Moved Copper Wire to position 4”), committed group changes, results count after completion and recoverable errors politely once. Read failed validation at the invalid field. No live announcements for progress ticks, pointer movement, background refresh or every timer minute. Provide meaningful labels even with missing metadata.


## 5 · Engineering boundary

Checked against the local reference tree `/tmp/blood-src-probe/pkg/ui` and installed `~/.blood/default/share/skill/pkg.sig`. Paths in this table are relative to that reference tree. These are source observations. The studies do not establish runtime parity.

| Area | Confirmed in source | Work still needed |
|---|---|---|
| Window | `app/spec.blood`, `app/runner.blood`, `window/shell.blood` expose Standard, minimum size, live sidebar width, theme, host access and glass. `mac/shell_mac.m` creates an empty NSToolbar, manages full screen and native controls. | Blood draws the toolbar contents. No exposed native toolbar-item configuration, automatic item overflow or native split-view divider found. Implement resizing and fallback actions. Test hit regions, dragging, restored position and full-screen transitions on device. |
| System display | [look.blood](../look.blood) and [mac/look.m](../mac/look.m) expose system appearance and all three accessibility flags. `abi.blood` defines GlassKnobs. `style.blood` and `README.md` cover glass, frost, clipping, hover, pressed and spring styling. | Wire live invalidation. The four flags do not include user accent, system focus colour or text-size preference. Extend the bridge for exact system values. Per-node lighting is rendered by Blood. No per-node native NSGlassEffectView API found. Exact animation timings need an app clock or tuned spring, with Snap when calm. |
| Content and input | `view.blood` has grid/list/scroll, text_field, system_symbol, image_styled, on_key, on_input, on_right_click and on_drag. InputEvent includes modifiers and Down.clicks. `kit/` includes menu, slider, checkbox, switch, select, tooltip and popover. | Build selection, insertion, autoscroll, multi-select, exact value and time editing, paging and stable keys in app state. Input counts use 400 ms and 4 pt, so platform double-click timing needs a host change. Map Control-click explicitly and suppress primary action. No native NSSearchField or NSDatePicker binding verified. |
| Menu and sheet | `menu.blood` provides a model and codec. `mac/shell_mac.m` supplies basic App, Edit, View and Window menus. `Window.show_alert` uses NSAlert for a simple confirmation. `kit/dialog.blood` and `kit/popover.blood` draw overlays. | No public installation path for custom NSMenu items, arbitrary native form sheets or NSPopover found. Extend AppKit for full fidelity. In the meantime expose commands in-window, build a viewport-sized blocking overlay with scoped commands and explicit focus handling. Stock dialog is 420 pt wide and dismisses on scrim click, so it needs adaptation for the alarm editor. |
| VoiceOver | `view.blood` supplies describe_label, describe_heading, describe_switch, describe_range, describe_live_polite, describe_traversal and request_a11y_focus. `ui.Cmds.focus` controls keyboard focus separately. `mac/a11y_mac.m` maps lists, buttons, checks, text input and announcements. | The inspected Mac role map lacks a dedicated slider and maps dialogs to groups and headings to static text. No AX increment/decrement handlers found. Add native range/value actions, dialog hierarchy and custom row actions. Until then expose value text, exact entry and labelled Increase/Decrease buttons in the value editor and visible Move actions. Verify with VoiceOver, including focus trapping and restoration. |
| Data and OS | The baseline has one image handle, one global hold and index-based rows. [catalog.blood](../catalog.blood) exposes songs, albums, stations and a combined error. [keeper.blood](../keeper.blood) and [update.blood](../update.blood) distinguish preparation and installation. | Cache thumbnails by stable key, release textures on eviction and budget visible rows. Split provider state before independent retry or scope-specific requests. A URI account hint is incomplete evidence. Verify device capabilities for grouping, writes, service setup, alarm constraints, crossfade scope and undo. The four display flags give no permission status or Settings deep link. Treat denial as unknown without reliable OS evidence. |

### Acceptance checks

1. Use only the isolated demo and synthetic responses. At 860 × 480, 1080 × 720 and 1600 × 900 check the long reservoir title, a 30-character room, missing art, one room, 20 rooms, duplicate tracks, empty and 413-item queues. Test at 1× and 2×. Slide the divider and hide/show the sidebar. No overlap or inaccessible actions.
2. Switch system appearance while a draft, a popover and a scrolled queue are open in separate passes. Check all combinations of the three accessibility flags in both appearances. Verify text on actual glass, active/inactive window, sidebar resize, older macOS fallback and zero motion when reduced. Confirm the selected target and drafts survive.
3. Inspect the mock command log. Selection, drag cancellation, Alarm volume and Cancel Group produce no unintended writes. Confirm one seek per release, bounded volume traffic and no wrong-recipient command after a discovered group disappears. Inject a late cover, partial join, reordered duplicate, conflicting alarm edit and lost save acknowledgement.
4. With keyboard only, locate a room, set an exact level, queue two songs, reorder, save a playlist and edit weekdays. Repeat with VoiceOver and Full Keyboard Access. Check labels and values once, no time chatter, no background activation through a sheet and predictable return focus.
5. Simulate denied/unknown permission, a search provider timeout, missing service link, live radio, update unavailable, verification failure and offline recovery. Ensure a draft survives and every visible Retry targets the correct operation.

## Apple guidance consulted

- [Designing for macOS](https://developer.apple.com/design/human-interface-guidelines/designing-for-macos), [Liquid Glass](https://developer.apple.com/documentation/technologyoverviews/liquid-glass), [Adopting Liquid Glass](https://developer.apple.com/documentation/technologyoverviews/adopting-liquid-glass) and [Materials](https://developer.apple.com/design/human-interface-guidelines/materials) inform the separation between controls and opaque content.
- [Windows](https://developer.apple.com/design/human-interface-guidelines/windows), [Sidebars](https://developer.apple.com/design/human-interface-guidelines/sidebars), [Toolbars](https://developer.apple.com/design/human-interface-guidelines/toolbars) and [Search fields](https://developer.apple.com/design/human-interface-guidelines/search-fields) inform the window hierarchy, hideable rail and trailing search.
- [Menus](https://developer.apple.com/design/human-interface-guidelines/menus), [The menu bar](https://developer.apple.com/design/human-interface-guidelines/the-menu-bar), [Context menus](https://developer.apple.com/design/human-interface-guidelines/context-menus), [Keyboards](https://developer.apple.com/design/human-interface-guidelines/keyboards) and [Sliders](https://developer.apple.com/design/human-interface-guidelines/sliders) inform equivalent actions and precision.
- [Popovers](https://developer.apple.com/design/human-interface-guidelines/popovers), [Sheets](https://developer.apple.com/design/human-interface-guidelines/sheets), [Settings](https://developer.apple.com/design/human-interface-guidelines/settings) and [Privacy](https://developer.apple.com/design/human-interface-guidelines/privacy) inform dismissal, committed edits and contextual permission requests.
- [Dark Mode](https://developer.apple.com/design/human-interface-guidelines/dark-mode), [Color](https://developer.apple.com/design/human-interface-guidelines/color), [Typography](https://developer.apple.com/design/human-interface-guidelines/typography) and [Accessibility](https://developer.apple.com/design/human-interface-guidelines/accessibility) inform automatic adaptation, legibility and alternative input. Dimensions, colours, shortcuts and fixture data here are Bloodson design decisions.

