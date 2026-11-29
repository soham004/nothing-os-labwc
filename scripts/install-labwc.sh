#!/usr/bin/env bash
# Install Nought as a labwc (stacking) session, alongside whatever desktop
# is already there. Nothing GNOME reads is overwritten:
#
#   - session-wide settings live in ~/.config/labwc/{environment,autostart},
#     which only labwc reads (GTK theme, Qt platform theme, cursor, fonts)
#   - portals go in labwc-portals.conf, never the global portals.conf
#   - GTK gets a separate "Nothing" theme selected by GTK_THEME, so
#     ~/.config/gtk-3.0 and gtk-4.0 are left alone
#   - fontconfig is scoped with FONTCONFIG_FILE, not ~/.config/fontconfig
#
# Anything that already exists is moved to a timestamped backup first, and
# every path written is recorded so scripts/uninstall-labwc.sh can undo it.
#
#   ./scripts/install-labwc.sh           install or update
#   ./scripts/uninstall-labwc.sh         undo (restores the backups)
set -euo pipefail

SRC="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
CONF="${XDG_CONFIG_HOME:-$HOME/.config}"
DATA="${XDG_DATA_HOME:-$HOME/.local/share}"
STATE="${XDG_STATE_HOME:-$HOME/.local/state}/nought"
STAMP="$(date +%Y%m%d-%H%M%S)"
BACKUP="$STATE/backup-$STAMP"
MANIFEST="$STATE/installed.txt"
ROOT="$CONF"   # the installed rice root, as upstream's installer lays it out

mkdir -p "$STATE"
touch "$MANIFEST"

say() { printf '\033[1;31m•\033[0m %s\n' "$*"; }

owned() { grep -qxF "$1" "$MANIFEST"; }

# Move a pre-existing file or directory we did not create out of the way.
backup() {
    local dest="$1"
    [[ -e "$dest" || -L "$dest" ]] || return 0
    owned "$dest" && return 0
    local rel="${dest#"$HOME"/}"
    mkdir -p "$BACKUP/$(dirname "$rel")"
    mv "$dest" "$BACKUP/$rel"
    echo "    backed up $dest"
}

record() { owned "$1" || echo "$1" >> "$MANIFEST"; }

put_file() {   # put_file <src> <dest> [mode]
    backup "$2"
    mkdir -p "$(dirname "$2")"
    install -m "${3:-644}" "$1" "$2"
    record "$2"
}

put_tree() {   # put_tree <srcdir> <destdir>
    backup "$2"
    mkdir -p "$2"
    rsync -a --delete "$1/" "$2/"
    record "$2"
}

render() {     # render <template> <dest>
    local tmp
    tmp="$(mktemp)"
    sed -e "s|@ROOT@|$ROOT|g" -e "s|@IPC@|$ROOT/scripts/nought-ipc|g" "$1" > "$tmp"
    put_file "$tmp" "$2" "${3:-644}"
    rm -f "$tmp"
}

say "Shaders"
bash "$SRC/scripts/compile-shaders.sh" >/dev/null || echo "    (skipped: qsb missing)"

say "Shell, scripts, theme assets → $ROOT"
put_tree "$SRC/quickshell/nothing" "$ROOT/quickshell/nothing"
put_tree "$SRC/scripts" "$ROOT/scripts"
put_tree "$SRC/theme" "$ROOT/theme"
# The shell reads its idle defaults and wallpapers from <root>/hypr; only
# those assets, no Hyprland configuration.
put_file "$SRC/hypr/hypridle.conf" "$ROOT/hypr/hypridle.conf"
put_file "$SRC/hypr/wallpaper.png" "$ROOT/hypr/wallpaper.png"
put_tree "$SRC/hypr/wallpapers" "$ROOT/hypr/wallpapers"

say "labwc session config → $CONF/labwc"
render "$SRC/labwc/rc.xml.in" "$CONF/labwc/rc.xml"
render "$SRC/labwc/environment.in" "$CONF/labwc/environment"
render "$SRC/labwc/autostart.in" "$CONF/labwc/autostart" 755
render "$SRC/labwc/menu.xml.in" "$CONF/labwc/menu.xml"
render "$SRC/labwc/fonts.conf.in" "$CONF/labwc/fonts.conf"
put_file "$SRC/config/fontconfig/fonts.conf" "$CONF/labwc/nothing-fonts.conf"
put_file "$SRC/labwc/themerc-override" "$CONF/labwc/themerc-override"

