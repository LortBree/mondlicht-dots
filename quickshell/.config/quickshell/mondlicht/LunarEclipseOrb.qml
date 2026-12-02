import QtQuick

Item {
    id: root

    property bool active: false
    readonly property bool isHovered: orbHover.hovered
    readonly property bool pressed: orbMouse.pressed

    signal leftClicked()
    signal rightClicked()
    signal hoveredChanged(bool isHovered)

    implicitWidth: 44
    implicitHeight: 48

    property real sweepProgress: 1.0
    property bool _sweeping: false
    property bool _fromLight: false
    property bool _toLight: Theme.isLight
    property color _fromText: Theme.text
    property color _fromAccent: Theme.accent
    property color _fromSecondary: Theme.secondary
    property color _toText: Theme.isLight ? "#1d1a16" : "#dce4f7"
    property color _toAccent: Theme.targetAccent
    property color _toSecondary: Theme.targetSecondary

    property real glintPos: -0.3
    property real rippleScale: 0.72
    property real rippleOpacity: 0.0

    property real spearThrust: root.pressed ? -1.4 : (root.active ? 2.2 : (root.isHovered ? 3.2 : 0.0))
    Behavior on spearThrust {
        SpringAnimation { spring: 4.0; damping: 0.24 }
    }

    property real emblemTilt: root.active ? 6.0 : (root.isHovered ? -5.0 : 0.0)
    Behavior on emblemTilt {
        SpringAnimation { spring: 3.4; damping: 0.28 }
    }

    readonly property color _themeAccent: Theme.targetAccent
    readonly property color _themeSecondary: Theme.targetSecondary

    function lerpColor(a, b, t) {
        return Qt.rgba(
            a.r + (b.r - a.r) * t,
            a.g + (b.g - a.g) * t,
            a.b + (b.b - a.b) * t,
            a.a + (b.a - a.a) * t
        );
    }

    function rotPt(x, y, ang) {
        const cx = 32.0, cy = 32.4;
        const dx = x - cx, dy = y - cy;
        const c = Math.cos(ang), s = Math.sin(ang);
        return [cx + dx * c - dy * s, cy + dx * s + dy * c];
    }

    function applyPaletteToGrad(grad, lightMode, txtCol, accCol, secCol) {
        if (!lightMode) {
            grad.addColorStop(0.0, Qt.lighter(txtCol, 1.08).toString());
            grad.addColorStop(0.48, accCol.toString());
            grad.addColorStop(1.0, secCol.toString());
        } else {
            grad.addColorStop(0.0, accCol.toString());
            grad.addColorStop(0.55, Qt.darker(accCol, 1.18).toString());
            grad.addColorStop(1.0, txtCol.toString());
        }
    }

    Connections {
        target: Theme
        function onThemeSwitchStarted(fromLight, toLight, fromAccent, toAccent, fromSecondary, toSecondary) {
            root._fromLight = fromLight;
            root._fromText = fromLight ? Qt.color("#1d1a16") : Qt.color("#dce4f7");
            root._fromAccent = fromAccent;
            root._fromSecondary = fromSecondary;
            root._toLight = toLight;
            root._toText = toLight ? Qt.color("#1d1a16") : Qt.color("#dce4f7");
            root._toAccent = toAccent;
            root._toSecondary = toSecondary;
            root.sweepProgress = 0.0;
            root._sweeping = true;
            sweepAnim.restart();
            orbPulseTimer.restart();
        }
    }

    Timer {
        id: orbPulseTimer
        interval: 130
        repeat: false
        onTriggered: clickRippleAnim.restart()
    }

    on_ThemeAccentChanged: {
        if (!root._sweeping && !Theme.transitioning) {
            root._toLight = Theme.isLight;
            root._toText = Theme.isLight ? Qt.color("#1d1a16") : Qt.color("#dce4f7");
            root._toAccent = Theme.targetAccent;
            ringCanvas.requestPaint();
            spearCanvas.requestPaint();
        }
    }
    on_ThemeSecondaryChanged: {
        if (!root._sweeping && !Theme.transitioning) {
            root._toSecondary = Theme.targetSecondary;
            ringCanvas.requestPaint();
            spearCanvas.requestPaint();
        }
    }

    onSweepProgressChanged: {
        ringCanvas.requestPaint();
        spearCanvas.requestPaint();
    }

    onGlintPosChanged: spearCanvas.requestPaint()

    NumberAnimation {
        id: sweepAnim
        target: root
        property: "sweepProgress"
        from: 0.0
        to: 1.0
        duration: 580
        easing.type: Easing.OutCubic
        onFinished: {
            root._sweeping = false;
            ringCanvas.requestPaint();
            spearCanvas.requestPaint();
            glintAnim.restart();
        }
    }

    NumberAnimation {
        id: glintAnim
        target: root
        property: "glintPos"
        from: -0.2
        to: 1.35
        duration: 420
        easing.type: Easing.OutCubic
    }

    ParallelAnimation {
        id: clickRippleAnim
        NumberAnimation {
            target: root
            property: "rippleScale"
            from: 0.72
            to: 1.52
            duration: 380
            easing.type: Easing.OutCubic
        }
        NumberAnimation {
            target: root
            property: "rippleOpacity"
            from: 0.65
            to: 0.0
            duration: 380
            easing.type: Easing.OutCubic
        }
    }

    Item {
        id: orbBody
        anchors.centerIn: parent
        width: 38
        height: 38

        readonly property real breath: root._sweeping ? (0.09 * Math.sin(root.sweepProgress * Math.PI)) : 0.0
        scale: (root.pressed ? 0.90 : (root.active ? 1.09 : (root.isHovered ? 1.08 : 1.0))) + breath
        rotation: root.emblemTilt
        Behavior on scale {
            enabled: !root._sweeping
            SpringAnimation { spring: 3.8; damping: 0.26 }
        }

        // Expanding Eclipse Corona Ripple on click or theme pulse
        Rectangle {
            anchors.centerIn: parent
            width: 34
            height: 34
            radius: 17
            color: "transparent"
            border.width: 1.6
            border.color: Theme.accent
            scale: root.rippleScale
            opacity: root.rippleOpacity
            visible: opacity > 0.01
        }

        // Subtle eclipse ambient aura behind the emblem when hovered or active
        Rectangle {
            anchors.centerIn: parent
            width: 34
            height: 34
            radius: 17
            color: root.active ? Theme.accentSoft : "transparent"
            border.width: root.active ? 1 : 0
            border.color: Theme.accent
            opacity: root.active ? 0.95 : (root.isHovered ? 0.55 : 0.0)
            Behavior on opacity { NumberAnimation { duration: 160 } }
        }

        // Layer 1: Sculpted crescent ring kept in old theme ahead of blades, painted in swept wake behind
        Canvas {
            id: ringCanvas
            anchors.fill: parent
            antialiasing: true
            renderStrategy: Canvas.Cooperative

            onPaint: {
                const ctx = getContext("2d");
                ctx.reset();
                const s = width / 64.0;
                ctx.scale(s, s);

                const p = root._sweeping ? root.sweepProgress : 1.0;
                const baseAngle = -0.4577; // exact spear axis angle through (32.0, 32.4)
                const theta = p * Math.PI; // 180 deg turn sweeps both symmetric halves across all 360 deg

                if (root._sweeping && p < 0.999) {
                    const oldGrad = ctx.createLinearGradient(8, 8, 56, 56);
                    root.applyPaletteToGrad(oldGrad, root._fromLight, root._fromText, root._fromAccent, root._fromSecondary);
                    ctx.beginPath();
                    ctx.arc(31.2, 32.8, 21.0, 0, Math.PI * 2);
                    ctx.fillStyle = oldGrad;
                    ctx.fill();

                    if (p > 0.002) {
                        const newGrad = ctx.createLinearGradient(8, 8, 56, 56);
                        root.applyPaletteToGrad(newGrad, root._toLight, root._toText, root._toAccent, root._toSecondary);

                        // Both opposite sectors fill ONLY the wake already swept behind the rotating slash
                        ctx.save();
                        ctx.beginPath();
                        ctx.moveTo(32.0, 32.4);
                        ctx.arc(32.0, 32.4, 28.0, baseAngle, baseAngle + theta, false);
                        ctx.closePath();
                        ctx.moveTo(32.0, 32.4);
                        ctx.arc(32.0, 32.4, 28.0, baseAngle + Math.PI, baseAngle + Math.PI + theta, false);
                        ctx.closePath();
                        ctx.clip();

                        ctx.beginPath();
                        ctx.arc(31.2, 32.8, 21.0, 0, Math.PI * 2);
                        ctx.fillStyle = newGrad;
                        ctx.fill();
                        ctx.restore();

                        // Luminous leading-edge corona glow along both moving slash radii
                        const glowAlpha = Math.sin(p * Math.PI) * 0.72;
                        if (glowAlpha > 0.02) {
                            ctx.save();
                            ctx.beginPath();
                            ctx.arc(31.2, 32.8, 21.0, 0, Math.PI * 2);
                            ctx.clip();
                            const curA = baseAngle + theta;
                            const cosA = Math.cos(curA), sinA = Math.sin(curA);
                            ctx.strokeStyle = Qt.rgba(root._toAccent.r, root._toAccent.g, root._toAccent.b, glowAlpha).toString();
                            ctx.lineWidth = 4.2;
                            ctx.lineCap = "round";
                            ctx.beginPath();
                            ctx.moveTo(32.0 - 22.0 * cosA, 32.4 - 22.0 * sinA);
                            ctx.lineTo(32.0 + 22.0 * cosA, 32.4 + 22.0 * sinA);
                            ctx.stroke();
                            ctx.restore();
                        }
                    }
                } else {
                    const ringGrad = ctx.createLinearGradient(8, 8, 56, 56);
                    root.applyPaletteToGrad(ringGrad, Theme.isLight, root._toText, Theme.targetAccent, Theme.targetSecondary);
                    ctx.beginPath();
                    ctx.arc(31.2, 32.8, 21.0, 0, Math.PI * 2);
                    ctx.fillStyle = ringGrad;
                    ctx.fill();
                }

                // Carve eccentric inner cutout + rotating point-symmetric spear channel
                ctx.save();
                ctx.globalCompositeOperation = "destination-out";

                ctx.beginPath();
                ctx.arc(34.0, 30.6, 13.0, 0, Math.PI * 2);
                ctx.fillStyle = "#000000";
                ctx.fill();

                if (root._sweeping && p < 0.999) {
                    ctx.translate(32.0, 32.4);
                    ctx.rotate(theta);
                    ctx.translate(-32.0, -32.4);
                }

                ctx.beginPath();
                ctx.moveTo(4.0, 46.2);
                ctx.quadraticCurveTo(29.8, 27.8, 60.0, 18.6);
                ctx.quadraticCurveTo(34.2, 37.0, 4.0, 46.2);
                ctx.closePath();
                ctx.lineWidth = 5.0;
                ctx.lineJoin = "round";
                ctx.strokeStyle = "#000000";
                ctx.fill();
                ctx.stroke();
                ctx.restore();

                // Delicate top-left specular rim highlight
                ctx.save();
                ctx.beginPath();
                ctx.arc(31.2, 32.8, 20.3, Math.PI * 1.05, Math.PI * 1.56);
                ctx.lineWidth = 1.4;
                ctx.lineCap = "round";
                ctx.strokeStyle = "#ffffff";
                ctx.globalAlpha = (root._sweeping ? (0.58 - 0.10 * Math.sin(p * Math.PI)) : (Theme.isLight ? 0.50 : 0.62));
                ctx.stroke();
                ctx.restore();
            }

            Component.onCompleted: requestPaint()
        }

        // Layer 2: Point-symmetric two-facet diagonal spear (rotates 180 deg first, then shifts palette seamlessly)
        Canvas {
            id: spearCanvas
            anchors.fill: parent
            antialiasing: true
            renderStrategy: Canvas.Cooperative

            transform: Translate {
                x: root._sweeping ? 0 : (0.8988 * root.spearThrust)
                y: root._sweeping ? 0 : (-0.4384 * root.spearThrust)
            }

            onPaint: {
                const ctx = getContext("2d");
                ctx.reset();
                const s = width / 64.0;
                ctx.scale(s, s);

                const p = root._sweeping ? root.sweepProgress : 0.0;
                // Delay spear blade color crossfade slightly (~22% rotation) so blade visibly rotates first
                const cMix = root._sweeping ? Math.max(0.0, Math.min(1.0, (p - 0.22) / 0.78)) : 0.0;
                const theta = p * Math.PI;
                const pA = root.rotPt(4.8, 45.8, theta);
                const pB = root.rotPt(59.2, 19.0, theta);
                const cU = root.rotPt(29.8, 27.8, theta);
                const cL = root.rotPt(34.2, 37.0, theta);

                const fromLight = root._sweeping ? root._fromLight : Theme.isLight;
                const fromTxt = root._sweeping ? root._fromText : root._toText;
                const fromAcc = root._sweeping ? root._fromAccent : Theme.targetAccent;
                const fromSec = root._sweeping ? root._fromSecondary : Theme.targetSecondary;

                const toTxt = root._sweeping ? root._toText : root._toText;
                const toAcc = root._sweeping ? root._toAccent : Theme.targetAccent;
                const toSec = root._sweeping ? root._toSecondary : Theme.targetSecondary;
                const toLight = root._sweeping ? root._toLight : Theme.isLight;

                const fTop0 = fromAcc, fTop1 = fromLight ? Qt.lighter(fromAcc, 1.25) : fromTxt, fTop2 = fromLight ? Qt.color("#fff8ee") : Qt.color("#ffffff");
                const fBot0 = fromLight ? fromTxt : Qt.darker(fromAcc, 1.25), fBot1 = fromLight ? Qt.darker(fromAcc, 1.20) : fromSec, fBot2 = fromLight ? fromAcc : fromTxt;

                // At theta = pi, point A becomes (59.2, 19.0) and facet cU flips to the bottom side
                const tTopRev0 = toLight ? toAcc : toTxt;
                const tTopRev1 = toLight ? Qt.darker(toAcc, 1.20) : toSec;
                const tTopRev2 = toLight ? toTxt : Qt.darker(toAcc, 1.25);

                const tBotRev0 = toLight ? Qt.color("#fff8ee") : Qt.color("#ffffff");
                const tBotRev1 = toLight ? Qt.lighter(toAcc, 1.25) : toTxt;
                const tBotRev2 = toAcc;

                const c1a = root._sweeping ? root.lerpColor(fTop0, tTopRev0, cMix) : fTop0;
                const c1b = root._sweeping ? root.lerpColor(fTop1, tTopRev1, cMix) : fTop1;
                const c1c = root._sweeping ? root.lerpColor(fTop2, tTopRev2, cMix) : fTop2;

                const c2a = root._sweeping ? root.lerpColor(fBot0, tBotRev0, cMix) : fBot0;
                const c2b = root._sweeping ? root.lerpColor(fBot1, tBotRev1, cMix) : fBot1;
                const c2c = root._sweeping ? root.lerpColor(fBot2, tBotRev2, cMix) : fBot2;

                const g1 = ctx.createLinearGradient(pA[0], pA[1], pB[0], pB[1]);
                g1.addColorStop(0.0, c1a.toString());
                g1.addColorStop(0.5, c1b.toString());
                g1.addColorStop(1.0, c1c.toString());

                ctx.beginPath();
                ctx.moveTo(pA[0], pA[1]);
                ctx.quadraticCurveTo(cU[0], cU[1], pB[0], pB[1]);
                ctx.lineTo(pA[0], pA[1]);
                ctx.closePath();
                ctx.fillStyle = g1;
                ctx.fill();

                const g2 = ctx.createLinearGradient(pA[0], pA[1], pB[0], pB[1]);
                g2.addColorStop(0.0, c2a.toString());
                g2.addColorStop(0.55, c2b.toString());
                g2.addColorStop(1.0, c2c.toString());

                ctx.beginPath();
                ctx.moveTo(pA[0], pA[1]);
                ctx.lineTo(pB[0], pB[1]);
                ctx.quadraticCurveTo(cL[0], cL[1], pA[0], pA[1]);
                ctx.closePath();
                ctx.fillStyle = g2;
                ctx.fill();

                // Travelling specular blade glint on hover or sweep settle
                if (root.glintPos > -0.15 && root.glintPos < 1.25) {
                    ctx.save();
                    ctx.beginPath();
                    ctx.moveTo(pA[0], pA[1]);
                    ctx.quadraticCurveTo(cU[0], cU[1], pB[0], pB[1]);
                    ctx.quadraticCurveTo(cL[0], cL[1], pA[0], pA[1]);
                    ctx.closePath();
                    ctx.clip();

                    const gx = pA[0] + root.glintPos * (pB[0] - pA[0]);
                    const gy = pA[1] + root.glintPos * (pB[1] - pA[1]);
                    const glint = ctx.createRadialGradient(gx, gy, 0.5, gx, gy, 11.5);
                    glint.addColorStop(0.0, "rgba(255,255,255,0.88)");
                    glint.addColorStop(1.0, "rgba(255,255,255,0)");
                    ctx.fillStyle = glint;
                    ctx.fillRect(0, 0, 64, 64);
                    ctx.restore();
                }
            }

            Component.onCompleted: requestPaint()
        }
    }

    HoverHandler {
        id: orbHover
        cursorShape: Qt.PointingHandCursor
        onHoveredChanged: {
            root.hoveredChanged(hovered);
            if (hovered && !root._sweeping) glintAnim.restart();
        }
    }

    MouseArea {
        id: orbMouse
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        cursorShape: Qt.PointingHandCursor
        onClicked: function(mouse) {
            clickRippleAnim.restart();
            if (mouse.button === Qt.RightButton) root.rightClicked();
            else root.leftClicked();
        }
    }
}
