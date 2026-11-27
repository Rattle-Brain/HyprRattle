--------------------------------------------------------------------------------
--  CONCRETE — Hyprland 0.56+ (Lua)                                 forge/dots
--
--  Industrial / brutalist: sharp corners, hard offset shadows, frosted slabs.
--  Palette is derived from the kitty "Deep Abyssal" theme.
--
--  Machine-specific files (NOT in the repo, created on demand):
--    ~/.config/forge/monitors.lua   written by `forge-displays`  (SUPER+SHIFT+P)
--    ~/.config/forge/local.lua      your own per-machine overrides, loaded last
--------------------------------------------------------------------------------

local HOME  = os.getenv("HOME")
local FORGE = HOME .. "/.config/forge"

local function try_dofile(path)
    local f = io.open(path, "r")
    if not f then return false end
    f:close()
    local ok, err = pcall(dofile, path)
    if not ok then
        hl.notification.create({ text = "forge: error in " .. path .. ": " .. tostring(err), timeout = 8000 })
    end
    return ok
end

local C = {
    bg       = "141b1f",
    panel    = "1d262a",
    line     = "3d4c53",
    fg       = "d3e0e3",
    teal     = "43a092",
    cyan     = "72aebf",
    oxide    = "d08770",
}
local function rgba(hex, a) return "rgba(" .. hex .. (a or "ff") .. ")" end

--------------------------------------------------------------------------------
-- MONITORS  (managed by forge-displays)
--------------------------------------------------------------------------------

if not try_dofile(FORGE .. "/monitors.lua") then
    hl.monitor({ output = "", mode = "preferred", position = "auto", scale = 1 })
end

--------------------------------------------------------------------------------
-- PROGRAMS
--------------------------------------------------------------------------------

local terminal    = "kitty"
local fileManager = "nemo"
local menu        = "rofi -show drun"
local runner      = "rofi -show run"
local browser     = "zen-browser"
local bin         = HOME .. "/.local/bin/"

--------------------------------------------------------------------------------
-- AUTOSTART
--------------------------------------------------------------------------------

hl.on("hyprland.start", function()
    hl.exec_cmd("hyprpaper")
    hl.exec_cmd("waybar")
    hl.exec_cmd("mako")
    hl.exec_cmd("hypridle")
    hl.exec_cmd(bin .. "forge-desk")
    hl.exec_cmd("systemctl --user start forge-year.service")
    hl.exec_cmd("kickstart-network")
end)

--------------------------------------------------------------------------------
-- ENVIRONMENT
--------------------------------------------------------------------------------

hl.env("XCURSOR_SIZE", "16")
hl.env("HYPRCURSOR_SIZE", "16")

--------------------------------------------------------------------------------
-- LOOK AND FEEL
--------------------------------------------------------------------------------

hl.config({
    general = {
        gaps_in = 5,
        gaps_out = 12,
        border_size = 2,
        col = {
            active_border = rgba(C.teal, "ee"),
            inactive_border = rgba("263136", "dd"),
        },
        resize_on_border = true,
        allow_tearing = false,
        layout = "dwindle",
    },

    decoration = {
        rounding = 0,

        active_opacity = 1.0,
        inactive_opacity = 1.0,
        dim_inactive = false,

        -- hard, offset "printed" shadow
        shadow = {
            enabled = true,
            sharp = true,
            range = 0,
            offset = "7 7",
            color = 0xcc05080a,
            color_inactive = 0x8805080a,
        },

        -- frosted glass for translucent windows (kitty) and layers
        blur = {
            enabled = true,
            size = 7,
            passes = 3,
            noise = 0.025,
            contrast = 1.05,
            brightness = 0.82,
            vibrancy = 0.17,
            vibrancy_darkness = 0.2,
            popups = true,
            new_optimizations = true,
            xray = false,
        },
    },

    animations = { enabled = true },

    cursor = { no_hardware_cursors = true },

    dwindle = { preserve_split = true },

    master = { new_status = "master" },

    misc = {
        force_default_wallpaper = 0,
        disable_hyprland_logo = true,
        disable_splash_rendering = true,
        background_color = 0xff141b1f,
        focus_on_activate = true,
    },

    input = {
        kb_layout = "es",
        kb_variant = "",
        kb_model = "",
        kb_options = "",
        kb_rules = "",
        follow_mouse = 1,
        sensitivity = 0,
        touchpad = { natural_scroll = false },
    },
})

