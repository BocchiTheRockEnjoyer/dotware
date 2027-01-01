#version 440
#extension GL_GOOGLE_include_directive : require
// Plugged in: how full the battery is, as a big number that fills up, one quiet ripple from the charger's side, a counter that
// rolls up, or a plant that grows. (The little guy is guy.frag.)
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 grid;       // dots
    float kind;      // 0 number, 1 quiet, 2 counter, 3 plant
    float percent;   // 0 .. 100
    float t;         // seconds since it was plugged in
    float len;
    float side;      // the charger's: 0 left, 1 right
    float lightness; // 1 in light mode
};
#include "charge.glsl"
const float TAU = 6.2831853;
float shown;
vec2 at; float cell;
float fill(float a, float b) { return smoothstep(a, b, t) * percent / 100.0; }

// the counter: each digit is a wheel that turns with the one behind it
float wheel(vec2 c) {
    float q = 1.0 - clamp((t - 0.2) / 2.8, 0.0, 1.0), v = percent * (1.0 - q * q * q);
    int n = count(percent); vec2 p = c - at; float w = floor(p.x / (6.0 * cell));
    if (p.x < 0.0 || p.y < 0.0 || p.y >= 9.0 * cell || w > float(n)) return 0.0;
    int x = int(floor(p.x / cell - w * 6.0)); if (x > 4) return 0.0;
    if (int(w) == n) { int y = int(floor(p.y / cell)) - 1; return y >= 0 && y < 7 && ((PERCENT[y] >> (4 - x)) & 1) == 1 ? 1.02 : 0.0; }
    float m = pow(10.0, float(n - 1) - w), k = v / m, d = floor(k + 1e-4), turn = max(0.0, (k - d) * m - (m - 1.0));
    float z = p.y / cell - 1.0 + turn * 9.0; bool next = z >= 8.0;
    int row = int(floor(next ? z - 9.0 : z));
    if (row < 0 || row > 6 || !on(int(mod(next ? d + 1.0 : d, 10.0)), x, row)) return 0.0;
    float off = abs(p.y / cell - 4.5) / 4.5;
    return 1.5 * (1.0 - 0.5 * off * off * off);
}
bool line(vec2 c) {
    if (kind < 1.5) { float w = floor(S * 0.24); return c.y == at.y + 8.0 * cell + 2.0 && abs(c.x + 0.5 - grid.x * 0.5) < w * 0.5; }
    float w = float(count(percent) + 1) * 6.0 * cell;
    return c.x >= at.x - cell && c.x < at.x + w && (c.y == at.y - cell || c.y == at.y + 10.0 * cell - 1.0);
}
bool written(vec2 c) {
    if (kind > 1.5 && kind < 2.5) return wheel(c) > 0.0 || line(c);
    return number(c, kind < 1.5 ? percent : fill(0.5, 2.8) * 100.0, at, cell) || kind < 1.5 && line(c);
}

