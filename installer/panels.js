// The shape of a panel, for the installer's picture (a Plasma script: install.sh and try.sh put it in front of theirs).
// Screen, edge, thickness, length, alignment, offset, floating, the size of the screen, and what is where on it (i icons, t text)
function shape(p) {
  var up = p.location == "left" || p.location == "right", g = screenGeometry(p.screen), end = 0, bits = [];
  p.widgets().forEach(function(w) { var q = w.geometry, a = Math.round(up ? q.y : q.x), n = Math.round(up ? q.height : q.width); if (!(n > 4) || /spacer|separator/.test(w.type)) return;
    end = Math.max(end, a + n); var tasks = /tasks|taskmanager/.test(w.type), c = 1;
    if (tasks) { w.currentConfigGroup = ["General"]; var l = w.readConfig("launchers"); if (typeof l === "string") l = l ? l.split(",") : []; c = Math.max(1, Math.min(l && l.length || 4, Math.floor(n / p.height))) }
    bits.push((/clock|tray/.test(w.type) ? "t" : "i") + a + "-" + n + "-" + c) });
  var full = up ? g.height : g.width, reach = p.lengthMode == "fill" ? full : p.lengthMode == "custom" ? Math.max(p.minimumLength, Math.min(end + 8, p.maximumLength)) : end ? end + 8 : full / 3;
  return [p.screen + 1, p.location, p.height, Math.round(reach), p.alignment, Math.round(p.offset) || 0, p.floating ? 1 : 0, g.width, g.height, bits.join("_")].join("/");
}
