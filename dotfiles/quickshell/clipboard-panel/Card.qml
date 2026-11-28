// One clipboard entry: a thumbnail for images, a two-line snippet for text.
import QtQuick
import QtQuick.Layouts

Rectangle {
    id: root

    property var theme
    property var entry
    property bool selected: false

    signal activated()
    signal pinToggled()
    signal removed()

    property alias snippetFormat: snippet.textFormat
    readonly property bool isImage: entry.kind === "image" && entry.thumb !== ""

    height: isImage ? 120 : 64
    radius: 10
    color: selected ? theme.surfaceHigh : Qt.rgba(theme.surfaceHigh.r, theme.surfaceHigh.g, theme.surfaceHigh.b, 0.5)
    border.width: selected ? 2 : 0
    border.color: theme.primary

    MouseArea {
        anchors.fill: parent
        onClicked: root.activated()
    }

    RowLayout {
        anchors.fill: parent
        anchors.margins: 10
        spacing: 10

        Image {
            visible: root.isImage
            source: root.isImage ? "file://" + root.entry.thumb : ""
            Layout.fillWidth: true
            Layout.fillHeight: true
            fillMode: Image.PreserveAspectFit
            horizontalAlignment: Image.AlignLeft
            asynchronous: true
        }

        // Plain: clipboard text is untrusted, and rich text would render HTML or fetch image URLs.
        Text {
            id: snippet
            visible: !root.isImage
            textFormat: Text.PlainText
            text: root.entry.text
            Layout.fillWidth: true
            color: theme.onSurface
            font.pixelSize: 14
            wrapMode: Text.Wrap
            maximumLineCount: 2
            elide: Text.ElideRight
        }

        ColumnLayout {
            Layout.alignment: Qt.AlignTop
            spacing: 6

            Repeater {
                model: [
                    { label: root.entry.pinned ? "Unpin" : "Pin", act: "pin" },
                    { label: "×", act: "remove" }
                ]
                delegate: Text {
                    required property var modelData
                    text: modelData.label
                    color: modelData.act === "pin" && root.entry.pinned ? theme.primary : theme.outline
                    font.pixelSize: 13
                    Layout.alignment: Qt.AlignRight

                    MouseArea {
                        anchors.fill: parent
                        anchors.margins: -6
                        onClicked: modelData.act === "pin" ? root.pinToggled() : root.removed()
                    }
                }
            }
        }
    }
}
