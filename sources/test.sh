#!/usr/bin/env bash
# Dotware: the checks GitHub runs on every change (.github/workflows/check.yml). They run here too, and leave your own setup alone.
#   sources/test.sh code      every script, widget and settings file can be read, and the shared copies match
#   sources/test.sh install   installs, updates and uninstalls in a throwaway home folder, without a desktop
#   sources/test.sh           both
# What it can't check: how things look, and anything that needs Plasma running.
set -uo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.." || exit 1
bad=0
fail() { echo "FAILED: $*"; bad=1; }
files() { find . -path ./.git -prune -o -type f "$@" -print; }

code() {
  git grep -nE '^(<<<<<<<|>>>>>>>|[|]{7}) ' 2>/dev/null && fail "clash marks left by Git"
  local f q lint="" list; list="$(mktemp)"
  while read -r f; do
    q="$(head -c 60 "$f" | head -1 | tr -d '\0')"
    if [[ "$f" = *.sh || "$q" = '#!'*bash* ]]; then
      { bash -n "$f" || fail "$f"; shellcheck -s bash -S warning -e SC2034,SC2154 "$f" || fail "$f (shellcheck)"; } >&2
    elif [[ "$q" = '#!'*python3* ]]; then echo "$f"; fi
  done < <(files -not -name '*.svg' -not -name '*.qml') > "$list"
  files -name '*.py' >> "$list"
  python3 -I - "$list" <<'P' || fail "a file above"
import ast, json, os, sys, xml.etree.ElementTree as xml
try: import yaml        # GitHub's own forms and checks
except ImportError: yaml = None; print("(PyYAML isn't here, so the .yml files weren't read)")
bad = 0
def check(read, f):
    global bad
    try: read(open(f, encoding="utf-8").read())
    except Exception as e: bad = 1; print("%s: %s" % (f, e))
def script(text):
    """readable, and no top-level name used for two things (the later one would quietly win everywhere)"""
    seen = set()
    for n in ast.parse(text).body:
        if isinstance(n, (ast.FunctionDef, ast.ClassDef)): names, own = {n.name}, set()
        elif isinstance(n, ast.Assign):
            names = {y.id for x in n.targets for y in ast.walk(x) if isinstance(y, ast.Name) and isinstance(y.ctx, ast.Store)}
            own = {y.id for y in ast.walk(n.value) if isinstance(y, ast.Name)}
        else: continue
        if names & seen - own: raise ValueError("line %d: %s already means something else" % (n.lineno, ", ".join(names & seen - own)))
        seen |= names
for f in sorted(set(open(sys.argv[1]).read().split("\n")) - {""}): check(script, f)
for top, dirs, names in os.walk("."):
    dirs[:] = [d for d in dirs if d != ".git"]
    for n in names:
        f = os.path.join(top, n)
        if n.endswith(".json"): check(json.loads, f)
        elif n.endswith((".xml", ".svg")) and not os.path.islink(f): check(xml.fromstring, f)
        elif n.endswith((".yml", ".yaml")) and yaml: check(yaml.safe_load, f)
sys.exit(bad)
P
  rm -f "$list"
  for q in qmllint6 qmllint-qt6 /usr/lib/qt6/bin/qmllint /usr/lib64/qt6/bin/qmllint; do if command -v "$q" >/dev/null; then lint="$q"; break; fi; done
  if [ -n "$lint" ]; then
    # only whether it can be read: the rest needs Plasma's own parts
    while read -r f; do grep -E '\[syntax' <<< "$("$lint" "$f" 2>&1)" && fail "$f"; done < <(files -name '*.qml')
  else echo "(qmllint isn't here, so the .qml files weren't read)"; fi
  # names that Qt 6.10 and older (Kubuntu 26.04, Debian 13) keep for the language, where newer Qt lets them through
  local kept='(abstract|boolean|byte|char|double|final|float|goto|int|long|native|short|synchronized|throws|transient|volatile)'
  files \( -name '*.qml' -o -name '*.js' \) -not -path '*/webwallgl/*' | tr '\n' '\0' \
    | xargs -0 grep -nE "\b(var|let|const|function|property [A-Za-z]+) $kept\b|, $kept = |[(,] *$kept *(=>|\) *=>)" | grep -vE '^[^:]*:[0-9]+: *//' && fail "names older Qt can't have"
  bash sources/check-copies.sh || fail "shared copies"
  # what the installer hands to systemd, the uninstaller takes away (a unit without its program would fail at each login)
  for f in systemd/*; do grep -qF "systemd/user/$(basename "$f")\"" uninstall.sh || grep -qF "/systemd/user/$(basename "$f") " uninstall.sh || fail "uninstall.sh leaves $f"; done
  news
  crashes
  safe
}

# what's new: every entry can be shown, and a branch named after a version (feature/3.1) has news for that version
news() {
  local want; want="$(sed -nE 's,^feature/([0-9]+(\.[0-9]+)+)$,\1,p' <<< "${GITHUB_HEAD_REF:-${GITHUB_REF_NAME:-$(git branch --show-current 2>/dev/null)}}")"
  python3 -I - "$want" <<'P' || fail "settings/news.json"
import json, re, sys
want, bad, old = sys.argv[1], [], None
pages = re.search(r"settings open \[([^\]]+)\]", open("bin/framework-dots-settings", encoding="utf-8").read())[1].replace('"', "").split("|")
if len(pages) < 10: bad.append("couldn't read the names of Dot Settings' pages")
all = json.load(open("settings/news.json", encoding="utf-8"))
for v in all:
    n = v["version"]; at = tuple(map(int, n.split(".")))
    if old and at >= old: bad.append(n + " isn't older than the one above it")
    old = at
    if ("pages" in v) == ("fixes" in v): bad.append(n + ' needs either "pages" or "fixes"')
    if not isinstance(v.get("fixes", ""), str): bad.append(n + ': "fixes" is one sentence')
    for p in v.get("pages", []):
        if not (p["title"] and p["text"] and p["items"]): bad.append(n + " has an empty page")
        for title, text, where in p["items"]:
            if where not in pages: bad.append('%s: "%s" goes to a page that isn\'t there: %s' % (n, title, where))
if want and all[0]["version"] != want: bad.append("this is %s, and the newest news is for %s: add an entry" % (want, all[0]["version"]))
print("\n".join(bad)) if bad else None
sys.exit(bool(bad))
P
}

# safe mode's count, with a pretend systemd and KWin: three real crashes set it off, and nothing else does
crashes() {
  local t r; t="$(mktemp -d)"; mkdir -p "$t/bin" "$t/.local/bin" "$t/.local/share/framework-dots"
  printf '#!/bin/sh\ncase "$*" in *is-system*) echo running ;; *list-jobs*) echo "$JOBS" ;; *) echo "$*" >> "$HOME/asked" ;; esac\n' > "$t/bin/systemctl"
  printf '#!/bin/sh\n[ -n "$NOKWIN" ] || echo PID=%s\n' "$$" > "$t/bin/busctl"
  printf '#!/bin/sh\necho 99\n' > "$t/bin/ps"
  printf '#!/bin/sh\necho "$*" >> "$HOME/asked"\n' > "$t/.local/bin/framework-dots-settings"
  chmod +x "$t"/bin/* "$t/.local/bin/framework-dots-settings"
  ends() { local n="$1" w="$2"; shift 2; rm -f "$t/asked"; for ((r = 0; r < n; r++)); do env -i HOME="$t" PATH="$t/bin:/usr/bin:/bin" "$@" sh bin/framework-dots-safe stopped || fail "framework-dots-safe failed: $*"; done
    [ "$([ -e "$t/asked" ] && echo yes || echo no)" = "$w" ] || fail "safe mode after $n times $* (it should be: $w)"; rm -f "$t/.local/share/framework-dots/crashes"; }
  ends 2 no SERVICE_RESULT=core-dump EXIT_STATUS=SEGV
  ends 3 yes SERVICE_RESULT=core-dump EXIT_STATUS=SEGV
  ends 3 yes SERVICE_RESULT=exit-code EXIT_STATUS=255
  ends 4 no SERVICE_RESULT=success EXIT_STATUS=0
  ends 4 no SERVICE_RESULT=signal EXIT_STATUS=KILL
  ends 4 no SERVICE_RESULT=exit-code EXIT_STATUS=1
  ends 4 no SERVICE_RESULT=core-dump EXIT_STATUS=SEGV "JOBS=7 plasma-plasmashell.service restart running"
  ends 4 no SERVICE_RESULT=core-dump EXIT_STATUS=ABRT NOKWIN=1
  echo "$(($(date +%s) - 700))
$(($(date +%s) - 650))" > "$t/.local/share/framework-dots/crashes"
  ends 1 no SERVICE_RESULT=core-dump EXIT_STATUS=SEGV
  rm -rf "$t"
}

# things that would be unsafe, looked for by how they're written. It can't replace reading the code
safe() {
  local ours=(-rnIE --exclude-dir=.git --exclude-dir=webwallgl --exclude=test.sh)
  no() { local what="$1" found; shift; found="$(grep "${ours[@]}" "$@" | cut -c1-200)"; [ -z "$found" ] || { echo "$found"; fail "$what"; }; }
  no "a password or key in the code" 'gh[pousr]_[A-Za-z0-9]{30,}|github_pat_[A-Za-z0-9_]{30,}|sk-[A-Za-z0-9_-]{30,}|AKIA[0-9A-Z]{16}|BEGIN [A-Z ]*PRIVATE KEY' .
  no "Python that runs text as a command" 'shell=True|os\.system\(|os\.popen\(|(^|[^.A-Za-z_])eval\(|pickle\.load' bin installer sources wallpapers --include='*.py' --include='framework-dots-*'
  no "a server other computers could reach" '(ListenStream=|bind\(\(")(0\.0\.0\.0|\[?::|\*|[0-9]+$|")' bin systemd wallpapers
  no "a download that isn't encrypted, or doesn't check who it's from" "curl [^|;]*(http://|--insecure| -[a-zA-Z]*k )|wget " bin install.sh system-extras.sh get.sh plasmoids settings wallpapers
  no "an album cover's address read as a pattern (curl needs -g)" 'curl -[a-fh-zA-Z]* .*q\(url\)' plasmoids wallpapers
  no "GitHub steps that could change under us (name a commit, not a version)" 'uses: [^#]*@(v[0-9]|main|master)' .github
  f="$(find . -path ./.git -prune -o ! -type l -perm /6002 -print)"; [ -z "$f" ] || fail "files anyone may change, or that run as somebody else: $f"
}

install() {
  local t f h
  t="$(mktemp -d)"; h="$t/home"; mkdir -p "$h/.config/kitty" "$t/run"; chmod 700 "$t/run"
  # things of yours that have to come back the same
  echo 'font_size 12' > "$h/.config/kitty/kitty.conf"; printf '[General]\nColorScheme=BreezeDark\n' > "$h/.config/kdeglobals"
  printf '[Plugins]\nblurEnabled=false\n' > "$h/.config/kwinrc"; echo 'mine' > "$h/notes.txt"
  cp -a "$h" "$t/before"
  # its own home, and no way to the desktop you may be running this on
  away() { env -i HOME="$h" USER="$(id -un)" PATH=/usr/bin:/bin LANG=C.UTF-8 FD_TEST=1 FD_TOUR=no FD_SUDO='echo ASKED' FD_PKEXEC='echo ASKED' FD_EXTRAS_MISSING='' \
    XDG_RUNTIME_DIR="$t/run" DBUS_SESSION_BUS_ADDRESS=unix:path=/nonexistent QT_QPA_PLATFORM=offscreen "$@" < /dev/null > "$t/log" 2>&1; }
  there() {
    for f in bin/*; do [ -x "$h/.local/bin/${f#bin/}" ] || fail "$1: ${f#bin/} isn't there"; done
    for f in plasmoids/*/; do f="$(basename "$f")"; [ -f "$h/.local/share/plasma/plasmoids/$f/metadata.json" ] || fail "$1: $f isn't there"; done
  }
  if away bash install.sh --yes; then there "install"; else tail -30 "$t/log"; fail "install"; fi
  if away bash install.sh --yes; then there "update"; else tail -30 "$t/log"; fail "update"; fi
  if away bash "$h/.local/share/framework-dots/uninstall.sh" --yes; then
    while read -r f; do cmp -s "$t/before/$f" "$h/$f" || fail "uninstall changed or lost $f"; done < <(cd "$t/before" && find . -type f)
    # empty settings files are KDE's doing; the backup is on purpose
    while read -r f; do [ -e "$t/before/$f" ] || fail "uninstall left $f"; done \
      < <(cd "$h" && find . \( -path ./.cache -o -path './.local/share/framework-dots-backup-*' \) -prune -o \( -type l -o -type f -size +0 \) -print)
  else tail -30 "$t/log"; fail "uninstall"; fi
  rm -rf "$t"
}

case "${1:-}" in code) code ;; install) install ;; "") code; install ;; *) sed -n '2,6s/^# \{0,1\}//p' "$0"; exit 2 ;; esac
[ "$bad" = 0 ] && echo "All good."
exit "$bad"
