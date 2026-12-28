import QtQuick
import org.kde.plasma.private.mpris as Mpris

// Streams.qml's stand-in: whether any media player here is playing (not a phone's, through KDE Connect)
Item {
    id: pl
    property bool heard: false
    function look() {
        for (var i = 0; i < each.count; i++) if (each.objectAt(i) && each.objectAt(i).counts) { heard = true; return }
        heard = false
    }
    Instantiator {
        id: each
        model: Mpris.Mpris2Model {}
        delegate: QtObject {
            required property var model
            readonly property var player: model.container
            readonly property bool counts: !model.isMultiplexer && !!player && player.playbackStatus === Mpris.PlaybackStatus.Playing
                // nor a web page wallpaper's, which the browser engine lists under Plasma's name
                && String(player.desktopEntry).indexOf("kdeconnect") < 0 && player.identity !== "plasmashell"
            onCountsChanged: Qt.callLater(pl.look)
        }
        onObjectAdded: Qt.callLater(pl.look)
        onObjectRemoved: Qt.callLater(pl.look)
    }
}
