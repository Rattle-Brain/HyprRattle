# forge // dotfiles

A Hyprland desktop for Arch Linux. The **CONCRETE** profile is industrial and brutalist: square windows with hard offset shadows, rounded frosted-glass bar and panels, a dark concrete wallpaper, and a telemetry dashboard that sits on the desktop and gets out of the way when you open an app.

```
git clone <this-repo> ~/dotfiles
~/dotfiles/install.sh
```

The installer works out what is missing (`pacman -T`) and installs only that: prerequisites (`git`, `base-devel`, `curl`), every repo package in `packages/pacman.txt` (+ `dev.txt`), `yay` (built from the AUR if no helper exists), and the AUR packages in `aur.txt`. If one package fails, the rest are retried one by one. It finishes with `forge doctor --fix`, which checks every command, library and font the tools use and installs whatever is still absent. Re-running it is safe.

![wallpaper](wallpapers/concrete.png)

## What's inside

| | |
|---|---|
| **Hyprland** (0.56+, Lua config) | sharp borders, 7px hard shadow, 3-pass blur, mechanical animations |
| **kitty** | Deep Abyssal palette at 76% opacity. Hyprland blurs it into frosted glass |
| **waybar** | three detached glass sections: left (flush with the screen edge, rounded on the right), centre (rounded both sides), right (rounded on the left, flush with the edge) |
| **rofi / mako / hyprlock / hypridle** | themed to match |
| **forge-desk** | desktop dashboard: CPU, memory, network and storage on the left; updates and year progress on the right |
| **forge-displays** | GUI monitor layout editor (no hand-written monitor lines) |
| **forge-update** | update checker + one-click upgrade with live progress |
| **forge-year** | percentage of the year, recomputed daily by a systemd timer |
| **nvim, zsh, btop, lazygit, mime defaults** | shared across all profiles |

## Profiles

A profile is a set of configs for `hypr`, `waybar`, `kitty`, `rofi` and `mako`. Switching profiles re-points the symlinks in `~/.config` and reloads the session live.

```
forge list               # concrete, legacy, …
forge switch legacy      # back to the original setup
forge switch concrete
forge snapshot myidea    # freeze whatever is live right now into a new profile
forge status             # what is linked where
forge doctor             # missing dependencies
forge doctor --fix       # …and install them
```

`legacy` is a verbatim snapshot of the setup this repo replaced. Whenever `forge` would overwrite a real file or directory, it moves it to `~/.local/state/forge/backups/<timestamp>/` first. Nothing is ever deleted.

## The desk

`forge-desk` is a GTK3 layer-shell surface on the main monitor's wallpaper. It listens to Hyprland's event socket, hides as soon as the workspace on its monitor has a window (or a special workspace is open), and reappears when the workspace is empty again.

Left side, under the clock (2×2 grid):

- **01 PROCESSOR**: usage, temperature, load, 90 s history, per-thread bars
- **02 MEMORY**: used / total, cache, swap
- **03 NETWORK**: live down/up throughput, ping history (failures marked red), connection, address, signal, ONLINE / NO INTERNET / OFFLINE, optional speed test (`speedtest-cli`)
- **04 STORAGE**: root filesystem used / total / free, other mounted disks, live read/write throughput

Right side:

- **05 UPDATES**: repo / AUR / flatpak list, CHECK and UPGRADE buttons, live `(i/n)` progress while upgrading
- **06 YEAR**: percentage with two decimals, 52 week-segments, days left

The two sides are separate layer surfaces, so the middle of the desktop stays click-through.

`SUPER+D` *peeks* the desk on top of your windows (press again to send it back).

Settings go in `~/.config/forge/desk.json` (all keys optional):

```json
{ "monitor": "eDP-1", "margin": [40, 28],
  "ping_host": "1.1.1.1", "update_interval_min": 120 }
```

## Monitors

`SUPER+SHIFT+P` opens **forge-displays**:

- Drag screens to arrange them (edges snap).
- Pick a mode, scale and rotation, and choose which screen hosts the desk.
- **APPLY** changes the layout live, with a 15-second keep/revert countdown.
- **SAVE** writes `~/.config/forge/monitors.lua`, which `hyprland.lua` loads at startup.

Unplugged monitors are remembered. The layout is machine-specific, so it lives outside the repo.

Put any other per-machine Hyprland tweaks in `~/.config/forge/local.lua`; it is loaded last.

## Updates

`forge-update check` runs at desk startup and every 2 h (configurable). It writes `~/.cache/forge/updates.json`. **UPGRADE** (or `SUPER+U`, or clicking `UPD` in waybar) opens a floating terminal running `yay -Syu` (or `paru`, then `flatpak update`) under `script`. Prompts and progress bars keep working there, and the desk shows the progress live.

## Year progress

`forge-year` prints a bar and stores `~/.cache/forge/year.json`:

```
2026  ████████████████████████████████████░░░░   90.65%  day 331/365
```

`forge-year.timer` runs it 10 s after login and daily at 00:00:30. `Persistent=true` catches up after suspend or shutdown. The desk, waybar and the lock screen all read the cached value.

## Keys

| key | action |
|---|---|
| `SUPER+Q` / `B` / `E` / `R` | terminal / zen browser / files / launcher |
| `SUPER+C` / `V` / `F` | close / float / fullscreen |
| `SUPER+arrows`, `+SHIFT` | focus / move window |
| `SUPER+1..0`, `+SHIFT` | workspace / move to workspace |
| `SUPER+S` | scratchpad |
| `SUPER+D` | peek desk |
| `SUPER+U` | system upgrade |
| `SUPER+SHIFT+P` | displays |
| `SUPER+L` / `SUPER+Escape` | lock / power menu |
| `Print` / `SHIFT+Print` | region → clipboard / full → ~/Pictures/Screenshots |

## Layout

```
forge                  CLI (profiles, links, doctor)
install.sh             fresh-Arch bootstrap
bin/                   forge-desk, forge-displays, forge-update, forge-year, forge-power, …
profiles/concrete/     hypr, waybar, kitty, rofi, mako (+ SESSION: daemons to start)
profiles/legacy/       snapshot of the previous setup
common/                nvim, zshrc, btop, lazygit, mimeapps.list
systemd/user/          forge-year.{service,timer}
wallpapers/            generate.py → concrete.svg → concrete.png (seeded, reproducible)
packages/              pacman.txt, aur.txt, dev.txt (+ snapshot of an existing install)
```

Regenerate the wallpaper with a different composition:

```
wallpapers/generate.py --seed 42 --width 3840 --height 2160
```
