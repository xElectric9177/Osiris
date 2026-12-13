# Changelog

Notable changes to this config, newest first.

Format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/).
Versions are milestones for how much of the desktop changed — this is a
personal config, not an API, so semver is followed in spirit rather than to
the letter.

## [v0.8.2] — 2026-12-13

Re-ports the cloned plugins to **Omarchy 4.6**, which refactored the shell and
left the 4.5 clones running broken code — on 4.6 the bar failed to load at all
(no bar, no widgets) and the launcher menu crashed when opened.

Done with the three-way-merge playbook in `CLAUDE.md` (old stock from
`/var/cache/pacman/pkg/omarchy-4.5.0-3`, new stock from 4.6.1), re-applying the
`// Osiris:` customizations on top of the new stock files.

### Fixed

- **The bar now loads on Omarchy 4.6.** 4.6 removed the `ScreenMoveRemap` shell
  type and the whole center-section "peek reveal" system (including the
  `PluginBarApi.centerSectionRevealHeld` / `_centerHoverRevealSuppressed`
  properties) that the 4.5 bar relied on; referencing them aborted the bar's
  construction, so it fell back to stock and then rendered nothing. `amendale.bar`
  is re-based on the 4.6 stock bar, keeping the floating-island look
  (`IslandPill` / `islandWidgetIds`) and dropping the retired peek-reveal code.
  Inactive tray indicators now reveal via 4.6's own `hoverRevealHeld`.
- **The launcher menu no longer crashes on open** (`Maximum call stack size
  exceeded`). `amendale.menu` is re-based on the 4.6 menu, keeping the
  bar-anchored drop (`barInset` / `barDrop`) and the spring-drop open animation,
  while adopting 4.6's `wideMenus` map, the new `rowListHeight` signature, the
  keybindings-load guard, and right-/back-click "go back". Its bar button now
  toggles through `bar.shell.toggle(…)` (still targeting the clone id
  `amendale.menu`).
- **The now-playing pill works again.** `amendale.media` is re-based on the 4.6
  media widget, keeping the cava spectrum, interpolated track position, the
  imperative title-scroll, and the rounded album art, while adopting 4.6's
  `acceptsUnderFullscreen` / `scrolling` contract and its `albumArt` placeholder
  wiring.
- **The idle lock** (`amendale.lock`) re-based on the 4.6 locker (no conflicts).
- Picked up 4.6's new **passwordless-login** tray indicator.

### Notes

- `shell.json` needed no change — the schema is still version 1 with the same
  bar-layout shape.

## [v0.8.1] — 2026-11-11

Moves the live wallpaper onto Omarchy's own wallpaper engine.

### Changed

- **The live video wallpaper now plays through Omarchy 4.5's built-in wallpaper
  engine (OWE)** instead of a bundled `mpvpaper` process. The theme ships the
  video (`1-osiris-live.mp4`) as its default background, and OWE takes it from
  there — owning its own surface, pausing in fullscreen, GPU-decoding (vaapi),
  and surviving shell restarts on its own. Every problem the old setup worked
  around (the `-l bottom` layer trick to avoid being buried by a shell restart,
  the MPRIS/`load-scripts=no` suppression, the `hwdec` CPU fix, the post-boot
  relaunch) is now handled natively.
- **The static still is kept as a selectable alternate.** The two backgrounds are
  numbered (`1-osiris-live.mp4`, `2-osiris-live-still.png`) so the video is the
  default; `omarchy theme bg next` toggles to the still (handy on battery).

### Removed

- **`mpvpaper` dependency**, the `osiris-live-wallpaper` launcher, and its
  `theme-set.d` / `post-boot.d` hooks. `install.sh` and `install-theme.sh` no
  longer check for or install `mpvpaper` — the wallpaper needs no extra package
  on Omarchy 4.5.

## [v0.8] — 2026-11-10

Ports Osiris to **Omarchy 4.5**, which rewrote most of the shell underneath it.

