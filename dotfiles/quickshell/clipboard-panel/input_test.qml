// What each keypress means in normal mode and in search mode (Input.qml), headless.
import QtQuick
import Quickshell

ShellRoot {
    property int fails: 0
    function check(label, expected, actual) {
        if (String(expected) === String(actual)) console.log("  ok: " + label);
        else { console.log("  FAIL: " + label + " expected=" + expected + " actual=" + actual); fails++; }
    }

    Input { id: input }

    Timer {
        running: true; interval: 300
        onTriggered: {
            try {
                const N = false, S = true, none = Qt.NoModifier;
                const r = (searching, key, text, mods) => input.resolve(searching, key, text, mods === undefined ? none : mods);

                check("normal: Esc closes",           "close",      r(N, Qt.Key_Escape, ""));
                check("normal: Return chooses",       "choose",     r(N, Qt.Key_Return, "\r"));
                check("normal: Enter chooses",        "choose",     r(N, Qt.Key_Enter, "\r"));
                check("normal: Down moves down",      "down",       r(N, Qt.Key_Down, ""));
                check("normal: j moves down",         "down",       r(N, Qt.Key_J, "j"));
                check("normal: Up moves up",          "up",         r(N, Qt.Key_Up, ""));
                check("normal: k moves up",           "up",         r(N, Qt.Key_K, "k"));
                check("normal: p pins",               "pin",        r(N, Qt.Key_P, "p"));
                check("normal: Delete removes",       "remove",     r(N, Qt.Key_Delete, ""));
                check("normal: x removes",            "remove",     r(N, Qt.Key_X, "x"));
                check("normal: s starts search",      "search",     r(N, Qt.Key_S, "s"));
                check("normal: other keys ignored",   "",           r(N, Qt.Key_Q, "q"));

                check("search: Esc leaves search",    "exitSearch", r(S, Qt.Key_Escape, ""));
                check("search: Return chooses",       "choose",     r(S, Qt.Key_Return, "\r"));
                check("search: Down moves down",      "down",       r(S, Qt.Key_Down, ""));
                check("search: Up moves up",          "up",         r(S, Qt.Key_Up, ""));
                check("search: Backspace deletes",    "backspace",  r(S, Qt.Key_Backspace, "\b"));
                check("search: j is typed",           "type",       r(S, Qt.Key_J, "j"));
                check("search: p is typed",           "type",       r(S, Qt.Key_P, "p"));
                check("search: x is typed",           "type",       r(S, Qt.Key_X, "x"));
                check("search: s is typed",           "type",       r(S, Qt.Key_S, "s"));
                check("search: capitals are typed",   "type",       r(S, Qt.Key_J, "J", Qt.ShiftModifier));
                check("search: space is typed",       "type",       r(S, Qt.Key_Space, " "));
                check("search: Delete does nothing",  "",           r(S, Qt.Key_Delete, ""));
                check("search: Ctrl chords ignored",  "",           r(S, Qt.Key_A, "\u0001", Qt.ControlModifier));
                check("search: Alt chords ignored",   "",           r(S, Qt.Key_X, "x", Qt.AltModifier));
                check("search: DEL char ignored",     "",           r(S, Qt.Key_unknown, "\u007f"));
                check("search: bare Shift ignored",   "",           r(S, Qt.Key_Shift, ""));
            } catch (e) {
                console.log("  FAIL: exception: " + e);
                fails++;
            }
            console.log(fails === 0 ? "ALL PASS" : "FAILURES=" + fails);
            Qt.exit(fails === 0 ? 0 : 1);
        }
    }
}
