WebWallGL 3.5.1, which plays Wallpaper Engine scenes in a web page: https://github.com/oneincase/webwallgl
`webwallgl.global.min.js` is the file from the npm package `webwallgl` 3.5.1 (MIT License, see `LICENSE`) with these fixes, to
carry over when it's updated:

- Animated pictures on puppet layers show one frame at a time, not the whole sheet.
- Layers with a special blend mode (Tint and so on) use their colour, so scenes that shift colour do.
- Box and sphere particle emitters with no `distancemax` spread over `256 256 0` (the default linux-wallpaperengine uses), not from one point.
- Scripts can move layers in the drawing order (`sortLayer`), so layers a script makes stay under the ones above.
It includes Mediabunny (https://github.com/Vanilagy/mediabunny), Mozilla Public License 2.0: https://mozilla.org/MPL/2.0/
- Old animated pictures (`TEXS0001`, as in `gifscene.pkg`) play: their numbers are read as whole numbers, and frames on several
  sheets are stacked into one. Without this they're black.
- 3D scenes (no flat canvas) with particles: models hide the particles behind them, the particle layer is turned on all three
  axes, `vortex_v2` spins about its own `axis` (`centerforce` keeps particles on their circles, a guess at what it means), and
  lit particle materials are lit by the scene's point lights (colour, strength, distance; one value per particle).
- Where there's no such light to use (flat scenes), a lit particle material's `overbright` doesn't dim below 1, or the
  particles would be all but black.
- Particles that bend what's behind them (rain splashes) show in HDR scenes: they get a copy of the picture, not the one
  being drawn on, which the graphics card refuses.
- The graphics card isn't timed (`function zk` returns its do-nothing timer): nothing here reads the time, and asking
  for it every frame held the processor up.
- A video in a scene is copied to the graphics card when it has a new picture (`dwNewFrame`), not every time the scene
  is drawn (a 24 a second video was copied 30 or more times a second).
