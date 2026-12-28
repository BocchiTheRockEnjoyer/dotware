import QtQuick
import org.kde.plasma.private.volume as Volume

// Whether any other program's sound is going to the speakers (recording, such as Dotware's own sound taps, isn't listed)
Item {
    id: st
    property bool heard: false
    function look() {
        for (var i = 0; i < each.count; i++) if (each.objectAt(i) && each.objectAt(i).counts) { heard = true; return }
        heard = false
    }
    // not: paused or muted ones, notification sounds, this wallpaper's own (and anything else of Plasma's), or the streams
    // of EasyEffects, loopbacks and filters, which are always there and only pass on what others play
    function isOther(s) {
        if (!s || s.corked || s.muted || s.volume === 0 || s.virtualStream) return false
        var own = s.properties || {}, app = s.client ? s.client.properties : {}
        function of(key) { return String(own[key] || app[key] || "") }
        if (of("media.role") === "event" || own["node.link-group"] || of("node.virtual") === "true") return false
        if (of("application.id") === "com.github.wwmm.easyeffects" || of("node.name").indexOf("ee_") === 0) return false
        // (a web page's sound comes from QtWebEngineProcess, in Plasma's name)
        var ours = ["plasmashell", "kscreenlocker_greet"]
        return ours.indexOf(of("application.process.binary")) < 0 && ours.indexOf(of("application.name")) < 0
    }
    Instantiator {
        id: each
        model: Volume.SinkInputModel {}
        delegate: QtObject {
            required property var model
            readonly property bool counts: st.isOther(model.PulseObject)
            onCountsChanged: Qt.callLater(st.look)
        }
        onObjectAdded: Qt.callLater(st.look)
        onObjectRemoved: Qt.callLater(st.look)
    }
}
