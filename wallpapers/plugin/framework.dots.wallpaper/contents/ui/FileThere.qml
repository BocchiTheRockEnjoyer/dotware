import QtQuick
import org.kde.plasma.plasma5support as P5Support

// Whether the video, page or scene showing is still there (and not empty). A playing video goes on from a deleted file,
// and nothing else says when one comes back.
Item {
    id: there
    property string file: ""
    property bool gone: false
    signal back()
    readonly property string path: file.indexOf("file:") === 0 ? decodeURIComponent(file.replace(/^file:\/\//, "")) : file
    readonly property string look: "test -s '" + path.replace(/'/g, "'\\''") + "'"
    onPathChanged: gone = false
    P5Support.DataSource {
        engine: "executable"; interval: there.gone ? 10000 : 30000
        connectedSources: there.path === "" ? [] : [there.look]
        onNewData: (cmd, data) => {
            if (cmd !== there.look) return
            var now = data["exit code"] !== 0, was = there.gone
            there.gone = now
            if (was && !now) there.back()
        }
    }
}
