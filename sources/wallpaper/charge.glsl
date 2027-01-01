// What charge.frag and guy.frag share: the charger has been plugged in. Both are items in Over.qml's sheet (over.frag says what the
// colours mean). Everything is laid out on a 3:2 stage in the middle of the screen, "S" dots high, so it fits a tall screen too.
// Light is counted as 1 for the accent and 2 for the brightest.
#define DIGITS_ONLY
#include "clock.glsl"
const int PERCENT[7] = int[7](24, 25, 2, 4, 8, 19, 3);
float S, top, light = 0.0, leave = 0.0;
void stage() { S = min(grid.y, floor(grid.x / 1.5)); top = floor((grid.y - S) * 0.5); }
float around(float x) { return floor(x + 0.5); }
float hash(float n) { return fract(sin(n * 127.1 + 3.7) * 43758.5453); }
// how much of the picture to leave out behind it all: more in light mode, where the black hole would stay black and cover things
float quiet(float dark) { return mix(dark, 0.95, lightness); }
// a dot drawn over the picture, in place of its own
void put(float v) { light = max(light, v); leave = max(leave, min(1.0, v)); }
// a percentage: how many digits it has, how wide it is, and whether a dot is part of it ("at": its top left dot, s: dots per cell)
int count(float v) { return v > 99.5 ? 3 : v > 9.5 ? 2 : 1; }
float span(float v, float s) { return float(count(around(v)) * 6 + 5) * s; }
bool number(vec2 c, float v, vec2 at, float s) {
    v = around(v);
    ivec2 h = ivec2(floor((c - at) / s)); int n = count(v), all = int(v), which = h.x / 6, x = h.x - which * 6;
    if (h.x < 0 || h.y < 0 || h.y > 6 || which > n) return false;
    if (which == n) return x < 5 && ((PERCENT[h.y] >> (4 - x)) & 1) == 1;
    return on(which == n - 1 ? all % 10 : which == n - 2 ? all / 10 % 10 : all / 100, x, h.y);
}
// Numbers stand out from the picture by a soft shadow in their own shape: never a box
bool written(vec2 c);
void shade(vec2 c) {
    float r = max(2.0, around(S / 46.0)) * 0.5, sum = 0.0;
    for (int y = -3; y <= 3; y++) for (int x = -3; x <= 3; x++)
        if (written(c + floor(vec2(x, y) * r + 0.5))) sum += float((4 - abs(x)) * (4 - abs(y)));
    leave = max(leave, min(0.84, sum / 256.0 * 3.4));
}
vec4 result() { return vec4(0.0, 0.0, light < 1.0 ? 0.68 * light : min(1.0, 0.68 + 0.32 * (light - 1.0)), leave); }
