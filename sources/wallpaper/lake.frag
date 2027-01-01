#version 440
// build: see SHADERS.md (integer hashing, which GLSL 100 es lacks)
// Lake camp: two campers in their chairs by the fire, a tent, and a lake under the mountains, in every season and weather.
// Made like houses.frag ("Scenes" in SHADERS.md): each dot asks what it's part of, 0 unlit, 1 the accent, 2 nearly white, and later
// things are painted over earlier ones. The people, the leafy tree and the animals come from lake.png, which lake.py draws.
// What repeats goes round a whole number of times in 655.36 seconds, so the clock can start over without a jump.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 grid;      // dots across and down
    float time;     // seconds, already multiplied by the speed
    float keep;     // how much of the last frame is left (smooths the movement)
    float gale;     // 0 calm, 1 while music plays
    float thump;    // the bass as heard, 0..1 (0 when not listening)
    float sunUp;    // the sun's height in degrees, below 0 at night
    float sunTurn;  // how far round it is: 0 at its highest, -0.5 and 0.5 about where it rises and sets, -1 and 1 at midnight
    float season;   // 0 spring, 1 summer, 2 autumn, 3 winter
    float outdoors; // the weather: 0 clear, 1 cloudy, 2 rain, 3 storm, 4 snow, 5 fog
    float falling;  // how heavy the rain or snow is, 0..1
    float animals;  // 0 none, 1 those of the season
};
layout(binding = 1) uniform sampler2D prev;
layout(binding = 2) uniform sampler2D figures;

const float LAP = 655.36, TAU = 6.2831853, FAR = 65536.0;

float h(float x, float y) {
    uint n = uint(int(floor(x))) * 374761393u + uint(int(floor(y))) * 668265263u;
    n = (n ^ (n >> 13u)) * 1274126177u;
    return float((n ^ (n >> 16u)) >> 8u) / 16777216.0;
}
// "wrap": goes round after so many steps across and down
float noise(float x, float y, float wrapX, float wrapY) {
    vec2 i = floor(vec2(x, y)), f = vec2(x, y) - i; f = f * f * (3.0 - 2.0 * f);
    vec2 a = mod(i, vec2(wrapX, wrapY)), b = mod(i + 1.0, vec2(wrapX, wrapY));
    return mix(mix(h(a.x, a.y), h(b.x, a.y), f.x), mix(h(a.x, b.y), h(b.x, b.y), f.x), f.y);
}
float noise(float x, float y) { return noise(x, y, FAR, FAR); }
float clamp1(float x) { return clamp(x, 0.0, 1.0); }
float run(float rounds) { return time / LAP * rounds; }
float wave(float speed, float from) { return sin(TAU * fract(run(floor(speed * LAP / TAU + 0.5))) + from); }     // speed: as in sin(time * speed)

float v;            // the dot being painted
vec3 ink = vec3(0.8);       // and its own colour, for those who want more than one (dots.frag mixes it with theirs or not)
void made(float was, vec3 of) { if (v != was) ink = of; }
const vec3 SNOW = vec3(0.86, 0.92, 0.98), WOOD = vec3(0.66, 0.44, 0.28), BARK = vec3(0.58, 0.40, 0.28), PINE = vec3(0.24, 0.58, 0.38), LAMP = vec3(1.0, 0.74, 0.32), GREY = vec3(0.60, 0.65, 0.73);
const vec3 LEAVES[4] = vec3[4](vec3(0.95, 0.56, 0.71), vec3(0.34, 0.68, 0.30), vec3(0.93, 0.47, 0.17), vec3(0.58, 0.40, 0.28));
const vec3 GRASS[4] = vec3[4](vec3(0.45, 0.73, 0.32), vec3(0.38, 0.66, 0.28), vec3(0.72, 0.56, 0.27), SNOW);
// what the dots of lake.png are made of, as its green says: in the order of lake.py's list (the leaves, 13, have the season's colour)
const vec3 MADE[22] = vec3[22](vec3(0.85, 0.62, 0.45), vec3(0.96, 0.71, 0.53), vec3(0.62, 0.38, 0.25), vec3(0.95, 0.68, 0.32), vec3(0.90, 0.28, 0.25), vec3(0.30, 0.54, 0.92), vec3(0.40, 0.53, 0.78), vec3(0.96, 0.90, 0.79),
    WOOD, vec3(0.98, 0.80, 0.28), vec3(0.34, 0.69, 0.40), vec3(0.96, 0.52, 0.20), GREY, vec3(0.0), BARK, vec3(0.80, 0.54, 0.33), vec3(0.90, 0.80, 0.60), SNOW, vec3(0.22, 0.70, 0.66), LAMP, vec3(0.96, 0.57, 0.71), vec3(0.76, 0.61, 0.46));
