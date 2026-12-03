#!/usr/bin/env bash
set -euo pipefail

DOTFILES_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PACKAGES=(hypr quickshell systemd spotify fuzzel matugen kitty fastfetch zsh starship gtk qt btop scripts)
DRY_RUN=0
SHELL_MODE=""

while [[ $# -gt 0 ]]; do
    case "$1" in
        --dry-run|-n) DRY_RUN=1; shift ;;
        --shell)      SHELL_MODE="${2:-}"; shift 2 ;;
        -h|--help)
            printf 'Usage: %s [--dry-run] [--shell quickshell|mondlicht-rs|both]\n' "$0"
            exit 0
            ;;
        *)
            printf 'Unknown option: %s\n' "$1" >&2
            exit 1
            ;;
    esac
done

if [[ -z "${SHELL_MODE}" ]]; then
    if [[ -f "${HOME}/.config/mondlicht/shell-choice" ]]; then
        SHELL_MODE="$(tr -d '[:space:]' < "${HOME}/.config/mondlicht/shell-choice" || true)"
    fi
    [[ -z "${SHELL_MODE}" ]] && SHELL_MODE="quickshell"
fi
[[ "${SHELL_MODE}" == "rs" ]] && SHELL_MODE="mondlicht-rs"

MANAGED_PATHS=(
    ".config/hypr/hyprland.lua"
    ".config/hypr/hypridle.conf"
    ".config/hypr/hyprlock.conf"
    ".config/autostart/nm-applet.desktop"
    ".config/autostart/blueman.desktop"
    ".config/autostart/baloo_file.desktop"
    ".config/autostart/polkit-kde-authentication-agent-1.desktop"
    ".config/autostart/print-applet.desktop"
    ".config/quickshell/mondlicht/Theme.qml"
    ".config/quickshell/mondlicht/ShellConfig.qml"
    ".config/quickshell/mondlicht/SystemBackend.qml"
    ".config/quickshell/mondlicht/shell.qml"
    ".config/quickshell/mondlicht/LunarEclipseOrb.qml"
    ".config/quickshell/mondlicht/DesktopIcons.qml"
    ".config/quickshell/mondlicht/TopCapsule.qml"
    ".config/quickshell/mondlicht/ClockPopover.qml"
    ".config/quickshell/mondlicht/LeftWorkspaces.qml"
    ".config/quickshell/mondlicht/StatusSidebar.qml"
    ".config/quickshell/mondlicht/QuickSettingsPanel.qml"
    ".config/quickshell/mondlicht/NotificationCenter.qml"
    ".config/quickshell/mondlicht/BottomDock.qml"
    ".config/quickshell/mondlicht/AppLauncher.qml"
    ".config/quickshell/mondlicht/WallpaperPicker.qml"
    ".config/quickshell/mondlicht/PowerMenu.qml"
    ".config/quickshell/mondlicht/TopLeftGuide.qml"
    ".config/quickshell/mondlicht/ActivitiesOverview.qml"
    ".config/quickshell/mondlicht/OsdPill.qml"
    ".config/quickshell/mondlicht/SettingsWindow.qml"
    ".config/quickshell/mondlicht/ClipboardPopover.qml"
    ".config/quickshell/mondlicht/apps/MondlichtStudio.qml"
    ".config/quickshell/mondlicht/apps/MondlichtPulse.qml"
    ".config/quickshell/mondlicht/apps/MondlichtCapture.qml"
    ".config/quickshell/mondlicht/settings/ActionButton.qml"
    ".config/quickshell/mondlicht/settings/InfoRow.qml"
    ".config/quickshell/mondlicht/settings/PageApps.qml"
    ".config/quickshell/mondlicht/settings/PageDevices.qml"
    ".config/quickshell/mondlicht/settings/PageNetwork.qml"
    ".config/quickshell/mondlicht/settings/PagePersonalization.qml"
    ".config/quickshell/mondlicht/settings/PagePrivacy.qml"
    ".config/quickshell/mondlicht/settings/PageSystem.qml"
    ".config/quickshell/mondlicht/settings/PageTimeLang.qml"
    ".config/quickshell/mondlicht/settings/PillSelector.qml"
    ".config/quickshell/mondlicht/settings/SectionCard.qml"
    ".config/quickshell/mondlicht/settings/SettingExpander.qml"
    ".config/quickshell/mondlicht/settings/SliderRow.qml"
    ".config/quickshell/mondlicht/settings/StatusBanner.qml"
    ".config/quickshell/mondlicht/settings/TextFieldRow.qml"
    ".config/quickshell/mondlicht/settings/ToggleRow.qml"
    ".config/systemd/user/mondlicht-quickshell.service"
    ".config/systemd/user/mondlicht-rs.service"
    ".config/systemd/user/mondlicht-cliphist-text.service"
    ".config/systemd/user/mondlicht-cliphist-image.service"
    ".config/systemd/user/mondlicht-polkit.service"
    ".config/systemd/user/mondlicht-playerctld.service"
    ".config/systemd/user/mondlicht-udiskie.service"
    ".config/systemd/user/mondlicht-kwallet-pam.service"
    ".config/spotify-launcher.conf"
    ".config/spicetify/Themes/Mondlicht/color.ini"
    ".config/spicetify/Themes/Mondlicht/user.css"
    ".config/spotify-player/app.toml"
    ".config/spotify-player/theme.toml"
    ".config/fuzzel/fuzzel.ini"
    ".config/matugen/config.toml"
    ".config/matugen/config-light.toml"
    ".config/matugen/templates"
    ".config/matugen/templates-light"
    ".config/kitty/kitty.conf"
    ".config/fastfetch/config.jsonc"
    ".config/starship.toml"
    ".config/gtk-3.0/gtk.css"
    ".config/gtk-4.0/gtk.css"
    ".local/share/kxmlgui5/dolphin/dolphinui.rc"
    ".local/share/kio/servicemenus/send-to-desktop.desktop"
    ".config/btop/btop.conf"
    ".config/btop/themes/mondlicht.theme"
    ".zshrc"
    ".local/bin/set-wall"
    ".local/bin/set-theme"
    ".local/bin/mondlicht-ipc"
    ".local/bin/switch-shell"
    ".local/bin/clip-pick"
    ".local/bin/screenshot"
    ".local/bin/night-light"
    ".local/bin/power-menu"
    ".local/bin/screen-record"
    ".local/bin/mondlicht-settings"
    ".local/bin/mondlicht-studio"
    ".local/bin/mondlicht-pulse"
    ".local/bin/mondlicht-capture"
    ".local/share/applications/mondlicht-settings.desktop"
    ".local/share/applications/mondlicht-studio.desktop"
    ".local/share/applications/mondlicht-pulse.desktop"
    ".local/share/applications/mondlicht-capture.desktop"
    ".local/share/icons/hicolor/scalable/apps/mondlicht.svg"
    ".local/share/icons/hicolor/scalable/apps/mondlicht-settings.svg"
    ".local/share/icons/hicolor/scalable/apps/mondlicht-studio.svg"
    ".local/share/icons/hicolor/scalable/apps/mondlicht-pulse.svg"
    ".local/share/icons/hicolor/scalable/apps/mondlicht-capture.svg"
)

