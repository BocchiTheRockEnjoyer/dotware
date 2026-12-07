import QtQuick
import org.kde.plasma.private.mpris as Mpris

// Whether something is playing (any player), for the dunes
Item {
    Mpris.Mpris2Model { id: mpris }
    readonly property bool playing: (mpris.currentPlayer?.playbackStatus ?? 0) === Mpris.PlaybackStatus.Playing
}
