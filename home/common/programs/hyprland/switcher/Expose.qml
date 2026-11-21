// macOS-style window spread: every window on the workspace, scaled by one
// common factor and packed into rows so none overlap.
import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import Quickshell.Widgets

PanelWindow {
    id: expose

    required property QtObject theme

    property bool open: false
    // false while cards fly back to where the windows really are
    property bool spread: false
    property var cards: []
    // Cards stay put until every thumbnail has a frame; drawing them earlier
    // flashes an empty card over the real window.
    property int ready: 0
    onReadyChanged: {
        if (open && !spread && ready >= cards.length) {
            startTimer.stop();
            spread = true;
        }
    }

    readonly property int gap: 32
    // room for the app icon that hangs off each card's bottom edge
    readonly property int rowGap: 64
    readonly property int pad: 64
    readonly property int animMs: 260

    visible: open
    screen: Quickshell.screens[0]
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "qs-expose"
    WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    anchors { top: true; bottom: true; left: true; right: true }

    // data: "monitor;monX,monY;addr,x,y,w,h,class;addr,x,y,w,h,class;..."
    function show(data) {
        if (expose.open) { expose.close(null); return; }
        const parts = data.split(";").filter(p => p.length > 0);
        const monName = parts[0];
        const [mx, my] = parts[1].split(",").map(Number);
        let wins = parts.slice(2).map(p => {
            const f = p.split(",");
            return { address: f[0], x: +f[1] - mx, y: +f[2] - my, w: +f[3], h: +f[4], appId: f[5] };
        }).filter(w => w.w > 0 && w.h > 0);
        if (wins.length === 0) return;

        const used = [];
        for (const w of wins) {
            w.toplevel = expose.resolve(w, used);
            if (w.toplevel) used.push(w.toplevel);
        }
        wins = wins.filter(w => w.toplevel);
        if (wins.length === 0) return;

        expose.screen = Quickshell.screens.find(s => s.name === monName) ?? Quickshell.screens[0];
        expose.layout(wins, expose.screen.width, expose.screen.height);
        expose.cards = wins;
        expose.spread = false;
        expose.ready = 0;
        expose.open = true;
        startTimer.restart();
    }

    // Map a Hyprland window address to its foreign-toplevel handle, which is
    // what screencopy needs. Falls back to matching the app id in order.
    function resolve(w, used) {
        const bare = a => String(a).replace(/^0x/, "");
        const hypr = Hyprland.toplevels.values.find(t => bare(t.address) === bare(w.address));
        if (hypr?.wayland && !used.includes(hypr.wayland)) return hypr.wayland;
        return ToplevelManager.toplevels.values.find(t => t.appId === w.appId && !used.includes(t)) ?? null;
    }

    // Sort by vertical centre, try every row count, and keep the one that
    // allows the largest shared scale. Windows keep their relative sizes.
    function layout(wins, W, H) {
        const n = wins.length;
        const byY = wins.slice().sort((a, b) => (a.y + a.h / 2) - (b.y + b.h / 2));
        let best = null;
        for (let k = 1; k <= n; k++) {
            const rows = [];
            for (let r = 0; r < k; r++) {
                const row = byY.slice(Math.floor(r * n / k), Math.floor((r + 1) * n / k));
                rows.push(row.sort((a, b) => (a.x + a.w / 2) - (b.x + b.w / 2)));
            }
            const rowW = rows.map(r => r.reduce((s, w) => s + w.w, 0));
            const rowH = rows.map(r => Math.max(...r.map(w => w.h)));
            const sx = rows.map((r, i) => (W - 2 * expose.pad - expose.gap * (r.length - 1)) / rowW[i]);
            const sy = (H - 2 * expose.pad - expose.rowGap * (k - 1)) / rowH.reduce((s, h) => s + h, 0);
            const scale = Math.min(1, sy, ...sx);
            if (!best || scale > best.scale + 0.001) best = { scale, rows, rowH };
        }
        const s = best.scale;
        const totalH = best.rowH.reduce((a, h) => a + h * s, 0) + expose.rowGap * (best.rows.length - 1);
        let y = (H - totalH) / 2;
        best.rows.forEach((row, i) => {
            const rw = row.reduce((a, w) => a + w.w * s, 0) + expose.gap * (row.length - 1);
            let x = (W - rw) / 2;
            for (const w of row) {
                w.tx = x;
                w.ty = y + (best.rowH[i] * s - w.h * s) / 2;
                w.tw = w.w * s;
                w.th = w.h * s;
                x += w.tw + expose.gap;
            }
            y += best.rowH[i] * s + expose.rowGap;
        });
    }

    function close(toplevel) {
        if (!expose.open) return;
        if (toplevel) toplevel.activate();
        expose.spread = false;
        hideTimer.restart();
    }

    Timer {
        id: startTimer
        interval: 250
        onTriggered: expose.spread = true
    }

    Timer {
        id: hideTimer
        interval: expose.animMs
        onTriggered: { expose.open = false; expose.cards = []; }
    }

    Rectangle {
        anchors.fill: parent
        // Opaque, so the real windows don't show through behind the cards.
        color: expose.theme.base
        opacity: expose.spread ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: expose.animMs; easing.type: Easing.OutCubic } }
    }

    MouseArea {
        anchors.fill: parent
        onClicked: expose.close(null)
    }

    Item {
        anchors.fill: parent
        focus: expose.open
        Keys.onEscapePressed: expose.close(null)
    }

    Repeater {
        model: expose.cards

        delegate: Item {
            id: card
            required property var modelData

            opacity: thumb.hasContent || expose.spread ? 1 : 0
            x: expose.spread ? modelData.tx : modelData.x
            y: expose.spread ? modelData.ty : modelData.y
            width: expose.spread ? modelData.tw : modelData.w
            height: expose.spread ? modelData.th : modelData.h

            Behavior on x { NumberAnimation { duration: expose.animMs; easing.type: Easing.OutCubic } }
            Behavior on y { NumberAnimation { duration: expose.animMs; easing.type: Easing.OutCubic } }
            Behavior on width { NumberAnimation { duration: expose.animMs; easing.type: Easing.OutCubic } }
            Behavior on height { NumberAnimation { duration: expose.animMs; easing.type: Easing.OutCubic } }

            ClippingRectangle {
                anchors.fill: parent
                radius: 10
                color: expose.theme.mantle

                ScreencopyView {
                    id: thumb
                    anchors.fill: parent
                    onHasContentChanged: if (hasContent) expose.ready++
                    captureSource: expose.open ? card.modelData.toplevel : null
                    live: true
                }
            }

            Rectangle {
                anchors.fill: parent
                radius: 10
                color: "transparent"
                border.width: 2
                border.color: hover.containsMouse ? expose.theme.mauve : expose.theme.surface1
            }

            IconImage {
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.verticalCenter: parent.bottom
                implicitSize: 48
                opacity: expose.spread ? 1 : 0
                Behavior on opacity { NumberAnimation { duration: expose.animMs } }
                source: {
                    const entry = DesktopEntries.heuristicLookup(card.modelData.appId);
                    return Quickshell.iconPath(entry?.icon ?? card.modelData.appId, "application-x-executable");
                }
            }

            Rectangle {
                visible: hover.containsMouse && expose.spread
                anchors.bottom: parent.bottom
                anchors.bottomMargin: 34
                anchors.horizontalCenter: parent.horizontalCenter
                width: Math.min(label.implicitWidth + 20, 420)
                height: label.implicitHeight + 8
                radius: 8
                color: expose.theme.surface0

                Text {
                    id: label
                    anchors.centerIn: parent
                    width: parent.width - 20
                    horizontalAlignment: Text.AlignHCenter
                    elide: Text.ElideRight
                    text: card.modelData.toplevel?.title || card.modelData.appId
                    color: expose.theme.text
                    font.pixelSize: 13
                }
            }

            MouseArea {
                id: hover
                anchors.fill: parent
                hoverEnabled: true
                onClicked: expose.close(card.modelData.toplevel)
            }
        }
    }
}
