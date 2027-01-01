#version 440
// build: see SHADERS.md (integer hashing, which GLSL 100 es lacks)
// The riverwalk: a city across a river, over a brick wall with steps, trees and lamps, and all of it again in the water with the sun or
// the moon glittering on it. A scene ("Scenes" in SHADERS.md): 0 unlit, 1 the accent, 2 nearly white; later things are painted over earlier ones.
// What repeats goes round a whole number of times in 655.36 seconds, so the clock can start over without a jump.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 grid;      // dots across and down
    float time;     // seconds, already multiplied by the speed
    float keep;     // how much of the last frame is left (smooths the movement)
    vec2 pointer;   // in dots; far away when the pointer isn't over the desktop
    float thump;    // the bass as heard, 0..1 (0 when not listening)
    float sunUp;    // the sun's height in degrees, below 0 at night
    float sunTurn;  // how far round it is: 0 at its highest, -0.5 and 0.5 about where it rises and sets, -1 and 1 at midnight
    float homes;    // how many windows are lit, 0..1
    float tonight;  // which night it is: other windows are lit
    float pale;     // 0 dark mode, 1 light, where more lit is more ink: so there a light is bare paper, and the towers are ink
};
layout(binding = 1) uniform sampler2D prev;

const float LAP = 655.36, TAU = 6.2831853;

// chance by place, the same from frame to frame
float chance(float a, float b) {
    uint n = uint(int(floor(a))) * 374761393u + uint(int(floor(b))) * 668265263u;
    n = (n ^ (n >> 13u)) * 1274126177u;
    return float((n ^ (n >> 16u)) >> 8u) / 16777216.0;
}
float noise(vec2 p, vec2 round_) {         // goes round after so many steps across and down
    vec2 i = floor(p), f = fract(p), a = mod(i, round_), b = mod(i + 1.0, round_); f = f * f * (3.0 - 2.0 * f);
    return mix(mix(chance(a.x, a.y), chance(b.x, a.y), f.x), mix(chance(a.x, b.y), chance(b.x, b.y), f.x), f.y);
}
float wave(float rounds, float from) { return sin(TAU * (time / LAP * rounds) + from); }
float laps(float speed, float way) { return floor(speed * LAP / way + 0.5) * way * time / LAP; }      // about this fast, and back where it began after a lap

float v;            // the dot being painted
vec3 ink = vec3(0.8);       // and its own colour, for those who want more than one (dots.frag mixes it with theirs or not)
void made(float was, vec3 of) { if (v != was) ink = of; }
// three numbers in two, as dots.frag reads them: hue and saturation in one, and how bright it is below a half in the other
vec2 packed_(vec3 c) {
    float top = max(c.r, max(c.g, c.b)), d = top - min(c.r, min(c.g, c.b)), hue = d <= 0.0 ? 0.0 : top == c.r ? mod((c.g - c.b) / d, 6.0) : top == c.g ? (c.b - c.r) / d + 2.0 : (c.r - c.g) / d + 4.0;
    return vec2(0.49 * top, 1.0 + 31.0 * mod(floor(hue / 6.0 * 64.0 + 0.5), 64.0) + floor(d / max(top, 0.001) * 30.0 + 0.5));
}
const vec3 LAMP = vec3(1.0, 0.76, 0.34), STONE = vec3(0.76, 0.70, 0.64), METAL = vec3(0.58, 0.64, 0.72), BRICK = vec3(0.80, 0.45, 0.34);
const vec3 TOWERS[5] = vec3[5](vec3(0.52, 0.60, 0.84), vec3(0.80, 0.52, 0.46), vec3(0.46, 0.70, 0.74), vec3(0.78, 0.68, 0.52), vec3(0.66, 0.54, 0.80));
const vec3 CARS[5] = vec3[5](vec3(0.92, 0.28, 0.25), vec3(0.96, 0.78, 0.26), vec3(0.34, 0.60, 0.94), vec3(0.90, 0.92, 0.95), vec3(0.30, 0.72, 0.56));
vec2 at;            // where it is
bool in_(float x, float y, float w, float h) { return at.x >= floor(x) && at.x < floor(x + w) && at.y >= floor(y) && at.y < floor(y + h); }
void box(float x, float y, float w, float h, float lit) { if (in_(x, y, w, h)) v = lit; }