--------------------------------------------------------------------------------
-- ANIMATIONS — short, mechanical, no bounce
--------------------------------------------------------------------------------

hl.curve("press",  { type = "bezier", points = { { 0.2, 0.9 }, { 0.1, 1.0 } } })
hl.curve("slab",   { type = "bezier", points = { { 0.7, 0 },   { 0.2, 1 } } })
hl.curve("linear", { type = "bezier", points = { { 0, 0 },     { 1, 1 } } })

local anims = {
    { "global",         true, 8,   "press" },
    { "border",         true, 4,   "press" },
    { "windows",        true, 3.5, "press" },
    { "windowsIn",      true, 3.2, "press",  "popin 94%" },
    { "windowsOut",     true, 2.2, "linear", "popin 94%" },
    { "windowsMove",    true, 3.2, "slab" },
    { "fade",           true, 2.5, "press" },
    { "fadeIn",         true, 2.2, "press" },
    { "fadeOut",        true, 1.8, "linear" },
    { "layers",         true, 3,   "press" },
    { "layersIn",       true, 3,   "press",  "fade" },
    { "layersOut",      true, 2,   "linear", "fade" },
    { "fadeLayersIn",   true, 2.5, "press" },
    { "fadeLayersOut",  true, 2,   "linear" },
    { "workspaces",     true, 3,   "slab",   "slidefade 12%" },
    { "specialWorkspace", true, 3, "slab",   "slidevert" },
}
for _, a in ipairs(anims) do
    hl.animation({ leaf = a[1], enabled = a[2], speed = a[3], bezier = a[4], style = a[5] })
end

--------------------------------------------------------------------------------
-- LAYER RULES — frosted bar, desk, launcher, notifications
--------------------------------------------------------------------------------

for _, ns in ipairs({ "waybar", "forge-desk", "rofi", "notifications", "forge-identify" }) do
    hl.layer_rule({
        name = "blur-" .. ns,
        match = { namespace = "^" .. ns .. "$" },
        blur = true,
        ignore_alpha = 0.3,
    })
end

--------------------------------------------------------------------------------
-- WINDOW RULES
--------------------------------------------------------------------------------

hl.window_rule({
    name = "suppress-maximize-events",
    match = { class = ".*" },
    suppress_event = "maximize",
})

hl.window_rule({
    name = "fix-xwayland-drags",
    match = { class = "^$", title = "^$", xwayland = true, float = true,
              fullscreen = false, pin = false },
    no_focus = true,
})

hl.window_rule({
    name = "forge-update",
    match = { class = "^forge-update$" },
    float = true, size = "960 600", center = true,
})

hl.window_rule({
    name = "forge-displays",
    match = { class = "^(forge-displays|dev.forge.displays)$", title = "^Forge Displays$" },
    size = "1100 620",
})

-- glass panes: float, rounded (main window + its keep/revert dialog)
hl.window_rule({
    name = "forge-displays-glass",
    match = { class = "^(forge-displays|dev.forge.displays)$" },
    float = true, center = true, rounding = 18,
})

hl.window_rule({
    name = "float-utilities",
    match = { class = "^(forge-float|pavucontrol|org.pulseaudio.pavucontrol|nm-connection-editor|blueman-manager|nwg-look|xdg-desktop-portal-gtk)$" },
    float = true, size = "900 600", center = true,
})

hl.window_rule({
    name = "float-dialogs",
    match = { title = "^(Open File|Save As|Open Folder|File Upload|Library)(.*)$" },
    float = true, center = true,
})

--------------------------------------------------------------------------------
-- GESTURES / DEVICES
--------------------------------------------------------------------------------

hl.gesture({ fingers = 3, direction = "horizontal", action = "workspace" })

hl.device({ name = "epic-mouse-v1", sensitivity = -0.5 })

--------------------------------------------------------------------------------
-- KEYBINDINGS
--------------------------------------------------------------------------------

local mod = "SUPER"
local function bind(keys, dsp, opts) hl.bind(keys, dsp, opts) end
local exec = hl.dsp.exec_cmd

-- apps
bind(mod .. " + Q", exec(terminal))
bind(mod .. " + E", exec(fileManager))
bind(mod .. " + B", exec(browser))
bind(mod .. " + R", exec(menu))
bind(mod .. " + SHIFT + R", exec(runner))

