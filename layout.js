// Adds a top bar, a dock and desktop widgets; existing panels are left alone. The installer puts `want` (bar and dock: true
// or false; inbar: which of the bar's optional parts; boards: a list like ["clock", "music"]; at: the bar's edge, top or bottom; screen: 0 is
// the main one; gone: the edges whose panels are about to go; apps: what's pinned
// to the dock) and installer/place.js before this.
var ids = [], spots = [];
// The dock goes at the bottom, or on the left or right if something is there already
var used = {}, sides = 0;
panels().forEach(function(p) { if (p.screen != want.screen || want.gone.indexOf(p.location) >= 0 && !p.widgets("local.dotdesktops").length && !p.widgets("local.dotlauncher").length) return;
  used[p.location] = true; if (p.location == "left" || p.location == "right") sides += p.height + 16 });
if (want.bar) used[want.at] = true;
var side = ["bottom", "left", "right"].filter(function(x) { return !used[x] })[0] || "left";
if (want.dock && side != "bottom") sides += 76;
if (want.bar) {
var t = new Panel("org.kde.panel"); t.location = want.at; t.height = 34; t.floating = false; t.floatingApplets = true; t.opacity = "opaque";
var k = t.addWidget("local.dotmenu");
["local.dotdesktops", "local.dotkeys", "local.dotsysmon", "local.dotplaying", "org.kde.plasma.panelspacer", "local.dotclock", "org.kde.plasma.panelspacer", "local.dottimer", "local.claudeusage", "local.dotbatterypercent", "local.dotcenter", "org.kde.plasma.systemtray", "org.kde.plasma.showdesktop"].forEach(function(w) {
  var part = { dotkeys: "shortcuts", dotsysmon: "meters", dotplaying: "music", dottimer: "timer", claudeusage: "claude", dotbatterypercent: "battery" }[w.replace("local.", "")];
  if (!part || want.inbar.indexOf(part) >= 0) t.addWidget(w); });
// Battery, brightness, power profile and keep awake live in the Dot Battery widget, so KDE's own battery and brightness icons are hidden
if (want.inbar.indexOf("battery") >= 0) t.widgets("org.kde.plasma.systemtray").forEach(function(tray) { tray.currentConfigGroup = ["General"]; var h = tray.readConfig("hiddenItems") || []; if (typeof h === "string") h = h ? h.split(",") : []; ["org.kde.plasma.battery", "org.kde.plasma.brightness"].forEach(function(x) { if (h.indexOf(x) < 0) h.push(x) }); tray.writeConfig("hiddenItems", h) });
ids.push(t.id);
}
if (want.dock) {
var d = new Panel("org.kde.panel"); d.location = side; d.height = 60; d.lengthMode = "fit"; d.alignment = "center"; d.floating = true; d.hiding = "dodgewindows"; d.opacity = "translucent";
var k2 = d.addWidget("org.kde.plasma.icontasks"); k2.currentConfigGroup = ["General"]; k2.writeConfig("launchers", want.apps.map(function(a) { return { files: "preferred://filemanager", browser: "preferred://browser" }[a] || "applications:" + a + ".desktop" })); k2.reloadConfig();
d.addWidget("org.kde.plasma.marginsseparator");
d.addWidget("local.dotlauncher");
ids.push(d.id);
}
// The picked screen's desktop; the first desktop if that can't be asked
var desk = (typeof desktopForScreen === "function" && desktopForScreen(want.screen)) || desktops()[0];
if (desk && want.boards.length) { desk.currentConfigGroup = ["Wallpaper", "framework.dots.wallpaper", "General"]; desk.writeConfig("LyricsPlace", "beside")     // clear of these boards
  // (Plasma counts from the edge of a panel on the left)
  var g = screenGeometry(desk.screen), at = place(want.boards, (g && g.width || 1440) - sides, g && g.height || 900, want.icons);
  want.boards.forEach(function(n) { var b = at[n]; var w = desk.addWidget("local." + ({ clock: "dotboard", music: "dotmedia" }[n] || "dot" + n), b[0], b[1], b[2], b[3]);
    // Plasma makes a new widget its full size whatever we say, so where they have to be smaller the installer sets it afterwards
    if (b[2] < SIZES[n][0]) spots.push("=" + desk.id + "." + w.id + ":" + [b[0], b[1], b[2], b[3]].join(",")) });
  // (the lyrics are drawn by the moving wallpaper now, so they take no room here; the Dot Board Lyrics widget is still there to add)
}
print("FDIDS ok " + ids.join(" ") + ". FDSPOTS " + spots.join(" ") + " END");
