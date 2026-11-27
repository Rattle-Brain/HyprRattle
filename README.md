<p align="center"><img src="assets/banner.png" alt="HyprRattle" width="760"></p>

# HyprRattle

An industrial, brutalist Hyprland desktop for Arch Linux. One script takes a fresh install to a fully working desktop, including the terminal, editor, browser and look-and-feel. Everything is installed into your system, so the cloned repo can be deleted afterwards.

![CONCRETE wallpaper](wallpapers/concrete.png)

## Requirements

- Arch Linux (or a derivative using `pacman`), as a normal user with `sudo`
- Hyprland 0.56 or newer, which uses the Lua config (the installer pulls it in)

## Install

```sh
sudo pacman -S --needed git
git clone https://github.com/Rattle-Brain/HyprRattle.git ~/HyprRattle
~/HyprRattle/install.sh
rm -rf ~/HyprRattle          # optional: nothing depends on the clone afterwards
```

The installer:

1. **Installs only what is missing.** It checks with `pacman -T`, then installs prerequisites, `packages/pacman.txt`, `packages/dev.txt`, `yay` (built from the AUR if no helper exists), and `packages/aur.txt` (Zen browser, Nordic GTK theme). If a batch fails, it retries one package at a time so a single bad name can't block the rest.
2. **Sets up the shell:** installs oh-my-zsh and makes zsh your login shell.
3. **Copies everything into the system** (see [Where things live](#where-things-live)). Any existing file it would replace, if different, is first moved to `~/.local/state/forge/backups/<timestamp>/`. Nothing is deleted.
4. **Activates the concrete profile:** enables the year-progress timer and applies the GTK theme, icons and dark mode.
5. **Sets up the login screen:** installs SDDM if it is missing, applies the matching `forge-concrete` theme and makes SDDM the display manager. If another display manager (GDM, LightDM…) is enabled, it asks before replacing it (`--yes` replaces it without asking). See [Login screen](#login-screen).
6. **Checks and starts:** runs `forge doctor --fix` to catch anything still missing, then offers to start Hyprland. From the next boot on, SDDM greets you.

Options:

| flag | effect |
|---|---|
| `--profile NAME` | activate another profile (default `concrete`) |
| `--no-packages` | skip all package installation |
| `--no-dev` | skip the optional toolchains in `packages/dev.txt` |
| `--no-shell` | don't install oh-my-zsh or change the login shell |
| `--no-greeter` | don't install or theme SDDM (Hyprland then starts after a console login on tty1) |
| `--yes` | don't ask for confirmation |

Running it from inside an existing Hyprland session also works; the desktop reloads live.

## Update

```sh
git clone https://github.com/Rattle-Brain/HyprRattle.git /tmp/hr
/tmp/hr/install.sh --no-shell && rm -rf /tmp/hr
```

This refreshes the tools and the stored profiles. Your current configs are backed up before the new versions go in, so local edits are never lost. You can recover them from `~/.local/state/forge/backups/`.

## Uninstall

```sh
forge uninstall
```

This removes the tools, the store (`~/.local/share/forge`), the timer and the SDDM theme (SDDM falls back to whatever theme it used before). Your configs in `~/.config` are left as they are, and backups stay in `~/.local/state/forge/backups/`. Packages are not removed.

## What you get

| | |
|---|---|
| **Hyprland** | square windows, hard offset shadows, 3-pass blur, mechanical animations |
| **waybar** | three detached rounded-glass sections; the outer two sit flush against the screen edges |
| **kitty** | Deep Abyssal palette as frosted glass, flat numbered tabs, cursor trail |
| **rofi** | rounded glass launcher (`SUPER+R`) and power menu (`SUPER+Escape`) |
| **mako, hyprlock, hypridle** | matching notifications, lock screen with year progress, idle dim, lock and suspend |
| **SDDM** | login screen over a brutalist factory scene: a full-height frosted glass column with the clock, your picture and name, a hyprlock-style password field, session picker and suspend / reboot / power off |
| **forge-desk** | telemetry on the wallpaper. Left: clock, CPU, memory, network (throughput, ping, link), storage. Right: pending updates and year progress. Hides as soon as a window opens on that workspace. |
| **forge-displays** | GUI to arrange monitors: drag to place, pick mode, scale and rotation, apply live with a 15 s keep/revert timer (`SUPER+SHIFT+P`) |
| **forge-update** | checks repo, AUR and flatpak updates at startup and every 2 h; one click to upgrade with live progress (`SUPER+U`) |
| **forge-year** | percentage of the year (two decimals), refreshed at login and daily by a systemd timer |
| **neovim** | native `vim.pack` config, treesitter, LSP for whichever servers are installed |
| **zsh, btop, lazygit, GTK** | shared configs, Zen as the default browser |

## Where things live

After installation:

```
~/.local/bin/                 forge, forge-desk, forge-displays, forge-update, forge-year, forge-power
~/.local/share/forge/         the store: profiles/, common/, wallpapers/, systemd/, packages/, sddm/
~/.config/hypr, waybar, kitty, rofi, mako      live configs of the active profile
~/.config/nvim, btop, lazygit, gtk-3.0, gtk-4.0, mimeapps.list
~/.zshrc, ~/.zprofile
~/.config/systemd/user/forge-year.{service,timer}
/usr/share/sddm/themes/forge-concrete/       login screen theme + wallpaper copy   (forge greeter, sudo)
/etc/sddm.conf.d/zz-forge.conf               selects it
/var/lib/AccountsService/icons/$USER         your login picture (copy of ~/.face)

~/.config/forge/              per-machine settings (never overwritten)
    monitors.lua                written by forge-displays
    desk.json                   dashboard options
    local.lua                   your own Hyprland overrides, loaded last
    no-autostart                create this to stop Hyprland starting on tty1
~/.cache/forge/               runtime data shared by the tools
    updates.json, update-state.json, update.log, year.json
~/.local/state/forge/         active profile name, backups/
```

The live configs are ordinary files: edit them as you would any dotfile.

## Login screen

The screen you log in on at boot is drawn by SDDM, the display manager, not by Hyprland. `forge greeter` (run by the installer) installs SDDM if needed, enables it, and applies `forge-concrete`. Its background is `wallpapers/factory.png`: the concrete style again, this time a kiln hall, twin smoking stacks and a cooling tower. A single frosted, mostly opaque glass column runs the full height of the screen down the middle. It holds the clock, the picture and name of the user about to log in, and the password field, drawn the way hyprlock draws it: square, a 2 px teal outline, square dots fading in as you type, orange on a wrong password, amber with Caps Lock on. The session and the power buttons sit at the foot of the column. With several users, arrows appear beside the picture (or press F2); F3 cycles sessions.

**Your picture:** put an image at `~/.face` and run `forge greeter`, or run `forge greeter avatar ~/Pictures/me.png` (that copies it to `~/.face` for you). Any size and aspect ratio works; it is cropped to a circle. Without one, the first letter of your user name is shown instead.

The greeter runs as the `sddm` user before anyone has logged in, so it cannot read your home directory. The theme, a copy of the wallpaper and your picture therefore go to system directories (see [Where things live](#where-things-live)), which is why the command needs `sudo`. The theme is selected by `/etc/sddm.conf.d/zz-forge.conf`. SDDM reads drop-ins in alphabetical order, so the `zz-` prefix overrides a drop-in left by a previous theme. `/etc/sddm.conf` is read last and would still win, so if it names a theme (`[Theme] Current=…`, as theme installers like astronaut's leave behind), `forge greeter` comments that line out. It keeps a copy in `/etc/sddm.conf.forge-backup`, and `forge greeter remove` puts the line back.

```sh
forge greeter                 # install SDDM if needed, (re)apply the theme, enable SDDM
forge greeter --yes           # same, replacing another display manager without asking
forge greeter avatar <image>  # set your login picture
forge greeter status
forge greeter remove          # back to SDDM's previous theme (SDDM stays enabled)
sddm-greeter-qt6 --test-mode --theme /usr/share/sddm/themes/forge-concrete   # preview in a window
```

Prefer no display manager? Install with `--no-greeter`, or run `sudo systemctl disable sddm` later. Logging in on the tty1 console then starts Hyprland automatically.

## Profiles

A profile is a set of configs for `hypr`, `waybar`, `kitty`, `rofi` and `mako`, kept in the store.

```sh
forge list                # concrete (default), legacy
forge switch legacy       # swap live; the session reloads
forge switch concrete
```

Switching first saves your live configs back into the current profile, so edits travel with it. It then copies the new profile into `~/.config` and restarts the daemons listed in the profile's `SESSION` file.

- **concrete** is the HyprRattle look.
- **legacy** is the author's previous setup (Catppuccin waybar), kept as an example of a second profile.
- `forge snapshot <name>` freezes whatever is live into a new profile.

## Customising

- **Keyboard layout.** The default is Spanish. Override it per machine without touching the shipped config by putting this in `~/.config/forge/local.lua`:
  ```lua
  hl.config({ input = { kb_layout = "us" } })
  ```
- **Monitors:** use `SUPER+SHIFT+P`. Unplugged screens are remembered. If no `monitors.lua` exists, screens are placed automatically.
- **Desk:** `~/.config/forge/desk.json`, all keys optional:
  ```json
  { "monitor": "eDP-1", "margin": [40, 28], "ping_host": "1.1.1.1", "update_interval_min": 120 }
  ```
  The **monitor** for the desk can also be picked in the displays UI. Installing `speedtest-cli` adds a speed-test button to the network card.
- **Wallpaper:** generate a new composition (written into the store; it appears the next time hyprpaper starts). `--scene factory` makes a new login-screen background instead; apply it with `forge greeter`:
  ```sh
  ~/.local/share/forge/wallpapers/generate.py --scene concrete --seed 42 --width 3840 --height 2160
  ```

## Working on HyprRattle

Your desktop runs from the installed copies, not from the repo. There are two ways to make changes stick:

- **Edit the repo, then re-install:** `./install.sh --no-packages --no-shell --yes`. Fastest when you are developing.
- **Edit `~/.config` directly, then export:** `forge export ~/hr-export` writes the store plus your live edits as a repo-shaped tree. Copy what you want into your clone and commit.

## Repository structure

```
HyprRattle/
├── install.sh            bootstrap: packages → shell → forge install → profile → login screen → doctor
├── forge                 CLI: install, uninstall, switch, snapshot, export, status, doctor, greeter
├── bin/                  tools installed into ~/.local/bin
│   ├── forge-desk          desktop telemetry (Python, GTK3 layer-shell)
│   ├── forge-displays      monitor layout GUI → ~/.config/forge/monitors.lua
│   ├── forge-update        check / run upgrades → ~/.cache/forge/updates.json
│   ├── forge-year          year-progress bar and cache
│   └── forge-power         rofi session menu
├── profiles/             one directory per look
│   ├── concrete/           default: hypr/ waybar/ kitty/ rofi/ mako/ + SESSION, PROFILE
│   └── legacy/             alternative profile
├── common/               shared by every profile: nvim, zshrc, zprofile, btop, lazygit, gtk, mimeapps
├── systemd/user/         forge-year.service + .timer
├── sddm/                 forge-concrete login screen theme (QML) + zz-forge.conf
├── wallpapers/           generate.py → concrete.{svg,png} (desktop), factory.{svg,png} (login screen); seeded, reproducible
└── packages/             pacman.txt, aur.txt, dev.txt
```

How the tools fit together: `forge-update` and `forge-year` write JSON into `~/.cache/forge/`. `forge-desk`, waybar and hyprlock all read those same files. `forge-desk` follows Hyprland's event socket to decide when to hide. `hyprland.lua` loads `monitors.lua` and `local.lua` with `dofile`, so per-machine settings never live in the shipped config.

## Commands

```sh
forge status              # active profile, install health, timer, backups
forge list                # profiles in the store
forge switch <profile>    # change profile live
forge snapshot <name>     # freeze live configs as a new profile
forge export <dir>        # store + live edits as a repo-shaped tree
forge doctor [--fix]      # check (and install) missing dependencies
forge greeter             # install + theme + enable SDDM (sudo); avatar <img>, status, remove
forge uninstall           # remove tools, store, timer and login screen theme
forge-year                # 2026  ████████████████████████████████████░░░░   90.65%  day 331/365
forge-update check|run    # refresh the update list / open the upgrade terminal
forge-desk --peek         # show the desk above windows (also SUPER+D)
```

## Keys

| key | action |
|---|---|
| `SUPER+Q` / `B` / `E` / `R` | terminal / browser / files / launcher |
| `SUPER+SHIFT+R` | run a command |
| `SUPER+C` / `V` / `F` / `J` / `P` | close / float / fullscreen / toggle split / pseudo-tile |
| `SUPER+arrows`, `+SHIFT` | focus / move window |
| `SUPER+1..0`, `+SHIFT` | go to / move to workspace |
| `SUPER+S`, `+SHIFT` | scratchpad / send to scratchpad |
| `SUPER+D` | show the desk over windows |
| `SUPER+U` | system upgrade |
| `SUPER+SHIFT+P` | displays |
| `SUPER+L` / `SUPER+Escape` / `SUPER+M` | lock / power menu / exit Hyprland |
| `SUPER+mouse` | left drag moves, right drag resizes |
| `Print` / `SHIFT+Print` | region → clipboard / full screen → `~/Pictures/Screenshots` |

## License

[MIT](LICENSE)