BACKUP_DIR="${HOME}/.mondlicht-backup-$(date +%Y%m%d-%H%M%S)"
backed_up=0

for rel in "${MANAGED_PATHS[@]}" ".config/hypr/hyprland.conf"; do
    target="${HOME}/${rel}"
    if [[ -e "${target}" || -L "${target}" ]]; then
        resolved="$(readlink -f "${target}" 2>/dev/null || true)"
        if [[ "${resolved}" != "${DOTFILES_DIR}/"* ]]; then
            if [[ "${DRY_RUN}" -eq 1 ]]; then
                printf '[DRY-RUN] Backup conflict: %s -> %s/%s\n' "${target}" "${BACKUP_DIR}" "${rel}"
            else
                mkdir -p "${BACKUP_DIR}/$(dirname "${rel}")"
                mv "${target}" "${BACKUP_DIR}/${rel}"
                backed_up=1
            fi
        fi
    fi
done

if [[ "${DRY_RUN}" -eq 1 ]]; then
    printf '[DRY-RUN] stow -R -d %s -t %s %s\n' "${DOTFILES_DIR}" "${HOME}" "${PACKAGES[*]}"
    printf '[DRY-RUN] Generate starter wallpapers (if missing) & apply gsettings dark theme\n'
    exit 0
fi