say "Portals (labwc only)"
tmp="$(mktemp)"
cat > "$tmp" <<'EOF'
# Nought on labwc. Only used when XDG_CURRENT_DESKTOP starts with labwc,
# so GNOME's portal choice is untouched.
[preferred]
default=gtk
org.freedesktop.impl.portal.ScreenCast=wlr
org.freedesktop.impl.portal.Screenshot=wlr
org.freedesktop.impl.portal.Inhibit=none
EOF
put_file "$tmp" "$CONF/xdg-desktop-portal/labwc-portals.conf"
rm -f "$tmp"

say "GTK theme 'Nothing' (selected by labwc's GTK_THEME only)"
for v in 3.0 4.0; do
    tmp="$(mktemp)"
    {
        [[ "$v" == 3.0 ]] && echo '@import url("file:///usr/share/themes/adw-gtk3-dark/gtk-3.0/gtk.css");'
        [[ "$v" == 4.0 ]] && echo '@import url("file:///usr/share/themes/adw-gtk3-dark/gtk-4.0/gtk.css");'
        cat "$SRC/theme/gtk/gtk-$v/gtk.css"
    } > "$tmp"
    put_file "$tmp" "$DATA/themes/Nothing/gtk-$v/gtk.css"
    rm -f "$tmp"
done
tmp="$(mktemp)"
printf '[Desktop Entry]\nType=X-GNOME-Metatheme\nName=Nothing\n\n[X-GNOME-Metatheme]\nGtkTheme=Nothing\nIconTheme=Nothing\nCursorTheme=Bibata-Modern-Classic\n' > "$tmp"
put_file "$tmp" "$DATA/themes/Nothing/index.theme"
rm -f "$tmp"
# labwc reads <theme><name>Nothing</name> from here: the SVG titlebar buttons.
put_tree "$SRC/labwc/theme" "$DATA/themes/Nothing/labwc"

say "Qt / KDE colours (Dolphin)"
put_file "$SRC/theme/kde/color-schemes/Nothing.colors" "$DATA/color-schemes/Nothing.colors"
put_file "$SRC/theme/kde/kdeglobals" "$CONF/kdeglobals"
put_file "$SRC/theme/kde/darklyrc" "$CONF/darklyrc"
for d in "$SRC"/applications/servicemenus/*.desktop; do
    put_file "$d" "$DATA/kio/servicemenus/$(basename "$d")"
done

say "Terminal and shell (kitty, fish, starship, fastfetch, mpv)"
put_tree "$SRC/config/kitty" "$CONF/kitty"
put_tree "$SRC/config/mpv" "$CONF/mpv"
put_tree "$SRC/config/fastfetch" "$CONF/fastfetch"
put_file "$SRC/config/starship.toml" "$CONF/starship.toml"
put_file "$SRC/config/fish/conf.d/nothing.fish" "$CONF/fish/conf.d/nothing.fish"
put_file "$SRC/config/fish/functions/fastfetch.fish" "$CONF/fish/functions/fastfetch.fish"
if [[ ! -e "$CONF/fish/config.fish" ]] || owned "$CONF/fish/config.fish"; then
    put_file "$SRC/config/fish/config.fish" "$CONF/fish/config.fish"
fi

say "Login screen entry: Nought (labwc)"
if [[ ! -e /usr/share/wayland-sessions/nought-labwc.desktop ]] \
    || ! cmp -s "$SRC/labwc/nought-labwc.desktop" /usr/share/wayland-sessions/nought-labwc.desktop; then
    sudo install -m644 "$SRC/labwc/nought-labwc.desktop" /usr/share/wayland-sessions/nought-labwc.desktop
fi
record /usr/share/wayland-sessions/nought-labwc.desktop

if [[ -d "$BACKUP" ]]; then
    say "Backups of replaced files: $BACKUP"
fi
say "Done. Log out, click the gear on the login screen, pick 'Nought (labwc)'."
say "Undo everything: $ROOT/scripts/uninstall-labwc.sh"