### Changed

- **`amendale.bar` re-based on the 4.5 bar.** 4.5 replaced the bar's layout
  model (pooled widgets keyed per entry, `centerBegin`/`center`/`centerEnd`
  instead of `centerAnchor`, a full-screen bar surface). The islands are now a
  small set of `// Osiris:` additions on top of the stock `Bar.qml` rather than
  a restructured copy: pills are drawn behind the stock section lists, and a
  widget gets its own island (media, shutdown timer) through slot margins
  instead of by splitting its section in two — so stock drag-and-drop and the
  tray drawer work unmodified. See the plugin README.
- **`shell.json` migrated to the 4.5 schema** (`centerBegin`/`center`/
  `centerEnd`, `background: "none"`, explicit tray position). Omarchy's own
  migrations skip cloned bars, so an un-migrated config showed an empty center.
- **`amendale.menu`, `amendale.lock`, `amendale.media` re-based on 4.5** with
  their customisations carried over (menu hung off the launcher island with its
  slide-in; lock screen clock/date/username; media pill visualiser, progress
  and rounded art). They pick up upstream's i18n, fingerprint handling, sharper
  overlay mapping and image decoding along the way.
- **Popup slide animation re-targeted.** 4.5 gave `KeyboardPanel`/`PopupCard`
  their own fade-and-grow and a morph between panels, which moved every anchor
  the patch used. The slide is now layered on top of that (a `Translate` on the
  card, leaving the morph's `x`/`y` alone) and honours reduce-motion.

### Fixed

- **Media pill and notification-center DND inside a replacement bar.** 4.5
  hands third-party widgets hosted by a cloned bar a service-less shell, so the
  media pill vanished and Do Not Disturb stopped toggling. `amendale.bar` now
  forwards the narrow first-party service proxies the host grants the bar.
- **Notification center reads the new history store.** 4.5 keeps history in a
  single `history.json` (24 h retention) that plugins cannot edit, instead of
  one file per notification. The center reads that file and tracks "clear" /
  "clear all" in its own `~/.local/state/osiris-notification-center.json`.
- **Patchers no longer keep a stale backup.** `osiris-popup-animation` and
  `osiris-menu-applibrary-patch` kept the *first* backup they ever took, so
  after an `omarchy update` a `revert` (or a re-apply over a patched file)
  would have restored the previous Omarchy's file over the new shell. Backups
  are now refreshed on every apply and only trusted while the installed file
  matches a recorded hash. They also hand `~/.local/state/osiris` back to the
  user instead of leaving it root-owned.
- **Discord theme:** the chat-divider override follows Discord's renamed class.

### Removed

- `amendale.bar/indicators/Dictation.qml` (dropped upstream).

## [v0.7] — 2026-10-20

### Fixed

- **Launcher menu's Apps list survives `omarchy update`.** The cloned
  `amendale.menu` plugin lost its Apps list ("Nothing here yet") whenever an
  update reset the packaged `shell.qml`: a cloned manifest crossing the panel
  Instantiator arrives with its `kinds` as a QVariantList, so the stock
  `manifestHasKind`/`pluginShellFor` misjudge it and hand the menu
  `appLibrary: null`. New `osiris-menu-applibrary-patch` (with `apply`/`check`/
  `revert`) patches both functions, and a `post-update.d` hook re-applies it
  after every update. This is omacom/omarchy PR #10785, **closed unmerged**, so
  it is carried here rather than waited on. `install.sh` offers it (default
  *yes*). Same self-re-patching approach as the popup animation — it rides
  upstream fixes instead of freezing a vendored `shell.qml`.

## [v0.6.2] — 2026-09-30

### Fixed

- **`amendale.shutdown` adopts upstream timer fixes** from Gamers Need Sleep
  [v0.1.0](https://github.com/xElectric9177/gamers-need-sleep/releases/tag/v0.1.0):
  the specific-time pre-warning no longer drifts from the action across suspend
  (calendar target instead of a monotonic timer), the countdown ring is anchored
  at arm-confirmed time, and a stale Hibernate selection falls back to Power Off
  when there is no swap. No change to the glue tracked here — `install.sh` re-fetches
  `core/`+`ui/` from the GNS `main` branch, so the fixes land on the next install.

## [v0.6.1] — 2026-09-30

### Changed

- **`amendale.shutdown` no longer vendors the timer engine.** The shared `core/`
  and `ui/` are now fetched from the standalone
  [Gamers Need Sleep](https://github.com/xElectric9177/gamers-need-sleep) repo by
  `install.sh` (git clone, or curl tarball) into the installed plugin dir, instead
  of being committed here. This repo tracks only the Omarchy glue
  (`manifest.json`, `BarWidget.qml`, `OmarchyTheme.qml`); `.gitignore` keeps the
  fetched `core/`/`ui/` out. To change the timer's behaviour or look, edit the GNS
  repo and re-run `install.sh`.

## [v0.6] — 2026-09-30

Adds a shutdown/sleep timer to the bar.

### Added

- **Shutdown/sleep timer pill (`amendale.shutdown`).** A power-glyph pill that
  drops down a timer to power off, restart, suspend or hibernate — either after a
  countdown or at a specific local time. The set time fires at the local wall
  clock (scheduled via `systemd-run --user`'s `OnCalendar`, so e.g. 23:00 BST
  fires at 23:00 BST, not UTC); no root is needed (logind/polkit), and aborting
  just stops the transient unit. The drop-down has both modes, the four actions,
  force / wall-broadcast / desktop-notification toggles, a live command preview,
  an active countdown ring with an abort button, and a `block`-mode inhibitor-lock
  warning. It inherits the live Omarchy theme.
  - The widget is vendored from the standalone **Gamers Need Sleep** project
    (`github.com/xElectric9177/gamers-need-sleep`), which also ships it as a
    standalone app and an AUR package.

### Changed

- **`amendale.bar` renders the timer as its own floating island**, left of the
  right cluster, anchored to the right island's left edge so it slides along as
  that island extends (e.g. when the tray drawer opens) — mirroring how the media
  pill is pulled out on the left. `shell.json` lists `amendale.shutdown` in the
  right layout. `install.sh` now installs 9 `amendale.*` plugins.

## [v0.5] — 2026-09-03

Turns the whole config into a one-command install for Omarchy users.

### Added

- **`install.sh` — one-command installer.** Clone and run it (or pipe it through
  `curl | bash`) and it lays down the full Osiris desktop automatically — theme,
  bar, all eight `amendale.*` plugins, hooks, `themed/*.tpl`, `shell.json`,
  `looknfeel.lua`, the cava config, the `osiris-*`/`omarchy-screensaver` scripts,
  the branding art and fastfetch eye logo, the `.bash_profile` PATH line, and the
  fastfetch/lazygit/neovim theme links — then applies the theme. It's the
  executable form of the README's Install section.
  - **Prompts for the rest.** The pieces that need `sudo` or touch other apps —
    the Plymouth boot animation, the popup-animation patch, and the Spotify and
    Discord themes — are offered interactively and default to *no*.
  - **Checks dependencies**, offering to install `cava` (pacman) and `mpvpaper`
    (yay/paru) when missing.
  - **Safe to re-run.** Backs up `shell.json` and `looknfeel.lua` to
    `*.pre-osiris` before overwriting; self-clones when piped with no checkout;
    takes every default when run without a terminal (core in, extras out).

### Changed

- **README Install section** now leads with the one-liner; the hand-run steps
  are kept below as the manual/reference path.

## [v0.4.6] — 2026-09-02

Gives the machine a custom boot: an OSIRIS glitch-reveal splash on the Plymouth
unlock screen, tinted to the active theme.

### Added

- **OSIRIS glitch-reveal boot animation.** A self-contained Plymouth theme
  (`osiris`) that decrypts the OSIRIS wordmark out of blocky noise with a
  cyan/magenta chromatic-aberration glitch, over the braille "eye" faded into
  the backdrop, then hands off to the LUKS unlock prompt and progress bar. Built
  and applied by **`.local/bin/osiris-plymouth-glitch`**, which renders the
  frames + assets tinted from the active theme's `colors.toml`, bakes them
  hi-res so they stay crisp at 1440p/4K (sprites scale to a fraction of the
  screen at boot), installs the theme, sets it as the default, and rebuilds +
  signs the initramfs. A **post-update hook**
  (`hooks/post-update.d/osiris-plymouth-glitch.sh`) reasserts it after
  `omarchy update` — but only when the default was actually reset, so it skips a
  redundant initramfs rebuild otherwise.
- **Boot and screensaver GIFs** in `screenshots/`, shown in the README.

### Changed

- **Wordmark rebranded AMENDALE → OSIRIS** in `branding/screensaver.txt` (Delta
  Corps Priest 1), so the screensaver and the boot splash both read OSIRIS.
- **Refreshed screenshots** — desktop, menu, terminal, apps.

### Removed

- **`osiris-plymouth-logo`** (script + post-update hook). It only swapped a
  static logo onto the stock Omarchy Plymouth/SDDM theme; the `osiris` glitch
  theme supersedes it, and its hook fought the new default, so it was removed to
  avoid the conflict.

## [v0.4.5] — 2026-09-01

Links a companion tool that now lives in its own repo.

### Added

- **Companion tool link** in the README:
  [hypr-window-placement](https://github.com/xElectric9177/hypr-window-placement),
  a small GUI (with a headless CLI) for per-app Hyprland window-placement rules —
  pick an app, pick a monitor and optional workspace, and it opens there every
  time, without hand-editing Hyprland Lua. It targets the same Omarchy Lua
  Hyprland config as this theme but ships and versions separately, so it gets its
  own repo rather than living here.

## [v0.4.4] — 2026-09-01

Adds a notification center to the bar: a bell that opens a box of the
notifications you haven't cleared.

### Added

- **Notification center** (`.config/omarchy/plugins/amendale.notifications`). A
  bar bell that drops a box out of the top-right corner listing the
  notifications you haven't cleared, each with an `×` to clear it, plus a
  clear-all and a Do Not Disturb toggle; the bell carries an unread-count badge.
  It adds no daemon — Omarchy's notification service already archives dismissed
  toasts to disk, so this reads that history and calls the service to clear and
  toggle DND. Capped at the daemon's own 10-most-recent. Themed with the shell's
  own tokens and a 10% translucent surface. Exposes an IPC target so a key can
  be bound to open it.

## [v0.4.3] — 2026-08-30

Adds an alternative Discord theme: DevEvil's heavily-styled Dark+, recoloured to
the Osiris palette and kept live so his updates flow through.

### Added

- **Osiris DarkPlus Discord theme** (`.config/vesktop/themes/
  Osiris-DarkPlus.theme.css`). A recolour of
  [DevEvil's Dark+](https://github.com/DevEvil99/DarkPlus-Discord-Theme) to the
  Osiris palette, made and used with DevEvil's permission — all the design is
  his. It is a thin importer, not a copy: it `@import`s his live hosted source
  and overrides four colour variables on top, so his future updates apply
  automatically and none of his code is redistributed here. Sits alongside the
  existing original `Osiris.theme.css`; enable whichever you prefer. See
  `NOTICE` for attribution and his license.

## [v0.4.2] — 2026-08-30

Quality-of-life release. Window transparency stops fighting the things you
actually look at, and the bar gains CPU, GPU and memory readouts.

### Added

- **CPU, GPU and memory readouts in the bar** (`.config/omarchy/plugins/
  amendale.cpu`, `amendale.gpu`, `amendale.memory`). Three separate bar-widget
  plugins, so each can be moved, dragged or disabled on its own; they sit in the
  right island between audio and the display control. Each shows an icon and a
  percentage, carries the temperature in its hover tooltip where one exists, and
  opens `btop` on click via `omarchy-launch-or-focus-tui`, which focuses an
  existing window rather than opening a second.

  Everything is read straight from `/proc` and sysfs with no extra packages:
  CPU load from `/proc/stat` deltas and its temperature from `k10temp`, GPU load
  and temperature from `amdgpu`, memory from `MemTotal` vs `MemAvailable`. The
  hwmon index and the DRM card number are both resolved at startup rather than
  hardcoded — hwmon indices are assignment-ordered, and on a machine with an
  iGPU alongside a discrete card the numbering shifts between boots, so the GPU
  widget picks the card with the most VRAM.

### Changed

- **The unfocused-window fade is now opt-out-able, and video playback opts out**
  (`.config/hypr/looknfeel.lua`). The fade was a global
  `decoration.inactive_opacity`, which nothing can escape: Hyprland's
  window-rule `opacity` is a *multiplier* unless every value is suffixed
  `override`, and every one of Omarchy's "no transparency" rules is a plain
  `opacity = "1 1"` multiplier. The 0.9 global multiplied straight through all
  of them — mpv, vlc, OBS, Steam, qemu and picture-in-picture were all still
  fading at 0.864. The fade now rides on Omarchy's existing `default-opacity`
  tag instead, so anything upstream exempts is genuinely exempt.

- **A window playing video no longer fades** (same file). Browsers fade like
  everything else, but hold full opacity while a video is playing in them, so a
  video on a second monitor stays bright while you work on another. Chromium
  takes a wake lock while playing video and not for audio alone, which Hyprland
  reports per window as `inhibiting_idle`; a one-second timer translates that
  into a `video-playing` tag, since there is no window-rule match for it and no
  event to hook. The rule matches any window rather than a list of browsers, so
  it covers browsers that aren't installed yet and needs no maintenance.

## [v0.4.1] — 2026-08-27

Cosmetic release. Swaps Omarchy's stock brand mark in `fastfetch` and the About
window for an eye drawn in braille, shown only while Osiris is the active theme.

### Added

- **The Osiris eye as the fastfetch and About logo**
  (`.local/bin/osiris-eye-logo`, `.config/omarchy/branding/osiris-eye.txt`,
  `.config/omarchy/hooks/theme-set.d/osiris-about-logo.sh`). Drawn straight into
  the braille grid rather than transcoded from an image: a dotted eye reference
  is a sparse dither, and downscaling one to the 54x26 logo budget either erases
  the rays or, once blurred enough to keep them, welds the whole eye into a solid
  blob. The generator is deterministic, so the committed art is reproducible. The
  art needs no colour markup — fastfetch applies `logo.color.1` to a file logo as
  a whole, so it picks up the theme's accent on its own. A theme-set hook scopes
  it to Osiris and restores Omarchy's stock mark under every other theme.
- Screenshot showing Discord, Neovim and Spotify carrying the palette
  (`screenshots/apps.png`).

## [v0.4] — 2026-08-26

Adds Neovim and Discord to the set of things Osiris themes, and fixes two
things that had quietly stopped working.

### Added

- **Osiris theme for Discord** (`.config/vesktop/themes/Osiris.theme.css`),
  for Vesktop/Vencord. Original work rather than a fork: nearly all the colour
  comes from assigning Discord's own design tokens, so it fits in under 300
  lines where brute-forcing hashed class names takes well over a thousand and
  breaks on every client rebuild. Both the current token family
  (`--background-base-*`) and the legacy one (`--background-primary`) are set,
  so it survives either client generation. The member list keeps the collapse-
  to-60px / expand-to-240px-on-hover behaviour, targeted with substring
  selectors instead of exact hashes so a Discord rebuild doesn't break it.
  Self-contained — no `@import`, no remote assets.

- **Neovim/LazyVim now follows the theme.** Omarchy renders a complete LazyVim
  colorscheme spec (`bjarneo/aether.nvim` fed the Osiris palette) into
  `~/.local/state/omarchy/current/theme/neovim.lua`, but reaches it only via a
  symlink at `~/.config/nvim/lua/plugins/theme.lua` that it never creates
  retroactively — both migrations that touch it bail unless the link already
  exists. A Neovim config predating the Omarchy install therefore stays on stock
  tokyonight indefinitely, which is what had happened here. Added that symlink,
  plus Omarchy's `omarchy-theme-hotreload.lua` and `all-themes.lua` from
  `/etc/skel`, so Neovim retints along with `omarchy theme set` instead of being
  pinned to one palette.

### Fixed

- **Media pill's scrolling title had stopped.** The scroll was a
  `NumberAnimation on x` value source whose `running` was bound to
  `needsScroll` while its `from`/`to` were assigned afterwards by the debounce
  timer — so it started with the initial `0 -> 0` span and looped over zero
  distance. Changing from/to on a running animation does not restart it, and
  `needsScroll` stayed true across track changes, so the real distances were
  never picked up: the first long title never scrolled and later ones reused
  stale spans. Driven explicitly now via `applyScroll()`, confirmed against an
  isolated QML harness. The label also collapses whitespace runs, since MPRIS
  titles can carry newlines that turn it into a clipped two-line `Text`.

- **Live wallpaper appearing as a media player.** The `mpv-mpris` package
  symlinks its plugin into mpv's system-wide script directory, so every mpv
  process registers on D-Bus — including the one `mpvpaper` runs for the
  wallpaper. It showed in the now-playing popup as `osiris-live.mp4`, and not
  merely as clutter: a looping video is permanently "playing" and starts before
  anything else, so the shell's oldest-playing-wins tiebreak gave it the bar
  label over whatever music was actually on, and the media keys — which route
  through the same service — could land on the wallpaper. The wallpaper's mpv
  now runs with `load-scripts=no`, so it never registers at all. Scoped to that
  one process: mpv used normally keeps its MPRIS integration and the
  `mpv-mpris` package is untouched.

## [v0.3.1] — 2026-08-26

Bug-fix release. Two problems kept coming back — the live wallpaper freezing
and the bar losing its transparency — and both turned out to have specific
causes rather than being flaky.

### Fixed

- **Live wallpaper silently buried by any shell restart.** `mpvpaper` ran on
  the `background` layer, the same one Omarchy's shell uses for its own
  `omarchy-background` surface. Hyprland stacks within a single layer by map
  order, so every shell restart — an `omarchy update`, a plugin reload,
  `omarchy restart shell` — remapped the still image on top of the video. The
  video kept playing underneath at ~35% CPU, completely invisible, which read
  as "the wallpaper stopped animating". It now runs with `-l bottom`, a whole
  layer level above `omarchy-background`, so the ordering can no longer be lost
  to a race no matter what remaps or when.
- **Bar losing transparency at random.** Stock `omarchy.bar` toggles
  `bar.transparent` on a double-click of empty bar space and persists it to
  `shell.json`. On a floating-islands bar, "empty bar space" is most of the
  bar's width, so a stray double-click flattened the islands into an opaque
  slab — with no undo and nothing on screen to explain it. The gesture is
  removed from `amendale.bar`; `omarchy bar transparent <true|false|toggle>`
  still sets it deliberately, and `toggleTransparency()` is left defined but
  uncalled so the clone stays easy to diff against upstream.
- **Live wallpaper did not survive a reboot.** It only ever started from the
  `theme-set` hook, which fires on theme *changes*, so a fresh login left the
  static fallback on screen until the theme was re-applied by hand.

### Added

- `hooks/post-boot.d/osiris-live-wallpaper.sh` — starts the live wallpaper at
  login. Reads the active theme itself, so it is a no-op under any theme other
  than `osiris`.
- `.local/bin/osiris-live-wallpaper` — shared launcher called by both the
  `theme-set` and `post-boot` hooks, so the `mpvpaper` flags and the reasoning
  behind them live in exactly one place.
- README section on the live wallpaper: why `-l bottom` is load-bearing rather
  than a preference, and how to confirm the layer order with `hyprctl layers`.

### Changed

- Wallpaper attribution. `NOTICE` and
  `themes/osiris/backgrounds/CREDITS.md` record where the video came from
  (DesktopHut) and state plainly that we are not its author or copyright
  holder. The GPL v3 is scoped explicitly to our own config, plugins, scripts,
  and documentation, and does not cover the wallpaper.

## [v0.3] — 2026-08-25

- Launcher menu cloned to `amendale.menu` and anchored under the bar's left
  island instead of floating centered, sharing the island's left edge. This
  also deleted stock's anti-jump workaround: with a fixed top edge, the card
  can only grow downward, so the centered-card freeze logic became unnecessary.
- Slide-out animation on every popup — volume, bluetooth, network, monitor,
  power, weather, clock, agents, tailscale, dropbox, tray, media pill, and the
  launcher menu. 12px travel, 600ms `OutBack` open, 400ms close.
- `osiris-popup-animation`, a patcher for the two shared Quickshell components
  every popup funnels through, plus a `post-update` hook that re-applies it
  after each `omarchy update` so the animation tracks upstream instead of
  freezing a dozen plugins at one version.
- Menu chrome recoloured to accent purple via `themes/osiris/shell.menu.toml`,
  a theme-level section override — so it survives re-cloning the plugin, and
  the clipboard and emoji pickers inherit it for free.
- GNU GPL v3 licence added.

## [v0.2] — 2026-08-25

- Live audio-spectrum visualizer in the media pill's popup, fed by `cava`.
- Matching Spotify theme via Spicetify.
- All ~35 TTE screensaver effects retinted to the Osiris palette.
- Lock screen clock and username via `amendale.lock`, after finding that this
  system does not run `hyprlock` at all — Omarchy replaced it with its own
  Quickshell lock screen, so a traditional `hyprlock.conf` has no effect.

## [v0.1] — 2026-08-25

- Initial Osiris theme: dark indigo/violet palette, live animated wallpaper
  with a static fallback.
- Custom floating-islands status bar (`amendale.bar`), rendering the
  left/center/right widget groups as separate accent-outlined pills.
- Now-playing media pill (`amendale.media`) with rounded album art and a
  progress bar, split out into its own bar island.
- System-wide 8px rounding and reduced opacity on unfocused windows.

[v0.5]: https://github.com/xElectric9177/Osiris/compare/v0.4.6...v0.5
[v0.4.6]: https://github.com/xElectric9177/Osiris/compare/v0.4.5...v0.4.6
[v0.4.5]: https://github.com/xElectric9177/Osiris/compare/v0.4.4...v0.4.5
[v0.4.4]: https://github.com/xElectric9177/Osiris/compare/v0.4.3...v0.4.4
[v0.4.3]: https://github.com/xElectric9177/Osiris/compare/v0.4.2...v0.4.3
[v0.4.2]: https://github.com/xElectric9177/Osiris/compare/v0.4.1...v0.4.2
[v0.4.1]: https://github.com/xElectric9177/Osiris/compare/v0.4...v0.4.1
[v0.4]: https://github.com/xElectric9177/Osiris/compare/v0.3.1...v0.4
[v0.3.1]: https://github.com/xElectric9177/Osiris/compare/v0.3...v0.3.1
[v0.3]: https://github.com/xElectric9177/Osiris/compare/v0.2...v0.3
[v0.2]: https://github.com/xElectric9177/Osiris/compare/v0.1...v0.2
[v0.1]: https://github.com/xElectric9177/Osiris/releases/tag/v0.1
