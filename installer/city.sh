# shellcheck shell=bash
# For the installer's window, while it's open: it writes the city you typed to "ask", and this answers in "place" with
# what the weather service makes of it ("London, England, United Kingdom", nothing if there's no such place, or "?" if the
# service can't be reached). Qt's own web requests can hang, so curl does it, as in the widgets.
city_answer() {      # the folder shared with the window
  local q r
  [ -s "$1/ask" ] && ! cmp -s "$1/ask" "$1/asked" || return 0
  cp "$1/ask" "$1/asked"; IFS= read -r q < "$1/asked" || true
  if r="$(curl -fsS --max-time 6 -G --data-urlencode "name=$q" "https://geocoding-api.open-meteo.com/v1/search?count=1" 2>/dev/null)"; then
    r="$(python3 -I -c 'import json, sys
r = (json.load(sys.stdin).get("results") or [{}])[0]
print(", ".join(dict.fromkeys(str(r[k]) for k in ("name", "admin1", "country") if r.get(k))))' <<< "$r" 2>/dev/null || true)"
  else r="?"; fi
  printf '%s\t%s\n' "$q" "$r" > "$1/place.new"; mv "$1/place.new" "$1/place"
}
