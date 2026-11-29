#!/usr/bin/env bash
# Everything Nought-on-labwc needs that is not in this repo, for Fedora:
# dnf packages (two from COPR), fonts, the cursor and the icon themes.
# Run it once before scripts/install-labwc.sh.
#
# Only packages that were NOT already installed are recorded, so
# `uninstall-labwc.sh --packages` takes away exactly what this added and
# never something your desktop already depended on.
#
#   ./scripts/install-labwc-deps.sh            packages + fonts/icons
#   ./scripts/install-labwc-deps.sh --no-dnf   fonts/icons only
set -euo pipefail

SRC="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
DATA="${XDG_DATA_HOME:-$HOME/.local/share}"
STATE="${XDG_STATE_HOME:-$HOME/.local/state}/nought"
mkdir -p "$STATE"

say() { printf '\033[1;31m•\033[0m %s\n' "$*"; }

COPRS=(errornointernet/quickshell atim/starship)
PACKAGES=(
    # compositor + shell
    labwc quickshell swaybg xdg-desktop-portal-wlr wlr-randr wlrctl wlopm
    swayidle wlsunset gammastep polkit-kde gnome-keyring
    # terminal + CLI
    kitty fish starship eza fd-find mpv cava qalculate
    # look and feel
    adw-gtk3-theme breeze-cursor-theme plasma-integration plasma-breeze
    rsms-inter-fonts jetbrains-mono-fonts librsvg2-tools
    # apps the shell launches
    dolphin pavucontrol-qt
    # hardware, media, capture
    brightnessctl playerctl ddcutil cliphist grim slurp swappy wf-recorder
    tesseract python3-numpy python3-opencv
)

if [[ "${1:-}" != "--no-dnf" ]]; then
    say "COPR repos"
    for c in "${COPRS[@]}"; do
        if ! dnf copr list 2>/dev/null | grep -q "$c"; then
            sudo dnf -y copr enable "$c"
            grep -qxF "$c" "$STATE/coprs.txt" 2>/dev/null || echo "$c" >> "$STATE/coprs.txt"
        fi
    done

    say "Packages"
    new=()
    for p in "${PACKAGES[@]}"; do rpm -q "$p" >/dev/null 2>&1 || new+=("$p"); done
    if ((${#new[@]})); then
        sudo dnf -y install --setopt=install_weak_deps=False "${new[@]}"
        for p in "${new[@]}"; do
            grep -qxF "$p" "$STATE/packages.txt" 2>/dev/null || echo "$p" >> "$STATE/packages.txt"
        done
    else
        echo "    all present"
    fi
fi

TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
FONTS="$DATA/fonts/nought"
ICONS="$DATA/icons"
mkdir -p "$FONTS/JetBrainsMonoNerd" "$ICONS"

say "Fonts: Ndot / NType / Lettera / Space, JetBrainsMono Nerd → $FONTS"
git clone -q --depth 1 https://github.com/xeji01/nothingfont "$TMP/nothingfont"
cp "$TMP"/nothingfont/fonts/{Ndot,NType,LetteraMono,Space}* "$FONTS/"
curl -fsSL -o "$TMP/jbm.tar.xz" \
    https://github.com/ryanoasis/nerd-fonts/releases/latest/download/JetBrainsMono.tar.xz
tar -xJf "$TMP/jbm.tar.xz" -C "$FONTS/JetBrainsMonoNerd" --wildcards '*.ttf'
fc-cache -f >/dev/null

say "Cursor: Bibata-Modern-Classic"
curl -fsSL -o "$TMP/bibata.tar.xz" \
    https://github.com/ful1e5/Bibata_Cursor/releases/download/v2.0.7/Bibata-Modern-Classic.tar.xz
tar -xJf "$TMP/bibata.tar.xz" -C "$ICONS"

say "Icons: Qogir + Qogir-Dark"
git clone -q --depth 1 https://github.com/vinceliuice/Qogir-icon-theme "$TMP/qogir"
Q="$TMP/qogir"; D="$ICONS/Qogir"
mkdir -p "$D"
cp -r "$Q/COPYING" "$Q/AUTHORS" "$Q/src/index.theme" "$D/"
cp -r "$Q"/src/{16,22,24,32,48,96,128,scalable,symbolic} "$D/"
cp -r "$Q"/links/{16,22,24,32,48,96,128,scalable,symbolic} "$D/"
mkdir -p "$ICONS/Qogir-Dark"
sed -e 's/^Name=.*/Name=Qogir-Dark/' -e 's/^Inherits=.*/Inherits=Qogir,breeze-dark,hicolor/' "$D/index.theme" \
    | awk '/^\[Icon Theme\]/{p=1} p&&/^Directories=/{print "Directories=";next} {print} /^$/{if(p)exit}' \
    > "$ICONS/Qogir-Dark/index.theme"
grep -q '^Inherits' "$ICONS/Qogir-Dark/index.theme" \
    || echo 'Inherits=Qogir,breeze-dark,hicolor' >> "$ICONS/Qogir-Dark/index.theme"

say "Icons: Nothing (built from theme/icons)"
mkdir -p "$ICONS/Nothing"
install -m644 "$SRC/theme/icons/Nothing/index.theme" "$ICONS/Nothing/index.theme"
python3 -I "$SRC/scripts/build-nothing-icons.py" "$ICONS/Nothing" | tail -2
gtk-update-icon-cache -f "$ICONS/Nothing" >/dev/null 2>&1 || true

say "Done. Next: ./scripts/install-labwc.sh"
