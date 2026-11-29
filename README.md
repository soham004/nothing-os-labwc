<div align="center">

<img src="assets/logo.png" width="140" alt="Nought logo">

# nothing-os-labwc

**A Nothing OS style desktop on labwc, for Fedora.**

A port of [Nought](https://github.com/0xbbuddha/Nought) (Hyprland + Quickshell)
to [labwc](https://labwc.github.io), a stacking Wayland compositor. It installs
as a separate login session next to GNOME and leaves GNOME untouched.

</div>

![Desktop](assets/global.png)

> [!NOTE]
> Unofficial and not affiliated with Nothing Technology Limited. Written for
> **Fedora 45**, **labwc 0.20** and **Quickshell 0.3**. Hyprland still works:
> every change here falls back to the upstream Hyprland path when
> `HYPRLAND_INSTANCE_SIGNATURE` is set.

## Install

```sh
git clone https://github.com/soham004/nothing-os-labwc ~/.local/src/nothing-os-labwc
cd ~/.local/src/nothing-os-labwc
./scripts/install-labwc-deps.sh   # dnf packages + COPRs, fonts, cursor, icons (sudo)
./scripts/install-labwc.sh        # configs, theme, login-screen entry
```

Log out, click the gear on the login screen, and pick **Nought (labwc)**.

`install-labwc.sh` is safe to re-run after editing anything in the repo: it
updates the installed copy in place. Changes to `labwc/themerc-override` or
`labwc/rc.xml.in` show up after `labwc --reconfigure`.

## Uninstall

From a GNOME session (not from inside labwc):

```sh
~/.config/scripts/uninstall-labwc.sh             # files, fonts, icons, session entry
~/.config/scripts/uninstall-labwc.sh --packages  # also the dnf packages and COPRs
```

Every file the installer writes is listed in `~/.local/state/nought/installed.txt`,
and anything it replaced is backed up next to it first. Uninstall removes the
listed files and puts the backups back. `--packages` only removes packages that
`install-labwc-deps.sh` recorded as newly installed, so nothing your system had
before is touched.

## What it changes on your system

| Where | What |
|---|---|
| `~/.config/labwc/` | `rc.xml`, `autostart`, `environment`, `menu.xml`, `themerc-override`, fonts |
| `~/.config/{quickshell,scripts,theme,hypr}` | The shell, its scripts, theme assets, wallpapers |
| `~/.config/xdg-desktop-portal/labwc-portals.conf` | Portals, only used under labwc |
| `~/.local/share/themes/Nothing/` | GTK 3/4 theme + labwc titlebar buttons |
| `~/.config/{kitty,mpv,fastfetch,fish,starship.toml}` | Terminal and shell config |
| `~/.config/{kdeglobals,darklyrc}`, `~/.local/share/color-schemes` | Qt/KDE colours for Dolphin |
| `~/.local/share/{fonts/nought,icons}` | Ndot/NType fonts, JetBrainsMono Nerd, Bibata, Qogir, Nothing icons |
| `/usr/share/wayland-sessions/nought-labwc.desktop` | Login-screen entry (sudo) |

GTK theming is set by `GTK_THEME` in labwc's `environment`, and fonts are
scoped with `FONTCONFIG_FILE`, so `~/.config/gtk-*` and `~/.config/fontconfig`
are never written.

## Repo layout

```
labwc/                  labwc session: rc.xml, autostart, environment, menu
  *.in                  templates (@ROOT@, @IPC@ filled in by the installer)
  themerc-override      Nothing palette for window decorations
  theme/                SVG titlebar buttons (close, minimise, maximise)
  nought-labwc.desktop  login-screen entry
quickshell/nothing/     the shell (QML), from upstream, with the changes below
scripts/
  install-labwc-deps.sh packages, fonts, cursor, icons
  install-labwc.sh      install / update
  uninstall-labwc.sh    undo
  nought-ipc            call the running shell (used by keybinds)
  sunset.sh             night light: hyprsunset or gammastep
  idle-wl.sh            runs swayidle from the shell's hypridle.conf
theme/ config/ hypr/    upstream themes, app configs, wallpapers
docs/upstream-README.md the original Nought README (Hyprland install, features)
```

## Changes from upstream

- **`services/Wm.qml`**: a compositor shim. The shell asks it for focused
  screen, windows and workspaces. Under labwc these come from
  `wlr-foreign-toplevel` and `ext-workspace-v1`; under Hyprland, from Hyprland.
  Modules that called Hyprland directly now go through it.
- **`components/WindowList.qml`**: open-window list in the bar, since a
  stacking session has no tiling layout to show.
- **Night light**: `NightLight.qml` calls `scripts/sunset.sh`, which drives
  hyprsunset or gammastep.
- **Idle and lock**: outside Hyprland, `Idle.qml` runs swayidle through
  `scripts/idle-wl.sh` and blanks screens with `wlopm`; `lock-watch.sh`
  tracks the session by `LABWC_PID`.
- **Screenshots and outputs**: a window screenshot lets you pick the window
  with `slurp`, and `grab-outputs.py` reads outputs from `wlr-randr`.
- **Dock size**: a separate `dockSize` scale in Settings → Dock.
- **Fedora**: `compile-shaders.sh` finds `qsb` in `/usr/lib64/qt6/bin`.

## Shortcuts

`W` is Super, `A` Alt, `C` Ctrl, `S` Shift. All in `labwc/rc.xml.in`.

| Keys | Action |
|---|---|
| Super (tap), `W-r`, `W-Tab` | Launcher |
| `W-Return`, `W-t`, `C-A-t` | Terminal (kitty) |
| `W-e` | Files (Dolphin) |
| `W-w` | Browser |
| `W-q`, `A-F4` | Close window |
| `W-d` | Maximise |
| `W-f` | Fullscreen |
| `W-h` | Minimise |
| `W-Arrows` | Snap to edges |
| `A-Tab` | Switch windows |
| `W-1`…`W-4` | Workspace; `W-A-1`…`4` moves the window there |
| `W-v` | Clipboard |
| `W-period` | Emoji |
| `W-n` | Toggle bar |
| `W-b` | Notifications |
| `W-i` | Settings |
| `W-a` | Essential |
| `W-g` | Game bar |
| `W-S-t` | Wallpaper picker; `W-A-w` next wallpaper |
| `W-slash` | Cheatsheet |

## Credits

Built on [Nought](https://github.com/0xbbuddha/Nought) by 0xbbuddha (MIT). See
[`LICENSE`](LICENSE) and [`NOTICE`](NOTICE) for that project and the assets it
credits. Fonts from [xeji01/nothingfont](https://github.com/xeji01/nothingfont)
and [Nerd Fonts](https://github.com/ryanoasis/nerd-fonts); cursor from
[Bibata](https://github.com/ful1e5/Bibata_Cursor); icons from
[Qogir](https://github.com/vinceliuice/Qogir-icon-theme).
