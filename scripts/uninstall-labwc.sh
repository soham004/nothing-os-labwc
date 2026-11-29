#!/usr/bin/env bash
# Undo scripts/install-labwc.sh: remove everything it wrote, put back
# whatever it had moved aside, and take away the login-screen entry.
# GNOME is never touched by either script, so after this you are exactly
# where you started (minus the packages, see --packages).
#
#   uninstall-labwc.sh              files, fonts, icons, session entry
#   uninstall-labwc.sh --packages   the above, plus the dnf packages and
#                                   COPR repos that install-labwc-deps.sh
#                                   added (only those it recorded as new)
set -euo pipefail

STATE="${XDG_STATE_HOME:-$HOME/.local/state}/nought"
MANIFEST="$STATE/installed.txt"
DATA="${XDG_DATA_HOME:-$HOME/.local/share}"
CONF="${XDG_CONFIG_HOME:-$HOME/.config}"

# Installed by hand alongside the rice (fonts, cursor, icon themes).
EXTRA=(
    "$DATA/fonts/nought"
    "$DATA/icons/Bibata-Modern-Classic"
    "$DATA/icons/Qogir"
    "$DATA/icons/Qogir-Dark"
    "$DATA/icons/Nothing"
    "$CONF/nothing"            # the shell's own settings, written at runtime
)

# Recorded by install-labwc-deps.sh: only what was not there before.
PKG_LIST="$STATE/packages.txt"
COPR_LIST="$STATE/coprs.txt"

if pgrep -x labwc >/dev/null; then
    echo "labwc is running. Run this from the GNOME session." >&2
    exit 1
fi

echo "• Removing installed files"
if [[ -f "$MANIFEST" ]]; then
    while IFS= read -r p; do
        [[ -n "$p" ]] || continue
        case "$p" in
            /usr/*) sudo rm -f -- "$p" ;;
            "$HOME"/*) rm -rf -- "$p" ;;
        esac
        echo "    $p"
    done < "$MANIFEST"
fi
for p in "${EXTRA[@]}"; do
    [[ -e "$p" ]] && { rm -rf -- "$p"; echo "    $p"; }
done
# Parents left empty (fish/conf.d, xdg-desktop-portal, ...).
for d in "$CONF/labwc" "$CONF/hypr" "$CONF/quickshell" "$CONF/fish/conf.d" \
         "$CONF/fish/functions" "$CONF/fish" "$CONF/xdg-desktop-portal" \
         "$DATA/themes/Nothing" "$DATA/themes" "$DATA/color-schemes" \
         "$DATA/kio/servicemenus" "$DATA/kio"; do
    [[ -d "$d" ]] && rmdir --ignore-fail-on-non-empty -p "$d" 2>/dev/null || true
done

echo "• Restoring backups"
if compgen -G "$STATE/backup-*" >/dev/null; then
    # Oldest first: the first backup of a path holds its original.
    for b in $(ls -1d "$STATE"/backup-* | sort); do
        (cd "$b" && find . -mindepth 1 \( -type f -o -type l \) -print) | while IFS= read -r rel; do
            dest="$HOME/${rel#./}"
            if [[ ! -e "$dest" ]]; then
                mkdir -p "$(dirname "$dest")"
                mv "$b/$rel" "$dest"
                echo "    $dest"
            fi
        done
    done
fi

fc-cache -f >/dev/null 2>&1 || true

if [[ "${1:-}" == "--packages" ]]; then
    echo "• Removing packages and COPR repos"
    if [[ -s "$PKG_LIST" ]]; then
        mapfile -t pkgs < "$PKG_LIST"
        sudo dnf remove "${pkgs[@]}"   # asks first: check the list
    fi
    if [[ -s "$COPR_LIST" ]]; then
        while IFS= read -r c; do sudo dnf -y copr remove "$c" || true; done < "$COPR_LIST"
    fi
    rm -f -- "$PKG_LIST" "$COPR_LIST"
fi

rm -f -- "$MANIFEST"
find "$STATE" -depth -type d -empty -delete 2>/dev/null || true
if compgen -G "$STATE/backup-*" >/dev/null; then
    echo "• Some backups could not be put back (the path exists again): $STATE"
fi
if [[ -s "$PKG_LIST" ]]; then
    echo "• Packages were left installed. Remove them with: $0 --packages"
fi
echo "Done. This checkout was kept; delete it if you like."
