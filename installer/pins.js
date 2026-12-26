// The apps pinned to a taskbar or dock, by short name (a Plasma script: install.sh, try.sh and Dot Settings put it in front of theirs).
// "files" and "browser" are whichever ones you use; the rest are named by their menu entry, without ".desktop".
function pinned(w) {
  var l = w.readConfig("launchers"); if (typeof l === "string") l = l ? l.split(",") : [];
  return (l || []).map(function(u) { u = String(u).split("?")[0];
    if (u == "preferred://filemanager" || u == "applications:org.kde.dolphin.desktop") return "files";
    if (u == "preferred://browser") return "browser";
    var m = /^(?:applications:|file:\/\/.*\/applications\/)([A-Za-z0-9._@+-]+)\.desktop$/.exec(u); return m ? m[1] : "" })
    .filter(function(n, i, all) { return n && all.indexOf(n) == i });
}
