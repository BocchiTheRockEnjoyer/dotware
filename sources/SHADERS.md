# Building the shaders

Each `.qsb` the theme ships is built from a source here with Qt's `qsb` (in qt6-shadertools). Check the flags below match the
shipped file before replacing it (`qsb -d file.qsb` lists its targets), and keep these sources up to date: a stale source
still compiles, without any error, and quietly drops whatever it's missing.

| Source | Ships as | Targets |
| --- | --- | --- |
| `wallpaper/field.frag`, `swirl.frag`, `life.frag`, `rain.frag`, `stars.frag`, `waves.frag`, `houses.frag`, `train.frag`, `lake.frag`, `riverwalk.frag`, `sea.frag` (twice, see below), `film.frag`, `letters.frag`, `alive.frag`, `colour.frag`, `soften.frag`, `turn.frag`, `over.frag`, `ring.frag`, `party.frag`, `charge.frag`, `guy.frag`, `flock.vert`, `flock.frag` | `wallpapers/plugin/framework.dots.wallpaper/contents/shaders/*.qsb` | `--glsl "300 es,330" --hlsl 50 --msl 12` |
| `wallpaper/dots.frag`, `disc.frag`, `dunes.frag`, `jet.frag` | same folder | `--glsl "100 es,120,150" --hlsl 50 --msl 12` |
| `glow/glow.frag`, `glow/glow.vert` | `kwin-scripts/framework_dots_glow/contents/ui/shaders/` | `--glsl "100 es,120,150,300 es,330"` (KWin needs the vertex shader too) |
| `lyrics/*.frag` | `plasmoids/local.dotlyrics/contents/ui/` | `--glsl "100 es,120,150" --hlsl 50 --msl 12` |
| `boards/vis.frag` | `plasmoids/local.dotvisual/contents/shaders/` | `--glsl "100 es,120,150" --hlsl 50 --msl 12` |
| `search/ripple.frag` | `plasmoids/local.dotlauncher/contents/shaders/` | `--glsl "100 es,120,150" --hlsl 50 --msl 12` |
| `boards/face.frag` | `plasmoids/local.dotcalendar/contents/shaders/face.frag.qsb` (also the clock's; then `sources/check-copies.sh --sync`) | `--glsl "100 es,120,150"` |

`dots.frag`, `film.frag` and `alive.frag` are each built twice: as they are, and with `-D OVER` as `dots-over.frag.qsb`, `film-over.frag.qsb`
and `alive-over.frag.qsb` (all three with the first row's targets), which the wallpaper uses while the clock, Welcome back or Dot Search's ripple (`ring.frag`) lies over the dots (`Over.qml`).
`over.frag`, `party.frag`, `charge.frag`, `guy.frag` and `flock.vert` all include `wallpaper/clock.glsl` (the clock's digits): build them again when it changes.
`charge.frag` and `guy.frag` also share `wallpaper/charge.glsl`. The little battery guy's pictures are in `guy.png`, drawn by `guy.js`:
`python3 sources/wallpaper/guy.py wallpapers/plugin/framework.dots.wallpaper/contents/shaders/guy.png [a bigger copy to look at]`.

Example: `qsb --glsl "300 es,330" --hlsl 50 --msl 12 -o wallpapers/plugin/framework.dots.wallpaper/contents/shaders/field.frag.qsb sources/wallpaper/field.frag`

`alive.frag` draws the same dots as `film.frag`, moving: a change to how the dots look goes into both.

`letters.frag` draws `film.frag`'s picture in letters, still or moving. Their shapes are in `letters.png` beside the shaders, made by
`python3 sources/wallpaper/letters.py wallpapers/plugin/framework.dots.wallpaper/contents/shaders/letters.png`.

## Scenes

`houses.frag` is the first pattern that shows a place, and how the next ones (a riverside, a camp, a reef) can be made:

1. One shader, no picture made beforehand. Each dot asks what it's part of: which house, which window, where in it. That runs once per
   dot, not per pixel, so it costs little beside `dots.frag`, and there's nothing to redraw when a screen changes or wakes up.
2. Paint in order, later over earlier, with `box()`, `sprite()` and `halo()` on `v`, as you would on paper. Set `at` to the dot, or to
   where it is inside a thing, first. Small figures are bits in a number, one a dot.
3. Say how lit things are as 0 unlit, 1 accent, 2 nearly white; the last lines of `main` turn that into what `dots.frag` expects.
4. Find things by dividing (`floor(x / wide)`), not by looping over them. Sizes are in dots; bigger screens get more, never stretched.
5. Chance comes from `four()`, by the thing's place, so it stays the same from frame to frame. Anything that repeats uses `wave()`.
6. The hour comes in as `sunUp`, `sunTurn`, `homes` and `tonight` (`Day.qml`, or a fixed evening for **Always night**).
7. Seasons and weather come in as `season`, `outdoors`, `falling` and `animals` (the settings `SceneSeason`, `SceneWeather` and `SceneAnimals`, or the
   real ones from `Day.qml` and `Weather.qml`). A scene that uses them goes into the `scenery` lists in `Dots.qml`, `config.qml` and `settings/Main.qml`,
   and draws its own rain and snow.
   One with colours of its own (`ScenePaint`) puts them in green and blue, as `packed_()` in each of them does and `own()` in `dots.frag` undoes:
   paint a thing, then `made(was, colour)` gives its colour to the dots that changed. `lake.png` says in green what a dot is made of.
   Places stay dark in light mode (`place` in `main.qml`), so `pale` and `light` only matter while one pattern fades into another.
8. Figures too detailed for bits in a number come from a picture beside the shader, a pixel a dot: `lake.frag`'s people, deer and leafy tree are
   in `lake.png`, made by `python3 sources/wallpaper/lake.py wallpapers/plugin/framework.dots.wallpaper/contents/shaders/lake.png [a bigger copy to look at]`. Where each
   figure sits in it is written in both.
9. In `Dots.qml`: its name in `pattern`, its `density`, `trail` and `size`, and ten frames a second (`rate`), which is the real saving.

`riverwalk.frag` shows how to do a reflection: work out which dot of the scene above the water shows here, and paint that one. Its
towers are found by walking along the row (rule 4's exception), so the skyline is the approved drawing's: `chance()` is the drawing's own.
`sea.frag` is two scenes in one, as they share their fish: `reef.frag.qsb`, and with `-D DEEP` added `deepsea.frag.qsb`. What it adds:

- Where a fish is follows from the time (`swim()`): from one turn to the next, all equally long, with the places where it turns drawn by
  chance. Its speed is worked out from those, so it's always facing the way it goes. `facing` goes smoothly from 1 to -1 in a turn, and the
  fish is drawn that much narrower. Give a fish a jump in `facing` and it flips, which looks wrong at once.
- `lure` and `drift` (`follow()` in `Dots.qml`) are all it hears of the pointer: where the fish gather and how far they've come.
- Fifteen frames a second for the reef, whose fish swim up to fifteen dots a second, so none skips a dot; ten in the deep, where all is slower.

`train.frag` moves sideways without end, which needs more care: `Dots.qml` counts how far it has come (`way`) and starts over after `ride`, and
everything that passes at speed `v` has to come round a whole number of times in it. `grain`, `ripple` and `cells` round their steps so that it
does; use those rather than a noise or a wave of `way` itself. Near things cross the screen quickly, so it runs at the full rate that's set.