[[ "${backed_up}" -eq 1 ]] && printf 'Backed up conflicting files to %s\n' "${BACKUP_DIR}"

mkdir -p \
    "${HOME}/.config/hypr" \
    "${HOME}/.config/autostart" \
    "${HOME}/.config/quickshell/mondlicht" \
    "${HOME}/.config/quickshell/mondlicht/apps" \
    "${HOME}/.config/quickshell/mondlicht/settings" \
    "${HOME}/.config/systemd/user" \
    "${HOME}/.config/spicetify/Themes/Mondlicht" \
    "${HOME}/.config/spotify-player" \
    "${HOME}/.config/fuzzel" \
    "${HOME}/.config/brave-mondlicht-theme" \
    "${HOME}/.config/matugen" \
    "${HOME}/.config/kitty" \
    "${HOME}/.config/fastfetch" \
    "${HOME}/.config/gtk-3.0" \
    "${HOME}/.config/gtk-4.0" \
    "${HOME}/.config/qt5ct/colors" \
    "${HOME}/.config/qt6ct" \
    "${HOME}/.local/share/color-schemes" \
    "${HOME}/.local/share/kxmlgui5/dolphin" \
    "${HOME}/.local/share/kio/servicemenus" \
    "${HOME}/.config/btop/themes" \
    "${HOME}/.local/bin" \
    "${HOME}/.local/share/applications" \
    "${HOME}/.local/share/icons/hicolor/scalable/apps" \
    "${HOME}/.local/share/mondlicht" \
    "${HOME}/.cache" \
    "${HOME}/Pictures/Wallpapers" \
    "${HOME}/Pictures/Screenshots" \
    "${HOME}/Videos/Recordings"

touch "${HOME}/.local/share/mondlicht/notes.md"
[[ -f "${HOME}/.local/share/mondlicht/tasks.json" ]] || printf '[]\n' > "${HOME}/.local/share/mondlicht/tasks.json"
[[ -f "${HOME}/.local/share/mondlicht/reminders.json" ]] || printf '[]\n' > "${HOME}/.local/share/mondlicht/reminders.json"
[[ -f "${HOME}/.local/share/mondlicht/shell-config.json" ]] || printf '{}\n' > "${HOME}/.local/share/mondlicht/shell-config.json"
[[ -f "${HOME}/.local/share/mondlicht/desktop-positions.json" ]] || printf '{}\n' > "${HOME}/.local/share/mondlicht/desktop-positions.json"

stow -R -d "${DOTFILES_DIR}" -t "${HOME}" "${PACKAGES[@]}"

# Clean legacy Kvantum artifacts and replace symlinked Qt/KDE/GTK settings with generated user files
rm -rf "${HOME}/.config/Kvantum" "${HOME}/.config/qt6ct/colors"
for f in \
    "${HOME}/.config/kdeglobals" \
    "${HOME}/.config/qt6ct/qt6ct.conf" \
    "${HOME}/.config/qt5ct/qt5ct.conf" \
    "${HOME}/.config/gtk-3.0/settings.ini" \
    "${HOME}/.config/gtk-4.0/settings.ini"; do
    [[ -L "${f}" ]] && rm -f "${f}"
done

