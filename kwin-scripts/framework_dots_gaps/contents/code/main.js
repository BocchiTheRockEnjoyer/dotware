// Gaps for quick tiles (Super + arrow keys). They have no padding of their own; this gives them some. Your custom
// tiles (Super+Shift+T) keep the padding you set for them in the tile editor.
var gap = readConfig("Gap", 10);
function custom(t, w) {
    var top = t; while (top.parent) top = top.parent;
    var m = workspace.tilingForScreen ? workspace.tilingForScreen(w.output || workspace.activeScreen) : null;
    return !!m && top === m.rootTile;
}
function fix(w) { var t = w.tile; if (t && t.padding !== gap && !custom(t, w)) t.padding = gap; }
function watch(w) { if (w.tileChanged) w.tileChanged.connect(function () { fix(w); }); fix(w); }
workspace.windowList().forEach(watch);
workspace.windowAdded.connect(watch);
