# Run from the repo's top folder after any script that draws icons, title bars or the dock (they write a fixed #f3531a).
# It hands the accent to KDE: "the highlight colour" instead, so those drawings follow a new accent straight away.
import glob,os,re,sys
n=0; odd=[]; seen=set()
for p in glob.glob("icons/nothing-dots/*/*.svg")+glob.glob("theme/breeze-rounded-dock*/widgets/tasks.svg")+glob.glob("aurorae/*/*.svg"):
    p=os.path.realpath(p)
    if p in seen: continue
    seen.add(p)
    s=o=open(p).read()
    if 'fill="#f3531a"' not in s and "ColorScheme-Accent" not in s: continue        # nothing (left) to do
    if "ColorScheme-Accent" in s:
        s=s.replace('id="fixed-colours"','id="current-color-scheme"').replace("ColorScheme-Accent","ColorScheme-Highlight")
    else:
        s=s.replace('fill="#f3531a"','class="ColorScheme-Highlight" fill="currentColor"')
        rule=".ColorScheme-Highlight{color:#f3531a;}"
        if 'id="current-color-scheme"' in s: s,k=re.subn(r'(<style[^>]*id="current-color-scheme"[^>]*>[^<]*)(</style>)',lambda m:m[1]+rule+m[2],s,count=1)
        else: s,k=re.subn(r'(<svg[^>]*>)',lambda m:m[1]+'<defs><style id="current-color-scheme" type="text/css">'+rule+'</style></defs>',s,count=1)
        assert k==1,p
    if s.count("#f3531a")!=1: odd.append((p,s.count("#f3531a")))
    open(p,"w").write(s); n+=1
print(n,"converted; not exactly one left:",odd[:5])
