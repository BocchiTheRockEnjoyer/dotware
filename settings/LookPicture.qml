import QtQuick
import org.kde.kirigami as Kirigami

// A look's picture: its wallpaper pattern in its accent, with a light window in light mode
Canvas {
    id: lp
    property var set: ({})            // the look's settings
    property string wallpaper: "dots"  // the one on now, for a look that doesn't say
    readonly property bool light: set.mode ? set.mode === "light" : Kirigami.Theme.backgroundColor.hslLightness > 0.5
    readonly property string pattern: (set.wallpaper || wallpaper) === "dots" ? set["wp.Pattern"] || "blackhole" : (set.wallpaper || wallpaper) === "video" ? "video" : (set.wallpaper || wallpaper) === "web" ? "web" : (set.wallpaper || wallpaper) === "scene" ? "scene" : "blackhole"
    onSetChanged: requestPaint()
    onLightChanged: requestPaint()
    onPatternChanged: requestPaint()
    // how lit the dot at (x, y) is, 0 to 1; x runs from -1.7 to 1.7 and y from -1 to 1
    function lit(x, y) {
        var r = Math.hypot(x, y), a = Math.atan2(y, x), hash = Math.abs(Math.sin(x * 91.7 + y * 47.3) * 437.58) % 1
        if (pattern === "scene") return Math.hypot(x - 0.4, y + 0.4) < 0.2 || y > 0.55 - 0.7 * Math.max(0, 0.6 - Math.abs(x + 0.25)) ? 1 : 0.18 * hash     // hills and a sun
        if (pattern === "web") return Math.abs(r - 0.7) < 0.07 || r < 0.7 && (Math.abs(x) < 0.05 || Math.abs(y) < 0.05 || Math.abs(Math.abs(x) - 0.38 * Math.sqrt(Math.max(0, 1 - y * y * 2))) < 0.06) ? 1 : 0.18 * hash     // a globe
        if (pattern === "video") return x > -0.45 && Math.abs(y) < (0.6 - x) * 0.62 ? 1 : 0.18 * hash       // a play button
        if (pattern === "swirl") return r > 1.5 ? 0 : Math.pow(0.5 + 0.5 * Math.sin(a * 2 - r * 6), 2) * (1.3 - r * 0.7)
        if (pattern === "dunes") { var top = 0.15 + 0.18 * Math.sin(x * 2.2 + 1) + 0.08 * Math.sin(x * 5); return y > top ? 0.35 + 0.6 * Math.exp(-(y - top) * 5) - 0.25 * hash : hash > 0.97 ? 0.5 : 0 }
        if (pattern === "jet") return Math.max(Math.exp(-Math.pow(x / 0.09, 2)) * (r > 0.3 ? 0.9 - 0.4 * Math.abs(y) : 0), Math.abs(y) < 0.1 && r > 0.3 ? 1.1 - Math.abs(x) * 0.7 : 0, Math.abs(r - 0.32) < 0.07 ? 0.9 : 0)
        if (pattern === "life") return Math.abs(Math.sin(Math.floor(x * 2.4) * 12.9 + Math.floor(y * 2.4) * 78.2) * 437.58) % 1 > 0.55 && hash > 0.5 ? 0.35 + 0.65 * hash : 0
        if (pattern === "stars") return hash > 0.94 ? 0.4 + 10 * (hash - 0.94) : 0.45 * Math.exp(-Math.pow((x * 0.5 + y * 0.87) / 0.3, 2)) * (0.6 + 0.4 * hash)     // the Milky Way
        if (pattern === "rain") {
            var lane = Math.abs(Math.sin(Math.floor(x * 9) * 12.9) * 437.58) % 1, fall = (y + 2 + lane * 7) % 0.9
            if (y < 0.3) return lane > 0.45 && fall < 0.4 ? 0.2 + 2 * fall : 0
            return Math.max(0.12, Math.abs(Math.hypot(x + 0.7, (y - 0.7) * 2.8) - 0.42) < 0.1 || Math.abs(Math.hypot(x - 0.75, (y - 0.55) * 2.8) - 0.28) < 0.1 ? 0.95 : 0)      // and two ripples
        }
        if (pattern === "waves") {
            if (y < -0.1) return Math.hypot(x - 0.6, y + 0.2) < 0.38 ? 0.75 : 0       // the sun
            for (var w = 3; w >= 0; w--) { var under = y - [-0.1, 0.1, 0.4, 0.8][w] + 0.05 * (w + 1) * Math.sin(x * (4.5 - w * 0.7) + w * 2.1); if (under >= 0) return Math.max(0.15, 1 - under * 6) }
            return 0.15
        }
        if (pattern === "houses") {
            var second = x > 0.12, X = second ? x - 0.24 : x + 1.62, Y = y - (second ? -0.5 : -0.2)       // two houses, with a gap and the moon between
            if (Y < 0 || X < 0) return Math.hypot(x + 0.15, y + 0.68) < 0.17 ? 0.8 : Y < 0 && hash > 0.96 ? 0.5 : 0
            if (!second && x > -0.1) return 0
            if (Y < 0.09) return 0.45
            var u = X % 0.52, w = (Y - 0.09) % 0.56, one = Math.floor(X / 0.52) + 3 * Math.floor((Y - 0.09) / 0.56) + (second ? 7 : 0)
            return u > 0.12 && u < 0.45 && w > 0.12 && w < 0.46 ? [1, 0.75, 0.12, 0.9, 0.6][one % 5] : 0.16
        }
        if (pattern === "riverwalk") {
            var water = y > 0.5, h = water ? 0.7 - (y - 0.5) * 1.6 : y, tower = Math.floor((x + 2) / 0.3)       // towers, the wall in front, and the moon above and in the water
            if (!water && y > 0.3) return y < 0.38 ? 0.7 : 0.3
            if (h > [0, -0.45, 0.1, -0.2, -0.6, 0.05, -0.3][tower * 5 % 7]) return (hash > 0.8 ? 0.9 : 0.32) * (water ? 0.5 : 1)
            if (Math.hypot(x - 0.1, y + 0.7) < 0.17) return 0.85
            return water && Math.abs(x - 0.1) < 0.12 + (y - 0.5) * 0.4 && hash > 0.35 ? 0.8 : water ? 0.1 : hash > 0.96 ? 0.5 : 0
        }
        if (pattern === "reef") {
            var one = [[-0.75, -0.45, 1], [0.7, -0.6, -1], [0.15, 0, 1], [1.2, 0.05, -1]].some(f => { var u = (x - f[0]) * f[2] / 0.34, h = Math.abs(y - f[1]) / 0.34; return u > -0.75 ? Math.hypot(u, h * 1.8) < 0.8 : u > -1.3 && h < (-u - 0.55) * 0.8 })
            if (one) return 1
            if (y > 0.65 + 0.05 * Math.sin(x * 4)) return 0.35
            return [[-1.25, -0.5], [-0.5, 0.2], [1.45, -0.2]].some(k => y > k[1] && Math.abs(x - k[0] - 0.12 * Math.sin(y * 4 + k[0])) < ((y * 5 + 9) % 1 < 0.5 ? 0.16 : 0.06)) ? 0.5 : 0.14 * (1 - y) * (0.6 + 0.4 * Math.sin((x + y * 0.5) * 3))     // kelp, and light from above
        }
        if (pattern === "deepsea") {
            var jelly = [[-0.95, -0.25, 0.42], [0.35, -0.45, 0.34]].map(j => { var X = (x - j[0]) / j[2], Y = (y - j[1]) / j[2], R = Math.hypot(X, Y); return Y < 0 ? (R < 0.8 ? 0.45 : R < 1.05 ? 1 : 0) : Math.abs(X) < 1 && Y < 1.7 && Math.abs(Math.sin(X * 6 + Math.sin(Y * 3) * 0.6)) > 0.7 ? 0.8 - 0.4 * Y : 0 })
            if (jelly[0] + jelly[1] > 0) return jelly[0] + jelly[1]
            if (Math.hypot(x - 0.62, y - 0.22) < 0.12) return 1                   // the anglerfish's lamp
            if (Math.hypot((x - 1.12) / 0.4, (y - 0.4) / 0.22) < 1 || x > 1.4 && x < 1.65 && Math.abs(y - 0.4) < (x - 1.3) * 0.8) return 0.4
            return y > 0.78 + 0.07 * Math.sin(x * 3) ? 0.3 : hash > 0.975 ? 0.35 : 0
        }
        if (pattern === "lake") {
            var peak = Math.min(0.9 * Math.abs(x + 0.75) - 0.55, 0.9 * Math.abs(x - 0.55) - 0.65)      // two mountains, the water, a tent and a fire
            if (y > 0.35 && Math.abs(x - 0.95) < (y - 0.12) * 0.75 && y < 0.75) return Math.abs(x - 0.9) < (y - 0.3) * 0.3 ? 1 : 0.4
            if (Math.abs(x + 0.15) < 0.14 - Math.abs(y - 0.6) * 0.35 && y > 0.25 && y < 0.78) return 0.75 + 0.25 * hash
            if (y > 0.62) return 0.22 + 0.3 * Math.exp(-Math.hypot(x + 0.15, y - 0.8) * 2)
            if (y > 0.2) return Math.sin(y * 30 + x) > 0.4 ? 0.3 : 0.12
            if (y > peak) return y < peak + 0.16 ? 0.5 : 0.17
            return Math.hypot(x + 0.1, y + 0.62) < 0.15 ? 0.85 : hash > 0.96 ? 0.5 : 0
        }
        if (pattern === "train") {
            if (y > 0.72) return y < 0.8 ? 0.7 : 0.16                                       // the table, a mug and a lamp, and the window
            if (Math.abs(x + 0.85) < 0.13 && y > 0.42 || Math.abs(x - 0.85) < (y < 0.4 ? y - 0.02 : 0.04) && y > 0.1) return 1
            var out = Math.max(Math.abs(x) - 1.15, Math.abs(y + 0.25) - 0.6)
            if (out > 0) return out < 0.1 ? 0.55 : 0.06
            if (Math.hypot(x + 0.1, y - 0.02) < 0.2 || Math.hypot(x + 0.62, y - 0.08) < 0.14) return 0.45 + 0.5 * hash      // two trees on the near hills
            var ridge = -0.22 + 0.2 * Math.sin(x * 2.4 + 0.6)
            return y > 0.14 + 0.05 * Math.sin(x * 4) ? 0.2 * hash : y > ridge ? (y < ridge + 0.08 ? 0.5 : 0.25) : Math.hypot(x - 0.55, y + 0.6) < 0.14 ? 0.9 : 0.1
        }
        // the black hole, seen from the side; "dive" ends in its disc, seen from above
        var d = pattern === "dive" ? r : Math.hypot(x, (y - x * 0.18) * 2.4)
        if (r < 0.3) return pattern === "dive" || y < 0.12 ? 0 : 0.8
        return Math.max(Math.abs(r - 0.38) < 0.08 ? 1 : 0, d > 0.4 && d < 1.45 ? 1.15 - d * 0.75 - 0.25 * hash : 0)
    }
    onPaint: {
        var c = getContext("2d"), p = 5, n = Math.floor(width / p), m = Math.floor(height / p); c.reset()
        c.fillStyle = "#0c0c0c"; c.beginPath(); c.roundedRect(0, 0, width, height, 4, 4); c.fill()
        for (var j = 1; j < m - 1; j++) for (var i = 1; i < n - 1; i++) {
            var v = Math.max(0, Math.min(1, lit((i + 0.5 - n / 2) / (m / 2), (j + 0.5 - m / 2) / (m / 2))))
            c.globalAlpha = 0.12 + 0.88 * v; c.fillStyle = v > 0.05 ? set.accent || Kirigami.Theme.highlightColor : "#666"
            c.beginPath(); c.arc((i + 0.5) * p + (width - n * p) / 2, (j + 0.5) * p + (height - m * p) / 2, p * (0.2 + 0.2 * v), 0, 6.2832); c.fill()
        }
        if (light) { c.globalAlpha = 1; c.fillStyle = "#d0d0d0"; c.beginPath(); c.roundedRect(width * 0.68, height * 0.52, width * 0.26, height * 0.36, 3, 3); c.fill() }
    }
}