// three numbers in two, as dots.frag reads them: hue and saturation in one, and how bright it is below a half in the other
vec2 packed_(vec3 c) {
    float top = max(c.r, max(c.g, c.b)), d = top - min(c.r, min(c.g, c.b)), hue = d <= 0.0 ? 0.0 : top == c.r ? mod((c.g - c.b) / d, 6.0) : top == c.g ? (c.b - c.r) / d + 2.0 : (c.r - c.g) / d + 4.0;
    return vec2(0.49 * top, 1.0 + 31.0 * mod(floor(hue / 6.0 * 64.0 + 0.5), 64.0) + floor(d / max(top, 0.001) * 30.0 + 0.5));
}
vec2 at;            // where it is
bool in_(float x, float y, float w, float t) { return at.x >= floor(x) && at.x < floor(x + w) && at.y >= floor(y) && at.y < floor(y + t); }
void box(float x, float y, float w, float t, float lit) { if (in_(x, y, w, t)) v = lit; }
void dot_(float x, float y, float lit) { if (at.x == floor(x) && at.y == floor(y)) v = lit; }
void spot(float x, float y, float lit) { if (at.x == floor(x) && at.y == floor(y)) v = max(v, lit); }
void disc(vec2 c, float r, float lit) { if (length(at - floor(c)) <= r) v = lit; }
void line(float a, float b, float c, float d, float lit) {
    if (at.x < floor(min(a, c)) || at.x > max(a, c) || at.y < floor(min(b, d)) || at.y > max(b, d)) return;
    bool flat_ = abs(c - a) >= abs(d - b);
    float t = flat_ ? (at.x - floor(a)) / (c - a) : (at.y - floor(b)) / (d - b);
    if (flat_ ? floor(mix(b, d, t)) == at.y : floor(mix(a, c, t)) == at.x) v = lit;
}
void steam(float x, float y, float n, float lit) { float u = y - at.y; if (u >= 0.0 && u < n) spot(x + wave(2.0, u) * 0.9, at.y, lit * (1.0 - u / (n + 1.0))); }
float halo(vec2 c, float r) { float d = 1.0 - min(length(at - c) / r, 1.0); return d * d; }
// a figure from the picture: its top left corner there, its size, and where that corner goes; "way" -1 looks the other way
void figure(vec2 from, vec2 size, float x, float y, float way, float shine, float blink) {
    vec2 p = at - floor(vec2(x, y));
    if (p.x < 0.0 || p.y < 0.0 || p.x >= size.x || p.y >= size.y) return;
    if (way < 0.0) p.x = size.x - 1.0 - p.x;
    vec2 f = floor(texelFetch(figures, ivec2(from + p), 0).rg * 255.0 + 0.5); float b = f.x;
    if (b > 0.5) ink = f.y == 13.0 ? LEAVES[int(season + 0.5)] : MADE[int(f.y)];
    if (b > 0.5) v = b > 254.5 ? (blink > 0.5 ? 1.0 : 0.03) : (b - 1.0) / 124.0 * shine;
}

float blink(float who) { return fract(run(164.0) + who) < 0.04 ? 1.0 : 0.0; }

// where things are, and how light it is
float S, wt, gd, by, cx, day, dusk, night, flicker, flash, moonX, moonY, moonR, sunX, sunY;
bool tall, winter, wet;
vec3 air;           // the sky's colour

// a mountain range, lowest edge b, height A
void range(float b, float A, float f, float s, float lit, float snow, vec3 of) {
    float p = floor(b - A * (0.35 + 0.9 * abs(mod(at.x * f + s, 2.0) - 1.0) * (0.7 + 0.5 * noise(at.x * 0.05, s)) + 0.12 * noise(at.x * 0.3, s))), y = at.y - p;
    if (y < 0.0) return;
    bool white = y < A * snow * (1.0 + noise(at.x * 0.4, s));
    ink = mix(white ? SNOW : of, air, white ? 0.2 : 0.35);
    v = white ? 0.5 + 0.35 * day : lit * (1.0 - 0.4 * y / A) + (noise(at.x * 0.3 + at.y * 0.4, at.y * 0.3) > 0.62 ? 0.04 : 0.0);
}
void pine(float x, float b, float H, float lit, float rim, float side, float seed) {
    x = floor(x); b = floor(b); H = floor(H);
    float y = at.y - (b - H), W = (y / H * 0.8 + 0.05) * H * 0.29, a = at.x - x + fract(-W), P = max(5.0, H * 0.12), t = fract((y - abs(a) * 0.55 + H) / P), A = abs(a) / W;
    if (y >= H && in_(x - 1.0, b, 3.0, H * 0.07)) { v = 0.25; ink = BARK; }
    if (y < 0.0 || y >= H || abs(a) > W || A > 0.62 + 0.4 * t + (h(y, seed + (a > 0.0 ? 1.0 : 0.0)) - 0.5) * 0.2) return;
    float k = t > 0.72 ? 1.0 : t > 0.45 ? 0.45 : 0.12;
    bool white = winter && t > 0.7; float fire = a * side > 0.0 && H > 0.3 * S ? 0.6 * k * A * (1.0 - day) : 0.0;
    ink = mix(white ? SNOW : PINE, LAMP, fire);
    v = white ? 0.5 + 0.3 * h(a, y) + 0.2 * day : lit * (0.5 + 0.9 * k) + (a * side > 0.0 ? rim * k * (0.45 + 0.7 * A) : 0.0);
}

