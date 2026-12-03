# Installing Mondlicht

This guide covers installing Mondlicht on Arch Linux, what each installer option does, how the installation steps work, and how to update or remove the configuration later.

## Prerequisites

- A fresh or existing Arch Linux installation
- `git` and `sudo` access on a normal user account (do not run `install.sh` as `root`; `yay` or `makepkg` refuses to run as root)
- Internet access for downloading Arch and AUR packages

## Interactive installer

Clone the repository and start the installer:

```bash
git clone https://github.com/LortBree/mondlicht-dots.git ~/mondlicht-dots
cd ~/mondlicht-dots
./install.sh
```

`install.sh` opens a terminal menu with no external dependencies, so it works inside a desktop terminal, over SSH, or on a plain Arch TTY before a graphical session exists. At startup, it inspects `/sys/class/power_supply/`, `/sys/class/drm/`, `lspci`, and `/etc/default/grub` to pre-select defaults for your hardware.

![Mondlicht interactive terminal installer](assets/screenshots/08-installer-tui.png)

Use `↑` / `↓` (or `j` / `k`) to move between rows, `←` / `→` (or `Space` and `Enter`) to toggle an option or cycle a preset, `r` to re-run hardware detection, `i` to start installing, and `q` to quit.

## Installer options explained

| Option | Values | What it controls |
|---|---|---|
| `[1] Machine Profile` | `pc-standard`, `laptop-standard`, `laptop-hidpi` | Selects monitor scaling and touchpad gesture rules written to `~/.config/hypr/host.lua`. `pc-standard` uses `1.0x` scale. `laptop-standard` uses `1.0x` scale with laptop gestures. `laptop-hidpi` sets `1.5x` fractional scaling for `2160px+` screens. |
| `[2] GPU Preset` | `intel`, `amd`, `nvidia`, `hybrid` | Installs the matching Vulkan and hardware video decode drivers and sets GPU environment variables in `host.lua`. For example, `intel` adds `vulkan-intel` and `intel-media-driver`; `nvidia` adds `nvidia-utils` and Wayland environment hints. |
| `[3] Desktop Shell` | `quickshell`, `mondlicht-rs`, `both` | Selects which shell daemon runs under systemd and receives Hyprland keybinds (`quickshell` Qt/QML or `mondlicht-rs` lightweight Rust Wayland shell, or `both` with automatic IPC routing via `mondlicht-ipc`). |
| `[4] Desktop & Apps` | `ON` / `OFF` | When `ON`, installs the optional daily app stack: `dolphin`, `ark`, `okular`, `imv`, `mpv`, `brave-bin`, `spotify-launcher`, `spotify-player`, `spicetify-bin`, `antigravity*`, `docker`, `cups`, `kdeconnect`, and `fwupd`. Turn `OFF` if you only want the core desktop environment. |
| `[5] Laptop & Power` | `ON` / `OFF` | Installs `brightnessctl` (backlight keys), `smartmontools` (disk health), and `thermald` (thermal management on Intel CPUs). Automatically defaults to `ON` for laptop profiles and `OFF` for desktop PCs. |
| `[6] Tuning & Debloat` | `ON` / `OFF` | Applies system defaults: enables `systemd-resolved` DNS caching, configures ZRAM swap sysctl values, limits `journald` logs to `100M`, switches `docker` and `cups` to socket activation so they only start when used, disables Brave telemetry/rewards/AI popups, enables Brave VA-API video acceleration (except on `nvidia`), and applies the Mondlicht theme to Spotify via `spicetify`. |
| `[7] AUR Helper` | `yay`, `paru`, `bootstrap`, `skip` | Chooses how AUR packages (`ttf-geist`, `ttf-geist-mono`, `qt6ct-kde`, and optional AUR apps) are installed. `bootstrap` installs `git` and `base-devel` and builds `yay-bin` from the AUR automatically. `skip` omits all AUR packages. |
| `[8] Boot & Lock Stack` | `ON` / `OFF` | Builds and installs the Mondlicht SDDM login theme and GRUB bootloader theme (requires `sudo`). On hosts using `systemd-boot`, GRUB installation is skipped automatically. |
| `[9] Dry-Run Mode` | `ON` / `OFF` | Prints every `pacman`, AUR, Stow, and `systemd` action without modifying packages or files on your disk. |

