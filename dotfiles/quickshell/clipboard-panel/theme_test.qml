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
            check("good: surfaceHigher",     "#070809", String(good.surfaceHigher));
            check("good: surfaceHighest",    "#0a0b0c", String(good.surfaceHighest));
            check("good: foregroundMuted",   "#0d0e0f", String(good.foregroundMuted));
            check("good: primaryText",       "#010203", String(good.primaryText));
            check("good: accent",            "#040506", String(good.accent));
            check("good: border",            "#101112", String(good.border));
            check("bad: surfaceHigher",      "#2a292e", String(bad.surfaceHigher));
            check("bad: surfaceHighest",     "#353438", String(bad.surfaceHighest));
            check("bad: foregroundMuted",    "#c7c5d1", String(bad.foregroundMuted));
            check("bad: primaryText",        "#282b60", String(bad.primaryText));
            check("bad: accent",             "#f4b2e2", String(bad.accent));
            check("bad: border",             "#46464f", String(bad.border));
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
