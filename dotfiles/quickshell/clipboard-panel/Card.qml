// One clipboard entry, laid out like a caelestia launcher row: leading image, title, subtitle.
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

    property alias snippetFormat: titleText.textFormat
    readonly property bool isImage: entry.kind === "image" && entry.thumb !== ""
    readonly property string title: entry.kind === "image" ? "Image" : entry.text
    readonly property string subtitle: {
        const parts = [];
        if (entry.kind === "image") {
            const m = /binary data (\S+ \S+) (\w+) (\d+x\d+)/.exec(entry.text);
            if (m) parts.push(m[2].toUpperCase(), m[3], m[1]);
        } else {
            parts.push("Text");
        }
        if (entry.pinned) parts.push("Pinned");
        return parts.join(" · ");
    }

    height: isImage ? 88 : 56
    radius: 16
    // Selected row is a solid primary pill, like the bar's active capsule.
    readonly property color titleColor: selected ? theme.primaryText : theme.foreground
    readonly property color subtitleColor: selected ? Qt.rgba(theme.primaryText.r, theme.primaryText.g, theme.primaryText.b, 0.75) : theme.foregroundMuted

    color: selected ? theme.primary
         : hover.hovered ? Qt.rgba(theme.surfaceHighest.r, theme.surfaceHighest.g, theme.surfaceHighest.b, 0.7)
         : "transparent"

    HoverHandler { id: hover }

    MouseArea {
        anchors.fill: parent
        onClicked: root.activated()
    }

    RowLayout {
        anchors.fill: parent
        anchors.topMargin: 8
        anchors.bottomMargin: 8
        anchors.leftMargin: 12
        anchors.rightMargin: 16
        spacing: 12

        Image {
            visible: root.isImage
            source: root.isImage ? "file://" + root.entry.thumb : ""
            Layout.preferredWidth: 120
            Layout.fillHeight: true
            fillMode: Image.PreserveAspectFit
            horizontalAlignment: Image.AlignLeft
            asynchronous: true
        }

        Rectangle {
            visible: !root.isImage
            Layout.preferredWidth: 40
            Layout.preferredHeight: 40
            Layout.alignment: Qt.AlignVCenter
            radius: 12
            color: root.selected ? Qt.rgba(theme.primaryText.r, theme.primaryText.g, theme.primaryText.b, 0.15) : theme.surfaceHighest

            Text {
                anchors.centerIn: parent
                text: "Aa"
                color: root.selected ? theme.primaryText : theme.accent
                font.pixelSize: 14
                font.bold: true
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignVCenter
            spacing: 2

            // Plain: clipboard text is untrusted, and rich text would render HTML or fetch image URLs.
            Text {
                id: titleText
                Layout.fillWidth: true
                text: root.title
                textFormat: Text.PlainText
                color: root.titleColor
                font.pixelSize: 15
                elide: Text.ElideRight
                maximumLineCount: 1
            }

            Text {
                Layout.fillWidth: true
                text: root.subtitle
                textFormat: Text.PlainText
                color: root.subtitleColor
                font.pixelSize: 12
                elide: Text.ElideRight
            }
        }

        Row {
            visible: root.selected || hover.hovered
            spacing: 14
            Layout.alignment: Qt.AlignVCenter

            Repeater {
                model: [
                    { label: root.entry.pinned ? "Unpin" : "Pin", act: "pin" },
                    { label: "×", act: "remove" }
                ]
                delegate: Text {
                    required property var modelData
                    text: modelData.label
                    color: root.selected ? theme.primaryText
                         : modelData.act === "pin" && root.entry.pinned ? theme.primary : theme.foregroundMuted
                    font.pixelSize: 13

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
