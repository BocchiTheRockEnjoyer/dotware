#version 440
#extension GL_GOOGLE_include_directive : enable
// What lies over the wallpaper's dots (Over.qml): a small picture with one pixel per dot, that dots.frag, film.frag and
// alive.frag look up before they draw one. For each dot:
//   red, green  which dot of the picture to show here instead, as steps right and down
//   blue        light to add, 0 .. 1 (in light mode: ink)
//   alpha       how much of the picture's own dot to leave out, 0 .. 1
// All zero leaves the wallpaper as it is. Things are drawn on top of each other as usual (red, green and blue already
// multiplied by alpha), so another effect is one more item in Over.qml's sheet.
// This one draws the clock while it stands still, the quiet round it, and the dots flying in after unlocking.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 grid;       // dots
    vec4 digits;
    vec2 at;         // the clock's top left corner, in dots
    float cell;      // dots per cell of a digit
    float solid;     // 1: draw the digits (0: they're flying, see flock.vert)
    float woven;     // 1: the picture shows through the digits
    float quiet;     // how much the dots round the digits are dimmed, 0 .. 1
    float dim;       // and all the others
    float come;      // the dots flying in: 0 .. 1, 1 when they're all there
    float filmic;    // 1: "pic" is a picture to be drawn in dots, 0: one with a pixel per dot
    float lightness;
    float hidden;    // 1: the picture wasn't on show before they came, so there's nothing to fade
};
layout(binding = 1) uniform sampler2D pic;
#include "clock.glsl"
const float LAYERS = 64.0;
float ease(float t) { t = clamp(t, 0.0, 1.0); return t * t * (3.0 - 2.0 * t); }
float hash(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
float bright(vec2 dot_) {
    vec4 s = textureLod(pic, (dot_ + 0.5) / grid, filmic * 2.0);
    float l = dot(s.rgb, vec3(0.2126, 0.7152, 0.0722));
    return filmic > 0.5 ? mix(l, 1.0 - l, lightness) : s.r;
}
// Every dot belongs to one of 64 groups. A group starts at one point beyond the screen's edge and spreads out, turning and
// swaying, until each of its dots is in its place, so it can be worked out backwards: which dots of that group are here now (many
// while it's small: up to four are looked at)? The brightest one shows.
vec4 arriving(vec2 c) {
    float q = 0.55 + come * 2.55, best = -1.0, soon = 0.0;
    vec2 from = vec2(0.0);
    for (float j = 0.0; j < LAYERS; j += 1.0) {
        float a = 6.2831853 * fract(j * 0.618034), r = fract(j * 0.754878 + 0.37), k = ease((q - r * 0.9) / 2.2);
        if (k < 0.03) continue;
        vec2 start = grid * (0.5 + vec2(cos(a), sin(a)) * (vec2(0.6, 0.7) + 0.4 * r));
        float n = min(2.0, ceil(1.0 / k - 0.3)), turn = (1.0 - k) * (2.2 + r) * (mod(j, 2.0) * 2.0 - 1.0);
        vec2 sway = (1.0 - k) * 0.07 * grid.x * sin(c.yx * 14.0 / grid.x + j * vec2(2.4, 1.7));
        mat2 back = mat2(cos(turn), -sin(turn), sin(turn), cos(turn)) / k;
        vec2 mid = 0.5 * grid, to = mix(start, mid, k);        // it turns round its own middle
        for (float i = 0.0; i < n * n; i += 1.0) {
            vec2 t = floor(mid + back * (c + (vec2(mod(i, n), floor(i / n)) + 0.5) / n + sway - to));
            if (t.x < 0.0 || t.y < 0.0 || t.x >= grid.x || t.y >= grid.y || floor(hash(t) * LAYERS) != j) continue;
            float b = bright(t);
            if (b > best) { best = b; from = t; soon = 1.0 - k; }
        }
    }
    if (best < 0.0) return vec4(0.0, 0.0, 0.0, max(hidden, min(1.0, come * 12.0)));      // nothing here: what was there fades
    return vec4(from - c, 0.3 * soon * smoothstep(0.03, 0.15, best), 0.0);
}
void main() {
    vec2 c = floor(qt_TexCoord0 * grid);
    vec4 o = come < 1.0 ? arriving(c) : vec4(0.0);
    vec4 k = vec4(0.0, 0.0, 0.0, dim);
    vec2 p = (c + 0.5 - at) / cell;
    if (quiet > 0.0 && p.x > -3.0 && p.y > -3.0 && p.x < 28.0 && p.y < 10.0) {
        ivec2 here = ivec2(floor(p));
        if (solid > 0.5 && lit(here)) k = woven > 0.5 ? vec4(0.0, 0.0, 0.62, 0.0) : vec4(0.0, 0.0, 0.9, 1.0);
        else {
            float near = 9.0;
            for (int y = -2; y <= 2; y++) for (int x = -2; x <= 2; x++)
                if (lit(here + ivec2(x, y))) near = min(near, length(max(abs(p - vec2(here + ivec2(x, y)) - 0.5) - 0.5, 0.0)));
            k.a = max(k.a, quiet * (1.0 - smoothstep(0.6, 2.2, near)));
        }
    }
    fragColor = (k + o * (1.0 - k.a)) * qt_Opacity;
}
