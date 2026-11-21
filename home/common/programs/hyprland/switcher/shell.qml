// Alt+Tab switcher and window spread, with live window thumbnails. Hyprland binds drive it over
// `qs ipc call switcher <fn>`; see ../switching.nix.
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Widgets

ShellRoot {
    id: root

    property var mru: []
    property var items: []
    property int index: 0
    property bool open: false
    property string monitor: ""

    // @name@ placeholders are filled from the Catppuccin palette by switching.nix.
    readonly property QtObject theme: QtObject {
        readonly property color panel: "#d9@base@"
        readonly property color mantle: "#@mantle@"
        readonly property color surface0: "#@surface0@"
        readonly property color surface1: "#@surface1@"
        readonly property color mauve: "#@mauve@"
        readonly property color text: "#@text@"
        readonly property color subtext0: "#@subtext0@"
    }

    function remember(t) {
        if (!t) return;
        root.mru = [t].concat(root.mru.filter(w => w !== t));
    }

    function ordered() {
        const live = ToplevelManager.toplevels.values;
        const known = root.mru.filter(w => live.includes(w));
        return known.concat(live.filter(w => !known.includes(w)));
    }

    function show(step, sameApp, monitorName) {
        if (!root.open) {
            let list = root.ordered();
            if (sameApp) {
                const app = ToplevelManager.activeToplevel?.appId;
                list = list.filter(w => w.appId === app);
            }
            if (list.length === 0) return;
            root.items = list;
            root.monitor = monitorName;
            root.index = list.length > 1 ? (step > 0 ? 1 : list.length - 1) : 0;
            root.open = true;
        } else {
            root.index = (root.index + step + root.items.length) % root.items.length;
        }
    }

    function commit() {
        if (!root.open) return;
        const t = root.items[root.index];
        root.open = false;
        root.items = [];
        if (t) t.activate();
    }

    function cancel() {
        root.open = false;
        root.items = [];
    }

    Connections {
        target: ToplevelManager
        function onActiveToplevelChanged() { root.remember(ToplevelManager.activeToplevel); }
    }

    IpcHandler {
        target: "switcher"
        function next(monitor: string): void { root.show(1, false, monitor); }
        function prev(monitor: string): void { root.show(-1, false, monitor); }
        function nextApp(monitor: string): void { root.show(1, true, monitor); }
        function prevApp(monitor: string): void { root.show(-1, true, monitor); }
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
            Keys.onLeftPressed: root.show(-1, false, root.monitor)
            Keys.onRightPressed: root.show(1, false, root.monitor)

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
                            Layout.preferredHeight: panel.thumbHeight + 52

                            onSelectedChanged: if (selected) {
                                const left = card.x - flick.contentX;
                                if (left < 0) flick.contentX = card.x;
                                else if (left + card.width > flick.width) flick.contentX = card.x + card.width - flick.width;
                            }

                            Rectangle {
                                anchors.fill: parent
                                radius: 10
                                color: card.selected ? root.theme.surface0 : "transparent"
                                border.width: 2
                                border.color: card.selected ? root.theme.mauve : "transparent"
                            }

                            ScreencopyView {
                                id: thumb
                                x: 6
                                y: 6
                                captureSource: root.open ? card.modelData : null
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
                                    const entry = DesktopEntries.heuristicLookup(card.modelData.appId);
                                    return Quickshell.iconPath(entry?.icon ?? card.modelData.appId, "application-x-executable");
                                }
                            }

                            Text {
                                anchors.bottom: parent.bottom
                                anchors.bottomMargin: 6
                                anchors.horizontalCenter: parent.horizontalCenter
                                width: parent.width - 16
                                horizontalAlignment: Text.AlignHCenter
                                elide: Text.ElideRight
                                text: card.modelData.title || card.modelData.appId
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
