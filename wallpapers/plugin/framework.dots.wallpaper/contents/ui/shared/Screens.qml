pragma Singleton
import QtQuick

// What the wallpapers on all the screens share (they live in one Plasma, so there's one of this): which of them may
// make sound, word of a screen being plugged in, and the effect of a surprise change
QtObject {
    id: shared
    property var all: []
    function add(w) { all = all.concat([w]) }
    function remove(w) { all = all.filter(o => o !== w) }
    readonly property var sounds: all.reduce((best, w) => w.wantsSound && (!best || w.soundRank < best.soundRank) ? w : best, null)
    signal plugged()
    // one effect for all the screens that change together, and never the same one twice running
    property int effect: -1
    property real effectAt: 0
    function surprise() {
        if (Math.abs(Date.now() - effectAt) > 300) effect = effect < 0 ? Math.floor(Math.random() * 4) : (effect + 1 + Math.floor(Math.random() * 3)) % 4
        effectAt = Date.now()
        return effect
    }
    // and one charging animation, never the same one twice running
    readonly property var charges: ["number", "quiet", "counter", "plant", "chest", "pump"]
    property int charge: -1
    property real chargeAt: 0
    function surpriseCharge() {
        var n = charges.length
        if (Math.abs(Date.now() - chargeAt) > 2000) charge = charge < 0 ? Math.floor(Math.random() * n) : (charge + 1 + Math.floor(Math.random() * (n - 1))) % n
        chargeAt = Date.now()
        return charges[charge]
    }
    readonly property int count: Qt.application.screens.length
    onCountChanged: plugged()
}
