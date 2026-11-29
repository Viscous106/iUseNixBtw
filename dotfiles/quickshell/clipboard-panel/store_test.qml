// Store against stub helpers: one that lists two entries and logs actions, one empty, one printing junk.
// The action log is checked by run-qml-tests.sh after this exits.
import QtQuick
import Quickshell

ShellRoot {
    property int fails: 0
    function check(label, expected, actual) {
        if (String(expected) === String(actual)) console.log("  ok: " + label);
        else { console.log("  FAIL: " + label + " expected=" + expected + " actual=" + actual); fails++; }
    }
    Store { id: ok;    script: Quickshell.env("CP_TEST_STUB") }
    Store { id: empty; script: Quickshell.env("CP_TEST_EMPTY") }
    Store { id: junk;  script: Quickshell.env("CP_TEST_JUNK") }

    property int step: 0
    property bool idleFired: false
    property bool immediateFired: false
    Timer {
        running: true; repeat: true; interval: 500
        // A throw would skip the rest of a step and a later step could still print ALL PASS.
        onTriggered: {
            try { runStep(); } catch (e) { console.log("  FAIL: exception: " + e); fails++; }
        }
    }

    function runStep() {
        {
            step++;
            if (step === 1) {
                check("ok: two entries",      2,   ok.entries.length);
                check("ok: first id",         "p:a", ok.entries[0].id);
                check("ok: not loading",      false, ok.loading);
                check("ok: idle",             false, ok.busy);
                check("empty: no entries",    0,   empty.entries.length);
                check("empty: not loading",   false, empty.loading);
                check("junk: no entries",     0,   junk.entries.length);
                check("junk: not loading",    false, junk.loading);
                // Filter: case-insensitive, every word must match; images match "image", pins match "pinned".
                const ids = q => { ok.query = q; return ok.visibleEntries.map(e => e.id).join(","); };
                check("no query shows everything", "p:a,2", ids(""));
                check("text match",                "p:a",   ids("X"));
                check("image kind matches 'image'", "2",    ids("IMAGE"));
                check("pins match 'pinned'",       "p:a",   ids("pinned"));
                check("words are ANDed",           "",      ids("x image"));
                check("no match",                  "",      ids("zzz"));
                check("whitespace-only query shows everything", "p:a,2", ids("   "));
                ok.query = "";
                ok.whenIdle(() => immediateFired = true);
                check("whenIdle runs at once when idle", true, immediateFired);
            } else if (step === 2) {
                ok.reload(); ok.reload();
            } else if (step === 3) {
                ok.pin("2");
                ok.whenIdle(() => idleFired = true);
                check("busy while an action runs", true,  ok.busy);
                check("whenIdle waits",            false, idleFired);
            } else if (step === 4) {
                check("whenIdle fires after the reload", true,  idleFired);
                check("idle again",                      false, ok.busy);
                ok.unpin("p:a"); ok.remove("2"); ok.clearAll();
            } else if (step === 5) {
                console.log(fails === 0 ? "ALL PASS" : "FAILURES=" + fails);
                Qt.exit(fails === 0 ? 0 : 1);
            }
        }
    }
}
