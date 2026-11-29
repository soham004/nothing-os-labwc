#!/usr/bin/env bash
# Run swayidle from a hypridle.conf, for compositors without hypridle.
#
#   idle-wl.sh <hypridle.conf>
#
# The shell (services/Idle.qml) keeps writing the one hypridle-format file
# it always wrote; this reads its general block and listeners and execs a
# single swayidle with the same timeouts. swayidle uses ext-idle-notify,
# so idle inhibitors (video, the caffeine toggle) are honoured by labwc.
set -u
conf="${1:?usage: idle-wl.sh <hypridle.conf>}"
[[ -r "$conf" ]] || { echo "idle-wl: cannot read $conf" >&2; exit 1; }

args=(-w)
lock="" before=""
timeout="" on="" off=""

declare -A vars=()

# hypridle's $name = value variables, and its Hyprland DPMS dispatch
# mapped to wlopm (wlr-output-power-management, which labwc speaks).
expand() {
    local v="$1" k
    for k in "${!vars[@]}"; do v="${v//\$$k/${vars[$k]}}"; done
    case "$v" in
        *hl.dsp.dpms*disable*) v="wlopm --off '*'" ;;
        *hl.dsp.dpms*enable*)  v="wlopm --on '*'" ;;
    esac
    printf '%s' "$v"
}

flush() {
    if [[ -n "$timeout" && -n "$on" ]]; then
        args+=(timeout "$timeout" "$(expand "$on")")
        [[ -n "$off" ]] && args+=(resume "$(expand "$off")")
    fi
    timeout="" on="" off=""
}

while IFS= read -r line; do
    line="${line#"${line%%[![:space:]]*}"}"
    case "$line" in
        "#"*|"") continue ;;
        '$'[A-Za-z_]*=*|'$'[A-Za-z_]*" "=*)
            k="${line%%=*}"; k="${k#\$}"; k="${k%"${k##*[![:space:]]}"}"
            vars[$k]="${line#*= }" ;;
        listener*) flush ;;
        "}") flush ;;
        lock_cmd*)         lock="${line#*= }" ;;
        before_sleep_cmd*) before="${line#*= }" ;;
        timeout*)          timeout="${line#*= }" ;;
        on-timeout*)       on="${line#*= }" ;;
        on-resume*)        off="${line#*= }" ;;
    esac
done < "$conf"
flush

[[ -n "$lock" ]] && args+=(lock "$(expand "$lock")")
[[ -n "$before" ]] && args+=(before-sleep "$(expand "$before")")

exec swayidle "${args[@]}"
