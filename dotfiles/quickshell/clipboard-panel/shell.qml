// Clipboard history panel; see docs/design/clipboard-panel.md
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland

ShellRoot {
    Theme { id: appTheme }
    Store { id: store }

    PanelWindow {
        id: win
        anchors { top: true; bottom: true; left: true; right: true }
        color: "transparent"

        // Overlay must not reserve space or tiled windows behind it would reflow.
        exclusionMode: ExclusionMode.Ignore

        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
        WlrLayershell.namespace: "clipboard-panel"

        readonly property var current: store.entries[view.currentIndex] || null

        // Reloads replace the model and reset the selection; keep the user's place.
        property int wantIndex: 0
        Connections {
            target: store
            function onEntriesChanged() {
                view.currentIndex = Math.min(win.wantIndex, store.entries.length - 1);
            }
        }

        function move(delta) {
            if (store.entries.length === 0) return;
            wantIndex = Math.max(0, Math.min(store.entries.length - 1, view.currentIndex + delta));
            view.currentIndex = wantIndex;
        }

        // Quitting kills a running helper, and a pending pin/delete changes which entry is current.
        function close() { store.whenIdle(() => Qt.exit(0)); }

        function choose() {
            store.whenIdle(() => {
                if (!win.current) return;
                store.select(win.current.id);
                Qt.exit(0);
            });
        }

        function togglePin() {
            if (!current) return;
            wantIndex = view.currentIndex;
            current.pinned ? store.unpin(current.id) : store.pin(current.id);
        }

        function removeCurrent() {
            if (!current) return;
            wantIndex = view.currentIndex;
            store.remove(current.id);
        }

        Rectangle {
            anchors.fill: parent
            color: Qt.rgba(0, 0, 0, 0.45)
            MouseArea { anchors.fill: parent; onClicked: win.close() }
        }

        Rectangle {
            anchors.centerIn: parent
            width: 440
            height: Math.min(600, parent.height - 80)
            radius: 16
            color: appTheme.surface
            border.width: 1
            border.color: appTheme.outline

            MouseArea { anchors.fill: parent }

            Item {
                anchors.fill: parent
                focus: true

                Keys.onPressed: event => {
                    if (event.key === Qt.Key_Escape) win.close();
                    else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) win.choose();
                    else if (event.key === Qt.Key_Down || event.key === Qt.Key_J) win.move(1);
                    else if (event.key === Qt.Key_Up || event.key === Qt.Key_K) win.move(-1);
                    else if (event.key === Qt.Key_P) win.togglePin();
                    else if (event.key === Qt.Key_Delete || event.key === Qt.Key_X) win.removeCurrent();
                    event.accepted = true;
                }

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 16
                    spacing: 12

                    RowLayout {
                        Layout.fillWidth: true

                        Text {
                            text: "Clipboard"
                            color: appTheme.onSurface
                            font.pixelSize: 18
                            font.bold: true
                            Layout.fillWidth: true
                        }

                        Rectangle {
                            implicitWidth: clearLabel.implicitWidth + 24
                            implicitHeight: 30
                            radius: 8
                            color: appTheme.surfaceHigh

                            Text {
                                id: clearLabel
                                anchors.centerIn: parent
                                text: "Clear all"
                                color: appTheme.onSurface
                                font.pixelSize: 13
                            }
                            MouseArea { anchors.fill: parent; onClicked: store.clearAll() }
                        }
                    }

                    ListView {
                        id: view
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        clip: true
                        spacing: 8
                        visible: store.entries.length > 0
                        model: store.entries
                        currentIndex: 0
                        highlightFollowsCurrentItem: true

                        delegate: Card {
                            required property var modelData
                            required property int index
                            width: view.width
                            theme: appTheme
                            entry: modelData
                            selected: index === view.currentIndex
                            onActivated: { view.currentIndex = index; win.choose(); }
                            onPinToggled: { view.currentIndex = index; win.togglePin(); }
                            onRemoved: { view.currentIndex = index; win.removeCurrent(); }
                        }
                    }

                    Text {
                        visible: store.entries.length === 0 && !store.loading
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        horizontalAlignment: Text.AlignHCenter
                        verticalAlignment: Text.AlignVCenter
                        text: "Nothing copied yet"
                        color: appTheme.outline
                        font.pixelSize: 14
                    }
                }
            }
        }
    }
}