## What happens during installation

Once you press `i` (or `Enter` on the start row), `install.sh` runs six stages with a progress bar:

1. **Step 1/6: Official Arch packages** installs the base desktop packages from `packages/base.txt`, plus `packages/apps.txt`, `packages/laptop.txt`, and GPU drivers depending on your options.
2. **Step 2/6: AUR packages** bootstraps `yay` if needed, removes vanilla `qt6ct` if present (to avoid conflicts with `qt6ct-kde`), and installs `packages/aur-base.txt` and `packages/aur-apps.txt`.
3. **Step 3/6: Host hardware config** combines the selected preset files from `hosts/` into `~/.config/hypr/host.lua`. Any existing `host.lua` is backed up to `host.lua.bak`.
4. **Step 4/6: Dotfile symlinks (`apply.sh`)** backs up any conflicting existing config files to `~/.mondlicht-backup-<timestamp>/`, symlinks all Mondlicht config folders into `$HOME` using GNU Stow, generates starter wallpapers if `~/Pictures/Wallpapers` is empty, and sets dark GTK preferences.
5. **Step 5/6: Core systemd services** enables `NetworkManager`, `bluetooth`, `tuned`, `tuned-ppd`, `sddm`, `thermald` (Intel laptops), `docker.socket` / `cups.socket` (or services if tuning is off), and `fwupd`, plus opens KDE Connect ports if `ufw` is installed.
6. **Step 6/6: System tuning and debloat** applies the DNS, ZRAM, `journald`, Brave, and Spicetify settings when Tuning & Debloat is `ON`.

At the end of an interactive run, the installer offers to switch your default login shell to `zsh` if it is not already `zsh`. If Boot & Lock Stack is `ON`, it builds and installs the SDDM and GRUB themes last.

## Scripted installation and uninstall

You can pass flags directly to skip the interactive menu (`--yes`):

```bash
# Preview what a desktop PC (NVIDIA) install will do without changing anything
./install.sh --profile pc-standard --gpu nvidia --with-apps --with-boot --dry-run --yes

# Automated install on a desktop PC (NVIDIA + apps + SDDM/GRUB)
./install.sh --profile pc-standard --gpu nvidia --with-apps --with-boot --yes

# Automated install on a HiDPI Intel laptop (core desktop only, no optional apps)
./install.sh --profile laptop-hidpi --gpu intel --no-apps --with-boot --yes

# Stop user services, remove stowed symlinks, and delete ~/.config/hypr/host.lua
./install.sh --uninstall
```

## Multi-host overrides

Machine-specific monitor layouts and GPU environment variables live in `~/.config/hypr/host.lua` (ignored by Git). `hypr/.config/hypr/hyprland.lua` loads this file with `pcall(require, "host")`, so you can pull updates on both a desktop PC and a laptop without merge conflicts.

To configure multiple monitors on a PC, list your connected outputs with `hyprctl monitors all` and edit `~/.config/hypr/host.lua` following the commented example inside `hosts/pc-standard.lua`.

## Updating and theme-only install

To update an existing installation after pulling changes:

```bash
cd ~/mondlicht-dots && git pull && ./apply.sh
```

If you only want the GTK, Qt/Dolphin, Matugen, Spotify, Kitty, Fuzzel, Btop, and Fastfetch themes without replacing your own Hyprland, Quickshell, or systemd files, run:

```bash
./theme-apply.sh
```

## Verification

Run the repository self-checks before installing or after making edits:

```bash
./test-dotfiles.sh --repo-only
```
