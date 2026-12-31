#version 440
#extension GL_GOOGLE_include_directive : require
// The charger has been plugged in: dots run in from both sides of the screen and fill a battery up to where it is now, with the number
// over it. An item in Over.qml's sheet: over.frag says what the colours mean.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 grid;       // dots
    vec4 digits;     // the percentage: hundreds, tens and ones (10: none), and how many of them there are
    float level;     // 0 .. 1
    float t;         // seconds since it was plugged in
    float len;
};
#include "clock.glsl"
const int PERCENT[7] = int[7](24, 25, 2, 4, 8, 19, 3);
float hash(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
void main() {
    vec2 c = floor(qt_TexCoord0 * grid);
    float show = smoothstep(0.0, 0.5, t) * (1.0 - smoothstep(len - 0.7, len, t));
    float wide = floor(min(grid.x * 0.45, 62.0 * max(1.0, max(grid.x, grid.y) / 224.0)) * 0.5) * 2.0, high = max(9.0, floor(wide * 0.17) * 2.0 - 1.0);
    vec2 at = floor(vec2((grid.x - wide) * 0.5, grid.y * 0.5)), p = c - at;
    float light = 0.0, dim = 0.45 * show, full = smoothstep(0.5, len * 0.55, t) * level;
    bool inside = p.x >= 0.0 && p.x < wide && p.y >= 0.0 && p.y < high;
    if (inside) {
        dim = show;
        bool edge = p.x < 1.0 || p.y < 1.0 || p.x >= wide - 1.0 || p.y >= high - 1.0;
        float room = wide - 4.0, x = p.x - 2.0;
        if (edge) light = 0.72;
        else if (x >= 0.0 && x < room && p.y >= 2.0 && p.y < high - 2.0) {
            float front = full * room + (hash(vec2(p.y, 3.0)) - 0.5) * 5.0 * step(0.001, level - full);      // uneven while it fills
            if (x < front) light = 0.66 + 0.3 * exp(-pow((x - fract(t * 0.55) * (room + 30.0) + 10.0) / 7.0, 2.0));      // a gleam runs along it
        }
    } else if (p.x >= wide && p.x < wide + 3.0 && abs(p.y - (high - 1.0) * 0.5) < high * 0.2) { dim = show; light = 0.72; }
    else if (p.x >= -2.0 && p.x < wide + 5.0 && p.y >= -2.0 && p.y < high + 2.0) dim = show;      // a gap, so that it stands out from the picture
    else if (p.y >= 1.0 && p.y < high - 1.0) {
        // the ones on their way: each row its own few, faster as they get there
        float side = p.x < 0.0 ? 0.0 : 1.0, away = side < 0.5 ? -p.x : p.x - wide - 1.0, path = max(at.x, 1.0);
        for (float i = 0.0; i < 3.0; i += 1.0) {
            float h = hash(vec2(p.y + i * 17.0, side + 5.0)), k = (t - 0.1 - h * 0.9 - i * 0.55) / 0.75;
            if (k < 0.0 || k > 1.0 || k > 0.0 && t - k * 0.75 > len * 0.55) continue;
            float d = away - path * (1.0 - k * k), tail = 3.0 + 9.0 * k;
            if (d > -0.5 && d < tail) light = max(light, 0.95 * (1.0 - max(d, 0.0) / tail));
        }
    }
    // the number
    float cell = max(1.0, floor(wide / 26.0)), n = digits.w, span = (n * 6.0 + 5.0) * cell;
    vec2 q = (c + 0.5 - vec2(floor((grid.x - span) * 0.5), at.y - 11.0 * cell)) / cell;
    if (q.x > -1.0 && q.y > -1.0 && q.x < n * 6.0 + 6.0 && q.y < 8.0) {
        dim = max(dim, 0.85 * show);
        ivec2 h = ivec2(floor(q)); int which = h.x / 6, x = h.x - which * 6;
        bool it = q.x >= 0.0 && h.y >= 0 && h.y < 7 && (which < int(n + 0.5) ? on(digit(which), x, h.y) : which == int(n + 0.5) && x < 5 && ((PERCENT[h.y] >> (4 - x)) & 1) == 1);
        if (it) { light = 0.9; dim = show; }
    }
    fragColor = vec4(0.0, 0.0, light * show, dim) * qt_Opacity;
}
