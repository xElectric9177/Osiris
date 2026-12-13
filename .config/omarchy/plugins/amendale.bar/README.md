# amendale.bar — Osiris floating-islands bar

Clone of the built-in `omarchy.bar` plugin, modified to render the bar as
separate floating pills ("islands": transparent background, thin glowing
accent-coloured outline, fully rounded) with gaps between them and the screen
edges, instead of one continuous bar strip.

**Based on the Omarchy 4.6 bar.** Everything except `Bar.qml`, `manifest.json`
and this README is byte-identical to stock (`/usr/share/omarchy/shell/plugins/bar/`).
`Bar.qml` is stock plus the changes below, each marked with an `// Osiris:`
comment — `diff` it against the stock file to see exactly what is ours.

## What's different from stock `omarchy.bar`

- **Island tokens and helpers** (`islandWidgetIds`, `islandSize`, `islandGap`,
  `islandPadding`, `islandCenterPadding`, `islandGlow`, `islandBreak`,
  `isIslandWidget()`, `islandRuns()`), next to `normalizePosition()`.
- **`IslandPill` / `IslandPills` components.** `IslandPills { list: … }` is a
  sibling declared *before* the section list it outlines (so it paints
  underneath) and draws one pill per *run* of widgets in that list.
  `islandRuns()` walks the list's slots: consecutive widgets share a pill, and
  a widget named in `islandWidgetIds` breaks the run and gets a pill of its
  own. Hidden (zero-width) widgets take no part, so a pill never wraps empty
  room, and the media pill simply disappears when nothing is playing.
- **Widgets with their own island:** `islandWidgetIds` is
  `["amendale.media", "amendale.shutdown"]`. Their `ModuleSlot` gets
  `Layout` margins of `islandBreak` toward each neighbour, which is what opens
  the gap between pills. This works **wherever the layout puts them** — the
  section lists themselves are untouched, so stock drag-and-drop, the widget
  pool and the tray drawer all keep working. (Before 4.5 this was done by
  splitting each section into two filtered `ModuleList`s; the new
  one-widget-per-key pool makes that both unnecessary and fragile.) The ids are
  the widgets' *current* plugin ids — re-clone one under another name and
  `islandWidgetIds` needs updating.
- **Left/right lists** are inset by `islandGap + islandPadding` instead of
  `Style.space(8)`, in both `horizontalBar` and `verticalBar`.
- **Center island:** one `IslandPill` inside `CenterSections`, wrapped around
  `centerBegin` + the center box + `centerEnd` (their real span off the box's
  edges, not the bar's midpoint — the two sides are rarely equally wide).
- **Hosted widgets keep their first-party services** (`entryShellFor()` /
  `entryShellComponent`, above `pluginBarApiFor()`). Since 4.5 the host hands a
  *replacement* bar a **service-less** shell facade for every third-party
  widget it shows, so `bar.shell.firstPartyServiceFor("omarchy.media")` inside
  `amendale.media` / `amendale.notifications` returned `null` — the media pill
  rendered nothing and the notification center lost Do Not Disturb. The host
  does grant the bar itself narrow proxies for exactly those services (idle,
  media, nightlight, notifications, remote-session); the wrapper forwards
  `firstPartyServiceFor()` to those and everything else to the host's own
  entry facade. **If a custom widget "loses" its service after an update, look
  here first.**
- **Double-click on empty bar space does nothing.** Stock cycles the bar
  background (clear → glassy → opaque) and persists it to `shell.json`. On a
  floating-islands bar "empty bar space" is most of the width, so a stray
  double-click silently turned the islands into a slab. The handler swallows
  the event; `omarchy bar background <opaque|glassy|none>` still sets it
  deliberately.

No longer needed (handled by stock 4.5, removed from the clone): the
non-`required` root properties, and the tray-drawer width compensation (the
tray no longer reserves room for its closed drawer).

## `shell.json` layout (4.5 schema)

4.5 replaced `centerAnchor` + one `center` list with three sections —
`centerBegin`, `center` (the box pinned mid-bar, i.e. the clock) and
`centerEnd` — replaced `"transparent": true` with `"background": "none"`, and
now draws every widget in listed order (the tray used to be pinned first in
`right`). Omarchy's own migrations **skip cloned bars**, so the repo's
`shell.json` was migrated by hand; an old `shell.json` shows an empty center
island. `amendale.shutdown` is listed first in `right` so its pill sits left of
the main right island.

## Updating after an Omarchy release

When an update changes the stock bar, re-base rather than patch: copy the new
stock `plugins/bar/` over this directory (keep `manifest.json` and this
README), then re-apply the `// Osiris:` blocks to the new `Bar.qml`. They are
small and self-contained by design. Check `omarchy-shell`'s log
(`qs -p /usr/share/omarchy/shell log`) after `omarchy restart shell`.

## Setup

```
omarchy plugin clone omarchy.bar   # creates ~/.config/omarchy/plugins/<user>.bar/
```

then overwrite the clone with this directory and set `"bar": {"id": "<user>.bar"}`
in `~/.config/omarchy/shell.json`. The shell hot-reloads plugin edits, but has
left stale objects behind after larger structural changes in testing — prefer
a full `omarchy restart shell` after editing `Bar.qml`.
