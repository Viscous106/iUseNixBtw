// Colours from caelestia's live scheme, so the panel follows SUPER+CTRL+R.
import QtQuick
import Quickshell
import Quickshell.Io

Item {
    id: root

    property string schemePath: Quickshell.env("HOME") + "/.local/state/caelestia/scheme.json"

    // False while the fallback palette is in use (file missing or unparseable).
    readonly property bool loaded: _colours !== null

    property var _colours: null

    // caelestia stores colours as bare hex with no leading '#'.
    function _c(key, fallback) {
        if (_colours && _colours[key])
            return "#" + _colours[key];
        return fallback;
    }

    readonly property color background:   _c("background",       "#131317")
    readonly property color surface:      _c("surface",          "#131317")
    readonly property color surfaceHigh:  _c("surfaceContainer", "#201f23")
    readonly property color foreground:   _c("onSurface",        "#e5e1e7")
    readonly property color outline:      _c("outline",          "#918f9a")
    readonly property color primary:      _c("primary",          "#c2c1ff")
    readonly property color surfaceHigher:  _c("surfaceContainerHigh",    "#2a292e")
    readonly property color surfaceHighest: _c("surfaceContainerHighest", "#353438")
    readonly property color foregroundMuted: _c("onSurfaceVariant",      "#c7c5d1")
    readonly property color primaryText:  _c("onPrimary",        "#282b60")   // text on a primary fill
    readonly property color accent:       _c("tertiary",         "#f4b2e2")
    readonly property color border:       _c("outlineVariant",   "#46464f")

    FileView {
        path: root.schemePath
        watchChanges: true
        onLoaded: {
            try {
                const parsed = JSON.parse(text()).colours;
                // A valid file with no "colours" key must count as not loaded.
                root._colours = (parsed && typeof parsed === "object") ? parsed : null;
            } catch (e) {
                root._colours = null;   // malformed: fall back rather than crash
            }
        }
        onLoadFailed: root._colours = null
        onFileChanged: reload()
    }
}
