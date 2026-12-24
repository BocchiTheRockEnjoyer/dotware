import QtQuick
import QtQuick.Window

// Samples the album cover into a grid of dot colours: drawn into this hidden canvas, cropped to fill it, and averaged
// over block x block pixels per dot. Shared by Media Board and Now Playing (the master is dotmedia's;
// sources/check-copies.sh keeps the copies matched).
Canvas {
    id: probe
    property Image image               // the cover, loaded but not shown
    property string art                // its source, so a cover is only read once
    property int cols: 1
    property int rows: 1
    property int block: 2
    property var px: []                // [r, g, b] (0..255) per dot, row by row
    property string done: ""           // the cover px was read from
    signal sampled()

    width: cols * block; height: rows * block; opacity: 0.01
    renderTarget: Canvas.Image
    function fetch() { if (available && image && image.status === Image.Ready) requestPaint() }
    // Try again if the cover file wasn't ready yet, or a repaint got lost
    Timer {
        interval: 1000; repeat: true; running: probe.art !== "" && probe.done !== probe.art
        property int tries: 0
        property string last: ""
        onTriggered: {
            if (last !== probe.art) { last = probe.art; tries = 0 }
            if (++tries > 20) return
            if (probe.image.status === Image.Error) { probe.image.source = ""; probe.image.source = Qt.binding(() => probe.art) }
            else probe.fetch()
        }
    }
    onAvailableChanged: fetch()
    onPaint: {
        if (art === "" || !image || image.status !== Image.Ready) return
        var c = getContext("2d"), W = cols * block, H = rows * block, w = image.implicitWidth, h = image.implicitHeight, n = block * block
        // getImageData counts physical pixels on scaled screens, and Screen.devicePixelRatio is wrong at 125% or 150% (it says
        // 2): paint a quarter of the width and measure how many pixels it covers
        c.reset(); c.fillStyle = "#ffffff"; c.fillRect(0, 0, W / 4, H)
        for (var m = c.getImageData(0, 4, W, 1).data, solid = 0, a = 3; a < m.length; a += 4) solid += m[a] / 255
        if (solid === 0) return                      // nothing drawn yet
        var q = W / 4 / solid
        var k = Math.max(W * q / w, H * q / h)
        c.reset(); c.drawImage(image, (W * q - w * k) / 2, (H * q - h * k) / 2, w * k, h * k)
        var d = c.getImageData(0, 0, W, H).data, o = []
        for (var y = 0; y < rows; y++) for (var x = 0; x < cols; x++) {
            var t = [0, 0, 0]
            for (var j = 0; j < block; j++) for (var i = 0; i < block; i++) { var z = ((y * block + j) * W + x * block + i) * 4; t[0] += d[z]; t[1] += d[z + 1]; t[2] += d[z + 2] }
            o.push([t[0] / n, t[1] / n, t[2] / n])
        }
        if (d[(Math.floor(H / 2) * W + Math.floor(W / 2)) * 4 + 3] === 0) return      // nothing drawn yet
        px = o; done = art; sampled()
    }
}
