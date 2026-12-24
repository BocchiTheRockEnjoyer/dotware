# Draws Dotware's own icon (Dot Settings): the wordmark's D and an accent dot. Run from the repo's top folder.
# "a" follows the accent: KDE replaces ColorScheme-Highlight with the highlight colour.
rows = ["wwww....",
        ".w..w...",
        ".w...w..",
        ".w...w..",
        ".w...w..",
        ".w..w.aa",
        "wwww..aa"]
p, r = 4.4, 1.95
x0, y0 = 24 - len(rows[0]) * p / 2, 24 - len(rows) * p / 2
dots = "".join('<circle cx="%.2f" cy="%.2f" r="%s" %s/>' % (x0 + (x + .5) * p, y0 + (y + .5) * p, r,
               'fill="#f6f6f6"' if v == "w" else 'class="ColorScheme-Highlight" fill="currentColor"')
               for y, l in enumerate(rows) for x, v in enumerate(l) if v != ".")
open("icons/hicolor/dotware.svg", "w").write(
    '<svg xmlns="http://www.w3.org/2000/svg" width="48" height="48" viewBox="0 0 48 48"><defs><style id="current-color-scheme" type="text/css">'
    '.ColorScheme-Highlight{color:#f3531a;}</style></defs><rect x="3" y="3" width="42" height="42" rx="9" fill="#111"/>'
    '<rect x="3.5" y="3.5" width="41" height="41" rx="8.5" fill="none" stroke="#fff" stroke-opacity=".16"/>' + dots + '</svg>\n')
