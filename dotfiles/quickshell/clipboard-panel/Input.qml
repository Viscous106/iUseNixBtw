// Maps a keypress to an action name. In search mode letters are text, so only navigation keys act.
import QtQuick

QtObject {
    function resolve(searching, key, text, modifiers) {
        const enter = key === Qt.Key_Return || key === Qt.Key_Enter;

        if (searching) {
            if (key === Qt.Key_Escape) return "exitSearch";
            if (enter) return "choose";
            if (key === Qt.Key_Down) return "down";
            if (key === Qt.Key_Up) return "up";
            if (key === Qt.Key_Backspace) return "backspace";
            // Printable only: DEL (0x7f) or a Ctrl chord would append an invisible character.
            if (text.length === 1 && text.charCodeAt(0) >= 0x20 && text.charCodeAt(0) !== 0x7f
                    && !(modifiers & (Qt.ControlModifier | Qt.AltModifier)))
                return "type";
            return "";
        }

        if (key === Qt.Key_Escape) return "close";
        if (enter) return "choose";
        if (key === Qt.Key_Down || key === Qt.Key_J) return "down";
        if (key === Qt.Key_Up || key === Qt.Key_K) return "up";
        if (key === Qt.Key_P) return "pin";
        if (key === Qt.Key_Delete || key === Qt.Key_X) return "remove";
        if (key === Qt.Key_S) return "search";
        return "";
    }
}