-- windows
bind(mod .. " + C", hl.dsp.window.close())
bind(mod .. " + V", hl.dsp.window.float({ action = "toggle" }))
bind(mod .. " + F", hl.dsp.window.fullscreen())
bind(mod .. " + P", hl.dsp.window.pseudo())
bind(mod .. " + J", hl.dsp.layout("togglesplit"))

-- session
bind(mod .. " + L", exec("hyprlock"))
bind(mod .. " + M", hl.dsp.exit())
bind(mod .. " + Escape", exec(bin .. "forge-power"))

-- forge tools
bind(mod .. " + D", exec(bin .. "forge-desk --peek"))          -- peek telemetry over windows
bind(mod .. " + SHIFT + P", exec(bin .. "forge-displays"))     -- monitor layout UI
bind(mod .. " + U", exec(bin .. "forge-update run"))           -- run system upgrade

-- screenshots (region → clipboard, full → ~/Pictures/Screenshots)
bind("Print", exec([[sh -c 'grim -g "$(slurp -b 141b1fb0 -c 43a092ff -w 2)" - | wl-copy']]))
bind("SHIFT + Print", exec([[sh -c 'mkdir -p ~/Pictures/Screenshots && grim ~/Pictures/Screenshots/$(date +%F_%H%M%S).png && notify-send -a forge "Screenshot saved"']]))

-- focus
bind(mod .. " + left",  hl.dsp.focus({ direction = "left" }))
bind(mod .. " + right", hl.dsp.focus({ direction = "right" }))
bind(mod .. " + up",    hl.dsp.focus({ direction = "up" }))
bind(mod .. " + down",  hl.dsp.focus({ direction = "down" }))

-- move windows
bind(mod .. " + SHIFT + left",  hl.dsp.window.move({ direction = "left" }))
bind(mod .. " + SHIFT + right", hl.dsp.window.move({ direction = "right" }))
bind(mod .. " + SHIFT + up",    hl.dsp.window.move({ direction = "up" }))
bind(mod .. " + SHIFT + down",  hl.dsp.window.move({ direction = "down" }))

-- workspaces
for i = 1, 10 do
    local key = i % 10
    bind(mod .. " + " .. key, hl.dsp.focus({ workspace = i }))
    bind(mod .. " + SHIFT + " .. key, hl.dsp.window.move({ workspace = i }))
end
bind(mod .. " + S", hl.dsp.workspace.toggle_special("magic"))
bind(mod .. " + SHIFT + S", hl.dsp.window.move({ workspace = "special:magic" }))
bind(mod .. " + mouse_down", hl.dsp.focus({ workspace = "e+1" }))
bind(mod .. " + mouse_up",   hl.dsp.focus({ workspace = "e-1" }))

-- mouse move / resize
bind(mod .. " + mouse:272", hl.dsp.window.drag(),   { mouse = true })
bind(mod .. " + mouse:273", hl.dsp.window.resize(), { mouse = true })

-- brightness (keyboard)
bind(mod .. " + PLUS",  exec("brightnessctl set +10%"))
bind(mod .. " + MINUS", exec("brightnessctl set 10%-"))

-- multimedia keys
local lr = { locked = true, repeating = true }
bind("XF86AudioRaiseVolume",  exec("wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ 5%+"), lr)
bind("XF86AudioLowerVolume",  exec("wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-"), lr)
bind("XF86AudioMute",         exec("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"), lr)
bind("XF86AudioMicMute",      exec("wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle"), lr)
bind("XF86MonBrightnessUp",   exec("brightnessctl -e4 -n2 set 5%+"), lr)
bind("XF86MonBrightnessDown", exec("brightnessctl -e4 -n2 set 5%-"), lr)
bind("XF86AudioNext",  exec("playerctl next"),       { locked = true })
bind("XF86AudioPause", exec("playerctl play-pause"), { locked = true })
bind("XF86AudioPlay",  exec("playerctl play-pause"), { locked = true })
bind("XF86AudioPrev",  exec("playerctl previous"),   { locked = true })

--------------------------------------------------------------------------------
-- LOCAL OVERRIDES (per machine, not tracked)
--------------------------------------------------------------------------------

try_dofile(FORGE .. "/local.lua")
