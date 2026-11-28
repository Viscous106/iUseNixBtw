// Clipboard history panel; see docs/design/clipboard-panel.md
import QtQuick
import QtQuick.Effects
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

        // Click-catcher only: the panel floats over the desktop undimmed, like the launcher.
        MouseArea { anchors.fill: parent; onClicked: win.close() }

        Item {
            id: frame
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 20
            width: 620
            height: content.implicitHeight + 32

            // Shadow so the panel lifts off a desktop of the same dark tone.
            Rectangle { id: shadowSource; anchors.fill: parent; radius: 28; color: "black"; visible: false }
            MultiEffect {
                source: shadowSource
                anchors.fill: shadowSource
                autoPaddingEnabled: true
                shadowEnabled: true
                shadowColor: "black"
                shadowOpacity: 0.7
                shadowBlur: 1.0
                shadowVerticalOffset: 6
            }

        Rectangle {
            id: panel
            anchors.fill: parent
            radius: 28
            color: appTheme.surfaceHigher
            border.width: 1
            border.color: appTheme.border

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
                    id: content
                    anchors.fill: parent
                    anchors.margins: 16
                    spacing: 16

                    ListView {
                        id: view
                        Layout.fillWidth: true
                        Layout.preferredHeight: Math.min(contentHeight, win.height - 220)
                        visible: store.entries.length > 0
                        clip: true
                        spacing: 8
                        model: store.entries
                        currentIndex: 0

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
                        visible: store.entries.length === 0
                        Layout.fillWidth: true
                        Layout.preferredHeight: 96
                        horizontalAlignment: Text.AlignHCenter
                        verticalAlignment: Text.AlignVCenter
                        text: store.loading ? "" : "Nothing copied yet"
                        color: appTheme.foregroundMuted
                        font.pixelSize: 14
                    }

                    // Footer sits where the launcher's search bar is.
                    Rectangle {
                        Layout.fillWidth: true
                        implicitHeight: 48
                        radius: height / 2
                        color: appTheme.surfaceHighest

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 20
                            anchors.rightMargin: 8
                            spacing: 12

                            Text {
                                text: "Clipboard"
                                color: appTheme.foreground
                                font.pixelSize: 15
                            }

                            Text {
                                Layout.fillWidth: true
                                text: "Enter paste · p pin · x delete"
                                color: appTheme.foregroundMuted
                                font.pixelSize: 12
                                elide: Text.ElideRight
                            }

                            Rectangle {
                                implicitWidth: clearLabel.implicitWidth + 28
                                implicitHeight: 32
                                radius: height / 2
                                color: appTheme.primary

                                Text {
                                    id: clearLabel
                                    anchors.centerIn: parent
                                    text: "Clear all"
                                    color: appTheme.primaryText
                                    font.pixelSize: 13
                                }
                                MouseArea { anchors.fill: parent; onClicked: store.clearAll() }
                            }
                        }
                    }
                }
            }
        }
        }
    }
}
