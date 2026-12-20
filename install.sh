#!/usr/bin/env bash
# Dotmatrix installer for Arch Linux and Arch-based distros.
# Installs the packages, the fonts and links this folder to ~/.config/quickshell/dotmatrix.
set -e
here="$(cd "$(dirname "$0")" && pwd)"
target="${XDG_CONFIG_HOME:-$HOME/.config}/quickshell/dotmatrix"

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

cat <<MSG

Done. Now add the keybinds to Hyprland:

  Lua config (hyprland.lua):
      dofile(os.getenv("HOME") .. "/.config/quickshell/dotmatrix/hypr/dotmatrix.lua")

  Classic config (hyprland.conf):
      source = ~/.config/quickshell/dotmatrix/hypr/dotmatrix.conf

Then log out and back in, or start it right away with:  qs -c dotmatrix
MSG
