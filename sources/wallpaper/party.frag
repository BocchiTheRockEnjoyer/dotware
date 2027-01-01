#version 440
#extension GL_GOOGLE_include_directive : require
// Fireworks: at New Year, and when a countdown ends. An item in Over.qml's sheet: over.frag says what the colours mean. Rockets climb and
// open one after another, each worked out from its number alone; for each dot only the nearest spark of each is looked at.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 grid;       // dots
    vec4 digits;     // the new year, or 10s for none
    float t;         // seconds since the first rocket
    float len;       // no more rockets after this many seconds
    float every;     // seconds between them
    float seed;
};
#include "clock.glsl"
const float RISE = 1.0, LIFE = 3.9, TAU = 6.2831853;
float hash(float n) { return fract(sin(n * 127.1 + seed * 311.7) * 43758.5453); }
float soft(float d) { return 1.0 - smoothstep(0.6, 1.35, d); }
// the year's four digits, without a colon, from their top left dot: is a dot part of them
bool written(vec2 c, vec2 from, float cell) {
    ivec2 h = ivec2(floor((c - from) / cell)); int which = h.x / 6;
    return h.x >= 0 && h.y >= 0 && h.y < 7 && which < 4 && on(digit(which), h.x - which * 6, h.y);
}
void main() {
    vec2 c = floor(qt_TexCoord0 * grid) + 0.5;
    float S = min(grid.x, grid.y), light = 0.0, sky = 0.0, last = floor(t / every);
    for (float i = max(0.0, last - ceil(LIFE / every)); i <= last; i += 1.0) {
        if (i * every > len) break;
        float age = t - i * every - 0.45 * every * hash(i + 0.7);
        if (age < 0.0 || age > LIFE) continue;
        // side to side by turns, so that two never open in the same place
        vec2 at = vec2(grid.x * (mod(i, 2.0) * 0.46 + 0.07 + 0.4 * hash(i + 0.1)), grid.y * (0.14 + 0.32 * hash(i + 0.2)));
        if (age < RISE) {
            float k = age / RISE, y = mix(grid.y + 3.0, at.y, 1.0 - (1.0 - k) * (1.0 - k));
            float x = at.x + (1.0 - k) * (hash(i + 0.3) - 0.5) * 0.16 * S;
            float below = c.y - y, tail = 4.0 + 12.0 * (1.0 - k);
            if (abs(c.x - x) < 0.75 && below > -0.75 && below < tail) light = max(light, (1.0 - max(0.0, below) / tail) * 0.8);
            continue;
        }
        float a = age - RISE, end = LIFE - RISE, kind = floor(hash(i + 0.4) * 4.0);
        float R = S * (0.22 + 0.17 * hash(i + 0.5)) * (1.0 - exp(-2.8 * a)), fall = S * (kind == 2.0 ? 0.03 : 0.012) * a * a;
        vec2 q = c - at - vec2(0.0, fall);
        float r = length(q);
        if (r > R * 1.15 + 3.0) continue;
        float fade = pow(1.0 - a / end, kind == 2.0 ? 0.8 : 1.3), v = 0.0, turn = hash(i + 0.6) * TAU;
        // 0: a full flower, 1: two rings, 2: a willow whose sparks leave long tails, 3: a star
        for (float j = 0.0; j < 3.0; j += 1.0) {
            float n = kind == 1.0 ? 34.0 - 12.0 * j : kind == 2.0 ? 22.0 : kind == 3.0 ? 50.0 : 30.0 - 8.0 * j, size = kind == 2.0 ? 1.0 - 0.12 * j : 1.0 - 0.33 * j;
            if (kind == 1.0 && j > 1.0 || kind == 3.0 && j > 0.0) break;
            float step_ = TAU / n, which = floor((atan(q.y, q.x) - turn - j * 0.4) / step_ + 0.5), w = which * step_ + turn + j * 0.4;
            if (kind == 3.0) size = 0.55 + 0.45 * abs(cos(2.5 * which * step_));
            vec2 dir = vec2(cos(w), sin(w));
            float far = R * size * (kind == 3.0 ? 1.0 : 0.92 + 0.12 * hash(mod(which + n, n) + j * 40.0 + i)), along = dot(q, dir), off = length(q - dir * along);
            float tail = (kind == 2.0 ? 0.6 : 0.3) * far;
            v = max(v, soft(length(q - dir * far)));
            if (along < far && along > far - tail) v = max(v, soft(off) * 0.75 * (1.0 - (far - along) / max(tail, 0.01)));
        }
        // they glitter as they go out
        float glitter = fract(sin(dot(c, vec2(12.9898, 78.233)) + floor(t * 11.0) * 3.7) * 43758.5453);
        v *= fade * mix(1.0, step(0.45, glitter) * 1.3, smoothstep(0.35, 0.8, a / end));
        v = max(v, exp(-a * 9.0) * (1.0 - smoothstep(1.5, 5.0, r)));
        light = max(light, v);
        sky = max(sky, exp(-a * 2.2) * 0.22 * exp(-r * r / (0.05 * S * S)));
    }
    float on_ = smoothstep(0.0, 0.8, t) * (1.0 - smoothstep(len + 2.6, len + LIFE, t)), dim = 0.5 * on_;
    if (digits.x < 9.5) {
        float cell = max(1.0, floor(grid.x * (grid.y > grid.x ? 0.6 : 0.34) / 23.0)), show = smoothstep(2.2, 3.4, t) * (1.0 - smoothstep(len + 1.0, len + 2.4, t));
        vec2 from = floor(vec2((grid.x - 23.0 * cell) * 0.5, grid.y * 0.62 - 3.5 * cell)), size = vec2(23.0, 7.0) * cell;
        float step_ = max(1.0, cell * 0.6), far = 3.0 * step_ + 1.0;
        if (show > 0.0 && all(greaterThan(c, from - far)) && all(lessThan(c, from + size + far))) {
            // they come dot by dot, in no order, with a soft shadow in their own shape behind them (never a box)
            float mine = fract(sin(dot(c, vec2(39.346, 11.135))) * 43758.5453), sum = 0.0;
            if (written(c, from, cell)) { if (mine < show) { light = max(light, 0.92); dim = 1.0; } }
            else {
                for (int y = -3; y <= 3; y++) for (int x = -3; x <= 3; x++)
                    if (written(c + floor(vec2(x, y) * step_ + 0.5), from, cell)) sum += float((4 - abs(x)) * (4 - abs(y)));
                dim = mix(dim, 1.0, min(0.7, sum / 256.0 * 2.4) * show);
            }
        }
    }
    fragColor = vec4(0.0, 0.0, min(1.0, light + sky * on_), dim) * qt_Opacity;
}