float tall, bank, top, day, dusk, night;    // the height sizes go by (less on a tall screen), where the water and the street begin, and the hour
vec2 sun, moon;                             // where they are, and how high: 0 at the horizon, 1 at the top
float sunHigh, moonHigh;

void sky() {
    float cloud = noise(vec2(at.x * 0.028 + time * 32.0 / LAP, at.y * 0.085), vec2(32.0, 4096.0)) * 0.68
                + noise(vec2(at.x * 0.09 + time * 64.0 / LAP, at.y * 0.2), vec2(64.0, 4096.0)) * 0.32;
    v = day * (0.12 + 0.26 * at.y / top) + dusk * 0.75 * exp((at.y - top) / (0.2 * grid.y))
        + day * 0.5 * clamp((cloud - 0.56) * 4.0, 0.0, 1.0) * clamp((top * 0.62 - at.y) / 12.0, 0.0, 1.0);
    v *= 1.0 - 0.55 * pale;
    float low = clamp(exp((at.y - top) / (0.2 * grid.y)) * 1.2, 0.0, 1.0);
    ink = mix(mix(mix(vec3(0.32, 0.66, 0.95), vec3(0.74, 0.48, 0.72), dusk), vec3(0.32, 0.38, 0.80), night), vec3(1.0, 0.54, 0.29), dusk * low);
    ink = mix(ink, mix(vec3(0.90, 0.94, 0.98), vec3(1.0, 0.70, 0.58), dusk), day * clamp((cloud - 0.56) * 4.0, 0.0, 1.0) * clamp((top * 0.62 - at.y) / 12.0, 0.0, 1.0));
    float was = v;
    float star = chance(at.x, at.y + 500.0);
    if (star < 0.011 && at.y < 0.8 * top) v = max(v, 0.9 * clamp(0.5 - 0.075 * sunUp, 0.0, 1.0) * (0.35 + 59.0 * star) * (0.75 + 0.25 * wave(209.0, star * 9000.0)));
    made(was, vec3(0.90, 0.92, 1.0));
    if (sunUp > -6.0 && length(at - sun) <= 0.055 * tall) { v = 1.75; ink = mix(vec3(1.0, 0.84, 0.38), vec3(1.0, 0.56, 0.24), dusk); }
    if (sunUp < 3.0 && length(at - moon) <= 0.045 * tall && length(at - moon - vec2(floor(0.03 * tall), -1.0)) > 0.04 * tall) { v = 1.15; ink = vec3(1.0, 0.90, 0.66); }
}

// one block of a tower, with its windows
void block(float x, float y, float w, float h, float body, float i, float seed, bool near) {
    if (!in_(x, y, w, h + 1.0)) return;
    v = body;
    ink = TOWERS[int(chance(i, seed + 9.0) * 4.99)];
    if (!near) ink = mix(ink, mix(vec3(0.44, 0.54, 0.80), vec3(0.86, 0.50, 0.50), dusk * 0.6), 0.75);
    vec2 n = vec2(at.x - x - 1.0, at.y - floor(y) - 2.0);
    if (near && n.x >= 0.0 && n.y >= 0.0 && at.x < x + w - 1.0 && at.y <= y + h && at.y < top - 1.0 && mod(n.x, 2.0) == 0.0 && mod(n.y, 3.0) == 0.0)
    {
        v = chance(at.x * 7.0 + i, at.y + seed + 997.0 * tonight) < homes * 0.55 || length(at - pointer) < 6.0 ? (0.6 + 0.9 * chance(at.x, at.y)) * (1.0 - pale) : mix(body + 0.07, 0.8, pale);       // the pointer puts lights on
        if (v > 0.5) ink = mix(LAMP, chance(at.y, at.x) > 0.8 ? vec3(0.66, 0.86, 1.0) : vec3(1.0, 0.62, 0.30), 0.2 + 0.6 * chance(at.y + 7.0, at.x)); else ink = mix(ink, vec3(0.50, 0.62, 0.84), 0.5);
    }
}

