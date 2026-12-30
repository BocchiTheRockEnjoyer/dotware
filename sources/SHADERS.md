# Building the shaders

Each `.qsb` the theme ships is built from a source here with Qt's `qsb` (in qt6-shadertools). Check the flags below match the
shipped file before replacing it (`qsb -d file.qsb` lists its targets), and keep these sources up to date: a stale source
still compiles, without any error, and quietly drops whatever it's missing.

| Source | Ships as | Targets |
| --- | --- | --- |
| `wallpaper/field.frag`, `swirl.frag`, `disc.frag`, `dunes.frag`, `jet.frag`, `life.frag`, `rain.frag`, `stars.frag`, `waves.frag`, `film.frag`, `letters.frag`, `alive.frag`, `colour.frag`, `soften.frag`, `turn.frag` | `wallpapers/plugin/framework.dots.wallpaper/contents/shaders/*.frag.qsb` | `--glsl "300 es,330" --hlsl 50 --msl 12` |
| `wallpaper/dots.frag` | same folder | `--glsl "100 es,120,150" --hlsl 50 --msl 12` |
| `glow/glow.frag`, `glow/glow.vert` | `kwin-scripts/framework_dots_glow/contents/ui/shaders/` | `--glsl "100 es,120,150,300 es,330"` (KWin needs the vertex shader too) |
| `lyrics/*.frag` | `plasmoids/local.dotlyrics/contents/ui/` | `--glsl "100 es,120,150" --hlsl 50 --msl 12` |
| `boards/vis.frag` | `plasmoids/local.dotvisual/contents/shaders/` | `--glsl "100 es,120,150" --hlsl 50 --msl 12` |
| `search/ripple.frag` | `plasmoids/local.dotlauncher/contents/shaders/` | `--glsl "100 es,120,150" --hlsl 50 --msl 12` |
| `boards/face.frag` | `plasmoids/local.dotcalendar/contents/shaders/face.frag.qsb` (also the clock's; then `sources/check-copies.sh --sync`) | `--glsl "100 es,120,150"` |

Example: `qsb --glsl "300 es,330" --hlsl 50 --msl 12 -o wallpapers/plugin/framework.dots.wallpaper/contents/shaders/field.frag.qsb sources/wallpaper/field.frag`

`alive.frag` draws the same dots as `film.frag`, moving: a change to how the dots look goes into both.

`letters.frag` draws `film.frag`'s picture in letters, still or moving. Their shapes are in `letters.png` beside the shaders, made by
`python3 sources/wallpaper/letters.py wallpapers/plugin/framework.dots.wallpaper/contents/shaders/letters.png`.