// everything beyond the lake; the water shows it a second time, upside down
void beyond() {
    float x = at.x, y = at.y, clear = outdoors < 0.5 ? 1.0 : 0.0, u, w;
    u = (x - 0.2 * grid.x) * 0.55 - (y - 0.4 * wt / 0.6); u = max(0.0, exp(-u * u / 1400.0) * noise(x * 0.06, y * 0.06) - 0.25);          // the Milky Way
    v = 0.015 + night * 0.22 * u + day * (0.28 + 0.24 * clamp1(y / wt)) + dusk * (0.25 + 0.4 * clear) * exp((y - wt) / (0.28 * S));
    ink = mix(mix(air, vec3(0.99, 0.56, 0.30), dusk * clamp1(exp((y - wt) / (0.28 * S)) * (outdoors < 0.5 ? 1.2 : 0.5))), vec3(0.62, 0.50, 0.86), night * clamp1(u * 2.0));
    float was = v;
    if (h(x, y) > 0.985 - 0.02 * max(0.0, u - 0.05)) v += night * (0.35 + 0.65 * h(y, x)) * (0.75 + 0.25 * wave(2.0, x));
    u = fract(run(60.0)) * 11.0;                                                   // now and then a shooting star
    if (u < 0.7) { w = x - floor(grid.x * (0.75 - 0.4 * u)); if (w >= 0.0 && w < 14.0) spot(x, S * (0.08 + 0.2 * u) - w * 0.45, night * (1.6 - w * 0.1)); }
    made(was, vec3(0.90, 0.92, 1.0)); was = v;
    vec2 m = vec2(moonX, moonY);
    if (sunUp < 3.0) {
        v += 0.25 * halo(m, moonR * 3.0);
        if (length(at - m) <= moonR) {
            v = 1.2; disc(m + moonR * vec2(-0.3, -0.2), moonR * 0.22, 0.9); disc(m + moonR * vec2(0.35, 0.3), moonR * 0.28, 0.9); disc(m + moonR * vec2(0.1, -0.55), moonR * 0.14, 0.95); ink = vec3(1.0, 0.90, 0.66);
        }
    }
    if (sunUp > -6.0) { v += 0.3 * halo(vec2(sunX, sunY), moonR * 3.0); if (length(at - vec2(sunX, sunY)) <= moonR) { v = 1.75; ink = mix(vec3(1.0, 0.84, 0.38), vec3(1.0, 0.56, 0.24), dusk); } }
    if (outdoors > 0.5) {
        float A = outdoors == 3.0 ? 0.38 : outdoors == 4.0 ? 0.32 : outdoors == 5.0 ? 0.2 : 0.3;
        w = noise(x * 0.03 + run(59.0), y * 0.075, 59.0, FAR) * 0.62 + noise(x * 0.08 + run(98.0), y * 0.17, 98.0, FAR) * 0.38;
        u = clamp1((w - (outdoors < 1.5 ? 0.42 : 0.2)) * 3.0) * clamp1((wt * 1.15 - y) / (wt * 0.4));
        v = mix(v, (0.07 + A * w * 0.75 + day * (0.08 + 0.34 * w)) * (1.0 + flash * 2.2), u); ink = mix(ink, mix(vec3(0.62, 0.68, 0.80), mix(vec3(0.50, 0.55, 0.72), vec3(0.96, 0.62, 0.50), dusk * 0.7), 1.0 - day * (1.0 - dusk)), u);
    } else if (day > 0.0) {
        w = noise(x * 0.028 + run(32.0), y * 0.085, 32.0, FAR) * 0.68 + noise(x * 0.09 + run(64.0), y * 0.2, 64.0, FAR) * 0.32;
        w = clamp1((w - 0.56) * 4.0); v += day * 0.5 * w; ink = mix(ink, mix(SNOW, vec3(1.0, 0.72, 0.60), dusk), w);
    }
    if (flash > 0.45 && y < wt * 0.83) {                                           // lightning
        float n = floor(run(87.0)), j = floor(y / 6.0);
        u = grid.x * (0.2 + 0.5 * h(n, 4.0));
        for (float i = 0.0; i < j; i += 1.0) u += (h(i * 6.0, n) - 0.5) * 13.0;
        w = (h(j * 6.0, n) - 0.5) * 13.0; u = x - u - w * (y - j * 6.0) / 6.0;
        was = v; if (abs(u) < 0.6 + abs(w) / 12.0) v = 1.95; else if (u > 0.0 && u < 1.6 + abs(w) / 12.0) v = 1.3;
        made(was, vec3(0.80, 0.84, 1.0));
    }
    if (winter && clear > 0.5 && night > 0.0) for (float c = 0.0; c < 2.0; c += 1.0) {       // northern lights
        u = floor(wt * (0.4 + 0.17 * c) + 9.0 * sin(x * 0.022 + TAU * run(23.0) + c * 2.0) + 5.0 * sin(x * 0.06 - TAU * run(31.0) + c)) - y;
        w = clamp1(noise(x * 0.05 + run(164.0), c * 9.0, 164.0, FAR) * 1.5 - 0.25) * (0.65 + 0.35 * sin(x * 0.9 + noise(x * 0.2, run(2621.0), FAR, 2621.0) * 4.0));
        was = v; if (u >= 0.0 && u < 0.2 * S && v < 0.2) v = max(v, night * w * 0.8 * (u < 2.0 ? 0.7 : 1.0) * exp(-u / (0.084 * S)));
        made(was, mix(vec3(0.30, 0.92, 0.58), vec3(0.62, 0.46, 0.95), clamp1(u / (0.13 * S))));
    }
    float rock = 0.22 + 0.25 * flash - 0.1 * day, E = max(0.0, grid.y - S);
    range(wt - 0.02 * S, 0.38 * S + 0.15 * E, 0.018, 0.3, rock, winter ? 0.42 : season < 0.5 ? 0.16 : season < 1.5 ? 0.06 : 0.12, vec3(0.54, 0.54, 0.70));
    range(wt + 0.005 * S, 0.17 * S + 0.07 * E, 0.031, 1.2, 0.13 - 0.05 * day, 0.0, winter ? vec3(0.50, 0.62, 0.76) : season == 2.0 ? vec3(0.66, 0.50, 0.38) : vec3(0.34, 0.60, 0.52));
    for (float i = floor(x / 9.1) - 1.0; i <= floor(x / 9.1) + 1.0; i += 1.0)       // the wood on the far shore
        pine(floor(i * 9.1 + 4.0 * h(i, 8.0) + 0.5), wt + 1.0, S * (0.07 + 0.075 * h(i, 9.0)), 0.13 - 0.06 * day, 0.12, 1.0, i);
}

float glow() { return exp(-length(vec2((at.x - cx) * 0.55, (at.y - by) * 1.5)) / (0.17 * S)) * flicker * (1.0 - 0.6 * day); }      // of the fire

