// The right-hand end of the top bar, from right to left: (Show Desktop in the corner,) battery, Wi-Fi, Bluetooth, the
// bell, Dot Dictate, the rest of ours, and the tray's arrow for hidden icons. Wi-Fi, Bluetooth and Dictate come out of
// the tray as widgets of their own, and everything left in the tray waits behind its arrow, so the arrow sits leftmost.
// Only the bar with the bell (Dot Center) is changed. `sni` (set before this runs) lists the apps' tray icons now.
// Run it twice: Plasma rewrites the bar's order just after a widget is added, so the second run sets the order.
var right = ["local.dottimer", "local.claudeusage", "local.dotdictate", "local.dotcenter", "org.kde.plasma.bluetooth", "local.dotnetwork", "local.dotbatterypercent"];
var out = ["local.dotnetwork", "local.dotdictate", "org.kde.plasma.bluetooth"];
var done = 0;
// (as INNER in common.sh)
function inner(t) { t.currentConfigGroup = []; var n = Number(t.readConfig("SystrayContainmentId")), c = n > 0 && desktopById(n) || t; c.currentConfigGroup = ["General"]; return c }
panels().forEach(function(p) {
  var tray = p.widgets("org.kde.plasma.systemtray")[0];
  if (!tray || !p.widgets("local.dotcenter").length) return;
  var box = inner(tray);
  function list(k) { var v = box.readConfig(k) || []; if (typeof v === "string") v = v ? v.split(",") : []; return v; }
  var extra = list("extraItems").filter(function(x) { return out.indexOf(x) < 0; });
  var hidden = list("hiddenItems");
  extra.concat(list("knownItems"), list("shownItems"), typeof sni === "undefined" ? [] : sni).forEach(function(x) {
    if (x && out.indexOf(x) < 0 && hidden.indexOf(x) < 0) hidden.push(x);
  });
  box.writeConfig("extraItems", extra); box.writeConfig("shownItems", []); box.writeConfig("hiddenItems", hidden); box.reloadConfig();
  out.forEach(function(n) { if (!p.widgets(n).length) p.addWidget(n); });
  // the order: everything else as it was, then the tray, ours, and Show Desktop last
  p.currentConfigGroup = ["General"];
  var o = String(p.readConfig("AppletOrder") || "").split(";").filter(function(x) { return x; });
  p.widgets().forEach(function(w) { if (o.indexOf(String(w.id)) < 0) o.push(String(w.id)); });
  function ids(n) { return p.widgets(n).map(function(w) { return String(w.id); }); }
  var tail = [String(tray.id)];
  right.forEach(function(n) { tail = tail.concat(ids(n)); });
  var corner = ids("org.kde.plasma.showdesktop");
  var head = o.filter(function(x) { return tail.indexOf(x) < 0 && corner.indexOf(x) < 0; });
  p.writeConfig("AppletOrder", head.concat(tail, corner).join(";"));
  done++;
});
print("FDTB" + done);
