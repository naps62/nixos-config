// Alt+Tab switcher and window spread, with live window thumbnails. Hyprland binds drive it over
// `qs ipc call switcher <fn>`; see ../switching.nix.
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Widgets

ShellRoot {
    id: root

    property var items: []
    property int index: 0
    property bool open: false
    property string monitor: ""

    // Touch both window lists at startup: they bind their protocol lazily and
    // would still be empty on the first Alt+Tab.
    readonly property var waylandToplevels: ToplevelManager.toplevels
    readonly property var hyprToplevels: Hyprland.toplevels

    // darkman writes "mocha" or "latte" to this file. The colour placeholders
    // below are filled from the Catppuccin palette by switching.nix.
    property string flavour: "mocha"
    FileView {
        path: "@flavourFile@"
        watchChanges: true
        onFileChanged: reload()
        onLoaded: root.flavour = text().trim()
    }

    readonly property QtObject theme: QtObject {
        readonly property bool latte: root.flavour === "latte"
        readonly property color panel: Qt.rgba(base.r, base.g, base.b, 0.85)
        readonly property color base: latte ? "#@latte.base@" : "#@mocha.base@"
        readonly property color mantle: latte ? "#@latte.mantle@" : "#@mocha.mantle@"
        readonly property color surface0: latte ? "#@latte.surface0@" : "#@mocha.surface0@"
        readonly property color surface1: latte ? "#@latte.surface1@" : "#@mocha.surface1@"
        readonly property color mauve: latte ? "#@latte.mauve@" : "#@mocha.mauve@"
        readonly property color text: latte ? "#@latte.text@" : "#@mocha.text@"
        readonly property color subtext0: latte ? "#@latte.subtext0@" : "#@mocha.subtext0@"
    }

    // data: "addr,workspaceId,workspaceName,class;..." for every window,
    // most recently focused first (from Hyprland's focus history).
    function show(step, sameApp, monitorName, data) {
        if (root.open) {
            root.index = (root.index + step + root.items.length) % root.items.length;
            return;
        }
        let wins = data.split(";").filter(p => p.length > 0).map((p, mru) => {
            const f = p.split(",");
            return { address: f[0], ws: +f[1], wsName: f[2], appId: f[3], mru };
        });
        if (sameApp && wins.length > 0) wins = wins.filter(w => w.appId === wins[0].appId);

        const used = [];
        for (const w of wins) {
            w.toplevel = windowSpread.resolve(w, used);
            if (w.toplevel) used.push(w.toplevel);
        }
        wins = wins.filter(w => w.toplevel);
        if (wins.length === 0) return;

        const target = wins.length > 1 ? (step > 0 ? 1 : wins.length - 1) : 0;
        wins.sort((a, b) => a.ws - b.ws || a.mru - b.mru);
        wins.forEach((w, i) => w.groupStart = i === 0 || wins[i - 1].ws !== w.ws);

        root.items = wins;
        root.monitor = monitorName;
        root.index = wins.findIndex(w => w.mru === target);
        root.open = true;
    }

    function commit() {
        if (!root.open) return;
        const t = root.items[root.index]?.toplevel;
        root.open = false;
        root.items = [];
        if (t) t.activate();
    }

    function cancel() {
        root.open = false;
        root.items = [];
    }

    IpcHandler {
        target: "switcher"
        function next(monitor: string, data: string): void { root.show(1, false, monitor, data); }
        function prev(monitor: string, data: string): void { root.show(-1, false, monitor, data); }
        function nextApp(monitor: string, data: string): void { root.show(1, true, monitor, data); }
        function prevApp(monitor: string, data: string): void { root.show(-1, true, monitor, data); }
        function commit(): void { root.commit(); }
        function cancel(): void { root.cancel(); }
        function expose(data: string): void { windowSpread.show(data); }
        function exposeClose(): void { windowSpread.close(null); }
    }

    Expose {
        id: windowSpread
        theme: root.theme
    }

    PanelWindow {
        id: panel
        visible: root.open
        screen: Quickshell.screens.find(s => s.name === root.monitor) ?? Quickshell.screens[0]
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "qs-switcher"
        WlrLayershell.keyboardFocus: root.open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

        anchors { top: true; bottom: true; left: true; right: true }

        readonly property real thumbHeight: Math.round(screen.height * 0.16)
        readonly property real maxThumbWidth: thumbHeight * 2

        MouseArea {
            anchors.fill: parent
            onClicked: root.cancel()
        }

        Rectangle {
            id: box
            anchors.centerIn: parent
            width: Math.min(row.implicitWidth + 40, panel.width - 80)
            height: row.implicitHeight + 40
            radius: 14
            color: root.theme.panel
            border.width: 2
            border.color: root.theme.surface1

            focus: true
            Keys.onEscapePressed: root.cancel()
            Keys.onReturnPressed: root.commit()
            Keys.onLeftPressed: root.show(-1, false, root.monitor, "")
            Keys.onRightPressed: root.show(1, false, root.monitor, "")

            Flickable {
                id: flick
                anchors.fill: parent
                anchors.margins: 20
                contentWidth: row.implicitWidth
                contentHeight: row.implicitHeight
                clip: true
                interactive: contentWidth > width

                RowLayout {
                    id: row
                    spacing: 16

                    Repeater {
                        model: root.items

                        delegate: Item {
                            id: card
                            required property var modelData
                            required property int index
                            readonly property bool selected: index === root.index

                            Layout.preferredWidth: thumb.width + 12
                            Layout.preferredHeight: panel.thumbHeight + 52 + 24
                            // extra space before each new workspace
                            Layout.leftMargin: modelData.groupStart && index > 0 ? 28 : 0

                            onSelectedChanged: if (selected) {
                                const left = card.x - flick.contentX;
                                if (left < 0) flick.contentX = card.x;
                                else if (left + card.width > flick.width) flick.contentX = card.x + card.width - flick.width;
                            }

                            Text {
                                visible: card.modelData.groupStart
                                x: 6
                                text: card.modelData.wsName || card.modelData.ws
                                color: root.theme.subtext0
                                font.pixelSize: 13
                                font.bold: true
                            }

                            Rectangle {
                                anchors.fill: parent
                                anchors.topMargin: 24
                                radius: 10
                                color: card.selected ? root.theme.surface0 : "transparent"
                                border.width: 2
                                border.color: card.selected ? root.theme.mauve : "transparent"
                            }

                            ScreencopyView {
                                id: thumb
                                x: 6
                                y: 30
                                captureSource: root.open ? card.modelData.toplevel : null
                                live: true
                                height: panel.thumbHeight
                                width: hasContent && sourceSize.height > 0
                                    ? Math.min(panel.maxThumbWidth, height * sourceSize.width / sourceSize.height)
                                    : height * 16 / 9
                                constraintSize: Qt.size(panel.maxThumbWidth, height)

                                Rectangle {
                                    anchors.fill: parent
                                    visible: !thumb.hasContent
                                    radius: 8
                                    color: root.theme.mantle
                                }
                            }

                            IconImage {
                                anchors.horizontalCenter: thumb.horizontalCenter
                                anchors.verticalCenter: thumb.bottom
                                implicitSize: 44
                                source: {
                                    const entry = DesktopEntries.heuristicLookup(card.modelData.toplevel.appId);
                                    return Quickshell.iconPath(entry?.icon ?? card.modelData.toplevel.appId, "application-x-executable");
                                }
                            }

                            Text {
                                anchors.bottom: parent.bottom
                                anchors.bottomMargin: 6
                                anchors.horizontalCenter: parent.horizontalCenter
                                width: parent.width - 16
                                horizontalAlignment: Text.AlignHCenter
                                elide: Text.ElideRight
                                text: card.modelData.toplevel.title || card.modelData.toplevel.appId
                                color: card.selected ? root.theme.text : root.theme.subtext0
                                font.pixelSize: 13
                            }

                            MouseArea {
                                anchors.fill: parent
                                hoverEnabled: true
                                // Movement only: hover alone would steal the selection
                                // from whichever card the panel opens under the cursor.
                                onPositionChanged: root.index = card.index
                                onClicked: {
                                    root.index = card.index;
                                    root.commit();
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
