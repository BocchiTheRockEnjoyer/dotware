// Adds a top bar, a dock and four desktop widgets. Existing panels are left alone.
var t = new Panel("org.kde.panel"); t.location = "top"; t.height = 34; t.floating = false; t.floatingApplets = true; t.opacity = "opaque";
var k = t.addWidget("org.kde.plasma.kickoff"); k.currentConfigGroup = ["General"]; k.writeConfig("icon", "framework-logo-dots14-symbolic"); k.reloadConfig();
["local.dotdesktops", "local.dotkeys", "local.dotsysmon", "local.dotplaying", "org.kde.plasma.panelspacer", "local.dotclock", "org.kde.plasma.panelspacer", "local.dottimer", "local.claudeusage", "local.dotbatterypercent", "local.dotcenter", "org.kde.plasma.systemtray", "org.kde.plasma.showdesktop"].forEach(function(w) { t.addWidget(w); });
// Battery, brightness, power profile and keep awake live in the Dot Battery widget, so KDE's own battery and brightness icons are hidden
t.widgets("org.kde.plasma.systemtray").forEach(function(tray) { tray.currentConfigGroup = ["General"]; var h = tray.readConfig("hiddenItems") || []; if (typeof h === "string") h = h ? h.split(",") : []; ["org.kde.plasma.battery", "org.kde.plasma.brightness"].forEach(function(x) { if (h.indexOf(x) < 0) h.push(x) }); tray.writeConfig("hiddenItems", h) });
var d = new Panel("org.kde.panel"); d.location = "bottom"; d.height = 60; d.lengthMode = "fit"; d.alignment = "center"; d.floating = true; d.hiding = "dodgewindows"; d.opacity = "translucent";
var k2 = d.addWidget("org.kde.plasma.icontasks"); k2.currentConfigGroup = ["General"]; k2.writeConfig("launchers", ["preferred://filemanager", "preferred://browser", "applications:systemsettings.desktop"]); k2.reloadConfig();
d.addWidget("org.kde.plasma.marginsseparator");
d.addWidget("local.dotlauncher");
// The main screen's desktop (Plasma numbers the main screen 0); the first desktop if that can't be asked
var desk = (typeof desktopForScreen === "function" && desktopForScreen(0)) || desktops()[0];
if (desk) { desk.currentConfigGroup = ["Wallpaper", "framework.dots.wallpaper", "General"]; desk.writeConfig("LyricsPlace", "beside")     // clear of these boards
  desk.addWidget("local.dotboard", 64, 64, 416, 208); desk.addWidget("local.dotmedia", 64, 304, 464, 208);
  var g = screenGeometry(desk.screen), low = g && g.height < 840;   // beside the clock on short screens, so it stays clear of the dock
  desk.addWidget("local.dotweather", low ? 512 : 64, low ? 64 : 544, 416, 208);
  // (the lyrics are drawn by the moving wallpaper now, so they take no room here; the Dot Board Lyrics widget is still there to add)
}
print("FDIDS " + t.id + " " + d.id);
