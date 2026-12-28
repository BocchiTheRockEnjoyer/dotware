import QtQuick
import org.kde.plasma.plasma5support as P5Support

// Same loudness: how much louder or quieter one video's sound is played, from "framework-dots-settings loudness", which
// measures a file once. Asked for when it's first to be heard; until the answer it plays as it is. One of these per video
// player, so a gain never reaches another video.
Item {
    id: loud
    property string file: ""             // as a link
    property bool wanted: false
    property var got: null               // { gain: dB, peak: dBTP }, or {} when it couldn't be measured
    readonly property string path: file.indexOf("file:") === 0 ? decodeURIComponent(file.replace(/^file:\/\//, "")) : file
    readonly property string ask: "\"$HOME/.local/bin/framework-dots-settings\" loudness '" + path.replace(/'/g, "'\\''") + "'"
    onPathChanged: got = null
    P5Support.DataSource {
        engine: "executable"
        connectedSources: loud.wanted && loud.got === null && loud.path !== "" ? [loud.ask] : []
        onNewData: (cmd, data) => {
            if (cmd !== loud.ask) return
            var r = {}
            try { r = JSON.parse(data.stdout) } catch (e) {}
            loud.got = r
        }
    }
}
