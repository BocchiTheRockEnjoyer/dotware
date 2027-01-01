#version 440
#extension GL_GOOGLE_include_directive : require
// Plugged in, with the little battery guy: he opens a chest and holds up the charge he finds in it, or pumps the percentage up like a
// balloon. He, the chest and the pump come from guy.png (guy.js draws it), a few pictures a second; the numbers and the hose are drawn here.
// guy.png, for each cell: red is its light, green its light where his battery is filled, and blue says what it is: 0 nothing, 1 .. 250
// part of his battery, filled from that much (of 250) on, 253 light only in the cell's first dot, 255 plain.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 grid;       // dots
    float kind;      // 0 chest, 1 pump
    float percent;   // 0 .. 100
    float t;         // seconds since it was plugged in
    float lightness; // 1 in light mode
};
layout(binding = 1) uniform sampler2D sheet;
#include "charge.glsl"
float value, cell; vec2 at;
bool written(vec2 c) { return number(c, value, at, cell); }
// the picture's part: "from" is where it starts in guy.png, "size" one frame, "zero" where his feet (or the middle) are in it
void guy(vec2 c, vec2 stand, float big, vec2 from, vec2 size, vec2 zero, float across, float frame, float full, float shown) {
    vec2 p = (c - stand) / big, q = floor(p) + zero;
    if (q.x < 0.0 || q.y < 0.0 || q.x >= size.x || q.y >= size.y) return;
    vec3 s = texelFetch(sheet, ivec2(from + vec2(mod(frame, across), floor(frame / across)) * size + q + 0.5), 0).rgb;
    float what = around(s.b * 255.0), v = s.r; if (what < 0.5) return;
    if (what < 251.0 && what <= full * 250.0) v = s.g * (full - what / 250.0 < 0.12 && s.g < 0.9 ? 1.2 : 1.0);
    if (what > 252.5 && what < 253.5) { vec2 in_ = floor((p - floor(p)) * big + 0.01); if (in_.x + in_.y > 0.0) return; }
    v = v < 0.68 ? v / 0.68 : 1.0 + (v - 0.68) / 0.32;
    if (what > 252.5 && what < 253.5) { put(v * shown); return; }
    light = v * shown; leave = max(leave, (v > 0.0 ? 1.0 : 0.93) * shown);
}
void main() {
    vec2 c = floor(qt_TexCoord0 * grid); stage();
    float big = max(1.0, around(S / 78.0)), mid = around(grid.x * 0.5), shown, k, v;
    if (kind < 0.5) {
        float s = t + 0.7, T = floor(s * 14.0) / 14.0, got = smoothstep(2.35, 4.1, T);
        shown = smoothstep(0.0, 0.35, t) * (1.0 - smoothstep(4.75, 5.2, s)); leave = quiet(0.76) * shown;
        guy(c, vec2(mid, around(S * 0.68) + top), big, vec2(0.0), vec2(96.0, 60.0), vec2(42.0, 58.0), 8.0, clamp(floor(s * 14.0) - 9.0, 0.0, 63.0), got * percent / 100.0, shown);
        value = got * percent; cell = max(1.0, around(S / 60.0)); k = smoothstep(2.1, 2.4, s) * (1.0 - smoothstep(4.75, 5.15, s)); v = 1.7;
        at = vec2(around(mid - span(value, cell) * 0.5), around(S * 0.745) + top);
    } else {
        float s = t + 0.45, T = floor(s * 16.0) / 16.0, n = clamp(floor((T - 1.24) / 0.48) + 1.0, 0.0, 6.0), last = n > 0.0 ? T - 0.76 - n * 0.48 : 9.0;
        float y = around(S * 0.64) + top, feet = mid - 34.0 * big, nx = mid + 19.0 * big, bob = T > 4.0 ? around(sin((T - 4.0) * 6.0) * 2.0) * big : 0.0;
        shown = smoothstep(0.0, 0.35, t) * (1.0 - smoothstep(4.75, 5.2, s)); leave = quiet(0.76) * shown;
        float lo = max(1.0, around(big * 0.6)), hi = 2.0 * big + (big < 1.5 && percent < 99.5 ? 1.0 : 0.0);
        value = percent * n / 6.0; cell = around(lo + (hi - lo) * n / 6.0) + (last < 0.07 ? 1.0 : 0.0); k = shown; v = last < 0.1 ? 2.0 : 1.45;
        float half_ = span(value, cell) * 0.5, ny = y - 11.0 * big, x0 = feet + 19.0 * big, x1 = around(nx - half_ - 3.0 * big);
        at = vec2(around(nx - half_), ny - around(3.5 * cell) - bob);
        // the hose, with a lump of air running through it at each push
        if (c.x >= x0 && c.x < x1) {
            float u = (c.x - x0) / (x1 - x0), j = c.y - around(y - 2.0 * big + sin(u * 3.14159) * big - u * u * (3.0 - 2.0 * u) * (9.0 * big - bob));
            bool lump = last < 0.3 && abs(u - last / 0.3) < 0.07;
            if (j >= (lump ? -big : 0.0) && j < (lump ? 2.0 * big : big)) put((lump ? 1.9 : 0.7) * shown);
        }
        if (last < 0.25) for (float i = 0.0; i < 10.0; i += 1.0) {
            float a = i * 0.62831853, q = last / 0.25; vec2 b = c - floor(vec2(nx + cos(a) * (half_ + (2.0 + q * 5.0) * big), ny + sin(a) * (3.5 * cell + (2.0 + q * 5.0) * big)) + 0.5);
            if (b.x >= 0.0 && b.y >= 0.0 && b.x < big && b.y < big) put(1.6 * (1.0 - q) * shown);
        }
        guy(c, vec2(feet, y), big, vec2(0.0, 480.0), vec2(40.0), vec2(15.0, 38.0), 16.0, clamp(floor(s * 16.0) - 7.0, 0.0, 76.0), percent / 100.0, shown);
    }
    if (k > 0.0) { if (written(c)) put(v * k); float was = leave; leave = 0.0; shade(c); leave = max(was, leave * k); }
    fragColor = result() * qt_Opacity;
}
