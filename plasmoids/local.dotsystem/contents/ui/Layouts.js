.pragma library
.import "DotFont.js" as DotFont
.import "Cores.js" as Cores
// The system board's layouts, 148 dots across: draw() writes one with put(x, y, s).
// s: 1 lit, 2 accent, 3 dim, 4 red (85 and up), 5 faint
// d: { show: ["cpu", "mem", "temp", "gpu", "net"] (the ones that are on), now: { cpu, mem, temp, gpu, down, up } (-1: no
//    reading), cores (from Cores.parse), loads (a percent for each thread), tick (counts up), rate(bytes a second) }
var W = 148

function height(layout) { return layout === "small" ? 40 : 108 }

function draw(layout, put, d) {
    var fine = DotFont.fine, small = DotFont.small, now = d.now
    var has = function (m) { return d.show.indexOf(m) >= 0 }, hot = function (m) { return m !== "net" && now[m] >= 85 }
    var brief = { cpu: "CPU", mem: "MEM", temp: "TEMP", gpu: "GPU", net: "NET" }, reach = { cpu: "CPU", mem: "MEMORY", temp: "TEMP", gpu: "GRAPHICS", net: "NETWORK" }
    function say(m) { return m === "net" ? d.rate(now.down) : now[m] < 0 ? "-" : Math.round(now[m]) + (m === "temp" ? "°" : "%") }
    function box(x, y, w, h, s) { for (var a = 0; a < w; a++) for (var b = 0; b < h; b++) put(x + a, y + b, s) }
    function wide(t, k) { return DotFont.width(fine, t, k) }
    function text(t, x, y, s, k) { DotFont.write(put, fine, t, x, y, s, k) }
    function right(t, x, y, s) { text(t, x - wide(t), y, s) }
    function middle(t, x, y, s) { text(t, Math.round(x - wide(t) / 2), y, s) }
    // a figure in the clock's digits, k dots to a pixel; the % and ° are small and in the accent colour
    function size(t, k) { var w = 0; t.split("").forEach(function (c) { w += c === "%" ? 4 : c === "°" ? 2 : c === "-" ? 4 : 6 }); return (w - 1) * k }
    function figure(t, x, y, k, s) {
        t.split("").forEach(function (c) {
            if (c === "%") { DotFont.write(put, small, "%", x, y, 2, Math.max(1, k - 1)); x += 4 * k }
            else if (c === "°") { box(x, y, k, k, 2); x += 2 * k }
            else if (c === "-") { box(x, y + 3 * k, 3 * k, k, s); x += 4 * k }
            else { var g = DotFont.big[Number(c)]; for (var r = 0; r < 7; r++) for (var o = 0; o < 5; o++) if (g[r][o] === "#") box(x + o * k, y + r * k, k, k, s); x += 6 * k }
        })
    }
    function bar(x, y, w, h, m) {
        var v = Math.max(0, Math.min(100, now[m])), n = v > 0 ? Math.max(2, Math.round(w * v / 100)) : 0
        box(x, y, w, h, 5); box(x, y, n, h, hot(m) ? 4 : 1); if (!hot(m) && n) box(x + n - 2, y, 2, h, 2)
    }
    function part(list) { return list.filter(has) }

    if (layout === "small") {                   // one line: the first three
        d.show.slice(0, 3).forEach(function (m, i) {
            var x = 6 + i * 48
            text(brief[m], x, 5, 3)
            if (m === "net") text(say(m), x, 19, 1); else { figure(say(m), x, 15, 2, hot(m) ? 4 : 1); bar(x, 33, 40, 2, m) }
        })
    } else if (layout === "numbers") {          // big figures over thin bars; the network takes a free place, or the line below
        var four = part(["cpu", "mem", "temp", "gpu"]), below = has("net") && four.length === 4
        if (has("net") && !below) four.push("net")
        var rows = Math.ceil(four.length / 2), step = below ? 44 : 50, top = below ? 6 : Math.round((108 - (rows * step - 12)) / 2)
        four.forEach(function (m, i) {
            var x = 6 + i % 2 * 72, y = top + Math.floor(i / 2) * step
            text(reach[m], x, y, 3)
            if (m === "net") { text(say(m), x, y + 11, 1, 2); text(d.rate(now.up) + " UP", x, y + 31, 3) }
            else { figure(say(m), x, y + 11, 3, hot(m) ? 4 : 1); bar(x, y + 35, 64, 3, m) }
        })
        if (below) { box(6, 92, 136, 1, 5); text("DOWN", 6, 97, 3); text(say("net"), 34, 97, 1); var up = d.rate(now.up); right(up, 142, 97, 1); right("UP", 137 - wide(up), 97, 3) }
    } else if (layout === "dials") {            // a ring for the first two, the rest under them
        var rings = part(["cpu", "mem", "gpu", "temp"]).slice(0, 2), rest = d.show.filter(function (m) { return rings.indexOf(m) < 0 })
        var cy = rest.length ? 40 : 54
        rings.forEach(function (m, i) {
            var cx = rings.length === 1 ? 74 : 38 + i * 72, v = Math.max(0, now[m]) / 100, t = say(m).replace(/[%°]/, "")
            for (var y = -33; y <= 33; y++) for (var x = -33; x <= 33; x++) {
                var far = Math.sqrt(x * x + y * y); if (far > 33.3 || far < 28.3) continue
                var a = (Math.atan2(x, -y) / (2 * Math.PI) + 1) % 1
                put(cx + x, cy + y, a >= v ? 5 : hot(m) ? 4 : a > v - 0.035 ? 2 : 1)
            }
            var k = t.length > 2 ? 2 : 3
            figure(t, Math.round(cx - size(t, k) / 2) + 1, cy - 12 + (3 - k) * 3, k, hot(m) ? 4 : 1); middle(brief[m], cx + 1, cy + 15, 3)
        })
        rest.forEach(function (m, i) { var x = W * (i + 0.5) / rest.length; middle(brief[m], x, rings.length ? 82 : 42, 3); middle(say(m), x, rings.length ? 93 : 55, hot(m) ? 4 : 1) })
    } else if (layout === "chip") {             // the processor from above: a block for each core, the fast ones larger
        var lines = part(["mem", "gpu", "net"]), plan = d.cores.length ? Cores.arrange(d.cores, 50) : { cells: [], h: 50 }, h = Math.max(30, Math.round(plan.h) + 8)
        var y0 = 41 - Math.floor(h / 2) + (lines.length ? 0 : 13), i, q
        box(11, y0, 58, 1, 1); box(11, y0 + h - 1, 58, 1, 1); box(11, y0, 1, h, 1); box(68, y0, 1, h, 1)
        for (i = 0; i < 8; i++) { q = 16 + Math.round(i * 47 / 7); box(q, y0 - 5, 1, 3, 3); box(q, y0 + h + 2, 1, 3, 3) }
        var legs = Math.max(3, Math.round(h / 7.5)); for (i = 0; i < legs; i++) { q = y0 + 5 + Math.round(i * (h - 11) / (legs - 1)); box(6, q, 3, 1, 3); box(71, q, 3, 1, 3) }
        plan.cells.forEach(function (c) {
            var z = Math.max(2, Math.floor(c.size * 0.82)), n = c.threads.length, gap = n > 1 && z >= 2 * n + 1 ? 1 : 0, w = Math.max(1, Math.floor((z - gap * (n - 1)) / n))
            var x = Math.round(15 + c.x + (c.size - z) / 2), low = Math.round(y0 + (h - plan.h) / 2 + c.y + (c.size + z) / 2) - 1
            c.threads.forEach(function (t, s) {
                var u = d.loads[t] || 0, m = u < 2 ? 0 : Math.max(1, Math.round(u / 100 * w * z))
                for (var j = 0; j < w * z; j++) put(x + s * (w + gap) + j % w, low - Math.floor(j / w), j < m ? (u >= 60 ? 2 : 1) : 5)
            })
        })
        var side = part(["cpu", "temp"]), at = side.length === 1 ? y0 + Math.floor(h / 2) - 16 : y0 + Math.floor(h / 2) - 34
        side.forEach(function (m, i) {
            var y = at + i * 38, t = say(m), k = size(t, 3) > 60 ? 2 : 3
            figure(t, 84, y, k, hot(m) ? 4 : 1); text(m === "cpu" ? "CPU" : now.temp < 0 ? "TEMP" : now.temp >= 85 ? "HOT" : now.temp >= 70 ? "WARM" : "COOL", 84, y + 24, 3)
        })
        lines.forEach(function (m, i) {
            var y = lines.length === 3 ? 79 + i * 10 : lines.length === 2 ? 83 + i * 13 : 89
            text(brief[m], 6, y, 3)
            if (m === "net") { text(say(m), 28, y, 1); right(d.rate(now.up) + " UP", 142, y, 3) } else { bar(28, y + 1, 88, 5, m); right(say(m), 142, y, hot(m) ? 4 : 1) }
        })
    } else city()

    // Each core is a building whose windows light up as it works, and the network is the traffic
    function city() {
        var tops = [38, 52, 44, 66, 34, 48, 58, 40, 32, 54, 42, 36, 62, 46, 30, 50], n, i, j
        var loads = Cores.columns(d.cores, d.loads, 16), each = Math.max(1, Math.floor(16 / Math.max(1, loads.length)))      // few cores: some buildings each
        n = loads.length * each
        ;[[48, 6], [54, 20], [62, 11], [72, 24], [76, 5], [84, 15], [44, 27]].forEach(function (s) { put(s[0], s[1], 3) })
        var first = has("temp") ? "temp" : d.show[0], more = part(["cpu", "mem", "gpu"]).filter(function (m) { return m !== first }).slice(0, 2)
        if (first === "net") text(say("net"), 6, 6, 1); else if (first) figure(say(first), 6, 6, 2, hot(first) ? 4 : 1)
        more.forEach(function (m, i) { right(m === "cpu" ? say(m) + " BUSY" : brief[m] + " " + say(m), 142, 6 + 11 * i, hot(m) ? 4 : 3) })
        var step = n ? Math.floor((W - 3) / n) : 0, x0 = Math.floor((W - n * step + 1) / 2), w = step - 1, cols = Math.floor((w - 2) / 2)
        for (i = 0; i < n; i++) {
            var u = loads[Math.floor(i / each)], h = tops[i % 16], x = x0 + i * step, y = 96 - h, lit = u >= 60 ? 2 : 1
            box(x, y, w, 1, 3); box(x, y, 1, h, 3); box(x + w - 1, y, 1, h, 3)
            if (i % 5 === 3) box(x + Math.floor(w / 2), y - 5, 1, 5, u >= 60 ? 2 : 3)
            // the windows light in a scattered but fixed order, so more work only adds to the ones already lit
            var floors = Math.floor((h - 4) / 3), all = cols * floors, m = u < 2 ? 0 : Math.max(1, Math.round(u / 100 * all)), jump = 7
            while (all && common(jump, all) > 1) jump++
            for (j = 0; j < all; j++) { var q = (j * jump + i * 3) % all; box(x + 2 + q % cols * 2, y + 3 + Math.floor(q / cols) * 3, 1, 2, j < m ? lit : 5) }
        }
        box(0, 96, W, 1, 3)
        if (has("net")) { cars(now.down, 100, 1, 1); cars(now.up, 104, -1, 2) }
    }
    function common(a, b) { while (b) { var t = a % b; a = b; b = t } return a }
    // More cars for more traffic (a few KB is one or two, a GB about twenty), a little further along with every reading
    function cars(speed, y, way, s) {
        var n = speed > 512 ? Math.min(22, Math.round(Math.log(speed / 1024 + 1) / Math.LN2) + 1) : 0
        for (var i = 0; i < n; i++) { var x = Math.round(i * W / n + (i * 37 % 11) - 5) + way * d.tick * 5; x = (x % W + W) % W; put(x, y, s); put((x + 1) % W, y, s) }
    }
}
