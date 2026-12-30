# Building the shaders

Each `.qsb` the theme ships is built from a source here with Qt's `qsb` (in qt6-shadertools). Check the flags below match the
shipped file before replacing it (`qsb -d file.qsb` lists its targets), and keep these sources up to date: a stale source
still compiles, without any error, and quietly drops whatever it's missing.

| Source | Ships as | Targets |
| --- | --- | --- |
| `wallpaper/field.frag`, `swirl.frag`, `disc.frag`, `dunes.frag`, `jet.frag`, `life.frag`, `rain.frag`, `stars.frag`, `waves.frag`, `film.frag`, `alive.frag`, `colour.frag`, `soften.frag`, `turn.frag`, `over.frag`, `flock.vert`, `flock.frag` | `wallpapers/plugin/framework.dots.wallpaper/contents/shaders/*.qsb` | `--glsl "300 es,330" --hlsl 50 --msl 12` |
| `wallpaper/dots.frag` | same folder | `--glsl "100 es,120,150" --hlsl 50 --msl 12` |
| `glow/glow.frag`, `glow/glow.vert` | `kwin-scripts/framework_dots_glow/contents/ui/shaders/` | `--glsl "100 es,120,150,300 es,330"` (KWin needs the vertex shader too) |
| `lyrics/*.frag` | `plasmoids/local.dotlyrics/contents/ui/` | `--glsl "100 es,120,150" --hlsl 50 --msl 12` |
| `boards/vis.frag` | `plasmoids/local.dotvisual/contents/shaders/` | `--glsl "100 es,120,150" --hlsl 50 --msl 12` |
| `search/ripple.frag` | `plasmoids/local.dotlauncher/contents/shaders/` | `--glsl "100 es,120,150" --hlsl 50 --msl 12` |
| `boards/face.frag` | `plasmoids/local.dotcalendar/contents/shaders/face.frag.qsb` (also the clock's; then `sources/check-copies.sh --sync`) | `--glsl "100 es,120,150"` |

`dots.frag`, `film.frag` and `alive.frag` are each built twice: as they are, and with `-D OVER` as `dots-over.frag.qsb`, `film-over.frag.qsb`
and `alive-over.frag.qsb` (same flags), which the wallpaper uses while the clock or Welcome back lies over the dots (`Over.qml`).
`over.frag` and `flock.vert` both include `wallpaper/clock.glsl` (the clock's digits): build them again when it changes.

Example: `qsb --glsl "300 es,330" --hlsl 50 --msl 12 -o wallpapers/plugin/framework.dots.wallpaper/contents/shaders/field.frag.qsb sources/wallpaper/field.frag`

`alive.frag` draws the same dots as `film.frag`, moving: a change to how the dots look goes into both.
