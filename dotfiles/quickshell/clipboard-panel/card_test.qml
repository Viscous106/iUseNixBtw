// Card geometry and the image/text decision, headless (Card needs no window).
import QtQuick
import Quickshell

ShellRoot {
    property int fails: 0
    function check(label, expected, actual) {
        if (String(expected) === String(actual)) console.log("  ok: " + label);
        else { console.log("  FAIL: " + label + " expected=" + expected + " actual=" + actual); fails++; }
    }

    Theme { id: t; schemePath: "/nonexistent/scheme.json" }

    Card { id: text;   theme: t; entry: ({ id: "1", kind: "text",  pinned: false, text: "hello", thumb: "" }) }
    Card { id: image;  theme: t; entry: ({ id: "2", kind: "image", pinned: true,  text: "i", thumb: "/nonexistent.png" }) }
    Card { id: broken; theme: t; entry: ({ id: "3", kind: "image", pinned: false, text: "[[ binary ]]", thumb: "" }) }

    Timer {
        running: true; interval: 300
        onTriggered: {
            check("text card is not an image",    false, text.isImage);
            check("text card is short",           64,    text.height);
            check("snippet is plain text",        Text.PlainText, text.snippetFormat);
            check("image card shows thumbnail",   true,  image.isImage);
            check("image card is tall",           120,   image.height);
            check("image without thumb is text",  false, broken.isImage);

            console.log(fails === 0 ? "ALL PASS" : "FAILURES=" + fails);
            Qt.exit(fails === 0 ? 0 : 1);
        }
    }
}