// a row of towers, some with a stepped top and a mast, some with a water tank
void towers(float seed, float low, float high, float body, bool near) {
    float x = -4.0, w = 11.0, i = 0.0;
    for (; i < 80.0; i += 1.0) {
        w = 11.0 + floor(chance(i, seed) * 9.9);
        if (at.x < x + w) break;
        x += w + (chance(i, seed + 4.0) > 0.6 ? 2.0 : 0.0);
    }
    if (at.x < x) return;
    float H = tall * (low + (high - low) * pow(chance(i, seed + 1.0), 1.5)), y = floor(top - H), kind = chance(i, seed + 2.0), mast = 0.07 * tall;
    if (at.y < y - max(mast, 5.0) - 1.0) return;
    if (kind > 0.72 && H > 0.25 * tall) {
        block(x, y + H * 0.3, w, H * 0.7, body, i, seed, near);
        block(x + 2.0, y + H * 0.12, w - 4.0, H * 0.2, body, i, seed, near);
        block(x + 4.0, y, max(2.0, w - 8.0), H * 0.14, body, i, seed, near);
    } else if (kind > 0.55) {
        block(x, y + 3.0, w, H, body, i, seed, near); block(x + 2.0, y, w - 4.0, 3.0, body, i, seed, near);
    } else block(x, y, w, H, body, i, seed, near);
    if (kind > 0.72) {
        box(x + w * 0.5, y - mast, 1.0, mast, body + 0.08);
        if (near && wave(209.0, i) > 0.2) box(x + w * 0.5, y - mast, 1.0, 1.0, 1.6), ink = at == floor(vec2(x + w * 0.5, y - mast)) ? vec3(1.0, 0.28, 0.24) : ink;
    } else if (kind < 0.18 && near) {
        box(x + 3.0, y - 5.0, 5.0, 3.0, body + 0.12); box(x + 3.0, y - 2.0, 1.0, 2.0, body + 0.12); box(x + 7.0, y - 2.0, 1.0, 2.0, body + 0.12);
    }
}

