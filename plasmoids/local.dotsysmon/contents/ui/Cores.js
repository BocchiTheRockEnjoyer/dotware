.pragma library
// The processor's cores as Linux lists them, and where each goes on the chip. Works for any number of cores, for two (or
// more) threads a core, and for processors that mix fast and efficient cores. Shared by the system pop-up and the system
// board (the master is the pop-up's; sources/check-copies.sh keeps the copies matched).

// a list like "4-7,12" as numbers
function ids(s) {
    var out = []
    String(s || "").split(",").forEach(function (p) { var m = p.match(/^(\d+)(?:-(\d+))?$/); if (m) for (var i = +m[1]; i <= +(m[2] || m[1]); i++) out.push(i) })
    return out
}

// The command that lists them, for parse()
var ask = "for c in /sys/devices/system/cpu/cpu[0-9]*; do [ \"$(cat $c/online 2>/dev/null)\" = 0 ] && continue; t=$(cat $c/topology/thread_siblings_list 2>/dev/null); f=$(cat $c/cpufreq/cpuinfo_max_freq 2>/dev/null); echo \"C ${c##*cpu} ${t:--} ${f:-0}\"; done; cat /sys/devices/cpu_atom/cpus /sys/devices/cpu_lowpower/cpus 2>/dev/null | sed 's/^/A /'"

// Lines of "C cpu threads-of-this-core top-speed", and "A cpus" for the ones Intel calls efficient.
// Back: [{ threads: [cpu, ...], big }]
function parse(text) {
    var seen = {}, cores = [], eff = [], top = 0
    text.split("\n").forEach(function (l) {
        var f = l.split(" ")
        if (f[0] === "A") eff = eff.concat(ids(f[1]))
        else if (f[0] === "C" && /^\d+$/.test(f[1])) {
            var key = f[2] && f[2] !== "-" ? f[2] : f[1], speed = Number(f[3]) || 0
            if (!seen[key]) { seen[key] = { threads: [], speed: 0, at: +f[1] }; cores.push(seen[key]) }
            seen[key].threads.push(+f[1]); seen[key].at = Math.min(seen[key].at, +f[1])
            seen[key].speed = Math.max(seen[key].speed, speed); top = Math.max(top, speed)
        }
    })
    cores.sort(function (a, b) { return a.at - b.at })
    cores.forEach(function (c) {
        c.threads.sort(function (a, b) { return a - b })
        // where Intel's list is missing (AMD, ARM), a core is efficient if its top speed is well below the fastest one's
        c.big = eff.length ? eff.indexOf(c.threads[0]) < 0 : !top || !c.speed || c.speed >= top * 0.8
    })
    if (!cores.some(function (c) { return c.big })) cores.forEach(function (c) { c.big = true })
    return cores
}

// Places the cores in a square of this size: { cells: [{ x, y, size, threads }], h }. The fast ones come first and larger.
// It tries every number of columns and keeps the one with the largest blocks, with full rows if it can (and wide rather than tall).
function arrange(cores, side) {
    var big = cores.filter(function (c) { return c.big }), small = cores.filter(function (c) { return !c.big }), best = null
    for (var cb = 1; cb <= Math.max(1, big.length); cb++) for (var cs = 1; cs <= Math.max(1, small.length); cs++) {
        var a = Math.min(50, side / cb), b = small.length ? Math.min(side / cs, a * 0.75) : 0
        var h = Math.ceil(big.length / cb) * a + Math.ceil(small.length / cs) * b, f = Math.min(1, side / h)
        var score = (big.length * a * a + small.length * b * b) * f * f
        if (big.length % cb || small.length % cs) score *= 0.55
        if (small.length && b < a * 0.45) score *= 0.4
        if (!best || score > best.score * 0.999) best = { score: score, cb: cb, cs: cs, a: a * f, b: b * f, h: h * f }
    }
    var cells = [], y = 0, air = Math.min(1.18, side / best.h)      // room left over goes between the rows
    var place = function (list, cols, size) {
        var step = Math.min(side / cols, size * 1.4)
        for (var i = 0; i < list.length; i++) {
            var row = Math.floor(i / cols), n = Math.min(cols, list.length - row * cols)
            cells.push({ x: side / 2 + (i % cols - (n - 1) / 2) * step - size / 2, y: y + (row + 0.5) * size * air - size / 2, size: size, threads: list[i].threads })
        }
        y += Math.ceil(list.length / cols) * size * air
    }
    place(big, best.cb, best.a); if (small.length) place(small, best.cs, best.b)
    return { cells: cells, h: y }
}

// One load for each column, at most this many: threads next to each other share a column when there are more
function columns(cores, loads, most) {
    var all = []; cores.forEach(function (c) { c.threads.forEach(function (t) { all.push(loads[t] || 0) }) })
    var g = Math.max(1, Math.ceil(all.length / most)), out = []
    for (var i = 0; i < all.length; i += g) { var part = all.slice(i, i + g); out.push(part.reduce(function (s, v) { return s + v }, 0) / part.length) }
    return out
}
