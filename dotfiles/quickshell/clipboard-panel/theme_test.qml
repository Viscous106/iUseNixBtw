// At the config root, not tests/: Quickshell resolves components relative to the dir it is pointed at.
import QtQuick
import Quickshell

ShellRoot {
    property int fails: 0
    function check(label, expected, actual) {
        if (String(expected) === String(actual)) console.log("  ok: " + label);
        else { console.log("  FAIL: " + label + " expected=" + expected + " actual=" + actual); fails++; }
    }

    Theme { id: good;    schemePath: Quickshell.env("CP_TEST_SCHEME") }
    Theme { id: bad;     schemePath: "/nonexistent/scheme.json" }
    Theme { id: noKey;   schemePath: Quickshell.env("CP_TEST_NOKEY") }
    Theme { id: partial; schemePath: Quickshell.env("CP_TEST_PARTIAL") }

    Timer {
        running: true; interval: 400
        onTriggered: {
            check("good: primary",           "#c2c1ff", String(good.primary));
            check("good: background",        "#131317", String(good.background));
            check("good: foreground",        "#e5e1e7", String(good.foreground));
            check("bad: foreground fallback","#e5e1e7", String(bad.foreground));
            check("good: loaded",            "true",    String(good.loaded));
            check("bad: fallback background","#131317", String(bad.background));
            check("bad: not loaded",         "false",   String(bad.loaded));
            check("noKey: not loaded",       "false",   String(noKey.loaded));
            check("noKey: primary fallback", "#c2c1ff", String(noKey.primary));
            check("partial: loaded",         "true",    String(partial.loaded));
            check("partial: bg from file",   "#010203", String(partial.background));
            check("partial: primary fallback","#c2c1ff", String(partial.primary));

            console.log(fails === 0 ? "ALL PASS" : "FAILURES=" + fails);
            Qt.exit(fails === 0 ? 0 : 1);
        }
    }
}
