#!/usr/bin/env bash
# Wait for Qidi Q2 extruder to cool down to MAX_TEMP before Linux poweroff.
# Only runs when entering poweroff.target / halt.target (skips reboot and manual stop).
set -u

MOONRAKER="http://127.0.0.1:7125"
MAX_TEMP=50.0
MAX_WAIT=300
POLL_SEC=5

# Only act on actual poweroff/halt (never delay reboot or manual systemctl stop)
if ! systemctl list-jobs --no-legend 2>/dev/null | grep -qE '(poweroff|halt)\.target'; then
    exit 0
fi

send_gcode() {
    local script="$1"
    curl -s --max-time 5 -X POST "${MOONRAKER}/printer/gcode/script" \
        -G --data-urlencode "script=${script}" >/dev/null 2>&1 || true
}

get_extruder_temp() {
    curl -s --max-time 3 "${MOONRAKER}/printer/objects/query?extruder" 2>/dev/null \
        | python3 -c 'import sys, json; print(json.load(sys.stdin)["result"]["status"]["extruder"]["temperature"])' 2>/dev/null \
        || echo ""
}

temp="$(get_extruder_temp)"
if [[ -z "${temp}" ]]; then
    # Moonraker/Klipper not reachable; do not block poweroff.
    exit 0
fi

send_gcode "TURN_OFF_HEATERS"

elapsed=0
while awk "BEGIN {exit !(${temp} > ${MAX_TEMP})}"; do
    if (( elapsed == 0 )); then
        logger -t qidi-safe-shutdown "Extruder at ${temp}C (> ${MAX_TEMP}C); cooling before poweroff"
        send_gcode "M106 S255"
    fi
    if (( elapsed >= MAX_WAIT )); then
        logger -t qidi-safe-shutdown "Timeout (${MAX_WAIT}s) waiting for cooldown (temp=${temp}C); proceeding with poweroff"
        break
    fi
    sleep "${POLL_SEC}"
    elapsed=$(( elapsed + POLL_SEC ))
    temp="$(get_extruder_temp)"
    if [[ -z "${temp}" ]]; then
        break
    fi
done

send_gcode "M107
M107 P2
M107 P3
SET_PIN PIN=caselight VALUE=0
M84
BEEP DURATION=150"

exit 0
