#!/usr/bin/env bash
# Search a screen region with Google Lens. The picture is uploaded to uguu.se (a temporary file host)
# so that Lens can open it by URL.
tmp="$(mktemp --suffix .png)"
trap 'rm -f "$tmp"' EXIT
grim -g "$(slurp)" "$tmp" || exit 1
url="$(curl -sF "files[]=@$tmp" https://uguu.se/upload | jq -r '.files[0].url')"
[ -n "$url" ] && [ "$url" != null ] && xdg-open "https://lens.google.com/uploadbyurl?url=$url"
