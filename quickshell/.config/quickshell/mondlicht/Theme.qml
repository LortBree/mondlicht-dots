pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    signal themeSwitchStarted(bool fromLight, bool toLight, color fromAccent, color toAccent, color fromSecondary, color toSecondary)

    property bool _animReady: false
    property bool _modeSwitching: false
    property bool isLight: false
    readonly property string themeName: isLight ? "Sun Gaze" : "Obsidian Luna"

    // Choreographed crossfade driver: holds for 130ms so LunarEclipseOrb initiates rotation first
    property real lightMix: 0.0
    readonly property bool transitioning: _modeSwitching || (lightMix > 0.001 && lightMix < 0.999)
    property int themePulseId: 0

    function mixCol(darkCol, lightCol, t) {
        const ca = (typeof darkCol === "string") ? Qt.color(darkCol) : darkCol;
        const cb = (typeof lightCol === "string") ? Qt.color(lightCol) : lightCol;
        return Qt.rgba(
            ca.r + (cb.r - ca.r) * t,
            ca.g + (cb.g - ca.g) * t,
            ca.b + (cb.b - ca.b) * t,
            ca.a + (cb.a - ca.a) * t
        );
    }

    readonly property real glassAlpha: ShellConfig.glassOpacity

    readonly property color _voidDark:     Qt.rgba(8/255,   9/255,  14/255,  Math.min(0.98, glassAlpha + 0.02))
    readonly property color _voidLight:    Qt.rgba(246/255, 242/255, 234/255, Math.max(0.95, Math.min(0.99, glassAlpha + 0.08)))
    readonly property color _glassDark:    Qt.rgba(14/255,  16/255,  24/255,  Math.max(0.58, glassAlpha - 0.06))
    readonly property color _glassLight:   Qt.rgba(239/255, 233/255, 222/255, glassAlpha)
    readonly property color _elevDark:     Qt.rgba(22/255,  26/255,  38/255,  Math.min(0.97, glassAlpha + 0.05))
    readonly property color _elevLight:    Qt.rgba(251/255, 248/255, 243/255, 0.97)
    readonly property color _backDark:     Qt.rgba(5/255,   6/255,   10/255,  0.80)
    readonly property color _backLight:    Qt.rgba(235/255, 227/255, 213/255, 0.90)

    // Precision Eclipse dual-identity surface tokens (interpolated in sync via lightMix)
    readonly property color voidBg:       mixCol(_voidDark,  _voidLight,  lightMix)
    readonly property color glassBg:      mixCol(_glassDark, _glassLight, lightMix)
    readonly property color elevatedBg:   mixCol(_elevDark,  _elevLight,  lightMix)
    readonly property color backdropBg:   mixCol(_backDark,  _backLight,  lightMix)
    readonly property color surfaceSoft:  mixCol("#151926",  "#e5ddd0",   lightMix)
    readonly property color trackBg:      mixCol("#1c2233",  "#d8cebe",   lightMix)
    readonly property color rim:          mixCol("#28dce4f7","#241d1a16", lightMix)
    readonly property color sheen:        mixCol("#16ffffff","#77ffffff", lightMix)
    readonly property color text:         mixCol("#dce4f7",  "#1d1a16",   lightMix)
    readonly property color muted:        mixCol("#7e88a6",  "#6d6559",   lightMix)
    readonly property color ok:           mixCol("#86c5a9",  "#2b7a56",   lightMix)
    readonly property color warn:         mixCol("#e2c285",  "#b07012",   lightMix)
    readonly property color activeItemBg: mixCol("#19dce4f7","#141d1a16", lightMix)
    readonly property color subtleBg:     mixCol("#12dce4f7","#0d1d1a16", lightMix)
    readonly property color scrimBg:      mixCol("#8005060a","#551d1a16", lightMix)

    // Matugen-backed palette + custom accent override
    property color matugenAccent: "#adc6ff"
    property color matugenSecondary: "#debcdf"
    property color matugenAccentFg: "#08090e"
    property color matugenCrit: "#e07a8e"

    function contrastOn(col) {
        const lum = 0.299 * col.r + 0.587 * col.g + 0.114 * col.b;
        return lum > 0.58 ? "#08090e" : "#fbf8f3";
    }

    readonly property bool usingCustomAccent: ShellConfig.accentMode === "custom"
    readonly property color _customCol: Qt.color(ShellConfig.customAccent)
    // Guard Sun Gaze against washed-out Matugen tones on pale cream wallpapers
    readonly property bool _weakLightMatugen: isLight && (matugenAccent.hsvSaturation < 0.34 || matugenAccent.hsvValue > 0.78)
    readonly property color _effMatugenAccent: _weakLightMatugen ? "#b56522" : matugenAccent
    readonly property color _effMatugenSecondary: _weakLightMatugen ? "#8c5830" : matugenSecondary

    // Instant target palette exposed for wipe/sweep animations (e.g. LunarEclipseOrb)
    readonly property color targetAccent: usingCustomAccent ? _customCol : _effMatugenAccent
    readonly property color targetSecondary: usingCustomAccent ? Qt.lighter(_customCol, isLight ? 1.25 : 1.15) : _effMatugenSecondary
    readonly property color targetAccentFg: usingCustomAccent ? contrastOn(_customCol) : (_weakLightMatugen ? "#fbf8f3" : matugenAccentFg)
    readonly property color targetCrit: isLight ? "#c43e52" : matugenCrit

    property color accent: "#adc6ff"
    property color secondary: "#debcdf"
    property color accentFg: "#08090e"
    property color crit: "#e07a8e"

    onTargetAccentChanged:    { if (!root._modeSwitching) root.accent = root.targetAccent; }
    onTargetSecondaryChanged: { if (!root._modeSwitching) root.secondary = root.targetSecondary; }
    onTargetAccentFgChanged:  { if (!root._modeSwitching) root.accentFg = root.targetAccentFg; }
    onTargetCritChanged:      { if (!root._modeSwitching) root.crit = root.targetCrit; }

    readonly property color accentSoft:   Qt.rgba(accent.r, accent.g, accent.b, 0.16 + 0.03 * (1.0 - lightMix))
    readonly property color dangerSoft:   Qt.rgba(crit.r, crit.g, crit.b, 0.15 + 0.03 * (1.0 - lightMix))
    readonly property color okSoft:       Qt.rgba(ok.r, ok.g, ok.b, 0.16 + 0.02 * (1.0 - lightMix))

    readonly property string fontSans: "Geist"
    readonly property string fontMono: "GeistMono Nerd Font"
    readonly property int radius: ShellConfig.cornerRadius

    function syncInstant() {
        root.lightMix = root.isLight ? 1.0 : 0.0;
        root.accent = root.targetAccent;
        root.secondary = root.targetSecondary;
        root.accentFg = root.targetAccentFg;
        root.crit = root.targetCrit;
    }

    Component.onCompleted: syncInstant()

    SequentialAnimation {
        id: modeSwitchAnim
        PauseAnimation { duration: 130 }
        ScriptAction { script: root.themePulseId += 1 }
        ParallelAnimation {
            NumberAnimation { id: mixSwitchAnim; target: root; property: "lightMix"; duration: 420; easing.type: Easing.InOutCubic }
            ColorAnimation { id: accSwitchAnim; target: root; property: "accent"; duration: 420; easing.type: Easing.InOutCubic }
            ColorAnimation { id: secSwitchAnim; target: root; property: "secondary"; duration: 420; easing.type: Easing.InOutCubic }
            ColorAnimation { id: fgSwitchAnim; target: root; property: "accentFg"; duration: 420; easing.type: Easing.InOutCubic }
            ColorAnimation { id: critSwitchAnim; target: root; property: "crit"; duration: 420; easing.type: Easing.InOutCubic }
        }
        ScriptAction { script: root._modeSwitching = false }
    }

    Timer {
        interval: 450
        running: true
        repeat: false
        onTriggered: root._animReady = true
    }

    FileView {
        id: colorsFile
        path: Quickshell.env("HOME") + "/.config/quickshell/mondlicht/colors.json"
        watchChanges: true
        onFileChanged: reload()
        onLoaded: {
            try {
                const parsed = JSON.parse(text());
                const oldLight = root.isLight;
                const oldAcc = root.accent;
                const oldSec = root.secondary;
                const nextLight = (typeof parsed.mode === "string")
                    ? (parsed.mode.toLowerCase() === "light")
                    : oldLight;
                const modeChanged = root._animReady && (nextLight !== oldLight);

                if (modeChanged) root._modeSwitching = true;

                if (parsed.accent) root.matugenAccent = parsed.accent;
                if (parsed.secondary) root.matugenSecondary = parsed.secondary;
                if (parsed.accentFg) root.matugenAccentFg = parsed.accentFg;
                if (parsed.crit) root.matugenCrit = parsed.crit;
                root.isLight = nextLight;

                if (modeChanged) {
                    mixSwitchAnim.to = nextLight ? 1.0 : 0.0;
                    accSwitchAnim.to = root.targetAccent;
                    secSwitchAnim.to = root.targetSecondary;
                    fgSwitchAnim.to = root.targetAccentFg;
                    critSwitchAnim.to = root.targetCrit;
                    root.themeSwitchStarted(oldLight, nextLight, oldAcc, root.targetAccent, oldSec, root.targetSecondary);
                    modeSwitchAnim.restart();
                } else if (!root._animReady) {
                    root.syncInstant();
                }
            } catch (e) {
                root._modeSwitching = false;
                // Keep previous valid Mondlicht palette on partial writes
            }
            if (!root._animReady) Qt.callLater(function() { root._animReady = true; });
        }
    }
}
