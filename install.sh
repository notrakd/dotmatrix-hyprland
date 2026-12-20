#!/usr/bin/env bash
# Dotmatrix installer for Arch Linux and Arch-based distros.
# Installs the packages, the fonts and links this folder to ~/.config/quickshell/dotmatrix.
#
# One command on a fresh system:
#   bash <(curl -fsSL https://raw.githubusercontent.com/notrakd/dotmatrix-hyprland/main/install.sh)
set -e
repo="https://github.com/notrakd/dotmatrix-hyprland"
target="${XDG_CONFIG_HOME:-$HOME/.config}/quickshell/dotmatrix"
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" 2>/dev/null && pwd)"

# started through curl: there is no folder yet, so clone it first
if [ ! -f "$here/shell.qml" ]; then
    command -v git >/dev/null || sudo pacman -S --needed git
    if [ -d "$target/.git" ]; then
        git -C "$target" pull --ff-only
    else
        mkdir -p "$(dirname "$target")"
        git clone --depth 1 "$repo" "$target"
    fi
    exec bash "$target/install.sh" "$@"
fi

pkgs=(quickshell hyprland
      pipewire wireplumber pipewire-pulse playerctl cava
      networkmanager bluez brightnessctl hyprsunset
      grim slurp wl-clipboard cliphist wf-recorder hyprpicker tesseract tesseract-data-eng
      inotify-tools jq curl libqalculate libnotify libpulse psmisc xdg-utils xdg-user-dirs
      ttf-ibm-plex noto-fonts-emoji)

if command -v pacman >/dev/null; then
    echo ":: installing packages"
    sudo pacman -S --needed "${pkgs[@]}"
    if ! fc-list | grep -q "Material Symbols Rounded"; then
        if command -v yay >/dev/null; then yay -S --needed ttf-material-symbols-variable-git
        elif command -v paru >/dev/null; then paru -S --needed ttf-material-symbols-variable-git
        else echo "!! install the font 'Material Symbols Rounded' (AUR: ttf-material-symbols-variable-git)"; fi
    fi
else
    echo "!! not an Arch system: install these yourself: ${pkgs[*]} and the Material Symbols Rounded font"
fi

fonts="$HOME/.local/share/fonts/dotmatrix"
if ! fc-list | grep -q "Doto"; then
    echo ":: downloading the Doto font"
    mkdir -p "$fonts"
    curl -fsSL -o "$fonts/Doto.ttf" "https://github.com/google/fonts/raw/main/ofl/doto/Doto%5BROND,wght%5D.ttf"
    fc-cache -f "$fonts" >/dev/null
fi

if [ "$here" != "$target" ]; then
    mkdir -p "$(dirname "$target")"
    if [ -e "$target" ] && [ ! -L "$target" ]; then
        echo "!! $target already exists, move it away first"; exit 1
    fi
    ln -sfn "$here" "$target"
    echo ":: linked $here -> $target"
fi
chmod +x "$here"/scripts/*

# hook the keybinds and autostart into the Hyprland config (once)
hypr="${XDG_CONFIG_HOME:-$HOME/.config}/hypr"
if [ -f "$hypr/hyprland.lua" ]; then
    line='dofile(os.getenv("HOME") .. "/.config/quickshell/dotmatrix/hypr/dotmatrix.lua")'
    file="$hypr/hyprland.lua"; comment="--"
else
    line='source = ~/.config/quickshell/dotmatrix/hypr/dotmatrix.conf'
    file="$hypr/hyprland.conf"; comment="#"
fi
if [ -f "$file" ] && grep -qF "quickshell/dotmatrix/hypr" "$file"; then
    echo ":: $file already loads Dotmatrix"
else
    mkdir -p "$hypr"
    [ -f "$file" ] && cp "$file" "$file.before-dotmatrix"
    printf '\n%s Dotmatrix shell\n%s\n' "$comment" "$line" >> "$file"
    echo ":: added Dotmatrix to $file (backup: $file.before-dotmatrix)"
fi

cat <<MSG

Done. Log out and back in, or start it right away with:  qs -c dotmatrix
If you used another bar (waybar, another Quickshell config...), remove its autostart line.
MSG
