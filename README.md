# Mondlicht

Arch Linux desktop configuration built on **Hyprland `0.57+` (Lua)**, **Quickshell `0.3+`**, **GNU Stow**, and **matugen v4**. Supports both desktop PCs (Intel, AMD, NVIDIA, hybrid, multi-monitor) and laptops (standard DPI or HiDPI, backlight control, 3-finger touchpad gestures).

> Looking to install? See [INSTALL.md](INSTALL.md) for the interactive TUI installer, scripted flags, package groups, and multi-host setup.

---

## Features & Screenshots

### 1. Desktop Workspace
Clean desktop with an auto-hiding top capsule (time and date), edge-triggered left workspace rail and right status sidebar, a bottom dock with running-app indicators, and optional desktop icons.

![Desktop Workspace](assets/screenshots/01-desktop.png)

### 2. App Launcher
Unified launcher (`Super + Space`) for searching applications, settings pages, files, inline math (`=...`), and shell commands (`>...`), with dock pinning.

![App Launcher](assets/screenshots/02-launcher.png)

### 3. Quick Settings
Control panel (`Super + A`) for Wi-Fi (`nmcli`), Bluetooth, PipeWire audio output, power profiles (`tuned-ppd`), brightness, night light (`hyprsunset`), Keep Awake (`hypridle` toggle), Do Not Disturb, and screenshot/screen-recording triggers.

![Quick Settings](assets/screenshots/03-quick-settings.png)

### 4. Clock, Calendar & Reminders
Top-bar drawer (`Super + T`) combining the live clock, monthly calendar, MPRIS media playback controls, and date-based alarm reminders.

![Clock, Calendar and Reminders](assets/screenshots/04-clock-reminders.png)

### 5. Wallpaper & Dynamic Theme Pipeline
Wallpaper switcher (`Super + Shift + W`) powered by `awww` and `matugen v4`. Changing the wallpaper or switching between dark and light themes updates Hyprland, Quickshell, GTK 3/4, Qt/Dolphin (`qt6ct-kde`), Kitty, Fuzzel, and Brave/Spotify.

![Wallpaper Picker](assets/screenshots/05-wallpaper-picker.png)

### 6. Settings Window
Built-in Quickshell settings app (`Super + ,`) for display resolution/scale/refresh rate, audio mixer, Bluetooth/Wi-Fi management, personalization, and startup preferences (`~/.config/hypr/user-prefs.lua`).

![Settings Window](assets/screenshots/06-settings.png)

### 7. Built-in Utilities (`Vitals`, `Folio`, `Aperture`)
Bundled Quickshell utilities: **Vitals** (CPU/memory/storage telemetry and process manager), **Folio** (scratchpad/notes), and **Aperture** (screenshot and screen-recording gallery). Screenshots (`Super + Shift + 4` / `3`) are copied to the clipboard automatically and can be opened in `satty` from the notification toast.

![Vitals System Monitor](assets/screenshots/07-vitals.png)

---

## Essential Keybindings

| Shortcut | Action |
|---|---|
| `Super + Space` | Toggle App Launcher |
| `Super + ,` | Open Settings Window |
| `Super + R` | Open Fuzzel dmenu |
| `Super + Return` | Open Kitty terminal |
| `Super + E` | Open Dolphin file manager |
| `Super + Q` | Close active window |
| `Super + Tab` / `Alt + Tab` | Cycle live window Overview |
| `Super + A` | Toggle Quick Settings |
| `Super + T` | Toggle Clock, Calendar & Reminders |
| `Super + N` | Toggle Notification Center |
| `Super + Shift + W` | Toggle Wallpaper Picker |
| `Super + /` | Open Shortcuts & Package Guide |
| `Super + S` / `Super + Shift + S` | Toggle Scratchpad / stash or restore window |
| `Super + Shift + 4` / `3` | Region / full screenshot (clipboard + notification) |
| `Super + Shift + 5` / `6` | Region / full screen recording |
| `Super + Shift + V` | Clipboard history (`cliphist`) |
| `Super + L` | Lock screen (`hyprlock`) |
| `Super + Escape` | Toggle Power Menu |

---

## Repository Layout

```text
mondlicht-dots/
├── install.sh              # Interactive arrow-key TUI + scripted Arch installer
├── INSTALL.md              # Installation, package groups, multi-host & update guide
├── apply.sh                # GNU Stow symlink sync + conflict backup + reload
├── theme-apply.sh          # Theme-only & package installer (GTK, Qt/Dolphin, Spotify, etc.)
├── test-dotfiles.sh        # Repository and live-session checks
├── assets/screenshots/     # README screenshots
├── packages/               # Modular native & AUR package lists
├── hosts/                  # Monitor profiles & GPU environment presets
├── boot/                   # SDDM Qt6 theme, GRUB asset builder & installer
├── hypr/                   # Hyprland Lua, hypridle, hyprlock, autostart overrides
├── quickshell/             # Quickshell QML shell modules and built-in utilities
├── matugen/                # matugen v4 config & color templates
├── fuzzel/ kitty/ btop/    # Launcher, terminal & system monitor configs
├── zsh/ starship/          # Zsh + Starship prompt
├── gtk/ qt/                # GTK 3/4 + Qt5ct/Qt6ct + KDE Breeze palette & Dolphin menu
├── fastfetch/              # System fetch config
└── scripts/                # set-wall, set-theme, screenshot, clip-pick, night-light, power-menu
```
