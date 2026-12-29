// Where the desktop widgets go. layout.js uses this for the desktop and Install.qml for its picture, so they always agree.
var SIZES = { clock: [416, 208], music: [464, 208], weather: [416, 208], calendar: [481, 338], notes: [416, 270],
              system: [481, 351], countdown: [416, 221], phone: [416, 221] }
// Columns from the edges inwards (left, right, left, right), smaller when they'd run into each other. names, in this order,
// on a screen of w by h: { name: [x, y, width, height] }. icons: there are some on the desktop, so the boards start under their first row
function place(names, w, h, icons) {
    var edge = 64, top = icons ? 176 : edge, bottom = h - 96, scales = [1, 0.85, 0.72, 0.6, 0.5], at = {}
    for (var s = 0; s < scales.length; s++) {
        var k = scales[s], gap = Math.round(32 * k), cols = [], room = 0
        names.forEach(function (n) {
            var W = Math.round(SIZES[n][0] * k), H = Math.round(SIZES[n][1] * k)
            var c = cols.filter(function (c) { return c.y + H <= bottom })[0]
            if (!c) { c = { y: top, w: 0, has: [] }; cols.push(c) }
            c.has.push([n, c.y, W, H]); c.y += H + gap; c.w = Math.max(c.w, W)
        })
        cols.forEach(function (c) { room += c.w + gap })
        if (room - gap > w - 2 * edge && s < scales.length - 1) continue
        var left = edge, right = w - edge
        cols.forEach(function (c, i) {
            if (i % 2) right -= c.w
            c.has.forEach(function (b) { at[b[0]] = [i % 2 ? right + c.w - b[2] : left, b[1], b[2], b[3]] })
            if (i % 2) right -= gap; else left += c.w + gap
        })
        return at
    }
}
