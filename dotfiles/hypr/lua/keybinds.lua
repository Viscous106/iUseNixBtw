-- opts: repeating = hold to repeat, locked = works on lock screen, mouse = drag bind.

local U = require("lua.user_defaults")
local mod = U.mainMod
local sd = U.scriptsDir
local term = U.term
local files = U.files

------------------------------------------------------------------ meta (SUPER)
hl.bind(mod .. " + SPACE", hl.dsp.window.float({ action = "toggle" }))
hl.bind(mod .. " + Return", hl.dsp.exec_cmd(term))
hl.bind(mod .. " + Print", hl.dsp.exec_cmd(sd .. "/ScreenShot.sh --area"))
hl.bind(mod .. " + tab", hl.dsp.focus({ workspace = "m+1" }))
hl.bind(mod .. " + mouse_down", hl.dsp.focus({ workspace = "e+1" }))
hl.bind(mod .. " + mouse_up", hl.dsp.focus({ workspace = "e-1" }))
hl.bind(mod .. " + period", hl.dsp.focus({ workspace = "e+1" }))
hl.bind(mod .. " + comma", hl.dsp.focus({ workspace = "e-1" }))
hl.bind(mod .. " + mouse:272", hl.dsp.window.drag(), { mouse = true }) -- left click move
hl.bind(mod .. " + mouse:273", hl.dsp.window.resize(), { mouse = true }) -- right click resize
hl.bind(mod .. " + B", hl.dsp.exec_cmd([[xdg-open "https://"]]))
hl.bind(mod .. " + C", hl.dsp.exec_cmd("qalculate-gtk"))
-- App launcher (toggle: press again to dismiss).
hl.bind(mod .. " + D", hl.dsp.exec_cmd("caelestia shell ipc drawers toggle launcher"))
hl.bind(mod .. " + E", hl.dsp.exec_cmd(files))
hl.bind(mod .. " + H", hl.dsp.exec_cmd(sd .. "/ToggleWlKbptr.sh left"))
hl.bind(mod .. " + M", hl.dsp.window.fullscreen({ mode = "maximized" }))
-- Two locks on purpose: SUPER+L = hyprlock, SUPER+N = caelestia's lock. The script
-- clears a stale locked=true that would make `caelestia shell ipc lock lock` a no-op.
hl.bind(mod .. " + L", hl.dsp.exec_cmd(sd .. "/Hyprlock.sh"))
hl.bind(mod .. " + N", hl.dsp.exec_cmd(sd .. "/CaelestiaLock.sh"))
hl.bind(mod .. " + P", hl.dsp.window.pseudo())
hl.bind(mod .. " + Q", hl.dsp.window.close())
hl.bind(mod .. " + S", hl.dsp.exec_cmd(sd .. "/RofiSearch.sh"))
hl.bind(mod .. " + U", hl.dsp.workspace.toggle_special())
-- Clipboard history (cliphist via clipboard-panel). Not `shell picker openClip`, which is
-- screenshot-region-to-clipboard.
hl.bind(mod .. " + V", hl.dsp.exec_cmd("clipboard-panel"))
-- Wallpaper picker (docs/design/wallpaper-picker.md)
hl.bind(mod .. " + W", hl.dsp.exec_cmd("wallpaper-picker"))
-- move focus
hl.bind(mod .. " + left", hl.dsp.focus({ direction = "l" }))
hl.bind(mod .. " + right", hl.dsp.focus({ direction = "r" }))
hl.bind(mod .. " + up", hl.dsp.focus({ direction = "u" }))
hl.bind(mod .. " + down", hl.dsp.focus({ direction = "d" }))
-- workspaces 1..10 by number-row keycode (layout-independent)
local ws_codes = {
	["code:14"] = 1,
	["code:17"] = 2,
	["code:13"] = 3,
	["code:18"] = 4,
	["code:12"] = 5,
	["code:19"] = 6,
	["code:11"] = 7,
	["code:20"] = 8,
	["code:15"] = 9,
	["code:16"] = 10,
}
for code, ws in pairs(ws_codes) do
	hl.bind(mod .. " + " .. code, hl.dsp.focus({ workspace = tostring(ws) }))
	hl.bind(mod .. " + SHIFT + " .. code, hl.dsp.window.move({ workspace = tostring(ws), follow = true }))
end

