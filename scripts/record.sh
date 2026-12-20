#!/usr/bin/env bash
# Screen recording with wf-recorder. Run again to stop.
#   record.sh               select a region, no sound
#   record.sh --fullscreen  record the focused monitor
#   record.sh --sound       also record the speakers
dir="${DOTMATRIX_VIDEOS:-$(xdg-user-dir VIDEOS 2>/dev/null || echo "$HOME/Videos")}"
mkdir -p "$dir"
if pgrep -x wf-recorder >/dev/null; then
    pkill -INT -x wf-recorder
    exit 0
fi
file="$dir/recording_$(date '+%Y-%m-%d_%H.%M.%S').mp4"
args=()
for a in "$@"; do
    case "$a" in
        --sound) args+=(--audio="$(pactl get-default-sink).monitor") ;;
        --fullscreen) full=1 ;;
    esac
done
if [ -n "$full" ]; then
    args+=(-o "$(hyprctl monitors -j | jq -r '.[] | select(.focused) | .name')")
else
    region="$(slurp)" || exit 1
    args+=(-g "$region")
fi
exec wf-recorder "${args[@]}" -f "$file"
