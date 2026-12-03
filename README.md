# Mondlicht

Mondlicht is an Arch Linux desktop configuration built on Hyprland `0.57+` (Lua) and Quickshell `0.3+`, backed by a small native Rust CLI helper (`mondlicht-helper`) for system telemetry, clipboard parsing, file search, and atomic config writes. It uses GNU Stow to manage configuration symlinks and `matugen v4` to generate matching color palettes from your wallpaper. The setup supports both desktop PCs (Intel, AMD, NVIDIA, and hybrid multi-GPU layouts, including multi-monitor setups) and laptops (standard DPI or HiDPI displays, backlight controls, and three-finger touchpad gestures).

For installation steps, installer options, and update instructions, read [INSTALL.md](INSTALL.md).

## Desktop workspace

The desktop keeps screen edges clear until you need them. A floating capsule at the top shows the current time and date. Moving the cursor to the left or right edge reveals the workspace switcher rail or the system status sidebar. At the bottom, a centered dock lists pinned apps and active windows with small running indicators.

![Desktop workspace](assets/screenshots/01-desktop.png)

## App launcher

Press `Super + Space` to open the launcher. You can filter installed applications, jump directly to settings pages, search local files, evaluate inline math expressions by starting with `=`, or run shell commands by starting with `>`. Each application row has controls to pin it to the bottom dock or place a shortcut on the desktop.

![App launcher](assets/screenshots/02-launcher.png)

## Quick settings

Press `Super + A` or click the right-edge sidebar to open Quick Settings. From this panel you can switch Wi-Fi networks (`nmcli`), toggle Bluetooth devices, change PipeWire audio outputs, adjust screen brightness and night light (`hyprsunset`), pause auto-sleep with Keep Awake (`hypridle` toggle), silence popups with Do Not Disturb, switch power modes (`tuned-ppd`), and trigger screenshots or screen recordings.

![Quick settings panel](assets/screenshots/03-quick-settings.png)

## Clock, calendar, and reminders

Press `Super + T` or click the top capsule to open the clock drawer. It shows the live clock with seconds, a monthly calendar, media playback controls (MPRIS), and date-based reminders. You can pick any date on the calendar, set a time and message, and receive a desktop notification with an alarm sound when that time arrives.

![Clock, calendar, and reminders](assets/screenshots/04-clock-reminders.png)

## Wallpaper and theme pipeline

Press `Super + Shift + W` to open the wallpaper picker (`awww`). Selecting a wallpaper or switching between dark mode and light mode updates accent colors across Hyprland borders, Quickshell panels, GTK 3/4 apps, Qt and Dolphin (`qt6ct-kde`), Kitty, Fuzzel, Brave, and Spotify (`spicetify`).

![Wallpaper picker](assets/screenshots/05-wallpaper-picker.png)

## Settings window

Press `Super + ,` to open the graphical settings window. It configures monitor resolution, refresh rate, and fractional scaling, audio device volumes, Bluetooth and Wi-Fi connections, wallpaper and theme mode, and session startup preferences saved in `~/.config/hypr/user-prefs.lua`.

![Settings window](assets/screenshots/06-settings.png)

## Built-in utilities

Mondlicht includes three Quickshell utilities accessible from the launcher or dock:

- **Vitals**: displays live CPU usage, temperature, memory and swap usage, disk space, and a filterable process list where you can end unresponsive processes.
- **Folio**: a lightweight note pad for quick text and markdown notes.
- **Aperture**: a gallery for viewing and managing saved screenshots and screen recordings.

Taking a screenshot (`Super + Shift + 4` for a region or `Super + Shift + 3` for the full screen) saves the image to `~/Pictures/Screenshots/` and copies it to your clipboard immediately. A notification toast lets you open it in `satty` for annotation if needed.

![Vitals system monitor](assets/screenshots/07-vitals.png)

## Keyboard shortcuts

| Shortcut | Action |
|---|---|
| `Super + Space` | Open or close the App Launcher |
| `Super + ,` | Open the Settings window |
| `Super + R` | Open Fuzzel application menu |
| `Super + Return` | Open Kitty terminal |
| `Super + E` | Open Dolphin file manager |
| `Super + Q` | Close the active window |
| `Super + Tab` / `Alt + Tab` | Cycle through open windows in the Overview |
| `Super + A` | Open or close Quick Settings |
| `Super + T` | Open or close Clock, Calendar, and Reminders |
| `Super + N` | Open or close the Notification Center |
| `Super + Shift + W` | Open or close the Wallpaper Picker |
| `Super + /` | Open the Shortcuts and Package Guide |
| `Super + S` | Show or hide the Scratchpad workspace |
| `Super + Shift + S` | Move the active window to or from the Scratchpad |
| `Super + Shift + 4` / `3` | Capture a region or full-screen screenshot |
| `Super + Shift + 5` / `6` | Record a region or full screen |
| `Super + Shift + V` | Open clipboard history (`cliphist`) |
| `Super + L` | Lock the screen (`hyprlock`) |
| `Super + Escape` | Open the Power Menu |

## Repository layout

```text
mondlicht-dots/
├── install.sh              # Interactive arrow-key TUI and scripted Arch installer
├── INSTALL.md              # Installation, options, and multi-host guide
├── apply.sh                # GNU Stow symlink sync, conflict backup, and service reload
├── theme-apply.sh          # Theme-only installer (GTK, Qt/Dolphin, Spotify, Kitty, Fuzzel)
├── test-dotfiles.sh        # Automated syntax, config, and symlink checks
├── assets/screenshots/     # Documentation screenshots
├── packages/               # Native and AUR package lists grouped by role
├── hosts/                  # Monitor scaling and GPU environment presets
├── boot/                   # SDDM theme and GRUB asset generator
├── hypr/                   # Hyprland Lua config, hypridle, and hyprlock
├── quickshell/             # Quickshell QML shell panels, settings, and utilities
├── matugen/                # matugen v4 color templates
├── fuzzel/ kitty/ btop/    # Launcher, terminal, and system monitor configs
├── zsh/ starship/          # Zsh shell config and Starship prompt
├── gtk/ qt/                # GTK 3/4, Qt5ct/Qt6ct, KDE color schemes, and Dolphin service menu
├── fastfetch/              # System info fetch config
└── scripts/                # Helper scripts (set-wall, set-theme, screenshot, clip-pick, power-menu)
```
