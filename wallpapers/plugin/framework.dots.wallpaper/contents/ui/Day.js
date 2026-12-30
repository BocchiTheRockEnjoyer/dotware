.pragma library
// Where the sun is, and what that does to the dots' colours (Day.qml). Worked out here; nothing is asked of anybody.

var RAD = Math.PI / 180

// the sun's height in degrees (0: its middle on the horizon), its highest today, and how far round it is (0 at its highest, -1 and 1 at
// midnight), from the time in ms since 1970; east and north are plus
function sun(ms, lat, lon) {
    var d = ms / 86400000 - 10957.5                                  // days since noon on 1 January 2000
    var g = (357.529 + 0.98560028 * d) * RAD                         // how far round its orbit the Earth is
    var l = (280.459 + 0.98564736 * d + 1.915 * Math.sin(g) + 0.02 * Math.sin(2 * g)) * RAD
    var tilt = (23.439 - 0.00000036 * d) * RAD
    var dec = Math.asin(Math.sin(tilt) * Math.sin(l)), ra = Math.atan2(Math.cos(tilt) * Math.sin(l), Math.cos(l))
    var turned = ((18.697374558 + 24.06570982441908 * d) * 15 + lon) * RAD - ra
    var up = Math.sin(lat * RAD) * Math.sin(dec) + Math.cos(lat * RAD) * Math.cos(dec) * Math.cos(turned)
    return { up: Math.asin(Math.max(-1, Math.min(1, up))) / RAD, top: 90 - Math.abs(lat - dec / RAD), turn: (((turned / RAD) % 360 + 540) % 360 - 180) / 180 }
}

// the same for a day between two fixed times (hours), wherever that is; they may lie either side of midnight
function fixed(hour, rise, set) {
    var day = ((set - rise) % 24 + 24) % 24 || 12, t = ((hour - rise) % 24 + 24) % 24
    var turn = t < day ? t / day - 0.5 : 0.5 + (t - day) / (24 - day)
    return { up: t < day ? 40 * Math.sin(Math.PI * t / day) : -40 * Math.sin(Math.PI * (t - day) / (24 - day)), top: 40, turn: turn > 1 ? turn - 2 : turn }
}

function ease(a, b, x) { x = Math.max(0, Math.min(1, (x - a) / (b - a))); return x * x * (3 - 2 * x) }

// How much of dawn or dusk (glow) and of night there is, 0..1; both 0 by day. Where the sun stays low, midday is still plain;
// where it stays up there's no night, and where it doesn't rise there's no day.
function light(s) {
    var plain = Math.max(2, Math.min(12, 0.8 * s.top))
    return { glow: ease(-7, -1, s.up) * (1 - ease(plain / 4, plain, s.up)), night: 1 - ease(-9, -1, s.up) }
}

// How many windows are lit in the patterns with houses, 0..1: they come on as it gets dark, most go out late, and some come on
// again before a dark morning. "hour" is the clock's, 0..24.
var EVENING = [[0, 0.3], [2, 0.14], [5, 0.12], [6.5, 0.45], [9, 0.55], [16, 0.7], [20.5, 0.92], [22, 0.75], [24, 0.3]]
function homes(up, hour) {
    var i = 1; while (i < EVENING.length - 1 && hour > EVENING[i][0]) i++
    var a = EVENING[i - 1], b = EVENING[i]
    return (1 - ease(-7, 4, up)) * (a[1] + (b[1] - a[1]) * Math.max(0, Math.min(1, (hour - a[0]) / (b[0] - a[0]))))
}

// 0 spring, 1 summer, 2 autumn, 3 winter: by the month (0 is January), half a year on south of the equator
function season(month, south) { return (Math.floor((month + 10) % 12 / 3) + (south ? 2 : 0)) % 4 }

function here(lat, lon) { return isFinite(lat) && isFinite(lon) && Math.abs(lat) <= 90 && Math.abs(lon) <= 180 ? { lat: lat, lon: lon } : null }

// Whose day it is, from what Day.qml reads: the times or the place set for Night Light (and for switching between light and dark), else
// the city of the clock, else the weather board's, else 7 to 19 o'clock. "south": below the equator, as far as that's known
function place(text) {
    var group = "", v = {}
    String(text).split("\n").forEach(l => {
        var g = /^\[([^\]]+)\]/.exec(l), k = /^([A-Za-z]+)(?:\[\$\w+\])?=(.*)$/.exec(l)
        if (g) group = g[1]; else if (k) v[group + "." + k[1]] = k[2].trim()
    })
    function hour(key, other) { var m = /^(\d\d?):(\d\d)/.exec(v["Times." + key] || other); return m ? Number(m[1]) + m[2] / 60 : NaN }
    function pair(t) { var p = /^(-?[\d.]+) (-?[\d.]+)$/.exec(t || ""); return p ? here(Number(p[1]), Number(p[2])) : null }
    var there = (v["Location.Automatic"] === "false" && here(parseFloat(v["Location.Latitude"]), parseFloat(v["Location.Longitude"])))
        || pair(v["Boards.clock"]) || pair(v["Boards.weather"]), south = !!there && there.lat < 0
    if (v["General.Source"] === "Times") {
        var half = Number(v["Times.TransitionDuration"] || 1800) / 7200      // Plasma switches halfway through Night Light's fade
        var rise = hour("SunriseStart", "06:00") + half, set = hour("SunsetStart", "18:00") + half
        if (isFinite(rise) && isFinite(set)) return { rise: rise, set: set, south: south }
    }
    return there ? { lat: there.lat, lon: there.lon, south: south } : { rise: 7, set: 19, south: false }
}
