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
- A lit particle material's `overbright` doesn't dim below 1: particles aren't lit here, so they'd be all but black. A stand-in,
  not lighting.
