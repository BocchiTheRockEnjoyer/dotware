import QtQuick
import QtCore
import org.kde.plasma.plasma5support as P5Support

// Cover art for the player. Pictures on the web are fetched with curl into a cache first, because Qt's own HTTPS
// downloads can hang (Qt 6.12 with OpenSSL 4 and HTTP/2). Other addresses (files on this computer) are used as they are.
// The cache is ~/.cache/framework-dots/art; pictures not shown for 30 days are removed. Two widgets can ask for the same
// picture at once, so each writes to a file of its own first.
Item {
    id: ac
    property string url: ""
    property string source: ""          // what to show: a local file, or "" while it's being fetched
    readonly property string dir: String(StandardPaths.writableLocation(StandardPaths.GenericCacheLocation)).replace(/^file:\/\//, "") + "/framework-dots/art"
    function q(s) { return "'" + String(s).replace(/'/g, "'\\''") + "'" }
    onUrlChanged: resolve()
    Component.onCompleted: resolve()
    function resolve() {
        if (!/^https?:/i.test(url)) { source = url; return }
        source = ""
        var key = Qt.md5(url), f = dir + "/" + key
        runner.wanted[key] = url
        // (the address comes from whatever is playing, a website too: -g, or curl would fetch every one of "[1-9999].jpg")
        runner.connectSource("mkdir -p " + q(dir) + " && { [ -s " + q(f) + " ] || { curl -gsfL --proto =http,https --max-filesize 20000000 --max-time 15 -o " + q(f + ".part") + "$$ " + q(url) + " && mv " + q(f + ".part") + "$$ " + q(f) + "; }; }; rm -f " + q(f + ".part") + "$$"
            + "; touch -c " + q(f) + " 2>/dev/null; find " + q(dir) + " -type f -mtime +30 -delete 2>/dev/null; [ -s " + q(f) + " ] # " + key)
    }
    P5Support.DataSource {
        id: runner
        engine: "executable"
        property var wanted: ({})
        onNewData: function (cmd, data) {
            disconnectSource(cmd)
            var key = cmd.split("# ").pop(), u = wanted[key]; delete wanted[key]
            if (u === ac.url && data["exit code"] === 0) ac.source = "file://" + encodeURI(ac.dir + "/" + key)
        }
    }
}