float bend(float y, float u) { float k = y / (S * 0.56); return sin(y / (26.0 * u) + 0.4) * 5.0 * u * k + sin(t * 2.0 + y * 0.02) * 1.6 * u * k; }
void plant(vec2 c) {
    float u = S / 148.0, stem = max(1.0, around(u * 1.4)), b = around(S * 0.72) + top, full = fill(0.5, 2.8), high = S * 0.56 * full, mid = grid.x * 0.5;
    vec2 p = c + 0.5 - vec2(mid, b); float y = -p.y;
    if (p.y >= 0.0 && p.y < 16.0 * u && abs(p.x) <= (p.y < 4.0 * u ? 13.0 : 11.0 - 3.0 * p.y / (16.0 * u)) * u) put((p.y < 4.0 * u ? 1.05 : 0.8) * shown);
    if (y > 0.0 && y < high && abs(p.x - bend(y, u)) <= stem * 0.5) put(1.02 * shown);
    for (float i = 0.0; i < 7.0; i += 1.0) {
        float h = (8.0 + i * 10.5) * u, k = clamp((high - h) / (9.0 * u), 0.0, 1.0), s = mod(i, 2.0) * 2.0 - 1.0, l = (13.0 - i * 0.9) * u * k;
        float q = (p.x - bend(h, u)) * s - 1.0; if (k <= 0.0 || q < 0.0 || q >= l) continue;
        float off = abs(y - h - q * 0.55); if (off <= sin(q / l * 0.5 * TAU) * 3.1 * u * k + 0.3) put((off < 0.6 ? 1.35 : 0.85) * shown);
    }
    float o = smoothstep(2.5, 3.1, t); vec2 f = p - vec2(bend(high, u), -high);
    if (full > 0.0 && dot(f, f) <= (1.5 + o) * (1.5 + o) * u * u + 0.4) put(1.9 * shown);
    if (o > 0.0) for (float i = 0.0; i < 6.0; i += 1.0) {
        float a = i / 6.0 * TAU + t * 0.25; vec2 d = f - vec2(cos(a), sin(a)) * 6.2 * u * o;
        if (dot(d, d) <= 9.0 * u * u * o * o + 0.4) put(1.25 * shown);
    }
    // the number climbs along on its left, and stays clear of a board at the top
    cell = max(1.0, around(S / 74.0));
    at = vec2(around(mid - 17.0 * u - span(full * 100.0, cell)), around(max(S * 0.245 + top, min(b - 8.0 * cell, b - high - 3.5 * cell))));
    if (written(c)) put(1.7 * shown);
}
void main() {
    vec2 c = floor(qt_TexCoord0 * grid); stage();
    shown = smoothstep(0.0, 0.4, t) * (1.0 - smoothstep(len - 0.7, len, t));
    float extra = 0.0;
    if (kind < 0.5) {
        leave = quiet(0.75) * shown;
        cell = max(1.0, floor(min(grid.x, S * 1.5) * 0.62 / (span(percent, 1.0) + 1.0)));
        at = vec2(around((grid.x - span(percent, cell)) * 0.5), floor(S * 0.5 - 3.5 * cell) + top);
        float full = fill(0.3, 2.6), foot = at.y + 7.0 * cell;
        if (number(c, percent, at, cell)) {
            float w = full + (full > 0.0 && full < 1.0 ? sin(c.x * 0.16 + t * 4.0) * 0.03 + sin(c.x * 0.07 - t * 3.0) * 0.03 : 0.0), u = (foot - c.y) / (7.0 * cell);
            put((u < w ? 1.02 + 0.8 * exp((u - w) * cell * 1.1) : 0.3) * shown);
        }
        // sparks rise from the edge of the screen and feed it
        if (c.y >= foot - 1.0) for (float i = 0.0; i < 50.0; i += 1.0) {
            float k = (t - hash(i) * 2.0) / 0.9; if (k < 0.0 || k > 1.0 || c.x != floor(grid.x * (0.2 + 0.6 * hash(i + 20.0)))) continue;
            float d = c.y - floor(grid.y - k * k * (grid.y - foot)); if (d >= 0.0 && d < 5.0) put(1.6 * shown * (1.0 - d / 5.0));
        }
    } else if (kind < 1.5) {
        float from = length(vec2(side > 0.5 ? grid.x + 4.0 - c.x : c.x + 4.0, (c.y - S * 0.72 - top) * 1.05)), b = (t * grid.x * 0.62 - from) / (5.0 + t * 4.0);
        extra = 1.25 * exp(-b * b - t * 0.75) * step(0.03, exp(-b * b - t * 0.75));
        cell = max(1.0, around(S / 112.0)); at = vec2(around((grid.x - span(percent, cell)) * 0.5), floor(S * 0.86) - 8.0 * cell + top);
        if (number(c, percent, at, cell)) put(1.6 * shown);
        else if (line(c)) { float w = floor(S * 0.24); put(((c.x + 0.5 - grid.x * 0.5) / w + 0.5 < fill(0.5, 2.6) ? 1.3 : 0.25) * shown); }
    } else if (kind < 2.5) {
        leave = quiet(0.75) * shown;
        cell = max(2.0, floor(S / 26.0)); at = vec2(around((grid.x - float(count(percent) + 1) * 6.0 * cell) * 0.5), around(S * 0.47 - 4.5 * cell) + top);
        float v = wheel(c); if (v > 0.0) put(v * shown); if (line(c)) put(0.8 * shown);
    } else { leave = quiet(0.78) * shown; plant(c); }
    if (kind > 0.5) { float was = leave; leave = 0.0; shade(c); leave = max(was, leave * shown); }
    light = max(light, extra);
    fragColor = result() * qt_Opacity;
}