// everything above the water, for the dot "at"
void city() {
    v = 0.0;
    float walk = bank - 5.0, wall = 0.27 + 0.1 * day;
    if (at.y < top) {
        sky();
        towers(71.0, 0.12, 0.42, mix(0.13 + 0.1 * day, 0.2, pale), false);
        towers(24.0, 0.08, 0.5, mix(0.06, 0.48, pale), true);
    } else if (at.y < top + 3.0) { v = at.y == top ? 0.3 : 0.1; ink = METAL; }
    else if (at.y < walk) {
        float row = at.y - top, apart = grid.x / max(2.0, floor(grid.x / 72.0 + 0.5)), j = row - 3.0;       // the wall, and the steps down it
        v = mod(row, 3.0) == 2.0 || mod(at.x + mod(floor(row / 3.0), 2.0) * 3.0, 7.0) == 0.0 ? wall * 0.5 : wall; ink = BRICK;
        float x = at.x - j - floor((floor((at.x - j) / apart - 0.56) + 0.56) * apart);
        if (x >= 0.0 && x < 6.0) { v = mod(j, 2.0) == 1.0 ? 0.62 : 0.3; ink = STONE; }
    } else ink = STONE, v = at.y == walk ? 0.2 : at.y == bank - 1.0 ? 0.85 : 0.46 + 0.1 * day;

    if (at.y >= top && at.y <= top + 1.0) for (float i = 0.0; i < floor(grid.x / 32.0); i += 1.0) {          // cars
        float on = mod(i, 2.0) < 1.0 ? -1.0 : 1.0, way = grid.x + 8.0;
        float x = floor(mod(chance(i, 5.0) * grid.x + on * laps(9.0 + 6.0 * chance(i, 6.0), way), way)) - 4.0;
        if (at.x < x - 1.0 || at.x > x + 4.0) continue;
        box(x, top + 1.0, 4.0, 1.0, 0.5); box(x + 1.0, top, 2.0, 1.0, 0.4);
        if (in_(x, top + 1.0, 4.0, 1.0) || in_(x + 1.0, top, 2.0, 1.0)) ink = CARS[int(chance(i, 7.0) * 4.99)];
        float was = v;
        box(on > 0.0 ? x + 4.0 : x - 1.0, top + 1.0, 1.0, 1.0, night > 0.4 ? 1.9 : 0.8); made(was, vec3(1.0, 0.90, 0.66)); was = v;
        if (night > 0.4) box(on > 0.0 ? x - 1.0 : x + 4.0, top + 1.0, 1.0, 1.0, 0.9); made(was, vec3(1.0, 0.25, 0.20));
    }
    float i = floor((at.x + 5.0) / 19.0); vec2 d = at - vec2(i * 19.0 + 4.0, walk + 1.0);                      // trees and lamps, in turn
    if (d.y < -16.0 || d.y > 0.0) return;
    if (mod(i, 2.0) == 1.0) {
        if (d.x == 0.0 && d.y >= -3.0 && d.y < 0.0) { v = 0.6; ink = vec3(0.60, 0.42, 0.29); }
        float a = d.x < 0.0 ? d.x : d.x + 1.0, j = d.y + 7.0;
        if (length(vec2(a, j * 1.15)) < 3.5 + 2.0 * noise(vec2(a * 0.6 + i * 9.0, j * 0.6 + 8.0), vec2(4096.0))) ink = mix(vec3(0.30, 0.64, 0.30), vec3(0.56, 0.74, 0.28), chance(i, 11.0)), v = 0.85 * (0.6 + 0.6 * chance(a + i * 31.0, j)) * (j < 0.0 ? 1.15 : 0.85);
    } else {
        if (d.x == 0.0 && d.y >= -9.0 && d.y < 0.0) { v = 0.45; ink = METAL; }
        float far = length(d + vec2(0.0, 9.0)), glow = 1.0 - min(far / 7.0, 1.0);
        glow *= glow * night; ink = mix(ink, LAMP, min(glow * 1.6, 1.0));
        v = mix(min(v + 0.5 * glow, 2.0), v * (1.0 - glow), pale);
        if (far <= 1.0) ink = mix(METAL, LAMP, night), v = mix(max(0.4, 1.9 * night), 0.9 - 0.9 * night, pale);
    }
}