cat <<EOF > "${HOME}/.config/qt6ct/qt6ct.conf"
[Appearance]
color_scheme_path=${HOME}/.local/share/color-schemes/Mondlicht.colors
custom_palette=true
icon_theme=breeze-dark
standard_dialogs=default
style=Breeze

[Fonts]
fixed="GeistMono Nerd Font,10,-1,5,400,0,0,0,0,0,0,0,0,0,0,1"
general="Geist,10,-1,5,400,0,0,0,0,0,0,0,0,0,0,1"
EOF

cat <<EOF > "${HOME}/.config/qt5ct/qt5ct.conf"
[Appearance]
color_scheme_path=${HOME}/.config/qt5ct/colors/Mondlicht.conf
custom_palette=true
icon_theme=breeze-dark
standard_dialogs=default
style=Fusion

[Fonts]
fixed="GeistMono Nerd Font,10,-1,5,400,0,0,0,0,0,0,0,0,0,0,1"
general="Geist,10,-1,5,400,0,0,0,0,0,0,0,0,0,0,1"
EOF

if command -v kwriteconfig6 >/dev/null 2>&1; then
    kwriteconfig6 --file "${HOME}/.config/dolphinrc" --group UiSettings --key ColorScheme "Mondlicht"
    kwriteconfig6 --file "${HOME}/.config/dolphinrc" --group MainWindow --key MenuBar "Disabled"
    kwriteconfig6 --file "${HOME}/.config/dolphinrc" --group MainWindow --key ToolBarsMovable "Disabled"
    kwriteconfig6 --file "${HOME}/.config/dolphinrc" --group General --key ShowFullPath "false"
    kwriteconfig6 --file "${HOME}/.config/dolphinrc" --group General --key ShowSelectionToggle "true"
    kwriteconfig6 --file "${HOME}/.config/dolphinrc" --group General --key ShowStatusBar "Small"
    kwriteconfig6 --file "${HOME}/.config/dolphinrc" --group PlacesPanel --key IconSize "16"
    kwriteconfig6 --file "${HOME}/.config/dolphinrc" --group IconsMode --key PreviewSize "64"
    kwriteconfig6 --file "${HOME}/.config/dolphinrc" --group IconsMode --key MaximumTextLines "2"
fi

