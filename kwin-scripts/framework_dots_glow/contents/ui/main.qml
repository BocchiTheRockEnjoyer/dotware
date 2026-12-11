import QtQuick

// KWin keeps a script's QML compiled for the whole session, so an updated glow would only show after logging out.
// This file never changes: it loads the real glow (Glow.qml) under a new address each time the script starts, so
// reloading the script (as the installer does) always runs the newest code.
Item {
    Loader { source: Qt.resolvedUrl("Glow.qml") + "?v=" + Date.now() }
}
