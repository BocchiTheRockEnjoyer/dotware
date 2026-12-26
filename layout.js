// Adds a top bar, a dock and desktop widgets; existing panels are left alone. The installer puts `want` (bar and dock: true
// or false; inbar: which of the bar's optional parts; boards: a list like ["clock", "music"]) and installer/place.js before this.
var ids = [];
if (want.bar) {
var t = new Panel("org.kde.panel"); t.location = "top"; t.height = 34; t.floating = false; t.floatingApplets = true; t.opacity = "opaque";
var k = t.addWidget("local.dotmenu");
["local.dotdesktops", "local.dotkeys", "local.dotsysmon", "local.dotplaying", "org.kde.plasma.panelspacer", "local.dotclock", "org.kde.plasma.panelspacer", "local.dottimer", "local.claudeusage", "local.dotbatterypercent", "local.dotcenter", "org.kde.plasma.systemtray", "org.kde.plasma.showdesktop"].forEach(function(w) {
  var part = { dotkeys: "shortcuts", dotsysmon: "meters", dotplaying: "music", dottimer: "timer", claudeusage: "claude", dotbatterypercent: "battery" }[w.replace("local.", "")];
  if (!part || want.inbar.indexOf(part) >= 0) t.addWidget(w); });
// Battery, brightness, power profile and keep awake live in the Dot Battery widget, so KDE's own battery and brightness icons are hidden
if (want.inbar.indexOf("battery") >= 0) t.widgets("org.kde.plasma.systemtray").forEach(function(tray) { tray.currentConfigGroup = ["General"]; var h = tray.readConfig("hiddenItems") || []; if (typeof h === "string") h = h ? h.split(",") : []; ["org.kde.plasma.battery", "org.kde.plasma.brightness"].forEach(function(x) { if (h.indexOf(x) < 0) h.push(x) }); tray.writeConfig("hiddenItems", h) });
ids.push(t.id);
}
if (want.dock) {
var d = new Panel("org.kde.panel"); d.location = "bottom"; d.height = 60; d.lengthMode = "fit"; d.alignment = "center"; d.floating = true; d.hiding = "dodgewindows"; d.opacity = "translucent";
var k2 = d.addWidget("org.kde.plasma.icontasks"); k2.currentConfigGroup = ["General"]; k2.writeConfig("launchers", ["preferred://filemanager", "preferred://browser", "applications:systemsettings.desktop"]); k2.reloadConfig();
d.addWidget("org.kde.plasma.marginsseparator");
d.addWidget("local.dotlauncher");
ids.push(d.id);
}
// The main screen's desktop (Plasma numbers the main screen 0); the first desktop if that can't be asked
var desk = (typeof desktopForScreen === "function" && desktopForScreen(0)) || desktops()[0];
if (desk && want.boards.length) { desk.currentConfigGroup = ["Wallpaper", "framework.dots.wallpaper", "General"]; desk.writeConfig("LyricsPlace", "beside")     // clear of these boards
  var g = screenGeometry(desk.screen), at = place(want.boards, g && g.width || 1440, g && g.height || 900);
  want.boards.forEach(function(n) { var b = at[n]; desk.addWidget("local." + ({ clock: "dotboard", music: "dotmedia" }[n] || "dot" + n), b[0], b[1], b[2], b[3]) });
  // (the lyrics are drawn by the moving wallpaper now, so they take no room here; the Dot Board Lyrics widget is still there to add)
}
print("FDIDS ok " + ids.join(" ") + ".");