# Generate 3 Mondlicht starter wallpapers (2160x1440) if missing
generate_wallpapers() {
    local wdir="${HOME}/Pictures/Wallpapers"
    if ! command -v magick >/dev/null 2>&1; then
        printf 'Warning: imagemagick (magick) not found, skipping starter wallpapers.\n' >&2
        return 0
    fi

    if [[ ! -f "${wdir}/mondlicht-eclipse.png" ]]; then
        magick -size 540x360 xc:"#06070b" \
            -fill "rgba(28,35,62,0.55)" -draw "circle 270,170 270,260" \
            -blur 0x40 \
            -fill "rgba(183,166,232,0.22)" -draw "circle 270,170 270,228" \
            -blur 0x16 \
            -resize 2160x1440! \
            -fill "rgba(220,228,247,0.88)" -draw "circle 1080,680 1080,840" \
            -blur 0x6 \
            -fill "#07080d" -draw "circle 1094,690 1094,842" \
            -attenuate 0.18 +noise Gaussian \
            -depth 8 "${wdir}/mondlicht-eclipse.png"
    fi

    if [[ ! -f "${wdir}/mondlicht-shards.png" ]]; then
        magick -size 2160x1440 radial-gradient:"#181c2b-#05060a" \
            -fill "rgba(169,188,235,0.10)" -draw "polygon 0,1440 820,420 1240,1440" \
            -fill "rgba(183,166,232,0.08)" -draw "polygon 760,1440 1560,280 2160,1440" \
            -fill "rgba(10,12,19,0.72)" -draw "polygon 260,1440 1120,620 1980,1440" \
            -blur 0x2 \
            -attenuate 0.20 +noise Gaussian \
            -depth 8 "${wdir}/mondlicht-shards.png"
    fi

    if [[ ! -f "${wdir}/mondlicht-horizon.png" ]]; then
        magick -size 540x360 gradient:"#05060a-#111524" \
            -fill "rgba(169,188,235,0.24)" -draw "ellipse 270,240 225,30 0,360" \
            -blur 0x22 \
            -resize 2160x1440! \
            -fill "rgba(220,228,247,0.55)" -draw "circle 1540,420 1540,490" \
            -blur 0x3 \
            -attenuate 0.16 +noise Gaussian \
            -depth 8 "${wdir}/mondlicht-horizon.png"
    fi

    if [[ ! -f "${wdir}/sun-gaze-dawn.png" ]]; then
        magick -size 540x360 gradient:"#f9f4ea-#ede2cf" \
            -fill "rgba(218,142,62,0.32)" -draw "circle 270,170 270,262" \
            -blur 0x38 \
            -fill "rgba(244,196,118,0.42)" -draw "circle 270,170 270,224" \
            -blur 0x14 \
            -resize 2160x1440! \
            -fill "rgba(184,108,40,0.85)" -draw "circle 1080,680 1080,842" \
            -blur 0x5 \
            -fill "#f8f3e8" -draw "circle 1094,690 1094,840" \
            -attenuate 0.06 +noise Gaussian -clamp \
            -depth 8 "${wdir}/sun-gaze-dawn.png"
    fi

    if [[ ! -f "${wdir}/sun-gaze-horizon.png" ]]; then
        magick -size 540x360 gradient:"#f9f4ea-#ede2cf" \
            -fill "rgba(214,146,72,0.26)" -draw "ellipse 270,242 230,32 0,360" \
            -blur 0x22 \
            -resize 2160x1440! \
            -fill "rgba(196,112,44,0.45)" -draw "circle 1540,420 1540,510" \
            -blur 0x18 \
            -fill "rgba(168,90,32,0.82)" -draw "circle 1540,420 1540,485" \
            -blur 0x2 \
            -attenuate 0.06 +noise Gaussian -clamp \
            -depth 8 "${wdir}/sun-gaze-horizon.png"
    fi
}
generate_wallpapers

for ver in gtk-3.0 gtk-4.0; do
    if [[ ! -f "${HOME}/.config/${ver}/settings.ini" ]]; then
        cat > "${HOME}/.config/${ver}/settings.ini" <<'EOF'
[Settings]
gtk-theme-name=adw-gtk3-dark
gtk-icon-theme-name=Papirus-Dark
gtk-cursor-theme-name=capitaine-cursors
gtk-cursor-theme-size=24
gtk-font-name=Geist 10
gtk-application-prefer-dark-theme=1
EOF
    fi
done

if command -v gsettings >/dev/null 2>&1; then
    gsettings set org.gnome.desktop.interface color-scheme 'prefer-dark' || true
    gsettings set org.gnome.desktop.interface gtk-theme 'adw-gtk3-dark' || true
    gsettings set org.gnome.desktop.interface icon-theme 'Papirus-Dark' || true
    gsettings set org.gnome.desktop.interface cursor-theme 'capitaine-cursors' || true
    gsettings set org.gnome.desktop.interface font-name 'Geist 10' || true
fi

launch_detached() {
    setsid -f sh -c "$1" </dev/null >/dev/null 2>&1
}

