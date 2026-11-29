import QtQuick
import Quickshell
import Quickshell.Wayland
import ".."
import "../services"

// The launcher's overview on a stacking compositor: every open window as
// a card with its app icon. Click to raise and focus, middle-click to close.
// Stands in for WorkspaceGrid, which places windows by Hyprland geometry.
Item {
    id: root

    required property var screenInfo
    signal activated()

    property bool live: false
    property real maxWidth: 1600

    readonly property var windows: Wm.toplevels
    readonly property int cols: Math.max(1, Math.min(5, windows.length))
    readonly property real gap: Theme.px(8)
    readonly property real cellW: Math.min(Theme.px(240),
        (maxWidth - (cols - 1) * gap) / cols)
    readonly property real cellH: cellW * 0.62 + Theme.px(22)

    implicitWidth: windows.length === 0 ? empty.implicitWidth
        : cols * cellW + (cols - 1) * gap
    implicitHeight: windows.length === 0 ? Theme.px(40)
        : Math.ceil(windows.length / cols) * (cellH + gap) - gap

    NText {
        id: empty
        anchors.centerIn: parent
        visible: root.windows.length === 0
        text: "No open windows"
        color: Theme.c.onDim
        font.pixelSize: Theme.f.small
    }

    Grid {
        anchors.fill: parent
        columns: root.cols
        spacing: root.gap

        Repeater {
            model: root.windows

            Item {
                id: card
                required property var modelData
                width: root.cellW
                height: root.cellH

                Rectangle {
                    id: frame
                    width: parent.width
                    height: parent.height - Theme.px(22)
                    radius: Theme.r.tiny
                    clip: true
                    color: Theme.c.surface2
                    border.width: card.modelData.activated ? Theme.px(2) : 1
                    border.color: card.modelData.activated ? Theme.c.red
                        : (cma.containsMouse ? Theme.c.onDim : Theme.c.surface3)
                    opacity: card.modelData.minimized ? 0.55 : 1

                    AppIcon {
                        anchors.centerIn: parent
                        appId: String(card.modelData.appId ?? "")
                        size: Math.min(parent.width, parent.height) * 0.42
                    }
                }

                NText {
                    anchors.top: frame.bottom
                    anchors.topMargin: Theme.px(4)
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    elide: Text.ElideRight
                    text: card.modelData.title ?? ""
                    color: card.modelData.activated ? Theme.c.on : Theme.c.onDim
                    font.pixelSize: Theme.f.tiny
                }

                MouseArea {
                    id: cma
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    acceptedButtons: Qt.LeftButton | Qt.MiddleButton
                    onClicked: (m) => {
                        if (m.button === Qt.MiddleButton) {
                            card.modelData.close();
                            return;
                        }
                        card.modelData.activate();
                        root.activated();
                    }
                }
            }
        }
    }
}
