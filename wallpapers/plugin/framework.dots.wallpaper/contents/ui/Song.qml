import QtQuick
import org.kde.plasma.private.mpris as Mpris
import org.kde.plasma.plasma5support as P5Support

// The song playing (any player), for the web pages and scenes that show it: ../code/page.js hands it on.
Item {
    id: song
    Mpris.Mpris2Model { id: mpris }
    readonly property var player: mpris.currentPlayer
    readonly property int state: { var s = player?.playbackStatus ?? 0; return s === Mpris.PlaybackStatus.Playing ? 1 : s === Mpris.PlaybackStatus.Paused ? 2 : 0 }     // as Wallpaper Engine counts them
    readonly property var now: state === 0 ? { state: 0 }
        : { state: state, title: String(player.track ?? ""), artist: String(player.artist ?? ""), album: String(player.album ?? ""), duration: Math.round((player.length ?? 0) / 1e6), position: Math.round((player.position ?? 0) / 1e6) }
    property string cover: ""            // the picture itself, as a data: address
    property bool shown: true            // while the page is paused there's no need to ask where the song is
    signal changed()
    onNowChanged: soon.restart()
    onCoverChanged: soon.restart()
    Timer { id: soon; interval: 150; onTriggered: song.changed() }      // players change these one after another
    Timer { interval: 10000; repeat: true; triggeredOnStart: true; running: song.state === 1 && song.shown; onTriggered: song.player.updatePosition() }

    ArtCache { id: art; url: song.state === 0 ? "" : String(song.player?.artUrl ?? "") }
    readonly property string file: /^(file:\/\/)?\//.test(art.source) ? decodeURIComponent(art.source.replace(/^file:\/\//, "")) : ""
    readonly property string read: file === "" ? "" : "head -c 4000000 '" + file.replace(/'/g, "'\\''") + "' | base64 -w0 # " + Qt.md5(String(player?.track ?? ""))       // (some players use one file for every cover)
    onReadChanged: if (read === "") cover = /^data:image\/(png|jpe?g|webp|gif);base64,[A-Za-z0-9+\/=]+$/.test(art.source) && art.source.length < 6000000 ? art.source : ""; else reader.connectSource(read)
    P5Support.DataSource {
        id: reader
        engine: "executable"
        onNewData: (cmd, data) => {
            disconnectSource(cmd)
            if (cmd !== song.read) return
            // only a real picture (JPEG, PNG, WebP or GIF): a player could name any file
            var kind = /^\/9j\//.test(data.stdout) ? "jpeg" : /^iVBORw0KGgo/.test(data.stdout) ? "png" : /^UklGR/.test(data.stdout) ? "webp" : /^R0lGOD/.test(data.stdout) ? "gif" : ""
            song.cover = kind === "" ? "" : "data:image/" + kind + ";base64," + data.stdout.trim()
        }
    }
}
