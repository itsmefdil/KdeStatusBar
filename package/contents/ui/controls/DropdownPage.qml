import QtQuick
import QtQuick.Layouts
import "../theme"

// Base of every extra's dropdown: fixed width, content in a column, Esc closes.
// Children go straight into the column.
FocusScope {
    id: page

    property var popup: null                       // MenuPopup, set when pushed
    default property alias content: column.data

    implicitWidth: Tokens.dropdownWidth
    implicitHeight: column.implicitHeight + 2 * Tokens.dropdownPadding

    Keys.onEscapePressed: if (popup) popup.close()

    // Run an action that opens another window (System Settings …): close first.
    function closeAnd(action) {
        if (popup)
            popup.close();
        action();
    }

    ColumnLayout {
        id: column
        x: Tokens.dropdownPadding
        y: Tokens.dropdownPadding
        width: page.width - 2 * Tokens.dropdownPadding
        spacing: 0
    }
}