------------------------------------------------------------ meta SHIFT (SUPER SHIFT)
hl.bind(mod .. " + SHIFT + Return", hl.dsp.exec_cmd(sd .. "/DropTerminal.sh " .. term))
hl.bind(mod .. " + SHIFT + tab", hl.dsp.focus({ workspace = "m-1" }))
hl.bind(mod .. " + SHIFT + B", hl.dsp.exec_cmd("blueman-manager"))
-- Dashboard. No Escape/click-away dismiss (focus-grab patch in
-- home/desktop/caelestia.nix), so press again to close.
hl.bind(mod .. " + SHIFT + D", hl.dsp.exec_cmd("caelestia shell ipc drawers toggle dashboard"))
hl.bind(mod .. " + SHIFT + G", hl.dsp.exec_cmd("caelestia shell ipc gameMode toggle"))
hl.bind(mod .. " + SHIFT + I", hl.dsp.layout("togglesplit"))
-- screen colour mode (normal / reading / high reading / blue)
hl.bind(mod .. " + SHIFT + M", hl.dsp.exec_cmd(sd .. "/ScreenMode.sh menu"))
hl.bind(mod .. " + SHIFT + CTRL + M", hl.dsp.exec_cmd(sd .. "/ScreenMode.sh next")) -- cycle without the menu
-- notification centre
hl.bind(mod .. " + SHIFT + N", hl.dsp.exec_cmd("caelestia shell ipc drawers toggle sidebar"))
hl.bind(mod .. " + SHIFT + O", hl.dsp.exec_cmd(sd .. "/ZshChangeTheme.sh"))
-- toggle bar
hl.bind(mod .. " + SHIFT + T", hl.dsp.exec_cmd("caelestia shell ipc drawers toggle bar"))
hl.bind(mod .. " + SHIFT + U", hl.dsp.window.move({ workspace = "special", follow = true }))
hl.bind(mod .. " + SHIFT + W", hl.dsp.exec_cmd(sd .. "/WallpaperEffects.sh"))
hl.bind(mod .. " + SHIFT + S", hl.dsp.exec_cmd(sd .. "/ScreenShot.sh --now"))
hl.bind(mod .. " + SHIFT + H", hl.dsp.exec_cmd(sd .. "/ToggleWlKbptr.sh right"))
hl.bind(mod .. " + SHIFT + R", hl.dsp.exec_cmd(sd .. "/ScreenRecord.sh"))
-- resize active (repeating)
hl.bind(mod .. " + SHIFT + left", hl.dsp.window.resize({ x = -50, y = 0 }), { repeating = true })
hl.bind(mod .. " + SHIFT + right", hl.dsp.window.resize({ x = 50, y = 0 }), { repeating = true })
hl.bind(mod .. " + SHIFT + up", hl.dsp.window.resize({ x = 0, y = -50 }), { repeating = true })
hl.bind(mod .. " + SHIFT + down", hl.dsp.window.resize({ x = 0, y = 50 }), { repeating = true })

------------------------------------------------------------- meta ALT (SUPER ALT)
hl.bind(mod .. " + ALT + SPACE", hl.dsp.exec_cmd("hyprctl dispatch workspaceopt allfloat"))
-- Caelestia settings (nexus). Open-only, no toggle. Quick scheme picker: SUPER+CTRL+R.
hl.bind(mod .. " + ALT + B", hl.dsp.exec_cmd("caelestia shell ipc nexus open"))
-- `caelestia emoji` with no flag only prints help; -p opens the picker.
hl.bind(mod .. " + ALT + E", hl.dsp.exec_cmd("caelestia emoji -p"))
hl.bind(mod .. " + ALT + A", hl.dsp.exec_cmd("caelestia shell ipc audio cycleOutput"))
hl.bind(mod .. " + ALT + I", hl.dsp.exec_cmd("caelestia shell ipc idleInhibitor toggle"))
hl.bind(mod .. " + ALT + L", hl.dsp.exec_cmd(sd .. "/ChangeLayout.sh"))
hl.bind(mod .. " + ALT + M", hl.dsp.exec_cmd("nwg-displays"))
-- switch saved monitor profiles without the GUI
hl.bind(mod .. " + ALT + SHIFT + M", hl.dsp.exec_cmd(sd .. "/MonitorPick.sh"))
hl.bind(mod .. " + ALT + N", hl.dsp.exec_cmd("caelestia shell ipc notifs toggleDnd"))
hl.bind(mod .. " + ALT + O", hl.dsp.exec_cmd(sd .. "/ChangeBlur.sh"))
hl.bind(mod .. " + ALT + R", hl.dsp.exec_cmd(sd .. "/Refresh.sh"))
hl.bind(mod .. " + ALT + S", hl.dsp.exec_cmd("pavucontrol"))
-- random wallpaper (also regenerates the colour scheme)
hl.bind(mod .. " + ALT + W", hl.dsp.exec_cmd("caelestia wallpaper -r"))
-- swap windows
hl.bind(mod .. " + ALT + left", hl.dsp.window.swap({ direction = "l" }))
hl.bind(mod .. " + ALT + right", hl.dsp.window.swap({ direction = "r" }))
hl.bind(mod .. " + ALT + up", hl.dsp.window.swap({ direction = "u" }))
hl.bind(mod .. " + ALT + down", hl.dsp.window.swap({ direction = "d" }))