void lake(float shore) {
    float x = at.x, y = at.y, z = y - wt;
    if (y >= shore) { v = winter ? 1.15 : 0.4; ink = winter ? SNOW : vec3(0.85, 0.72, 0.50); return; }
    if (winter) {                                                                  // frozen: plain dark ice, with patches of snow
        float k = z / max(1.0, gd - wt);
        bool white = noise(x * 0.045 + 3.0, z * 0.16 + k * 2.0) > 0.66; ink = white ? SNOW : vec3(0.48, 0.74, 0.90);
        v = white ? 0.62 + 0.1 * h(x, y) + 0.15 * day : 0.17 + 0.05 * k + (sin(x * 0.075 + z * 0.42) > 0.86 ? 0.09 : 0.0) + 0.06 * day;
        return;
    }
    at = floor(vec2(x + sin(y * 1.3 + TAU * run(209.0)) * (0.6 + z * 0.12), max(wt - 1.0 - z * 2.0, 0.0)));
    beyond(); at = vec2(x, y);
    ink = mix(ink, mix(vec3(0.22, 0.58, 0.80), vec3(0.26, 0.40, 0.76), night), v > 1.0 ? 0.0 : 0.55);
    v = v * 0.8 + 0.1 + (noise(x * 0.12 + run(262.0), y * 0.9, 262.0, FAR) > 0.72 ? 0.16 : 0.0);
    // the moon's path, narrow and broken, or the low sun's
    float light = sunUp < 0.0 ? moonX : sunX, low = sunUp < 0.0 ? smoothstep(4.0, 9.0, -sunUp) : 1.0 - smoothstep(8.0, 25.0, sunUp);
    if (outdoors < 0.5 && z > 0.0 && abs(x - light - (noise(y * 0.9, run(524.0), FAR, 524.0) - 0.5) * 7.0) < 1.0 + 6.5 * noise(y * 1.7 + 9.0, run(590.0), FAR, 590.0)
        && noise(x * 0.35 + run(328.0), y * 1.7, 328.0, FAR) > 0.3) { v += 0.62 * low; ink = mix(ink, sunUp < 0.0 ? vec3(1.0, 0.90, 0.66) : vec3(1.0, 0.62, 0.28), low); }
    if (wet && h(x + floor(run(5898.0)) * 7.0, y) > 0.985 - 0.02 * falling) { v += 0.6; ink = vec3(0.66, 0.84, 0.98); }
}

// sits and looks round, then a few quick hops, then turns back: it only moves while it's in the air
void hare(float x, float y, float shine) {
    float n = run(72.0), u = fract(n) * 9.1, way = mod(floor(n), 2.0) > 0.5 ? -1.0 : 1.0, done = 0.0, f = 0.0;
    bool air = false, land = false;
    for (float i = 0.0; i < 5.0; i += 1.0) {
        float a = u - 3.2 - i * 0.58;
        if (a >= 0.3) done = i + 1.0;
        if (a >= 0.0 && a < 0.3) { air = true; done = i; f = a / 0.3; }
        if (a >= 0.3 && a < 0.4) land = true;
    }
    x += (way > 0.0 ? done + f : 5.0 - done - f) * 11.0;
    vec4 what = air ? vec4(77.0, 421.0, 12.0, 7.0) : land ? vec4(90.0, 421.0, 10.0, 6.0) : vec4(fract(run(284.0)) < 0.083 ? 67.0 : 57.0, 421.0, 9.0, 8.0);
    box(x - what.z * 0.5 + 1.0, y + 1.0, what.z - 2.0, 1.0, 0.08);
    figure(what.xy, what.zw, x - what.z * 0.5, y - what.w + 1.0 - (air ? 21.6 * f * (1.0 - f) : 0.0), way, shine, 0.0);
}

void canoe() {
    float x = floor(grid.x * (tall ? 0.42 : 0.31) + 0.045 * grid.x * wave(0.13, 0.0) + 0.5), y = floor(wt + 13.0 + max(0.0, gd - wt - 30.0) * 0.4), i = at.x - x, u = abs(i) / 22.0;
    if (abs(i) > 34.0 || at.y < y - 24.0 || at.y > y + 7.0) return;
    float j = at.y - floor(y - u * u * u * u * 5.0);
    if (u <= 1.0 && j >= 0.0 && j < 5.0 - u * u * 2.5) { v = j < 1.0 ? 1.05 : 0.55; ink = j < 1.0 ? WOOD : vec3(0.90, 0.34, 0.26); }
    if (!wet) for (float n = 0.0; n < 2.0; n += 1.0)
        figure(vec2(28.0 * (6.0 * n + floor(wave(1.5, n * 0.4) * 2.5 + 3.0)), 200.0 + 30.0 * (outdoors == 4.0 ? 3.0 : season)), vec2(28.0, 30.0), x + (n < 0.5 ? -18.0 : 0.0), y - 22.0, 1.0, 1.0, blink(n * 0.4));
    if (abs(i) <= 19.0 && at.y >= y && at.y < y + 4.0) { v = at.y == y ? 1.05 : 0.55; ink = at.y == y ? WOOD : vec3(0.90, 0.34, 0.26); }
    if (u <= 1.0 && at.y == y + 6.0 && noise(i * 0.4 + 50.0, run(1311.0), FAR, 1311.0) > 0.5) { v = max(v, 0.55); ink = vec3(0.62, 0.84, 0.95); }
}

void tent(float x, float b) {
    float T = floor(0.25 * S), y = at.y - (b - T), w = y * 0.95, a = at.x - x + fract(-w), glows = flicker * (1.0 - 0.3 * day), i;
    if (abs(at.x - x) > T * 1.3 || y < -3.0 || y > T + 2.0) return;
    if (y >= 0.0 && y < T && abs(a) <= w) {
        v = (a < -w * 0.15 ? 0.62 * glows : 0.26) * (0.8 + 0.2 * mod(floor(a / 3.0) + y, 2.0)) + (abs(a) > w - 1.4 ? 0.25 : 0.0);
        ink = mix(vec3(0.20, 0.68, 0.64), LAMP, a < -w * 0.15 ? 0.25 + 0.5 * (1.0 - day) : 0.0);
        if (winter && (y < T * (0.2 + 0.16 * noise(a * 0.25 + 64.0, 4.0)) || a > w - 3.0)) { v = 1.1 + 0.1 * day; ink = SNOW; }          // thick snow
    }
    float was = v;
    if (y >= floor(T * 0.3) && y < T) { w = (y - T * 0.3) * (outdoors == 3.0 ? 0.6 : 0.36); box(x - 6.0 - w, at.y, w * 2.0 + 1.0, 1.0, 1.15 * glows * (0.8 + 0.2 * noise(y * 0.3, run(655.0), FAR, 655.0))); }
    made(was, LAMP); was = v;
    if (outdoors == 3.0) {                                                         // they shelter in it
        if (length(vec2((at.x - x + 6.0) / 15.0, (at.y - b) / 4.0)) < 1.0) v = min(v, 0.3);
        figure(vec2(32.0 * ((wave(1.1, -1.0) > 0.6 ? 1.0 : 0.0) + (wave(1.1, 1.0) > 0.6 ? 2.0 : 0.0)), 490.0), vec2(32.0, 28.0), x - 22.0, b - 23.0, 1.0, 1.0, blink(at.x > x - 6.0 ? 0.43 : 0.0));
        was = v; steam(x - 6.0, b - 12.0, 6.0, 0.5); made(was, SNOW);
    } else { box(x - 6.0, b - floor(T * 0.68), 1.0, floor(T * 0.68), 0.3); box(x - 9.0, b - 5.0, 5.0, 1.0, 0.04); box(x - 10.0, b - 4.0, 6.0, 1.0, 0.04); }      // only their boots do
    was = v;
    line(x - T * 0.95, b, x - T * 1.25, b + 2.0, 0.5); line(x - 3.0, b - T + 3.0, x - T * 1.25, b + 2.0, 0.38); line(x + 3.0, b - T + 3.0, x + T * 1.25, b + 2.0, 0.3);
    box(x, b - T - 3.0, 1.0, 3.0, 0.6); made(was, vec3(0.90, 0.80, 0.60));
}