void main() {
    vec2 c = floor(qt_TexCoord0 * grid);
    tall = min(grid.y, 0.8 * grid.x); bank = floor(grid.y * 0.74); top = bank - floor(tall * 0.135);
    day = clamp(sunUp / 13.3 + 0.25, 0.0, 1.0); dusk = exp(-pow(sunUp / 9.0, 2.0)); night = clamp(1.0 - day * 1.4, 0.0, 1.0);
    sunHigh = sin(clamp(sunUp / 40.0, -0.2, 1.0) * 0.25 * TAU); moonHigh = sin(clamp(-sunUp / 25.0, -0.2, 1.0) * 0.25 * TAU);
    sun = floor(vec2(grid.x * (0.5 + 0.84 * sunTurn), top * (1.02 - 0.8 * sunHigh)));
    moon = floor(vec2(grid.x * (0.5 + 0.8 * (sunTurn > 0.0 ? sunTurn - 1.0 : sunTurn + 1.0)), top * (1.0 - 0.78 * moonHigh)));

    if (c.y < bank) { at = c; city(); }
    else {
        // the water: each dot looks up at one of the city's, further and further up, so the whole sky fits
        float z = c.y - bank, deep = grid.y - bank, u = z / deep;
        float touch = 2.5 * exp(-dot(c - pointer, c - pointer) / 90.0);                                     // the pointer stirs it, and so does the bass
        at = floor(vec2(c.x + wave(229.0, c.y * 0.8 + sin(c.x * 0.1)) * (0.5 + z * 0.07) * (1.0 + thump + touch), bank - 1.0 - (z * 1.35 + (bank - deep * 1.35) * pow(u, 2.2))));
        city();
        ink = mix(ink, mix(vec3(0.22, 0.56, 0.78), vec3(0.24, 0.36, 0.72), night), v > 0.9 ? 0.1 : 0.55);
        v = v * (z < 2.0 ? 0.05 : 0.62 - 0.12 * u) + 0.03 * day;
        if (noise(vec2(c.x * 0.1 + time * 328.0 / LAP, c.y * 0.8), vec2(328.0, 4096.0)) > 0.82) { v += 0.13; ink = mix(ink, vec3(0.50, 0.76, 0.92), 0.5); }
        // the glitter under the sun or the moon, which wait for each other
        bool sunny = sunUp > -2.0;
        float high = max(0.0, sunny ? sunHigh : moonHigh), wide = (sunny ? 2.2 : 1.3) + z * (sunny ? 0.26 : 0.17) * (1.2 - 0.5 * high);
        float q = abs(c.x - (sunny ? sun.x : moon.x) - wave(167.0, c.y * 0.7) * 1.6) / wide;
        if (z > 1.0 && q < 1.0 && noise(vec2(c.x * 0.33 + time * 459.0 / LAP, c.y * 1.15 - time * 590.0 / LAP), vec2(459.0, 590.0)) > 0.36 + 0.3 * q)
            ink = mix(ink, sunny ? mix(vec3(1.0, 0.86, 0.50), vec3(1.0, 0.60, 0.28), dusk) : vec3(1.0, 0.90, 0.66), smoothstep(0.0, 2.0, abs(sunUp + 2.0))), v = max(v, (sunny ? 1.45 : 1.15) * (1.0 - 0.55 * q) * (0.75 + 0.45 * high) * smoothstep(0.0, 2.0, abs(sunUp + 2.0)));
        // a boat
        at = c;
        float x = floor(mod(laps(2.6, grid.x + 40.0), grid.x + 40.0)) - 20.0, y = floor(grid.y * 0.88 + wave(104.0, 0.0) * 0.6);
        if (in_(x - 9.0, y, 19.0, 3.0)) ink = vec3(0.92, 0.34, 0.27); else if (in_(x - 7.0, y + 3.0, 15.0, 1.0)) ink = vec3(0.30, 0.48, 0.78); else if (in_(x - 5.0, y - 4.0, 11.0, 4.0)) ink = vec3(0.94, 0.88, 0.76);
        box(x - 9.0, y, 19.0, 3.0, 0.5); box(x - 7.0, y + 3.0, 15.0, 1.0, 0.35); box(x - 5.0, y - 4.0, 11.0, 4.0, 0.38);
        float was = v;
        if (at.x >= x - 4.0 && at.x < x + 7.0 && mod(at.x - x + 4.0, 3.0) < 2.0) box(at.x, y - 3.0, 1.0, 2.0, 1.6 * (1.0 - pale));
        made(was, LAMP); was = v;
        box(x - 1.0, y - 8.0, 1.0, 4.0, 0.5); box(x - 1.0, y - 9.0, 1.0, 1.0, 1.8); made(was, v > 1.0 ? vec3(1.0, 0.30, 0.25) : METAL);
    }

    // from the drawing's numbers to as much light from dots.frag, whose dim dots are smaller than the drawing's as well as darker
    v = v < 0.7 ? 0.68 * sqrt(max(v - 0.03, 0.0) / 0.67) : v < 1.0 ? 0.68 + 0.2 * (v - 0.7) : min(0.74 + 0.25 * (v - 1.0), 0.985);
    v = -log(1.0 - max(v, 0.0)) / 2.6;
    fragColor = vec4(mix(v, texture(prev, qt_TexCoord0).r, keep), packed_(ink), 1.0);
}
