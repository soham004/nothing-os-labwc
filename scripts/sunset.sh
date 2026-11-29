#!/usr/bin/env bash
# Night light backend, compositor-agnostic.
#
#   sunset.sh temperature <K>    warm the screen to K kelvin
#   sunset.sh identity           neutral colours (keeps the gamma dim)
#   sunset.sh gamma <0-100>      software dim, percent
#   sunset.sh start [-t K | -i]  make sure the backend is up
#   sunset.sh status             three lines: kelvin, identity (true/false), gamma
#
# Under Hyprland it forwards to hyprsunset (hyprctl hyprsunset ...), exactly
# what NightLight.qml did before. Anywhere else (labwc, any wlroots
# compositor) it drives gammastep in one-shot mode, keeping the state in
# $XDG_RUNTIME_DIR so the three knobs combine like hyprsunset's do.
set -u

if [[ -n "${HYPRLAND_INSTANCE_SIGNATURE:-}" ]]; then
    case "${1:-}" in
        start)
            shift
            pidof hyprsunset >/dev/null || { nohup hyprsunset "$@" >/dev/null 2>&1 & }
            ;;
        status)
            hyprctl hyprsunset temperature; echo
            hyprctl hyprsunset identity get; echo
            hyprctl hyprsunset gamma; echo
            ;;
        *) exec hyprctl hyprsunset "$@" ;;
    esac
    exit 0
fi

STATE="${XDG_RUNTIME_DIR:-/tmp}/nought-sunset"
PIDF="$STATE.pid"
kelvin=6500 identity=true gamma=100
# The shell fires temperature and gamma back to back: serialise them, or
# two runs each start their own gammastep.
exec 9>"$STATE.lock"
flock 9
[[ -r "$STATE" ]] && . "$STATE"

save() { printf 'kelvin=%s\nidentity=%s\ngamma=%s\n' "$kelvin" "$identity" "$gamma" > "$STATE"; }

apply() {
    if [[ -r "$PIDF" ]]; then
        kill "$(cat "$PIDF")" 2>/dev/null
        rm -f "$PIDF"
    fi
    local k=$kelvin
    [[ "$identity" == true ]] && k=6500
    # Neutral and full brightness: nothing to hold, gammastep restores on exit.
    [[ "$k" == 6500 && "$gamma" -ge 100 ]] && return
    local b
    b=$(awk -v g="$gamma" 'BEGIN { v = g / 100; if (v < 0.1) v = 0.1; printf "%.2f", v }')
    # 9>&- : the daemon must not inherit the lock, or it holds it forever.
    setsid gammastep -m wayland -P -O "$k" -b "$b" >/dev/null 2>&1 9>&- &
    echo $! > "$PIDF"
}

case "${1:-}" in
    temperature) kelvin="${2:-$kelvin}"; identity=false; save; apply ;;
    identity)    identity=true; save; apply ;;
    gamma)       gamma="${2:-$gamma}"; gamma="${gamma%.*}"; save; apply ;;
    start)
        if [[ "${2:-}" == "-t" ]]; then kelvin="${3:-$kelvin}"; identity=false; fi
        if [[ "${2:-}" == "-i" ]]; then identity=true; fi
        save
        [[ -r "$PIDF" ]] && kill -0 "$(cat "$PIDF")" 2>/dev/null || apply
        ;;
    status)
        command -v gammastep >/dev/null || exit 1
        printf '%s\n%s\n%s\n' "$kelvin" "$identity" "$gamma"
        ;;
    *) echo "usage: $0 temperature K | identity | gamma G | start | status" >&2; exit 2 ;;
esac
