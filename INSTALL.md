# Installing Mondlicht

Mondlicht targets **Arch Linux** with **Hyprland `0.57+` (Lua)** and **Quickshell `0.3+`**.

## Prerequisites

- Fresh or existing Arch Linux installation
- `git` and `sudo` access (`yay` or `paru` is optional; `install.sh` can bootstrap `yay-bin` automatically)

## Interactive Installer

```bash
git clone https://github.com/LortBree/mondlicht-dots.git ~/mondlicht-dots
cd ~/mondlicht-dots
./install.sh
```

Running `./install.sh` opens a zero-dependency arrow-key TUI (`↑↓`/`jk` to move, `←→`/`Space`/`Enter` to change, `i` to install, `q` to quit) that detects your CPU, GPU, laptop sensors, and bootloader, and lets you configure:

1. **Machine Profile:** `pc-standard`, `laptop-standard`, or `laptop-hidpi`
2. **GPU Preset:** `intel`, `amd`, `nvidia`, or `hybrid`
3. **Desktop & Apps:** optional daily and dev apps (`brave-bin`, `antigravity*`, `spotify-launcher`, `spotify-player`, `docker`, `dolphin`, `okular`, `cups`, `kdeconnect`)
4. **Laptop & Power:** `brightnessctl`, `smartmontools`, and `thermald` (on Intel)
5. **Tuning & Debloat:** `systemd-resolved`, ZRAM sysctl tuning, 100M `journald` cap, Brave managed policy + VA-API flags, Spicetify Mondlicht theme, and `docker`/`cups` socket activation
6. **AUR Helper:** auto-detected `yay` / `paru`, `bootstrap` (`yay-bin`), or `skip`
7. **Boot & Lock Stack:** optional SDDM + GRUB theme (`sudo`; automatically skips GRUB on `systemd-boot`)
8. **Dry-Run Mode:** preview commands, package lists, and Stow backups without changing the system

## Scripted / Non-Interactive Install

```bash
# Dry-run preview on a desktop PC (NVIDIA)
./install.sh --profile pc-standard --gpu nvidia --with-apps --with-boot --dry-run --yes

# Automated install on a desktop PC (NVIDIA + apps + SDDM/GRUB)
./install.sh --profile pc-standard --gpu nvidia --with-apps --with-boot --yes

# Automated install on a HiDPI Intel laptop (core desktop only)
./install.sh --profile laptop-hidpi --gpu intel --no-apps --with-boot --yes

# Uninstall Mondlicht symlinks, user services, and ~/.config/hypr/host.lua
./install.sh --uninstall
```

## Package Groups

| File | Contents | Toggle |
|---|---|---|
| `packages/base.txt` | Hyprland, UWSM, Quickshell, Fuzzel, Kitty, Zsh, Starship, PipeWire, NetworkManager, BlueZ, Tuned, SDDM, Breeze/GTK themes, Noto fonts | Always installed |
| `packages/aur-base.txt` | `ttf-geist`, `ttf-geist-mono`, `qt6ct-kde` | AUR (`--aur skip` to skip) |
| `packages/apps.txt` | `dolphin`, `ark`, `okular`, `imv`, `mpv`, `spotify-launcher`, `spotify-player`, `docker`, `docker-buildx`, `docker-compose`, `cups`, `kdeconnect`, `fwupd` | `--with-apps` / `--no-apps` |
| `packages/aur-apps.txt` | `brave-bin`, `spicetify-bin`, `antigravity`, `antigravity-cli`, `antigravity-ide` | Follows Apps Group + AUR |
| `packages/laptop.txt` | `brightnessctl`, `smartmontools` | `--with-laptop` / `--no-laptop` |

GPU packages are selected automatically by preset:
- `intel`: `vulkan-intel`, `intel-media-driver`, `libvpl`, `vpl-gpu-rt` (+ `thermald` on laptops)
- `amd`: `vulkan-radeon`
- `nvidia`: `nvidia-utils` (ensure matching kernel driver `nvidia-open`/`nvidia-dkms` and `nvidia_drm.modeset=1`)
- `hybrid`: `vulkan-intel`, `intel-media-driver`, `nvidia-utils`

## Multi-Host Configuration

Machine-specific monitor layouts and GPU environment variables are written by `install.sh` to `~/.config/hypr/host.lua` (gitignored). `hypr/.config/hypr/hyprland.lua` loads it with `pcall(require, "host")`, so desktop PCs and laptops share the same repository without merge conflicts.

To configure dual monitors on a PC, inspect outputs with `hyprctl monitors all` and edit `~/.config/hypr/host.lua` (see `hosts/pc-standard.lua` for the commented example).

## Updating & Theme-Only Apply

Pull updates and re-stow symlinks:

```bash
cd ~/mondlicht-dots && git pull && ./apply.sh
```

`apply.sh` backs up any conflicting non-symlink files to `~/.mondlicht-backup-<timestamp>/` before running GNU Stow.

To apply only global themes and packages (GTK, Qt/Dolphin, Matugen, Spotify, Kitty, Fuzzel, Btop, Fastfetch) without overwriting your existing Hyprland, Quickshell, or systemd configs:

```bash
./theme-apply.sh
```

## Verification

Run repository-only checks before installing on a target machine:

```bash
./test-dotfiles.sh --repo-only
```
