# CLAUDE.md

Guidance for Claude Code when working in this repository.

## What this repo is

**Osiris** is a personal [Omarchy](https://omarchy.org/) (Hyprland/Quickshell)
desktop config: a dark indigo/violet theme with a live animated wallpaper, a
custom floating-islands status bar, a now-playing media pill with an audio
spectrum, an accent-lit launcher menu, a themed lock screen and screensaver,
and matching Neovim, Spotify, and Discord themes.

- **Remote:** `github.com/xElectric9177/Osiris`, branch `main`.
- **License:** GPL v3 (`LICENSE`), except third-party assets noted in `NOTICE`.
- This is a **curated release repo, not a full config mirror.** It vendors
  specific files (README, LICENSE, NOTICE, CHANGELOG, screenshots, the
  `amendale.*` plugins, `osiris-*` scripts, theme files). It does not track the
  whole `~/.config`.

## Critical: this working tree is a separate copy from `~/.config`

The live config lives in `~/.config` and `~/.local`. This repo (`~/Osiris`) is
a **separate copy**. A change made live does **not** appear here automatically,
and vice versa.

**When applying a live config edit to this repo:** copy the edited file from
`~/.config/...` (or `~/.local/...`) into the matching path under
`~/Osiris/.config/...` (or `~/Osiris/.local/...`), *then* commit. Never assume
the repo copy is current — diff it first.

## Repo layout

```
.config/omarchy/
├── themes/osiris/            colors.toml, live video wallpaper + still, shell.menu.toml
├── plugins/amendale.*/       custom Quickshell plugins (each has its own README)
├── hooks/                    theme-set.d, post-update.d
├── branding/osiris-eye.txt   braille eye logo (fastfetch + About)
├── themed/*.tpl              fastfetch + lazygit theme templates
└── shell.json                bar layout + background (Omarchy 4.6 schema, still v1)
.config/hypr/                 looknfeel.lua (opacity/rounding/VRR), input.lua (user overrides)
.config/cava/config.osiris    feeds the media pill visualizer
.config/spicetify/…           Spotify theme (color.ini, not auto-synced)
.config/vesktop/themes/       Discord themes (.theme.css)
.local/bin/                   osiris-* scripts + omarchy-screensaver + POPUP-ANIMATION.md
install.sh                    full one-command installer (see below)
install-theme.sh              theme-only installer (see below)
CHANGELOG.md  README.md  LICENSE  NOTICE  screenshots/
```

The `amendale.*` bar plugins and the `osiris-*` scripts each carry their own
README or header explaining load-bearing details — **read the relevant one
before editing a plugin or script.** Notable ones:
`.config/omarchy/plugins/amendale.bar/README.md`, `amendale.media/README.md`,
`amendale.menu/README.md`, `amendale.lock/README.md`, and
`.local/bin/POPUP-ANIMATION.md`.

## Naming conventions

- **"osiris"** is the user's personal namespace. Keep it: `osiris-*` for
  scripts/hooks/theme, `amendale.*` for bar plugins, `-- Osiris:` comment
  prefix and `_G.__osiris_*` globals in Hyprland `.lua` files.
- Plugin ids are load-bearing and cross-referenced by other files (e.g.
  `amendale.bar` filters on the exact id `amendale.media`). Don't rename a
  plugin without updating every reference — see each plugin's README.

## Omarchy compatibility — the clones track a specific Omarchy version

**Current base: Omarchy 4.6** (ported in v0.8.2, 2026-12-13; first cloned in
v0.8 for 4.5). `amendale.bar`, `.menu`, `.lock` and `.media` are *clones* of
stock plugins, so a big Omarchy release can leave them running old code against
a new shell: they may still load, but look or behave wrong — or, as in 4.6, not
load at all. After an Omarchy update that touches the shell:

1. **See what moved.** Old packages stay in `/var/cache/pacman/pkg/omarchy-*`;
   extract `usr/share/omarchy/shell` from the previous and new one and
   `diff -rq` the plugin dirs (`plugins/bar`, `plugins/menu`, `plugins/lock`,
   `plugins/services/media`). The stock plugins live at
   `/usr/share/omarchy/shell/plugins/`.
2. **Re-base, don't patch forward.** For each clone, three-way merge with
   `git merge-file <ours> <old-stock> <new-stock>`; files we never changed
   should end up byte-identical to new stock. For `amendale.bar/Bar.qml`,
   start from the new stock file and re-apply the `// Osiris:` blocks (see the
   plugin README) — they are deliberately small and self-contained.
3. **Check `shell.json`.** Omarchy's config migrations
   (`/usr/share/omarchy/migrations/`) **skip cloned bars**, so schema changes
   must be applied by hand to both the repo's and the live `shell.json`.
4. **Run the patchers' `check`**, then `omarchy restart shell` and read the log:
   `qs -p /usr/share/omarchy/shell log` (warnings about "Handler was registered"
   and "outside of the config folder" are normal noise).
5. Verify by eye: `grim -o <output>` screenshots; panels/menus can be opened
   over IPC (`qs -p /usr/share/omarchy/shell ipc show` lists targets, e.g.
   `ipc call omarchy.audio open`, `ipc call amendale.notifications toggle`,
   `omarchy-shell shell toggle amendale.menu '{"menu":"root"}'`).

Version-specific gotchas worth knowing:

- **Omarchy 4.6 removed the bar's peek-reveal system (breaks the 4.5 bar hard).**
  4.6 deleted the `ScreenMoveRemap` shell type and the whole center-section
  "peek reveal" machinery — `PluginBarApi.centerSectionRevealHeld` /
  `_centerHoverRevealSuppressed` / `centerHoverRevealSuppressed`, the bar root's
  matching props, `window.peekEdge` and `BarModel.nextPeekEdge`. A 4.5 clone
  that references any of them aborts the bar's QML construction, the shell falls
  back to stock `omarchy.bar`, and nothing renders. Fix on re-base: drop all of
  it; inactive tray indicators now reveal via the Indicators widget's own
  `hoverRevealHeld`. Keep the Osiris `IslandPill` — it does not need peekEdge.
- **4.6 `PluginBarApi` gained `barHidden` / `sessionLocked`;** the bar pushes
  them to widgets (`api.barHidden = …`). Widget code may read `bar.sessionLocked`
  / `bar.barHidden` / `bar.underFullscreen` now.
- **4.6 media (`BarWidget.qml`):** the album-art `SizedImage` needs `id: albumArt`
  (the placeholder glyph reads `albumArt.status`); widgets expose
  `acceptsUnderFullscreen` and `scrolling`. Osiris keeps its imperative
  title-scroll (the 4.5 `NumberAnimation on x` ordering trap — see the big
  comment in that file) rather than 4.6's value-source form.
- **4.6 menu:** wide menus are a `wideMenus` map (not an `||` chain);
  `rowListHeight` / `dmenuRowListHeight` dropped the `displayModel.count` arg;
  `freezeCardTop()` gained a `keybindings`-not-loaded guard; the card MouseArea
  handles right-/back-click → `goBack()`. Osiris keeps `barInset` / `barDrop`
  (bar-anchored drop) and the spring `Behavior on y`. The clone's bar button
  toggles via `bar.shell.toggle("amendale.menu", …)` (the clone id, not
  `omarchy.menu`), falling back to `bar.run`.
- **Re-port mechanics that worked twice:** the three-way merge below is reliable
  because the repo's stock-clone files are byte-identical to the base version's
  stock. Merge from the *pristine live* clone (or repo HEAD) as "ours" — not a
  copy you have already started editing. Do **not** blind-copy whole live dirs
  into the repo: the live `amendale.bar/README.md` is older than the curated repo
  one, and `cp -a` drags in file-mode changes.

- **Replacement bars get service-less widget shells (4.5+).** A third-party
  widget hosted by a cloned bar can't reach first-party services unless the bar
  forwards them — `amendale.bar` does (`entryShellFor`). Symptom when broken:
  the media pill vanishes / DND stops toggling, with nothing in the log.
- **A clone's consumer must ask for the built-in id**
  (`firstPartyServiceFor("omarchy.media")`, never the clone's own id).
- **Upstream now writes `Commons.Color.…`** (with `import qs.Commons as
  Commons`); keep that spelling in merged files.
- **The Apps entry in the menu opens the dock's app grid** in 4.5
  (`omarchy-shell omarchy.dock apps`); the menu's own app library is still used
  for search, so the Apps-library patch is still needed.
- **Live video wallpaper is native now — no mpvpaper (4.5+).** Omarchy ships OWE
  (the Omarchy Wallpaper Engine: `owe`/`owed`); the shell's own layer draws only
  stills and hands any *video* background to OWE, which owns its surface, pauses
  in fullscreen, GPU-decodes (vaapi), and survives shell restarts. So the theme
  just ships the video as its default background — the old mpvpaper subsystem
  (`osiris-live-wallpaper` + theme-set/post-boot hooks) was removed in v0.8.1.
  - **The default background is the alphabetically-first file** in the theme's
    `backgrounds/` (`omarchy-theme-set` → `choose_theme_background`). The video is
    prefixed `1-osiris-live.mp4` and the still `2-osiris-live-still.png` so the
    video wins; `omarchy theme bg next` toggles between them.
  - **Themes are *staged*, not symlinked (4.5).** `omarchy theme set` copies the
    source theme from `~/.config/omarchy/themes/<name>` into
    `~/.local/state/omarchy/current/theme/`. Editing/renaming a background in the
    source dir does **not** go live until the theme is re-set — always
    `omarchy theme set osiris` after changing `backgrounds/`, then verify with
    `owe status` (`source_kind: video`, `render_alive: true`). The lock screen
    needs no still of ours: it auto-generates a poster from the video
    (`shell/plugins/lock/poster.sh`).

## Notification center (`amendale.notifications`)

Original plugin (not a clone): a bell + a top-right box listing past
notifications. It runs no daemon — it reads the stock service's
`~/.local/state/omarchy/notifications/history.json` (one JSON array, newest
first, 24 h retention; 4.5+). The service owns that file and exposes no way to
remove entries, so **clearing is the center's own bookkeeping** in
`~/.local/state/osiris-notification-center.json` (a "cleared before" watermark
plus individually cleared ids) — see `History.js`. DND goes through
`firstPartyServiceFor("omarchy.notifications")`. The IPC target
(`amendale.notifications open|close|toggle`) is registered once per monitor's
bar and only one wins, so the box opens on that monitor.

## Spotify and Discord themes (not part of the shell)

- **Spotify:** `spicetify` injects into `/opt/spotify/Apps`. **Every `spotify`
  package update wipes the injection** (it reinstalls `xpui.spa`), so the theme
  silently disappears. Fix: `spicetify backup apply` (then start Spotify). Use
  `spicetify config` with **no arguments** to read settings — `spicetify config
  current_theme <x>` *sets* it.
- **Discord:** `Osiris-DarkPlus.theme.css` `@import`s DevEvil's live CSS. If
  Discord looks unthemed while the file is still enabled in Vencord, restart
  Vesktop first — a client that loaded without the import (e.g. autostarted
  before the network was up) stays unthemed until restarted. The one hashed
  class we override ourselves (`.chat_…`) needs refreshing from DevEvil's CSS
  when Discord renames it.

## Shutdown/sleep timer pill (`amendale.shutdown`)

A power-glyph bar pill that drops down a shutdown/sleep timer (power off / restart
/ suspend / hibernate, after a countdown or at a specific local time). It renders
as its **own floating island, left of the right cluster**, and slides with it.

- **This repo owns only the Omarchy glue; the engine comes from Gamers Need Sleep.**
  Tracked here: `manifest.json`, `BarWidget.qml`, `OmarchyTheme.qml`. The shared
  `core/` (scheduler etc.) and `ui/` (theme-agnostic components) are **not vendored**
  — `install.sh` fetches them from the standalone **Gamers Need Sleep** repo
  (`github.com/xElectric9177/gamers-need-sleep`, `main`) into the installed plugin
  dir, and `.gitignore` keeps them out of this repo. `ui/` components are
  theme-agnostic; `OmarchyTheme.qml` binds their `theme` contract to the live
  Omarchy palette (`qs.Commons` `Color`/`Style`).
  - **To change the timer's behaviour or look:** edit the GNS repo (`core`/`ui`)
    and push; re-running Osiris `install.sh` pulls it in. Edit `BarWidget.qml` /
    `OmarchyTheme.qml` here only for the Omarchy-specific bar wiring/theming.
  - GNS is versioned (GitHub releases, `v0.1.0`+), but `install.sh` **intentionally
    tracks `main`**, not a pinned tag, so GNS fixes reach desktops on the next
    install without an Osiris bump. An Osiris release just records when the fixes
    were adopted.
  - The live `~/.config/.../amendale.shutdown/` needs `core/` + `ui/` present to
    load; if you edit this plugin live, fetch them (or re-run install.sh).
- **Bar wiring:** `amendale.shutdown` is named in `amendale.bar/Bar.qml`'s
  `islandWidgetIds` (alongside `amendale.media`), which gives it a pill of its
  own wherever the layout puts it, on horizontal and vertical bars alike. No
  per-widget wiring beyond that list.
- Enabled by listing `amendale.shutdown` in `shell.json` `bar.layout.right` —
  **first**, so its pill sits left of the main right island.
- Scheduling uses `systemd-run --user` (logind/polkit, no root); `--on-calendar`
  is local-timezone, so a set time fires at local wall clock. Abort stops the unit.

## Git / commit workflow

- **Commit subjects:** imperative mood ("Add a notification center to the bar").
- **Two release styles** — ask the user which unless they've said:
  1. **Full release:** add a `CHANGELOG.md` entry (Keep a Changelog format,
     newest first) + bump the version, commit "cut the release" style.
  2. **Plain commit:** for small fixes, just commit (no changelog/version bump).
- CHANGELOG versions are milestones ("how much of the desktop changed"), semver
  in spirit only — this is a personal config, not an API.
- Adding a **not-yet-tracked file** to the repo: confirm with the user first
  (some live files are intentionally untracked).
- **Never** push to a branch other than `main` here, force-push, or merge
  without being asked. Confirm before pushing.
- **Always update this `CLAUDE.md`** as part of any change to the repo (standing
  request from the user) — document new components, gotchas, and workflows here
  so the next session can make changes without rediscovering them.

## Boot animation (Plymouth) — `osiris-plymouth-glitch`

The boot/unlock splash is a **custom Plymouth theme**, not the stock Omarchy one.
Root is LUKS-encrypted, so Plymouth's unlock screen is the first thing at boot
(not SDDM — autologin is on; not the Quickshell lock — that's the idle/manual
locker `amendale.lock`).

- **Why a separate theme, not a patch:** `omarchy update` overwrites
  `/usr/share/plymouth/themes/omarchy`, and `omarchy-plymouth-set` always
  republishes the packaged `omarchy.script`. So the animation lives in its own
  theme dir `/usr/share/plymouth/themes/osiris`, set as default via
  `plymouth-set-default-theme` — omarchy update never touches it.
- **`.local/bin/osiris-plymouth-glitch`** is the generator. It reads the active
  theme's `colors.toml`, renders `branding/screensaver.txt` (the OSIRIS wordmark)
  into a baked block-decrypt glitch frame sequence + a faded braille "eye"
  backdrop + recoloured password/progress assets, emits `osiris.script` +
  `osiris.plymouth`, installs to the osiris theme dir, sets it default, and
  rebuilds + **signs** the initramfs (`limine-mkinitcpio`, else `mkinitcpio -P`).
  Needs sudo. `STAGE_ONLY=1` renders + stages into a temp dir and skips every
  privileged step (use it to preview / test without touching the system).
  Tunables at the top: `OSIRIS_GLITCH_FRAMES`, `FRAME_W`, `BLOCK`,
  `OSIRIS_PLYMOUTH_COLOR`, `OSIRIS_EYE_COLOR`.
- **Hook** `hooks/post-update.d/osiris-plymouth-glitch.sh` reasserts osiris as
  the default *only if* an update reset it (skips a redundant initramfs rebuild).
- **Gotchas baked into the generator, keep them:**
  - Plymouth can't run ImageMagick at boot, so the glitch is **pre-baked frames**
    the script cycles via `SetRefreshFunction`; the block-decrypt reveal keeps the
    frames small (~1.2 MB total) vs. per-pixel noise (~7.6 MB).
  - Sprites scale to a **fraction of `Window.GetWidth()`** at boot and frames are
    baked hi-res → crisp on **1440p minimum, up to 4K** (downscale, never up).
  - The Plymouth script dialect: **no bare `return;`** (use if/else); and in the
    generator, read `identify` dims via `$(...)` not `read` (its `-format` output
    has no trailing newline, which trips `read` under `set -e`).
- **Re-tint after a theme switch:** re-run `osiris-plymouth-glitch` (not
  automatic — it would sudo + rebuild the initramfs on every theme change).
- **Rollback:** `sudo plymouth-set-default-theme omarchy && sudo limine-mkinitcpio`.
- `branding/screensaver.txt` is shared: the **screensaver** (`omarchy-screensaver`
  → `ttfx`) and the boot splash both render it, so rebranding the wordmark
  changes both. (Superseded and removed: the older `osiris-plymouth-logo`, which
  only swapped a static logo onto the stock omarchy Plymouth/SDDM theme.)

## Menu Apps-library fix — `osiris-menu-applibrary-patch`

The launcher menu (`amendale.menu`, a **cloned** menu plugin) builds its Apps
list from a plugin manifest. When a cloned plugin's manifest crosses the panel
Instantiator, its nested `kinds` array arrives as a QVariantList, not a JS
Array — so the stock `shell.qml` misjudges the plugin (`Array.isArray` fails)
and hands the menu `appLibrary: null`, i.e. **"Nothing here yet."**

- **The fix** patches two functions in `/usr/share/omarchy/shell/shell.qml`:
  `manifestHasKind` (accept any indexable `kinds`, not only JS Arrays) and
  `pluginShellFor` (resolve the raw manifest from `pluginRegistry` instead of
  the degraded Instantiator copy). It is omacom/omarchy **PR #10785**, which was
  **closed without merging** — so it is *not* coming upstream and must be
  carried here indefinitely.
- **Why a patch, not a vendored file** (same reasoning as the popup animation):
  `shell.qml` is a package file `omarchy update` replaces wholesale. Patching
  the newly-landed file after each update rides along with upstream fixes
  instead of freezing a stale copy.
- **`.local/bin/osiris-menu-applibrary-patch`** (Python) does the work:
  `apply` (default, needs root — re-execs via `sudo` in a terminal, else
  `pkexec`), `check` (report stock/patched, no root), `revert` (restore from
  backup). It is idempotent via an `OSIRIS-APPLIB` marker in the patched code,
  verifies each anchor matches **exactly once** before writing anything, and
  **aborts loudly** if an upstream refactor moved the code — leaving the shell
  working (just with the bug) rather than half-patched. Pristine originals are
  backed up under `~/.local/state/osiris/menu-applibrary-backup/` and chowned
  back to the user. The backup is refreshed on every apply and only trusted
  while the installed file matches the recorded `.patched.sha256` — a backup
  from an earlier Omarchy must never be restored over a newer shell (both
  patchers share this logic; details in `.local/bin/POPUP-ANIMATION.md`). On success it restarts the shell via `runuser` with the
  user's own `HOME`/`XDG_RUNTIME_DIR` (never root's).
- **Hook** `hooks/post-update.d/osiris-menu-applibrary.sh` re-applies it after
  every `omarchy update`. (During a real update this runs in a terminal, so the
  re-exec uses `sudo` and rides the update's existing auth — no extra GUI prompt.)
- **If it breaks after an update:** run `osiris-menu-applibrary-patch check`;
  if it reports a stale anchor, refresh the `*_ANCHOR`/`*_NEW` snippets in the
  patcher against the new `shell.qml` (the two target functions have stayed
  byte-identical to the PR's pre-patch text even as line numbers drift).

## Requirements (for the config to fully work)

- Omarchy **4.5+** (base) — its built-in wallpaper engine (OWE) plays the live
  video wallpaper, so no `mpvpaper` or any extra package is needed for it. `cava`
  for the media visualizer. Optional: `spicetify-cli` (Spotify), Vesktop+Vencord
  (Discord).
- Several pieces need manual symlinks / `PATH` ordering / a sudo patch on
  install — the README's **Install** section is the source of truth; keep it in
  sync when install steps change.

## `install.sh` — one-command installer

`install.sh` at the repo root is the **executable form of the README's Install
section**: it installs the full desktop (theme, bar, all 9 `amendale.*` plugins,
hooks, `themed/*.tpl`, `shell.json`, `looknfeel.lua`, cava config, the `osiris-*`
+ `omarchy-screensaver` scripts, branding art, the fastfetch eye logo, the
`.bash_profile` PATH line, and the fastfetch/lazygit/neovim theme links), then
prompts for the pieces that need sudo or touch other apps: the Plymouth boot
animation, the popup-animation patch, the menu Apps-library fix (default *yes* —
the launcher's Apps list needs it), and the Spotify/Discord themes (the rest
default *no*). It also offers to install `cava` (pacman).

- It supports `curl | bash` by self-cloning when no checkout sits beside it;
  with no tty every prompt takes its default (core in, extras out).
- It backs up `shell.json` and `looknfeel.lua` to `*.pre-osiris` before
  overwriting, and is idempotent.
- **It does NOT copy `input.lua`** — that file holds machine-specific rules
  (the Steam/DP-3 fix) and is deliberately left out, matching the README.
- **Keep it in lockstep with the README Install section and this file.** When an
  install step, plugin, script, or dependency changes, update `install.sh`, the
  README, and this note together. `bash -n install.sh` before committing.

`install-theme.sh` is the **theme-only** sibling: it copies just the theme dir
(`.config/omarchy/themes/osiris`) and runs `omarchy theme set osiris` — the
palette everywhere Omarchy's theme system reaches, nothing else (no bar,
plugins, scripts, hooks, or boot animation). The live video wallpaper needs no
opt-in: the theme ships the video (`1-osiris-live.mp4`) as its default
background and `omarchy theme set osiris` stages it so OWE plays it immediately.
Same self-clone and no-tty defaulting as `install.sh`. Keep both in sync — a
change to the theme dir touches this script too.

## Third-party assets (do not relicense)

- **`1-osiris-live.mp4`** (+ derived still): from DesktopHut, author unidentified.
  Not covered by this repo's GPL. See `NOTICE` / `themes/osiris/backgrounds/CREDITS.md`.
- **`Osiris-DarkPlus.theme.css`**: a recolour of DevEvil's Dark+, used with
  permission, imported live (not redistributed). See `NOTICE`.
- When touching either, preserve the credit/attribution and don't claim
  ownership.
