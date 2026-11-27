# HyprRattle

An industrial, brutalist Hyprland desktop for Arch Linux. One script takes a fresh install to a fully working desktop, including the terminal, editor, browser and look-and-feel.

![CONCRETE wallpaper](wallpapers/concrete.png)

## Install

On a fresh Arch install (any user with `sudo`):

```sh
sudo pacman -S --needed git
git clone https://github.com/Rattle-Brain/HyprRattle.git ~/HyprRattle
~/HyprRattle/install.sh
```

The installer:

1. Works out what is missing (`pacman -T`) and installs only that: prerequisites, everything in `packages/pacman.txt` and `packages/dev.txt`, `yay` (built from the AUR if no helper exists), then `packages/aur.txt` (Zen browser, Nordic GTK theme). If a package fails, it retries one at a time so a single bad name can't block the rest.
2. Installs oh-my-zsh and makes zsh your login shell.
3. Copies everything into the system: tools go to `~/.local/bin`, configs to `~/.config` (ordinary files, not symlinks), and profiles, wallpapers and defaults to `~/.local/share/forge`. Any existing file it would replace that differs is moved to `~/.local/state/forge/backups/<timestamp>/`. Nothing is deleted.
4. Activates the **concrete** profile, enables the systemd user timer and applies the GTK and icon theme.
5. Runs `forge doctor --fix` as a last check, then offers to start Hyprland. After that, logging in on tty1 starts Hyprland automatically (opt out: `touch ~/.config/forge/no-autostart`).

**The clone is disposable.** Once the installer finishes, nothing refers back to it, so `rm -rf ~/HyprRattle` is safe. To update, clone again and re-run `install.sh`: the tools and stored profiles are refreshed, and your current configs are backed up before the new ones go in.

Options: `--profile NAME`, `--no-packages`, `--no-dev`, `--no-shell`, `--yes`.

To remove HyprRattle, run `forge uninstall`. It removes the tools, the store and the timer; your configs in `~/.config` stay as they are.

> The keyboard layout is Spanish (`kb_layout = "es"`). To change it without touching the repo, create `~/.config/forge/local.lua` containing `hl.config({ input = { kb_layout = "us" } })`.

## What you get

| | |
|---|---|
| **Hyprland 0.56+** (Lua config) | square windows, hard offset shadows, 3-pass blur, mechanical animations |
| **waybar** | three detached rounded-glass sections that sit flush against the screen edges |
| **kitty** | Deep Abyssal palette as frosted glass, flat numbered tabs, cursor trail |
| **rofi** | rounded glass launcher (`SUPER+R`) and power menu (`SUPER+Escape`) |
| **mako / hyprlock / hypridle** | matching notifications, lock screen (with year progress), idle and suspend |
| **forge-desk** | telemetry on the wallpaper. Left: clock, CPU, memory, network (speed, ping, link), storage. Right: pending updates and year progress. Hides when a window opens. |
| **forge-displays** | GUI to arrange monitors, with live apply and a keep/revert timer (`SUPER+SHIFT+P`) |
| **forge-update** | update checker with one-click upgrade and live progress (`SUPER+U`) |
| **forge-year** | percentage of the year (two decimals), refreshed daily by a systemd timer |
| **neovim** | native `vim.pack` config, treesitter, LSP for whatever servers are installed |
| **zsh, btop, lazygit, GTK** | shared configs, Zen as the default browser |

## Structure

```
HyprRattle/
├── install.sh            fresh-Arch bootstrap (packages → shell → links → profile)
├── forge                 CLI: install/uninstall, profiles, backups, dependency doctor
├── bin/                  the tools (installed into ~/.local/bin)
│   ├── forge-desk          desktop telemetry (Python, GTK3 layer-shell)
│   ├── forge-displays      monitor layout GUI → ~/.config/forge/monitors.lua
│   ├── forge-update        check / run upgrades, writes ~/.cache/forge/updates.json
│   ├── forge-year          year-progress bar and cache
│   └── forge-power         rofi session menu
├── profiles/             one directory per look; each owns hypr, waybar, kitty, rofi, mako
│   ├── concrete/           the HyprRattle look (default)
│   │   ├── SESSION           daemons (re)started when switching to it
│   │   └── hypr/ waybar/ kitty/ rofi/ mako/
│   └── legacy/             the setup this replaced, kept for rollback
├── common/               shared by every profile: nvim, zshrc, zprofile, btop, lazygit, gtk, mimeapps
├── systemd/user/         forge-year.service + .timer
├── wallpapers/           generate.py → concrete.svg → concrete.png (seeded, reproducible)
└── packages/             pacman.txt, aur.txt, dev.txt
```

How the pieces fit together:

- **Installed, not linked.** `install.sh` runs `forge install <checkout>`, which copies the repo into the system:

  ```
  ~/.local/bin/          forge, forge-desk, forge-displays, forge-update, forge-year, forge-power
  ~/.local/share/forge/  profiles/, common/, wallpapers/, systemd/, packages/ (the "store")
  ~/.config/…            live configs: hypr, waybar, kitty, rofi, mako, nvim, btop, lazygit, gtk
  ~/.zshrc, ~/.zprofile
  ~/.config/systemd/user/forge-year.{service,timer}
  ```
- **Profiles live in the store.** `forge switch <name>` first saves your live `~/.config/{hypr,waybar,kitty,rofi,mako}` back into the current profile (so edits are never lost), copies the new profile in, and restarts the daemons listed in its `SESSION` file.
- **Getting your edits back into git:** `forge export ~/somewhere` writes the store, plus your live edits, out as a repo-shaped tree.
- **Machine-specific state stays outside the repo**, in `~/.config/forge/`:
  - `monitors.lua` is written by forge-displays.
  - `desk.json` holds dashboard settings.
  - `local.lua` holds your own Hyprland overrides.

  `hyprland.lua` loads monitors and overrides with `dofile`, and falls back to automatic monitor placement if they don't exist.
- **The tools talk through `~/.cache/forge/`**: `updates.json`, `update-state.json`, `update.log`, `year.json`. The dashboard, waybar and the lock screen read the same files.

## Everyday commands

```sh
forge status              # active profile, what is linked where
forge switch legacy       # flip profiles live
forge snapshot experiment # freeze whatever is live into a new profile
forge export ~/hr-export  # store + live edits as a repo-shaped tree
forge uninstall           # remove tools, store, timer (configs stay)
forge doctor --fix        # find and install missing dependencies
forge-year                # 2026  ████████████████████████████████████░░░░   90.65%  day 331/365
wallpapers/generate.py --seed 42 --width 3840 --height 2160   # a new wallpaper
```

## Keys

| key | action |
|---|---|
| `SUPER+Q` / `B` / `E` / `R` | terminal / browser / files / launcher |
| `SUPER+C` / `V` / `F` / `J` | close / float / fullscreen / toggle split |
| `SUPER+arrows`, `+SHIFT` | focus / move window |
| `SUPER+1..0`, `+SHIFT` | go to / move to workspace |
| `SUPER+S`, `+SHIFT` | scratchpad / send to scratchpad |
| `SUPER+D` | show the desk over windows |
| `SUPER+U` | system upgrade |
| `SUPER+SHIFT+P` | displays |
| `SUPER+L` / `SUPER+Escape` / `SUPER+M` | lock / power menu / exit Hyprland |
| `Print` / `SHIFT+Print` | region → clipboard / full screen → `~/Pictures/Screenshots` |

## License

[MIT](LICENSE)
