#!/usr/bin/env bash
# Helper widgets for the OXWM status bar (~/.config/oxwm/bar.lua).
set -uo pipefail

RUNTIME="${XDG_RUNTIME_DIR:-/tmp}"

widget_media() {
	command -v playerctl >/dev/null 2>&1 || return 0
	local status artist title text icon
	status=$(playerctl status 2>/dev/null) || return 0
	case "$status" in
		Playing) icon="󰎈" ;;
		Paused)  icon="󰏤" ;;
		*)       return 0 ;;
	esac
	artist=$(playerctl metadata artist 2>/dev/null || true)
	title=$(playerctl metadata title 2>/dev/null || true)
	if [[ -n "$artist" && -n "$title" ]]; then
		text="$artist - $title"
	elif [[ -n "$title" ]]; then
		text="$title"
	else
		return 0
	fi
	if (( ${#text} > 28 )); then
		text="${text:0:27}…"
	fi
	printf '%s %s  ·' "$icon" "$text"
}

widget_cpu() {
	local state="$RUNTIME/oxwm-cpu.prev"
	local _ user nice sys idle iowait irq softirq steal _rest
	read -r _ user nice sys idle iowait irq softirq steal _rest < /proc/stat
	local idle_all=$((idle + iowait))
	local total=$((user + nice + sys + idle + iowait + irq + softirq + steal))
	local pct=0
	if [[ -r "$state" ]]; then
		local prev_idle prev_total
		read -r prev_idle prev_total < "$state" || true
		local diff_total=$((total - prev_total))
		local diff_idle=$((idle_all - prev_idle))
		if (( diff_total > 0 )); then
			pct=$(( (100 * (diff_total - diff_idle)) / diff_total ))
		fi
	fi
	printf '%d %d\n' "$idle_all" "$total" > "$state"
	printf '󰻠 %d%%' "$pct"
}

widget_volume() {
	local out
	out=$(wpctl get-volume @DEFAULT_AUDIO_SINK@ 2>/dev/null) || { printf '󰝟 --'; return 0; }
	if [[ "$out" == *MUTED* ]]; then
		printf '󰝟 mudo'
		return 0
	fi
	local pct icon
	pct=$(awk '{printf "%d", $2 * 100 + 0.5}' <<< "$out")
	if (( pct == 0 )); then
		icon="󰝟"
	elif (( pct < 35 )); then
		icon="󰕿"
	elif (( pct < 70 )); then
		icon="󰖀"
	else
		icon="󰕾"
	fi
	printf '%s %d%%' "$icon" "$pct"
}

widget_brightness() {
	local cache="$RUNTIME/brilho/current"
	local v=""
	if [[ -r "$cache" ]]; then
		v=$(<"$cache")
	fi
	if [[ ! "$v" =~ ^[0-9]+$ ]]; then
		v=$(brilho get 2>/dev/null || echo "?")
	fi
	local icon="󰃠"
	if [[ "$v" =~ ^[0-9]+$ ]]; then
		if (( v <= 30 )); then
			icon="󰃞"
		elif (( v <= 70 )); then
			icon="󰃟"
		fi
		printf '%s %d%%' "$icon" "$v"
	else
		printf '%s %s' "$icon" "$v"
	fi
}

widget_caffeine() {
	if [[ -e "$RUNTIME/caffeine.on" ]]; then
		printf '󰅶 on'
	else
		printf '󰾪 off'
	fi
}

action_calendar() {
	local cal_out
	cal_out=$(LC_ALL=pt_BR.UTF-8 cal 2>/dev/null || cal)
	notify-send -a Calendar -i office-calendar -t 6000 \
		-h string:x-canonical-private-synchronous:oxwm-cal \
		"Calendário" "<tt>${cal_out}</tt>"
}

case "${1:-}" in
	media)      widget_media ;;
	cpu)        widget_cpu ;;
	volume)     widget_volume ;;
	brightness) widget_brightness ;;
	caffeine)   widget_caffeine ;;
	calendar)   action_calendar ;;
	*)          echo "usage: $0 {media|cpu|volume|brightness|caffeine|calendar}" >&2; exit 1 ;;
esac
