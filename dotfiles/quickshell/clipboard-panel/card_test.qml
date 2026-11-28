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

    Card { id: text;   theme: t; entry: ({ id: "1", kind: "text",  pinned: true,  text: "hello", thumb: "" }) }
    Card { id: image;  theme: t; entry: ({ id: "2", kind: "image", pinned: false, text: "[[ binary data 12 KiB png 800x600 ]]", thumb: "/nonexistent.png" }) }
    Card { id: pinnedImage; theme: t; entry: ({ id: "p:4", kind: "image", pinned: true, text: "Image", thumb: "/nonexistent.png" }) }
    Card { id: broken; theme: t; entry: ({ id: "3", kind: "image", pinned: false, text: "[[ binary ]]", thumb: "" }) }

    Timer {
        running: true; interval: 300
        onTriggered: {
            check("text card is not an image",    false, text.isImage);
            check("text card is short",           56,    text.height);
            check("snippet is plain text",        Text.PlainText, text.snippetFormat);
            check("image card shows thumbnail",   true,  image.isImage);
            check("image card is tall",           88,    image.height);
            check("title of a text card",         "hello", text.title);
            check("title of an image card",       "Image", image.title);
            check("text subtitle",                "Text · Pinned", text.subtitle);
            check("image subtitle from preview",  "PNG · 800x600 · 12 KiB", image.subtitle);
            check("pinned image subtitle",        "Pinned", pinnedImage.subtitle);
            check("image without thumb is text",  false, broken.isImage);

            console.log(fails === 0 ? "ALL PASS" : "FAILURES=" + fails);
            Qt.exit(fails === 0 ? 0 : 1);
        }
    }
}
