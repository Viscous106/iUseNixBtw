// Clipboard history panel; see docs/design/clipboard-panel.md
import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland

ShellRoot {
    Theme { id: appTheme }
    Store { id: store }
    Input { id: input }

    PanelWindow {
        id: win
        anchors { top: true; bottom: true; left: true; right: true }
        color: "transparent"

        // Overlay must not reserve space or tiled windows behind it would reflow.
        exclusionMode: ExclusionMode.Ignore

        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
        WlrLayershell.namespace: "clipboard-panel"

        readonly property var current: store.visibleEntries[view.currentIndex] || null

        // Reloads and filter changes replace the model and reset the selection; keep the user's place.
        property int wantIndex: 0
        Connections {
            target: store
            function onVisibleEntriesChanged() {
                view.currentIndex = Math.min(win.wantIndex, store.visibleEntries.length - 1);
            }
        }

        function move(delta) {
            if (store.visibleEntries.length === 0) return;
            wantIndex = Math.max(0, Math.min(store.visibleEntries.length - 1, view.currentIndex + delta));
            view.currentIndex = wantIndex;
        }

        // `s` starts search mode: letters filter the list instead of acting as shortcuts.
        property bool searching: false

        function setQuery(q) {
            wantIndex = 0;
            store.query = q;
            view.currentIndex = 0;
        }

        function exitSearch() {
            searching = false;
            setQuery("");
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
                    switch (input.resolve(win.searching, event.key, event.text, event.modifiers)) {
                    case "close":      win.close(); break;
                    case "choose":     win.choose(); break;
                    case "down":       win.move(1); break;
                    case "up":         win.move(-1); break;
                    case "pin":        win.togglePin(); break;
                    case "remove":     win.removeCurrent(); break;
                    case "search":     win.searching = true; break;
                    case "exitSearch": win.exitSearch(); break;
                    case "backspace":  win.setQuery(store.query.slice(0, -1)); break;
                    case "type":       win.setQuery(store.query + event.text); break;
                    }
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
                        visible: store.visibleEntries.length > 0
                        clip: true
                        spacing: 8
                        model: store.visibleEntries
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
                        visible: store.visibleEntries.length === 0
                        Layout.fillWidth: true
                        Layout.preferredHeight: 96
                        horizontalAlignment: Text.AlignHCenter
                        verticalAlignment: Text.AlignVCenter
                        text: store.loading ? "" : store.entries.length === 0 ? "Nothing copied yet" : "No matches"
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
                                text: win.searching ? "Search" : "Clipboard"
                                color: win.searching ? appTheme.primary : appTheme.foreground
                                font.pixelSize: 15
                            }

                            Text {
                                Layout.fillWidth: true
                                text: !win.searching ? "Enter paste · p pin · x delete · s search"
                                    : store.query === "" ? "type to filter · Esc to cancel"
                                    : store.query + "|"
                                textFormat: Text.PlainText
                                color: win.searching && store.query !== "" ? appTheme.foreground : appTheme.foregroundMuted
                                font.pixelSize: win.searching && store.query !== "" ? 15 : 12
                                elide: Text.ElideLeft
                            }

                            Rectangle {
                                visible: !win.searching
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
