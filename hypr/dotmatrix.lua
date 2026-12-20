-- Dotmatrix keybinds for Hyprland with a Lua config (hyprland.lua).
-- Load it from your config:   dofile(os.getenv("HOME") .. "/.config/quickshell/dotmatrix/hypr/dotmatrix.lua")
-- Remove or change any line you do not want. Super+/ shows every bind that has a description.

local function shell(name) return hl.dsp.global("quickshell:" .. name) end
local scripts = os.getenv("HOME") .. "/.config/quickshell/dotmatrix/scripts"

hl.on("hyprland.start", function()
    hl.exec_cmd("qs -c dotmatrix")
    hl.exec_cmd("wl-paste --type text --watch cliphist store")
    hl.exec_cmd("wl-paste --type image --watch cliphist store")
end)

-- shell
hl.bind("SUPER + SUPER_L", shell("launcher"), { description = "Shell: Launcher (tap Super)" })
hl.bind("SUPER + SUPER_R", shell("launcher"))
hl.bind("SUPER + V", shell("clipboard"), { description = "Shell: Clipboard history" })
hl.bind("SUPER + Period", shell("emoji"), { description = "Shell: Emoji" })
hl.bind("SUPER + Tab", shell("workspaceMap"), { description = "Shell: Workspace map" })
hl.bind("SUPER + N", shell("controlCenter"), { description = "Shell: Control center" })
hl.bind("SUPER + M", shell("player"), { description = "Shell: Big player" })
hl.bind("SUPER + G", shell("gameMode"), { description = "Shell: Game mode" })
hl.bind("SUPER + J", shell("island"), { description = "Shell: Hide or show the island" })
hl.bind("SUPER + A", shell("dock"), { description = "Shell: Pin the dock" })
hl.bind("SUPER + Slash", shell("cheatsheet"), { description = "Shell: Keybind cheatsheet" })
hl.bind("CTRL + ALT + Delete", shell("session"), { description = "Shell: Power menu" })
hl.bind("CTRL + SUPER + T", shell("wallpaper"), { description = "Shell: Wallpaper picker" })
hl.bind("SUPER + ALT + N", shell("wallpaperNext"), { description = "Shell: Next wallpaper scene" })
hl.bind("CTRL + SUPER + SHIFT + D", shell("nightLight"), { description = "Shell: Night light" })
hl.bind("CTRL + SUPER + R", shell("restart"), { description = "Shell: Restart the shell" })
hl.bind("SUPER + L", shell("lock"), { locked = true, description = "Session: Lock" })

-- utilities
hl.bind("SUPER + SHIFT + S", shell("screenshot"), { description = "Utilities: Region screenshot" })
hl.bind("SUPER + SHIFT + X", shell("ocr"), { description = "Utilities: Copy text from a region (OCR)" })
hl.bind("SUPER + SHIFT + T", shell("translate"), { description = "Utilities: Translate text on screen" })
hl.bind("SUPER + SHIFT + A", shell("lens"), { description = "Utilities: Search a region with Google Lens" })
hl.bind("SUPER + SHIFT + R", shell("record"), { locked = true, description = "Utilities: Record a region (again to stop)" })
hl.bind("SUPER + SHIFT + ALT + R", hl.dsp.exec_cmd(scripts .. "/record.sh --fullscreen --sound"),
    { locked = true, description = "Utilities: Record the screen with sound" })
hl.bind("Print", hl.dsp.exec_cmd("grim -o \"$(hyprctl activeworkspace -j | jq -r .monitor)\" - | wl-copy"),
    { locked = true, description = "Utilities: Screenshot to clipboard" })
hl.bind("SUPER + SHIFT + C", hl.dsp.exec_cmd("hyprpicker -a"), { description = "Utilities: Color picker" })

-- media keys (the island shows the volume)
hl.bind("XF86AudioRaiseVolume", hl.dsp.exec_cmd("wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ 5%+"), { locked = true, repeating = true })
hl.bind("XF86AudioLowerVolume", hl.dsp.exec_cmd("wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-"), { locked = true, repeating = true })
hl.bind("XF86AudioMute", hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"), { locked = true })
hl.bind("XF86AudioMicMute", hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle"), { locked = true })
hl.bind("XF86AudioPlay", hl.dsp.exec_cmd("playerctl play-pause"), { locked = true })
hl.bind("XF86AudioNext", hl.dsp.exec_cmd("playerctl next"), { locked = true })
hl.bind("XF86AudioPrev", hl.dsp.exec_cmd("playerctl previous"), { locked = true })
hl.bind("XF86MonBrightnessUp", hl.dsp.exec_cmd("brightnessctl s 5%+"), { locked = true, repeating = true })
hl.bind("XF86MonBrightnessDown", hl.dsp.exec_cmd("brightnessctl s 5%-"), { locked = true, repeating = true })