void fire() {
    float x = at.x - cx, y = by - at.y, i, H = floor(S * (wet ? 0.14 : 0.25)), w = S * (wet ? 0.05 : 0.08), k = y / H;
    if (abs(x) > 15.0 || y < -8.0) return;
    float was = v;
    if (y < 6.0) for (i = 7.0; i < 14.0; i += 1.0) disc(vec2(cx + cos(i / 14.0 * TAU) * 11.0, by + 2.0 + sin(i / 14.0 * TAU) * 3.0), 1.4, 0.3);        // stones behind it
    made(was, GREY); was = v;
    if (y >= 0.0 && k < 1.2) {
        float W = w * (1.05 - 0.95 * k) * (k < 0.12 ? 0.75 + 2.0 * k : 1.0), s = wave(2.1, k * 4.0) * w * 0.28 * k;
        float n = noise(at.x * 0.42, y * 0.3 + run(3604.0), FAR, 3604.0) * 0.6 + noise(at.x * 0.9, y * 0.55 + run(5243.0), FAR, 5243.0) * 0.4, d = abs(x - s) / max(1.2, W);
        n = 1.5 - d * d * 0.95 - k * 1.05 + (n - 0.5) * 1.9 * (0.3 + k) + gale * (0.5 + thump) * 0.3;
        if (n > 0.3) { v = max(v, min(1.85, n * 1.15)); ink = mix(vec3(0.95, 0.27, 0.12), vec3(1.0, 0.80, 0.30), clamp1((n - 0.35) * 1.1)); }
    }
    was = v; if (y < 5.0) for (i = 0.0; i < 3.0; i += 1.0) { line(cx - 9.0, by + 3.0 - i, cx + 7.0, by - 1.0 - i, i == 1.0 ? 0.3 : 0.5); line(cx + 9.0, by + 3.0 - i, cx - 7.0, by - 1.0 - i, i == 1.0 ? 0.28 : 0.55); }
    made(was, WOOD); was = v;
    if (y < 4.0) for (i = 0.0; i < 7.0; i += 1.0) disc(vec2(cx + cos(i / 14.0 * TAU) * 11.0, by + 2.0 + sin(i / 14.0 * TAU) * 3.0), 1.6, 0.3 + 0.35 * flicker);
    made(was, mix(GREY, LAMP, 0.35 * (1.0 - day)));
}

void rainOrSnow() {
    float x = at.x, y = at.y, i, H = grid.y, much = 0.4 + 0.6 * falling, was = v;
    if (wet) {                                                                     // one drop to each slanting line
        i = floor(x + y * 0.28);
        float d = 0.6 + 0.8 * h(i, 3.0), k = fract(h(i, 2.0) + run(floor(105.0 * d * LAP / (1.2 * H) + 0.5))) * 1.2 * H - 0.1 * H - y;
        if (h(i, 1.0) < (outdoors == 3.0 ? 0.86 : 0.7 * much) && k >= 0.0 && k < 4.0 + 3.0 * d) v += 0.36 * d;
    } else if (outdoors == 4.0) for (i = 0.0; i < 3.0; i += 1.0) {                 // three curtains of flakes, the nearest fastest
        float d = 0.55 + 0.4 * i, size = 17.0, down = floor(11.0 * d * LAP / size + 0.5), across = floor(3.0 * d * LAP / size + 0.5);
        vec2 p = vec2(x, y) - size * fract(vec2(run(across), run(down))), cell = floor(p / size), one = cell - floor(vec2(run(across), run(down)));
        one = mod(one, vec2(across, down)) + i * 777.0; p -= cell * size;
        vec2 f = floor(vec2(5.0 + 7.0 * h(one.x, one.y) + 4.0 * wave(0.8, h(one.y, one.x) * TAU), h(one.x + 9.0, one.y) * (size - 1.0)));
        p = floor(p);
        if (h(one.y, one.x + 5.0) < much && p.y == f.y && (p.x == f.x || i > 1.0 && p.x == f.x + 1.0)) v = max(v, p.x == f.x ? 0.4 + 0.7 * d : 0.8);
    } else if (outdoors == 5.0) {
        i = 0.88 * clamp1(noise(x * 0.022 + run(79.0), y * 0.075 + wave(0.1, 0.0), 79.0, FAR) * 1.25 - 0.12) * clamp1(y / H * 2.2);
        v = mix(v, 0.3 + 0.08 * day, i); ink = mix(ink, vec3(0.70, 0.75, 0.82), i); return;
    }
    made(was, wet ? vec3(0.60, 0.78, 0.96) : SNOW);
}

