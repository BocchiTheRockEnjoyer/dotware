.pragma library
// Draws the little battery guy for guy.frag: every picture of his two animations, one cell of his to a pixel. guy.py runs this and
// writes guy.png; guy.frag says what its colours mean. x runs right and y down from between his feet, or from under the chest's middle.
// Light is counted as 1 for the accent and 2 for the brightest; 0 is the dark line round everything.
var floor = Math.floor, round = Math.round, min = Math.min, max = Math.max, abs = Math.abs, sin = Math.sin, cos = Math.cos, PI = Math.PI
function clamp(x) { return min(1, max(0, x)) }
function smooth(a, b, x) { x = clamp((x - a) / (b - a)); return x * x * (3 - 2 * x) }

var W, H, X0, Y0, picture        // one frame, and where its 0, 0 is
function start(w, h, x, y) { W = w; H = h; X0 = x; Y0 = y; picture = []; for (var i = 0; i < w * h; i++) picture.push(null) }
function cell(x, y, v, lit, part) { x += X0; y += Y0; if (x >= 0 && y >= 0 && x < W && y < H) picture[y * W + x] = [v, lit === undefined ? v : lit, part === undefined ? 255 : part] }
function dab(x, y, w, h, v) { x = round(x); y = round(y); for (var j = 0; j < h; j++) for (var i = 0; i < w; i++) cell(x + i, y + j, v) }      // without an outline
function piece(list, dx, dy) {       // with a dark line round it, so that each part stands out from what's behind
    dx = dx || 0; dy = dy || 0
    list.forEach(c => [[1, 0], [-1, 0], [0, 1], [0, -1]].forEach(o => cell(c[0] + dx + o[0], c[1] + dy + o[1], 0)))
    list.forEach(c => cell(c[0] + dx, c[1] + dy, c[2], c[3], c[4]))
}
function block(x, y, w, h, v) { var l = []; for (var j = 0; j < h; j++) for (var i = 0; i < w; i++) l.push([round(x) + i, round(y) + j, typeof v === "function" ? v(i, j) : v]); return l }
var TONES = { "k": 0, "1": 0.5, "2": 0.8, "3": 1.05, "4": 1.45, "5": 2 }
function drawn(rows, x, y) { var l = []; rows.forEach((r, j) => r.split("").forEach((c, i) => { if (c !== " ") l.push([round(x) + i, round(y) + j, TONES[c]]) })); return l }

// The guy. squash: below 0 flat, above 0 stretched; up: cells off the ground; hands, feet: where; look: which way; eye: 4 open, 2 narrowed, 1 shut
function guy(o, dx) {
    var q = o.squash || 0, w = q < 0 ? 16 : q > 1 ? 12 : 14, rows = 8 + q, up = o.up || 0, lean = o.lean || 0, left = -w / 2 + lean, top = -(13 + rows) - up
    function hand(p) { piece(block(p[0], p[1] - up, 3, 3, (i, j) => i + j < 2 ? 2 : 1.2), dx) }
    ;[-5, 1].forEach(x => piece(block(x, -2 - max(0, up - 1), 4, 2, (i, j) => j ? 0.9 : 1.3), dx))
    piece(block(-3 + lean, top - 2, 6, 2, i => i < 2 ? 2 : i < 4 ? 1.3 : 0.7), dx)
    var l = [], h = 10 + rows
    for (var j = 0; j < h; j++) for (var i = 0; i < w; i++) {
        var side = min(i, w - 1 - i); if (side + min(j, h - 1 - j) < 2 && (j < 2 || side + h - 1 - j < 1)) continue
        var u = (i + 0.5) / w, c = [left + i, top + j]
        if (j < 9) c.push(j === 0 ? 1.9 : u < 0.1 ? 1.3 : u < 0.3 ? 2 : u < 0.72 ? 1.5 : u < 0.88 ? 1.15 : 0.85)
        else if (j === 9) c.push(0)
        else {       // the battery
            var z = u < 0.1 ? 1 : u < 0.3 ? 2 : u < 0.72 ? 1 : u < 0.88 ? 0.72 : 0.5
            c.push((i < 1 || i > w - 2 || j === h - 1 ? 0.62 : 0.3) * z, o.flash ? 1.9 : z === 2 ? 1.45 : z, max(1, round((h - j - 0.5) / rows * 250)))
        }
        l.push(c)
    }
    piece(l, dx)
    var eye = o.eye || 4, look = o.look === undefined ? 2 : o.look
    ;[3, 8].forEach(a => { for (var j = 0; j < eye; j++) for (var i = 0; i < 2; i++) cell(-7 + a + look + i + lean + (dx || 0), top + 6 - eye + j, 0) })
    if (o.item) piece(o.item, dx)
    hand((o.hands || [[-11, -8]])[0]); hand((o.hands || [0, [8, -8]])[1])
}
function idle(T) { var q = floor(T * 8) % 6; return { squash: [0, 0, -1, -1, 0, 1][q], hands: [[-11, [-8, -8, -7, -6, -7, -8][q]], [8, [-8, -7, -6, -7, -8, -8][q]]] } }
function puff(x, k, way) { if (k >= 0 && k < 1) for (var i = 0; i < 4; i++) { var s = max(1, round((3 - k * 3) * (1 - i * 0.15))); dab(x + way * (i * 3 + k * 9 * (1 + i * 0.4)), -(1 + k * (3 + i * 2)) - s, s, s, 1.15 - k * 0.8) } }

