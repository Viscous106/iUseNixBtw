// Clipboard entries and the actions on them; every data operation goes through clipboard.sh.
import QtQuick
import Quickshell
import Quickshell.Io

Item {
    id: root

    property string script: Quickshell.env("CP_SCRIPT") || Quickshell.env("HOME") + "/.config/quickshell/clipboard-panel/clipboard.sh"

    // Same shape as `clipboard.sh list`: {id, kind, pinned, text, thumb}.
    property var entries: []
    // Search: every word must appear in the entry's text (images also match "image", pins "pinned").
    property string query: ""
    readonly property var visibleEntries: {
        const words = query.toLowerCase().split(/\s+/).filter(w => w !== "");
        if (words.length === 0) return entries;
        return entries.filter(e => {
            const hay = ((e.kind === "image" ? "image " : "") + (e.pinned ? "pinned " : "") + e.text).toLowerCase();
            return words.every(w => hay.indexOf(w) >= 0);
        });
    }

    readonly property bool loading: _listBusy

    // True from an action starting until its reload has landed; quitting earlier would kill the child.
    readonly property bool busy: _actBusy || _listBusy

    // Actions run one at a time: a second command on a running Process would be queued with no ordering guarantee.
    property var _queue: []
    property bool _actBusy: false
    property bool _listBusy: false
    property bool _reloadAgain: false
    property var _waiters: []

    function whenIdle(fn) {
        if (busy) _waiters = _waiters.concat([fn]);
        else fn();
    }

    onBusyChanged: {
        if (busy) return;
        const w = _waiters;
        _waiters = [];
        w.forEach(f => f());
    }

    function reload() {
        if (_listBusy) { _reloadAgain = true; return; }
        _listBusy = true;
        list.command = [script, "list"];
        list.running = true;
    }

    function pin(id)    { _act(["pin", id]); }
    function unpin(id)  { _act(["unpin", id]); }
    function remove(id) { _act(["delete", id]); }
    function clearAll() { _act(["clear"]); }

    // Detached so the paste outlives the panel closing.
    function select(id) { Quickshell.execDetached([script, "select", id]); }

    function _act(args) {
        _queue = _queue.concat([args]);
        _next();
    }

    function _next() {
        if (act.running || _queue.length === 0) return;
        _actBusy = true;
        const q = _queue.slice();
        act.command = [script].concat(q.shift());
        _queue = q;
        act.running = true;
    }

    Component.onCompleted: reload()

    Process {
        id: list
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const parsed = JSON.parse(text);
                    root.entries = Array.isArray(parsed) ? parsed : [];
                } catch (e) {
                    root.entries = [];
                }
            }
        }
        onExited: {
            if (root._reloadAgain) {
                root._reloadAgain = false;
                list.running = true;
            } else {
                root._listBusy = false;
            }
        }
    }

    Process {
        id: act
        onExited: {
            if (root._queue.length > 0) {
                root._next();
            } else {
                root.reload();
                root._actBusy = false;
            }
        }
    }
}