void main() {
    at = floor(qt_TexCoord0 * grid); v = 0.0;
    // Drawn for 300 by 150 dots. What a screen has more of goes to the sky, the lake and the ground; things keep their size
    tall = grid.y > grid.x * 1.05; winter = season > 2.5; wet = outdoors == 2.0 || outdoors == 3.0;
    S = tall ? min(grid.y * 0.6, grid.x) : min(grid.y, grid.x * 0.5);
    float E = grid.y - S, i, u, x, y, wide = grid.x, low = grid.y;
    gd = floor(low - 0.2 * S - 0.2 * E); by = floor(low - 0.15 * S - (tall ? 0.18 : 0.12) * E); wt = floor(gd - 0.2 * S - 0.15 * E); cx = floor(wide * 0.47);
    float tx = floor(wide * (tall ? 0.82 : 0.75)), tb = tall ? gd + 9.0 : by + 2.0, treeX = floor(wide * 0.925), treeB = tall ? tb - 2.0 : by + 7.0, near = floor(low - 0.075 * S);      // clear of a bar at the bottom
    day = clamp1(sunUp / 14.0 + 0.35); dusk = exp(-pow(sunUp / 7.0, 2.0)); night = 1.0 - smoothstep(-9.0, -2.0, sunUp);
    u = fract(run(87.0)) * 7.5;
    flash = outdoors != 3.0 ? 0.0 : u < 0.12 || u > 0.24 && u < 0.42 ? 1.0 : u < 0.9 ? max(0.0, 0.5 - u * 0.55) : 0.0;
    flicker = 0.85 + 0.3 * noise(run(3932.0), 3.0, 3932.0, FAR) + 0.3 * thump * gale;
    moonR = floor(0.075 * S);
    moonX = floor(wide * (0.5 + 0.84 * (sunTurn > 0.0 ? sunTurn - 1.0 : sunTurn + 1.0))); moonY = floor(wt * (0.95 - 0.73 * sin(clamp(-sunUp / 25.0, -0.2, 1.0) * 0.25 * TAU)));
    sunX = floor(wide * (0.5 + 0.84 * sunTurn)); sunY = floor(wt * (0.95 - 0.78 * sin(clamp(sunUp / 35.0, -0.2, 1.0) * 0.25 * TAU)));
    air = mix(mix(vec3(0.32, 0.66, 0.95), vec3(0.72, 0.48, 0.72), dusk), vec3(0.32, 0.38, 0.80), night);
    if (outdoors > 0.5) air = mix(air, vec3(0.56, 0.62, 0.74), 0.5);
    bool wild = animals > 0.5 && outdoors != 3.0;
    float fur = h(at.x, at.y), was;

    if (at.y < wt) beyond();
    else {
        float shore = gd - 1.0 + 3.0 * noise(at.x * 0.07, 2.0);
        if (at.y < shore + (winter ? 3.0 : 1.0)) lake(shore);
        else {
            v = (winter ? 0.6 + 0.2 * noise(at.x * 0.045, at.y * 0.13) + 0.05 * fur - (noise(at.x * 0.03 + 7.0, at.y * 0.2) > 0.63 ? 0.16 : 0.0) + 0.1 * day : (season < 0.5 ? 0.09 + 0.08 * fur : season < 1.5 ? 0.1 + 0.1 * fur : 0.08 + 0.09 * fur) + 0.15 * day) + glow() * (0.5 + 0.4 * fur);
            ink = mix(GRASS[int(season + 0.5)], LAMP, clamp1(glow() * (winter ? 0.7 : 0.9)));
            was = v;
            if (season < 0.5 && fur > 0.965) v += 1.0;                              // flowers, or fallen leaves
            if (season == 2.0 && fur > 0.9) v += 0.45;
            u = h(at.y, at.x); made(was, season < 0.5 ? (u < 0.35 ? vec3(0.96, 0.57, 0.73) : u < 0.7 ? vec3(1.0, 0.84, 0.36) : vec3(0.96, 0.95, 1.0)) : u < 0.4 ? LEAVES[2] : u < 0.7 ? vec3(0.88, 0.30, 0.20) : vec3(0.97, 0.74, 0.26));
        }
    }
    was = v;
    box(wide * 0.1, gd - 6.0, wide * 0.13, 1.0, 0.6);                               // the landing stage
    for (i = 0.0; i < 3.0; i += 1.0) box(wide * (0.1 + 0.06 * i), gd - 6.0, 1.0, 8.0 - floor(i * 0.5), 0.4);
    made(was, WOOD);
    if (wild && season < 0.5) for (i = 0.0; i < 5.0; i += 1.0) {                    // a duck and four ducklings, there and back
        u = floor(LAP * 3.2 / (0.84 * wide) + 0.5); u = fract(run(u) - (i > 0.0 ? (i * 7.0 + 1.0) / (0.84 * wide) : 0.0)); y = u < 0.5 ? 1.0 : -1.0;
        x = wide * (0.27 + 0.42 * (1.0 - abs(1.0 - 2.0 * u)));
        if (i > 0.0) figure(vec2(46.0, 421.0), vec2(4.0, 3.0), x, gd - 8.0 + (wave(3.0, i) > 0.0 ? 0.0 : 1.0), y, 1.0, 0.0);
        else figure(vec2(35.0, 421.0), vec2(10.0, 5.0), x, gd - 11.0, y, 1.0, 0.0);
        if (at.y == gd - 4.0 && at.x >= floor(x) - 1.0 && at.x < floor(x) + 9.0 && mod(at.x, 5.0) < 3.0) { v = max(v, 0.4); ink = vec3(0.62, 0.84, 0.95); }
    }
    if (wild && season == 1.0) figure(vec2(0.0, 421.0), vec2(12.0, 13.0), wide * 0.205, gd - 19.0, 1.0, 1.0, 0.0);        // a heron on it
    if (wild && season == 2.0 && outdoors < 1.5) {                                  // geese
        x = floor(wide * 1.2 - fract(run(floor(LAP * 9.0 / (1.6 * wide) + 0.5))) * 1.6 * wide); y = floor(0.33 * wt);
        i = floor((at.y - y + 1.6) / 3.2); was = v;
        for (u = i - 1.0; u <= i + 1.0; u += 1.0) if (abs(u) <= 4.0) {
            float a = x + abs(u) * 7.0, b = y + u * 3.2, f = wave(7.0, u) > 0.0 ? -1.0 : 1.0;
            spot(a, b, 1.3); spot(a - 1.0, b + f, 1.1); spot(a + 1.0, b + f, 1.1); spot(a + 2.0, b + f * 2.0, 0.8); spot(a - 2.0, b + f * 2.0, 0.8);
        }
        made(was, vec3(0.90, 0.80, 0.68));
    }
    if (!winter) canoe();
    else if (outdoors != 3.0) {                                                    // or somebody fishing: every 14 seconds a bite, and a fish comes up and goes back
        u = fract(run(47.0)) * 14.0; i = u > 11.2 ? ceil(5.0 * min(1.0, min((u - 11.2) / 0.7, (14.0 - u) / 0.5))) : 0.0;
        i = i > 0.0 ? 3.0 + i : u > 10.0 && u < 11.2 ? 1.0 + mod(floor(run(5243.0)), 3.0) : 0.0;
        // between the tent and the tree; a tall screen has no room there, but has it left of the tent
        x = tall ? floor(wide * 0.65) : min(floor(wide * 0.88 + 0.5), treeX - 13.0);
        figure(vec2(34.0 * i, 520.0), vec2(34.0, 36.0), x - 22.0, wt + floor((gd - wt) * 0.5) - 31.0, 1.0, 1.0, blink(0.6));
    }

    float rim = flicker * (1.0 - 0.6 * day), dim = 0.1 + 0.03 * day, more = 0.3 * E;
    pine(wide * 0.04, low - 0.05 * S, 0.82 * S + more, dim, 0.42 * rim + 0.2 * day, 1.0, 3.0);
    if (at.x > treeX - 43.0) {
        y = at.y - (treeB - 99.0);
        figure(vec2(88.0 * season, 320.0), vec2(88.0, 100.0), treeX - 42.0 + (y < 66.0 && !winter ? floor(wave(1.1, y * 0.2) * 0.5 + 0.5) : 0.0), treeB - 99.0, 1.0, 1.0 + 0.1 * day, 0.0);
        if (wild && winter) figure(vec2(51.0, 421.0), vec2(5.0, 8.0), treeX - 2.0, treeB - 57.0, 1.0, 1.0, blink(0.0));        // a snowy owl
    }
    was = v;
    if ((season < 0.5 || season == 2.0) && at.x > treeX - 50.0 && at.y > treeB - 55.0 && at.y <= treeB) for (i = 0.0; i < 10.0; i += 1.0) {            // petals or leaves come down
        u = fract(run(72.0) + h(i, 8.0)); spot(treeX + (h(i, 9.0) - 0.5) * 76.0 + sin(u * 9.0 + i) * 4.0 + u * 9.0, treeB - 50.0 * (1.0 - u), season < 0.5 ? 1.15 : 0.85);
    }
    made(was, LEAVES[int(season + 0.5)]);
    u = floor(wide * 0.15); y = floor(low - 0.12 * S - (tall ? 0.05 * E : 0.0)); x = floor(0.5 * S + 0.5 * more);
    pine(u, y, x, dim, 0.45 * rim + 0.2 * day, 1.0, 5.0);
    if (winter) {                                                                  // a string of lights on it
        i = at.x - u; float down = at.y - floor(y - 0.8 * x + abs(i) * 0.35), k = down / 11.0;
        if (k >= 0.0 && k < 5.0 && fract(k) == 0.0 && abs(i) <= 6.0 + k * 3.0 && mod(i + 6.0 + k * 3.0, 4.0) == 0.0) {
            v = 0.7 + 1.2 * (wave(2.2, i * 3.0 + k * 5.0) > 0.1 ? 1.0 : 0.0);
            down = mod(floor((i + 40.0) / 4.0) + k, 4.0); ink = down < 1.0 ? MADE[4] : down < 2.0 ? MADE[9] : down < 3.0 ? MADE[5] : MADE[10];
        }
    }
    if (at.y > gd - 3.0 && abs(at.x - cx) > 13.0) for (i = 0.0; i < 2.0; i += 1.0) {          // tufts of grass
        vec2 cell = floor(vec2(at.x / 9.0, (at.y - gd) / 10.0 + i)), p = vec2(cell.x * 9.0 + 1.0 + floor(7.0 * h(cell.x, cell.y + 20.0)), gd + 2.0 + cell.y * 10.0 + floor(10.0 * h(cell.x, cell.y + 40.0)));
        float j = p.y - at.y;
        if (cell.y >= 0.0 && j >= 0.0 && j < 2.0 + 2.0 * h(cell.x, cell.y + 60.0) && at.x == p.x + (j > 1.0 ? floor(wave(1.0, cell.x) * 0.8 + 0.5) : 0.0)) {
            ink = mix(winter ? SNOW : GRASS[int(season + 0.5)], LAMP, clamp1(glow()));
            v = (winter ? 0.95 : (season == 1.0 ? 0.3 : 0.18) + 0.12 * day) + glow() * 0.8;
        }
    }
    was = v;
    if (wild && season == 1.0 && !wet && night > 0.0 && at.y > wt) for (i = 0.0; i < 21.0; i += 1.0) {       // fireflies
        if (i < 16.0) spot(h(i, 41.0) * wide + wave(0.5, i * 2.0) * 9.0, wt + (0.05 + 0.75 * h(i, 42.0)) * (low - wt) + wave(0.6, i) * 5.0, night * 1.8 * pow(max(0.0, wave(1.3, i * 2.1)), 3.0));
        else { u = i - 16.0; spot(treeX - 7.0 + wave(2.0 + u * 0.4, u * 2.0 + 1.57) * 7.0, treeB - 16.0 + wave(2.7 + u * 0.3, u) * 5.0, night * 1.3); }
    }
    made(was, vec3(0.86, 0.98, 0.36));
    tent(tx, tb);
    x = floor(tall ? wide * 0.93 : wide * 0.9); y = tb - 2.0;                       // a lantern
    was = v; box(x - 1.0, y - 4.0, 6.0, 1.0, 0.6); box(x, y + 2.0, 4.0, 1.0, 0.6); made(was, GREY); was = v; box(x, y - 3.0, 4.0, 5.0, 1.5); made(was, LAMP);
    v += 0.35 * (1.0 - 0.6 * day) * halo(vec2(x + 2.0, y - 1.0), 8.0);

    fire();
    if (abs(at.x - cx) < 26.0 && at.y < by - 0.11 * S) {
        was = v;
        for (i = 0.0; i < 26.0; i += 1.0) { u = fract(run(105.0) + i / 26.0); spot(cx + sin(u * 7.0 + TAU * run(52.0) + i) * u * 9.0 + u * 8.0, by - 24.0 - u * 0.5 * S, 0.28 * (1.0 + 0.5 * day) * (1.0 - u)); }       // smoke
        made(was, GREY); was = v;
        for (i = 0.0; i < 14.0 + 12.0 * gale; i += 1.0) {                          // sparks
            u = fract(run(floor(LAP * (7.0 + 13.0 * h(i, 51.0)) / (0.6 * S) + 0.5)) + h(i, 52.0));
            spot(cx + (h(i, 53.0) - 0.5) * 0.1 * S + 2.5 * wave(2.0, h(i, 54.0) * 9.0), by - 0.12 * S - u * 0.6 * S, 1.6 * clamp1(1.1 - u));
        }
        made(was, vec3(1.0, 0.60, 0.20));
    }
    if (outdoors != 3.0) {                                                         // the campers
        float suit = outdoors == 2.0 ? 4.0 : winter || outdoors == 4.0 ? 3.0 : season;
        for (i = 0.0; i < 2.0; i += 1.0)
            figure(vec2(44.0 * (4.0 * i + (wave(1.3, i * 2.0) > 0.0 ? 1.0 : 0.0) + (wave(0.7, i * 2.4) > 0.86 ? 2.0 : 0.0)), 40.0 * suit), vec2(44.0, 40.0), i < 0.5 ? cx - 49.0 : cx + 6.0, by - 30.0, 1.0, 1.0, blink(i * 0.43));
        was = v; if (!wet && suit != 1.0) steam(cx - 27.0, by - 9.0, 8.0, 0.8); made(was, SNOW);             // from the mug
    }
    if (winter) {
        figure(vec2(200.0, 470.0), vec2(30.0, 40.0), tall ? 0.0 : min(floor(wide * 0.255 + 0.5) - 15.0, max(0.0, cx - 75.0)), by - 32.0, 1.0, 1.0, 0.0);      // a snowman
        for (i = 0.0; i < 5.0; i += 1.0) {                                         // drifts in front
            vec2 c = i < 1.0 ? vec2(0.03, 0.03) : i < 2.0 ? vec2(0.2, 0.0) : i < 3.0 ? vec2(0.62, 0.0) : i < 4.0 ? vec2(0.98, 0.02) : vec2(0.45, -0.02);
            vec2 r = i < 1.0 ? vec2(34.0, 9.0) : i < 2.0 ? vec2(40.0, 8.0) : i < 3.0 ? vec2(52.0, 8.0) : i < 4.0 ? vec2(36.0, 12.0) : vec2(30.0, 6.0);
            vec2 p = (at - floor(vec2(c.x * wide, low - c.y * S))) / r;
            if (length(p) <= 1.0) v = 0.72 + 0.1 * day + (p.y > 0.0 ? 0.0 : 0.55 * clamp1(-p.y * 1.3 - 0.3) + 0.06 * fur), ink = SNOW;
        }
        x = floor(tall ? cx - 12.0 : wide * 0.605); y = tall ? by + 16.0 : by + 9.0;       // a sledge
        was = v; box(x, y, 18.0, 1.0, 0.95); made(was, MADE[4]); was = v; box(x + 2.0, y - 2.0, 14.0, 1.0, 0.7); box(x + 3.0, y - 1.0, 1.0, 1.0, 0.7); box(x + 13.0, y - 1.0, 1.0, 1.0, 0.7);
        line(x + 18.0, y, x + 20.0, y - 3.0, 0.95); line(x + 16.0, y - 2.0, x + 24.0, y - 7.0, 0.4); made(was, WOOD);
    }
    if (wild) {                                                                    // in front of everyone: a deer with its fawn, a rabbit, a fox or a white hare
        if (season == 1.0) for (i = 0.0; i < 2.0; i += 1.0) {
            u = floor(4.0 * smoothstep(0.35, 0.653, 0.5 + 0.5 * wave(0.35, i * 1.75)) + 0.5);
            if (mod(u, 4.0) == 0.0 && fract(run(218.0) + i * 0.6) < 0.067) u = u > 0.0 ? 6.0 : 5.0;             // an ear flicks
            y = floor(low - 0.125 * S);
            if (i < 0.5) figure(vec2(44.0 * u, 430.0), vec2(44.0, 40.0), floor(wide * 0.055 + 0.5) - 9.0, y - (tall ? 30.0 : 41.0), 1.0, 1.0, blink(0.2));
            else figure(vec2(28.0 * u, 470.0), vec2(28.0, 20.0), floor(wide * (tall ? 0.36 : 0.205) + 0.5) - 19.0, y - 14.0, 1.0, 1.0, blink(0.7));
        }
        if (season < 0.5) hare(floor(wide * 0.6), near, 1.0);
        if (winter) { was = v; hare(floor(wide * 0.62), near, 1.33); made(was, SNOW); }
        if (season == 2.0) figure(vec2(13.0, 421.0), vec2(21.0, 11.0), fract(run(floor(LAP * 8.0 / (1.5 * wide) + 0.5))) * 1.5 * wide - 24.0, near - 10.0 + (wave(11.0, 0.0) > 0.0 ? 0.0 : 1.0), 1.0, 1.0, 0.0);
    }
    rainOrSnow();

    // from the drawing's numbers to what dots.frag makes the same colours of
    // (dim dots are smaller there, and much of this scene is dim, so it's lifted)
    v = v < 1.0 ? 0.68 * pow(max(v - 0.02, 0.0) / 0.98, 0.42) : min(0.68 + 0.31 * (v - 1.0), 0.985);
    v = -log(1.0 - max(v, 0.0)) / 2.6;
    fragColor = vec4(mix(v, texture(prev, qt_TexCoord0).r, keep), packed_(ink), 1.0);
}