var BOX = ["  3333333333333333  ", " 344444444444444443 ", "34444444444444444443", "23333333333333333332", "kkkkkkkk5555kkkkkkkk", "233333335kk533333332", "233333335kk533333332", "22333333555533333322", "22222222222222222222", "12222222222222222221", "11111111111111111111"]
var OPEN = ["  2222222222222222  ", " 2kkkkkkkkkkkkkkkk2 ", "2kkkkkkkkkkkkkkkkkk2", "55555555555555555555", "233333335kk533333332", "233333335kk533333332", "22333333555533333322", "22222222222222222222", "12222222222222222221", "11111111111111111111"]
var BOLT = ["    555", "   555 ", "  555  ", " 555555", "   555 ", "  555  ", " 55    "]
function chest(n) {
    var T = (n + 9 + 1e-6) / 14, tick = n + 9, me = -15, box = 16, open = T >= 1.5, got = T >= 2.25, i, j
    start(96, 60, 42, 58)
    if (got && T < 4.35) for (i = 0; i < 12; i++) {        // the light round what he found
        var a = i * PI / 6 + floor(T * 7) * 0.09, far = i % 2 ? 15 : 21
        for (j = 9; j < far; j++) if ((j + tick) % 5 < 3) dab(me + cos(a) * j, -34 + sin(a) * j, 1, 1, 1.5 * (1 - (j - 9) / (far - 7)))
    }
    piece(drawn(open ? OPEN : BOX, -10, (open ? -10 : -11) - (open && T < 1.65 ? 1 : 0)), box + (T > 1.15 && !open ? (tick % 2 ? 1 : -1) : 0))
    if (open) for (j = 0; j < 22; j++) for (i = floor(-8 - j * 0.3); i < 8 + j * 0.3; i++) if ((i + j + tick) % 3 === 0) { var b = (1.2 - j * 0.05) * (1 - smooth(2.4, 3, T) * 0.6); cell(box + i, -11 - j, b, b, 253) }
    if (open && !got) { var k = (T - 1.5) / 0.75; piece(drawn(BOLT, -3, -3), round(box + (me - box) * k), round(-(12 + k * 19 + sin(k * PI) * 12))) }
    var o = idle(T), x = me + 3, s
    if (T < 1.15) o.look = 3
    else if (!open) { o.hands = [[-11, -8], [11, -10]]; o.look = 3; o.eye = 2; o.lean = tick % 2 }
    else if (!got) { s = floor((T - 1.5) * 14); o.up = [3, 4, 2, 0][s] || 0; o.hands = [[-13, -15], [10, -15]]; o.look = s < 5 ? 3 : 2; x -= min(3, s); o.squash = s < 3 ? 1 : 0 }
    else if (T < 4.35) {
        x = me; s = floor((T - 2.25) * 14); o.squash = s < 2 ? -2 : s < 4 ? 2 : [0, 0, 1, 1][floor(T * 6) % 4]
        o.hands = [[-6, -26 - o.squash], [3, -26 - o.squash]]; o.item = drawn(BOLT, -3, -36 - o.squash); o.look = 1; o.eye = T > 4.1 ? 1 : 4
        o.flash = T > 2.35 && T < 4.1 && smooth(2.35, 4.1, T) * 6 % 1 < 0.25
    } else x = me
    guy(o, x)
    puff(box - 10, (T - 1.5) / 0.4, -1); puff(box + 10, (T - 1.5) / 0.4, 1)
}

function pumps(x, h) {
    return [].concat(block(x - 1, h + 2, 2, max(0, -10 - h), 1.5), block(x - 5, h, 11, 2, (i, j) => j ? 1 : 1.5), block(x - 3, -9, 7, 8, i => i < 1 ? 0.8 : i < 3 ? 1.5 : i < 5 ? 1 : 0.6), block(x - 6, -1, 13, 1, 1.1))
}
function pump(n) {
    var T = (n + 7 + 1e-6) / 16, end = 3.88, o
    start(40, 40, 15, 38)
    if (T < end) {
        var h = T < 1 ? -17 : [-17, -18, -16, -12, -11, -11, -13, -15][floor((T - 1) % 0.48 / 0.48 * 8)]
        o = { look: 3, eye: h > -14 ? 2 : 4, squash: h > -13 ? -2 : h > -16 ? 0 : 1, lean: h > -14 ? 1 : 0, hands: [[9, h - 1], [17, h - 1]], item: pumps(15, h) }
    } else {
        piece(pumps(15, -15)); var q = T - end, k = floor(q * 14); o = idle(T)
        if (q < 0.72) { o.up = [2, 4, 5, 4, 2, 0, 0, 2, 3, 2, 0][k] || 0; o.squash = k === 5 || k === 6 || k === 10 ? -2 : o.up > 2 ? 2 : 0; o.hands = [[-12, -20], [9, -20]] }
        o.look = 3
    }
    guy(o)
}

function light(v) { return ("0" + round(255 * (v < 1 ? 0.68 * v : min(1, 0.68 + 0.32 * (v - 1)))).toString(16)).slice(-2) }
function hex() { return picture.map(c => c ? light(c[0]) + light(c[1]) + ("0" + c[2].toString(16)).slice(-2) : "000000").join("") }
function all(say) { var n; for (n = 0; n < 64; n++) { chest(n); say("FRAME chest " + n + " " + hex()) } for (n = 0; n < 77; n++) { pump(n); say("FRAME pump " + n + " " + hex()) } }