if [[ -n "${WAYLAND_DISPLAY:-}" ]]; then
    if ! awww query >/dev/null 2>&1; then
        launch_detached "awww-daemon"
        sleep 0.5
    fi

    wall="${HOME}/Pictures/Wallpapers/mondlicht-eclipse.png"
    if [[ -f "${HOME}/.cache/current-wallpaper" ]]; then
        cached="$(cat "${HOME}/.cache/current-wallpaper")"
        [[ -f "${cached}" ]] && wall="${cached}"
    fi
    if [[ -f "${wall}" ]]; then
        "${HOME}/.local/bin/set-wall" "${wall}"
    fi

    pkill -x dunst >/dev/null 2>&1 || true
    pkill -x waybar >/dev/null 2>&1 || true
    pkill -x swaync >/dev/null 2>&1 || true
    pkill -x nm-applet >/dev/null 2>&1 || true
    pkill -f '[b]lueman-(applet|tray)' >/dev/null 2>&1 || true

    if command -v balooctl6 >/dev/null 2>&1; then
        balooctl6 disable >/dev/null 2>&1 || true
        balooctl6 purge >/dev/null 2>&1 || true
    fi
    systemctl --user stop 'app-print\x2dapplet@autostart.service' >/dev/null 2>&1 || pkill -f '[p]rint-applet' >/dev/null 2>&1 || true

    # Hand off session daemons to systemd --user units
    pkill -x qs >/dev/null 2>&1 || true
    pkill -x hypridle >/dev/null 2>&1 || true
    pkill -f '[p]olkit-kde-authentication-agent-1' >/dev/null 2>&1 || true
    pkill -f '[c]liphist store' >/dev/null 2>&1 || true
    systemctl --user daemon-reload
    SHELL_UNITS=()
    [[ "${SHELL_MODE}" == "quickshell" || "${SHELL_MODE}" == "both" ]] && SHELL_UNITS+=(mondlicht-quickshell.service)
    [[ "${SHELL_MODE}" == "mondlicht-rs" || "${SHELL_MODE}" == "both" ]] && SHELL_UNITS+=(mondlicht-rs.service)
    systemctl --user enable \
        "${SHELL_UNITS[@]}" \
        mondlicht-cliphist-text.service \
        mondlicht-cliphist-image.service \
        mondlicht-polkit.service \
        mondlicht-playerctld.service \
        mondlicht-kwallet-pam.service \
        hypridle.service >/dev/null 2>&1 || true
    if [[ "${SHELL_MODE}" == "mondlicht-rs" ]]; then
        systemctl --user stop mondlicht-quickshell.service >/dev/null 2>&1 || true
        rm -f "${HOME}/.config/systemd/user/graphical-session.target.wants/mondlicht-quickshell.service" \
              "${HOME}/.config/systemd/user/default.target.wants/mondlicht-quickshell.service"
    elif [[ "${SHELL_MODE}" == "quickshell" ]]; then
        systemctl --user stop mondlicht-rs.service >/dev/null 2>&1 || true
        rm -f "${HOME}/.config/systemd/user/graphical-session.target.wants/mondlicht-rs.service" \
              "${HOME}/.config/systemd/user/default.target.wants/mondlicht-rs.service"
    fi
    # Dolphin mounts USB drives natively via udisks2; keep unit stowed as opt-in but stop & unwant idle Python daemon (~55 MB RSS)
    systemctl --user stop mondlicht-udiskie.service >/dev/null 2>&1 || true
    rm -f "${HOME}/.config/systemd/user/graphical-session.target.wants/mondlicht-udiskie.service" \
          "${HOME}/.config/systemd/user/default.target.wants/mondlicht-udiskie.service"
    if [[ ! -f "${HOME}/.config/kwalletrc" ]] || grep -q '^Default Wallet=Default Keyring$' "${HOME}/.config/kwalletrc" 2>/dev/null; then
        cat <<'EOF' > "${HOME}/.config/kwalletrc"
[Wallet]
Close When Idle=false
Close on Screensaver=false
Default Wallet=kdewallet
Enabled=true
First Use=false
Leave Open=true
Prompt on Open=false
EOF
    fi
    for u in "${SHELL_UNITS[@]}"; do
        systemctl --user restart "${u}" >/dev/null 2>&1 || true
    done
    systemctl --user start \
        mondlicht-cliphist-text.service \
        mondlicht-cliphist-image.service \
        mondlicht-polkit.service \
        mondlicht-playerctld.service \
        hypridle.service
    systemctl --user try-restart xdg-desktop-portal >/dev/null 2>&1 || true
fi

printf 'Mondlicht dotfiles applied successfully.\n'