----------------------------------------------------------- meta CTRL (SUPER CTRL)
hl.bind(mod .. " + CTRL + backspace", hl.dsp.exec_cmd("caelestia shell ipc drawers toggle session"))
hl.bind(mod .. " + CTRL + B", hl.dsp.exec_cmd("caelestia shell ipc drawers toggle utilities"))
hl.bind(mod .. " + CTRL + C", hl.dsp.exec_cmd("qalculate-gtk"))
hl.bind(mod .. " + CTRL + O", hl.dsp.exec_cmd("hyprctl setprop active opacity toggle"))
hl.bind(mod .. " + CTRL + R", hl.dsp.exec_cmd("caelestia scheme"))
-- move windows
hl.bind(mod .. " + CTRL + left", hl.dsp.window.move({ direction = "l" }))
hl.bind(mod .. " + CTRL + right", hl.dsp.window.move({ direction = "r" }))
hl.bind(mod .. " + CTRL + up", hl.dsp.window.move({ direction = "u" }))
hl.bind(mod .. " + CTRL + down", hl.dsp.window.move({ direction = "d" }))
hl.bind(mod .. " + CTRL + S", hl.dsp.exec_cmd(sd .. "/ScreenShot.sh --area"))

--------------------------------------------------------------------- CTRL ALT
hl.bind("CTRL + ALT + Delete", hl.dsp.exit())
hl.bind("CTRL + ALT + M", hl.dsp.exec_cmd("warpd --normal"))

------------------------------------------------------ media / brightness (no mod)
hl.bind("XF86AudioRaiseVolume", hl.dsp.exec_cmd(sd .. "/Volume.sh --inc"), { repeating = true })
hl.bind("XF86AudioLowerVolume", hl.dsp.exec_cmd(sd .. "/Volume.sh --dec"), { repeating = true })
hl.bind("XF86AudioMicMute", hl.dsp.exec_cmd(sd .. "/Volume.sh --toggle-mic"), { locked = true })
hl.bind("XF86AudioMute", hl.dsp.exec_cmd(sd .. "/Volume.sh --toggle"), { locked = true })
hl.bind("XF86KbdBrightnessDown", hl.dsp.exec_cmd(sd .. "/BrightnessKbd.sh --dec"), { repeating = true })
hl.bind("XF86KbdBrightnessUp", hl.dsp.exec_cmd(sd .. "/BrightnessKbd.sh --inc"), { repeating = true })
-- Decrement is a trailing minus (10%-); a leading "-" is rejected.
hl.bind("XF86MonBrightnessDown", hl.dsp.exec_cmd("caelestia shell ipc brightness set 10%-"), { repeating = true })
hl.bind("XF86MonBrightnessUp", hl.dsp.exec_cmd("caelestia shell ipc brightness set +10%"), { repeating = true })
hl.bind("code:202", hl.dsp.exec_cmd("hyprctl switchxkblayout all next"), { locked = true })
hl.bind("XF86Sleep", hl.dsp.exec_cmd("systemctl suspend"), { locked = true })
hl.bind("XF86RFKill", hl.dsp.exec_cmd(sd .. "/AirplaneMode.sh"), { locked = true })
-- XF86AudioPlayPause isn't a valid keysym; Pause and Play both toggle.
hl.bind("XF86AudioPause", hl.dsp.exec_cmd("caelestia shell ipc mpris playPause"), { locked = true })
hl.bind("XF86AudioPlay", hl.dsp.exec_cmd("caelestia shell ipc mpris playPause"), { locked = true })
hl.bind("XF86AudioNext", hl.dsp.exec_cmd("caelestia shell ipc mpris next"), { locked = true })
hl.bind("XF86AudioPrev", hl.dsp.exec_cmd("caelestia shell ipc mpris previous"), { locked = true })
hl.bind("XF86AudioStop", hl.dsp.exec_cmd("caelestia shell ipc mpris stop"), { locked = true })
hl.bind("XF86Launch4", hl.dsp.exec_cmd(os.getenv("HOME") .. "/.local/bin/cycle_aura_mode.sh"), { locked = true })
