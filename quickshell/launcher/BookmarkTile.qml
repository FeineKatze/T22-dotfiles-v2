import QtQuick
import QtQuick.Layouts
import "../shared"

Rectangle {
    id: tile

    // { kind: "bookmark" | "folder", title, url, depth, open (folders only) }
    required property var entry
    required property int index

    readonly property bool selected: tile.index === Launcher.selectedIndex
    readonly property bool isFolder: tile.entry.kind === "folder"

    // same fixed square as AppTile/PinnedTile, so every grid lines up the same way
    implicitWidth: 96
    implicitHeight: 96
    radius: 6
    color: (tile.selected || hover.hovered) ? Theme.menuItemHoverBg : (tile.isFolder ? Qt.rgba(1, 1, 1, 0.05) : "transparent")

    // contents of an expanded folder get a thin accent along the left edge
    Rectangle {
        visible: tile.entry.depth > 0
        anchors.left: parent.left
        anchors.verticalCenter: parent.verticalCenter
        width: 3
        height: parent.height - 16
        radius: 1.5
        color: Theme.textColor
        opacity: 0.35
    }

    HoverHandler {
        id: hover
    }

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: Launcher.openBookmark(tile.entry)
    }

    ColumnLayout {
        anchors.centerIn: parent
        width: parent.width - 8
        spacing: 4

        Text {
            Layout.alignment: Qt.AlignHCenter
            text: tile.isFolder ? (tile.entry.open ? "📂" : "📁") : "🔖"
            font.pixelSize: 28
        }

        Text {
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignHCenter
            horizontalAlignment: Text.AlignHCenter
            elide: Text.ElideRight
            maximumLineCount: 2
            wrapMode: Text.WrapAtWordBoundaryOrAnywhere
            text: tile.entry.title
            color: Theme.textColor
            style: Theme.style
            styleColor: Theme.styleColor

            font {
                family: Theme.fontFamily
                pointSize: Theme.pointSize - 2
                bold: Theme.fontBold
            }
        }
    }
}
