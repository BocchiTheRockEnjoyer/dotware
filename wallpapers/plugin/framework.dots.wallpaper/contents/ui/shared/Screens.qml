pragma Singleton
import QtQuick

// What the wallpapers on all the screens share (they live in one Plasma, so there's one of this): which of them may
// make sound, and word of a screen being plugged in
QtObject {
    id: shared
    property var all: []
    function add(w) { all = all.concat([w]) }
    function remove(w) { all = all.filter(o => o !== w) }
    readonly property var sounds: all.reduce((best, w) => w.wantsSound && (!best || w.soundRank < best.soundRank) ? w : best, null)
    signal plugged()
    readonly property int count: Qt.application.screens.length
    onCountChanged: plugged()
}
