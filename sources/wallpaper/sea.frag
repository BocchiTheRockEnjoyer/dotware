#version 440
// build: see SHADERS.md (integer hashing, which GLSL 100 es lacks). Built twice: as reef.frag.qsb, and with DEEP defined as deepsea.frag.qsb
// Under the sea. Reef: kelp, sea grass, corals and a crab on a sandy floor, light from above, fish, a moray and garden eels. Deep sea: six kinds of jellyfish,
// smoking vents, tube worms, a gulper eel and anglerfish with their lamps. "Scenes" in SHADERS.md says how such patterns are made.
// How lit a dot is counts as in the drawing: 0 unlit, 1 the accent, 2 nearly white. Later things are painted over earlier ones.
// Nothing is remembered from frame to frame: where a fish is follows from the time. All of it goes round a whole number of times in
// 655.36 seconds, so the clock can start over without a jump.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 grid;      // dots across and down
    float time;     // seconds, already multiplied by the speed
    float keep;     // how much of the last frame is left (smooths the movement)
    float thump;    // the bass as heard, 0..1 (0 when not listening)
    vec4 lure;      // where the fish gather (in dots), how far they've come (0..1), and whether they're coming (1) or going (-1)
    float pale;     // 0 dark mode, 1 light, where the light from above would drown the rest
    float drift;    // how fast that place moves sideways, in dots a second
};
layout(binding = 1) uniform sampler2D prev;

const float LAP = 655.36, TAU = 6.2831853;

uint pcg(uint v) { uint st = v * 747796405u + 2891336453u; uint w = ((st >> ((st >> 28u) + 4u)) ^ st) * 277803737u; return (w >> 22u) ^ w; }
vec4 four(float a, float b, float c) {
    uint h = pcg(uint(int(a) + 4096) ^ pcg(uint(int(b) + 4096) ^ pcg(uint(int(c) + 4096))));
    return vec4(h & 255u, (h >> 8u) & 255u, (h >> 16u) & 255u, h >> 24u) / 256.0;
}
float hash(float a, float b) { return four(a, b, 5.0).x; }
float noise(vec2 p, float round_) {        // goes round after so many steps across
    vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
    float a = mod(i.x, round_), b = mod(i.x + 1.0, round_);
    return mix(mix(hash(a, i.y), hash(b, i.y), f.x), mix(hash(a, i.y + 1.0), hash(b, i.y + 1.0), f.x), f.y);
}
float wave(float rounds, float from) { return sin(TAU * fract(time / LAP * rounds) + from); }

float v;            // the dot being painted
vec3 ink = vec3(0.8);       // and its own colour, for those who want more than one (dots.frag mixes it with theirs or not)
void made(float was, vec3 of) { if (v != was) ink = of; }
// three numbers in two, as dots.frag reads them: hue and saturation in one, and how bright it is below a half in the other
vec2 packed_(vec3 c) {
    float top = max(c.r, max(c.g, c.b)), d = top - min(c.r, min(c.g, c.b)), hue = d <= 0.0 ? 0.0 : top == c.r ? mod((c.g - c.b) / d, 6.0) : top == c.g ? (c.b - c.r) / d + 2.0 : (c.r - c.g) / d + 4.0;
    return vec2(0.49 * top, 1.0 + 31.0 * mod(floor(hue / 6.0 * 64.0 + 0.5), 64.0) + floor(d / max(top, 0.001) * 30.0 + 0.5));
}
vec2 c;             // which one it is
float unit;         // what tall things are measured by: the screen's height, or less if it's narrow
float ground;       // where the sea floor is, in dots from the top
void box(float x, float y, float w, float h, float lit) { if (c.x >= floor(x) && c.x < floor(x + w) && c.y >= floor(y) && c.y < floor(y + h)) v = lit; }
void line(vec2 a, vec2 b, float lit) {     // one dot thick
    vec2 d = b - a, e = c + 0.5 - a;
    bool steep = abs(d.y) > abs(d.x);
    float t = steep ? e.y / d.y : e.x / d.x, end = 0.5 / max(max(abs(d.x), abs(d.y)), 0.5);
    if (t < -end || t > 1.0 + end) return;
    vec2 q = floor(a + d * t);
    if (steep ? q.x == c.x : q.y == c.y) v = lit;
}
void put(float lit, vec3 of) { v = lit; ink = of; }
float halo(vec2 m, float r) { float d = 1.0 - min(length(c - floor(m)) / r, 1.0); return d * d; }

// Wide screens have more than one stretch of sea floor, every other one the other way round
float bed, stretch;
float spot(float f) { return floor(stretch * (bed + (mod(bed, 2.0) == 1.0 ? 1.0 - f : f))); }

// ---- fish
vec2 fish;          // where it is
float facing;       // 1 right, -1 left, and in between while it turns
float tip;          // nose up or down
float wag;

float side(float k, float turn_, float shy) {       // where it turns round: near one side, then near the other, now and then halfway
    float a = hash(k + 300.0, turn_); a = 0.04 + 0.1 * shy + 0.4 * a * a * a;
    return grid.x * (mod(turn_, 2.0) == 0.0 ? a : 1.0 - a);
}
// It swims from one turn to the next, all equally long. In a turn it slows down, comes to a stop facing you, and sets off again
void swim(float k, float fast, float top, float bottom) {
    vec4 h = four(k, 7.0, 1.0), more = four(k, 9.0, 2.0);
    float speed = fast * (0.65 + 0.35 * h.x), turns = 2.0 * max(1.0, floor(LAP * speed / (1.7 * grid.x) + 0.5)), leg = LAP / turns;
    float q = mod((time / LAP + h.y) * turns, turns), n = floor(q), s = (q - n - 0.5) * leg, m = abs(s);      // seconds from the nearest turn
    const float T = 0.9, R = 4.0 * T / TAU;
    float here = side(k, n, h.z), way = side(k, mod(n + (s < 0.0 ? turns - 1.0 : 1.0), turns), h.z) - here;
    float swum = way / (leg - 2.0 * T + 2.0 * R), a = min(m / T, 1.0) * 0.25 * TAU;
    fish.x = here + swum * (m < T ? R * (1.0 - cos(a)) : R + m - T);
    facing = sin(a) * sign(way) * (s < 0.0 ? -1.0 : 1.0);
    float r1 = 12.0 + floor(9.0 * more.x), r2 = 29.0 + floor(12.0 * more.y), a1 = TAU * (fract(time / LAP * r1) + more.z), a2 = TAU * (fract(time / LAP * r2) + more.w);
    fish.y = mix(top, bottom, 0.5 + 0.37 * sin(a1) + 0.13 * sin(a2));
    tip = (bottom - top) * (0.37 * r1 * cos(a1) + 0.13 * r2 * cos(a2)) * TAU / LAP / speed * 0.55;
    wag = TAU * (fract(time / LAP * floor(speed * 0.7 * LAP / TAU)) + h.w);
    // towards the pointer: one after the other, turning to face the way they go; there they mill about
    if (lure.z > 0.0) {
        float g = smoothstep(0.0, 1.0, lure.z * 1.5 - 0.5 * h.w);
        vec2 to = lure.xy + vec2(0.13 * grid.x * sin(k * 2.4), 0.13 * unit * cos(k * 1.7)) + (fish / grid - 0.5) * vec2(0.16 * grid.x, 0.1 * unit);
        to.y = clamp(to.y, 6.0, ground - 6.0);
        float off = to.x - fish.x;
        facing = mix(facing, sign(off) * lure.w, 4.0 * g * (1.0 - g) * smoothstep(3.0, 20.0, abs(off)));
        facing = clamp(facing + g * drift * 0.12, -1.0, 1.0);
        fish = mix(fish, to, g); tip *= 1.0 - 0.7 * g;
    }
    tip = clamp(tip, -0.35, 0.35) * min(1.0, 2.0 * abs(facing));
}
void draw(float l, float lit, bool fins, vec3 of) {
    float was = v;
    float thin = abs(facing) < 0.28 ? (facing < 0.0 ? -0.28 : 0.28) : facing;       // never thinner than this
    vec2 d = c + 0.5 - fish;
    if (abs(d.x) > 1.8 * l || abs(d.y) > 1.6 * l + 1.0) return;
    float i = d.x / thin, y = d.y - i * tip, u = i / l;
    if (u >= -1.7 && u <= 1.0) {
        bool tail = u < -0.8;
        float high = tail ? (-u - 0.72) * 0.72 * l : 0.46 * l * sqrt(max(0.0, 1.0 - u * u));
        if (abs(y - sin(wag + u * 1.7) * l * 0.1 * (1.0 - u) * abs(thin)) <= high + 0.25) v = lit * (tail ? 0.6 : sin(u * 7.0) > 0.55 ? 0.65 : 1.0);
    }
    if (fins) {
        float b = (u + 0.55) / 0.9, e = (u + 0.4) / 0.9;      // along the one on its back, and the one below
        if (b >= 0.0 && b < 1.0 && y <= -0.36 * l && y > -l * (0.42 + 0.34 * sin(b * 0.5 * TAU) * (1.0 - 0.4 * b)) - 0.5) v = max(v, 0.5 * lit);
        if (e >= 0.0 && e < 0.6 && y >= 0.3 * l && y < 0.85 * l * (0.42 + 0.34 * sin(e * 0.5 * TAU) * (1.0 - 0.4 * e)) + 0.5) v = max(v, 0.45 * lit);
    }
    if (l > 3.0 && c == floor(fish + l * vec2(0.62 * thin, 0.62 * tip - 0.12))) v = 0.0;
    made(was, of);
}

#ifndef DEEP
// ---- the reef
const vec3 LEAF = vec3(0.34, 0.72, 0.38), KELP = vec3(0.62, 0.70, 0.26), ROCK = vec3(0.56, 0.58, 0.76), SANDY = vec3(0.92, 0.78, 0.52);
const vec3 BRIGHT[7] = vec3[7](vec3(1.0, 0.56, 0.20), vec3(1.0, 0.83, 0.28), vec3(0.32, 0.66, 1.0), vec3(0.98, 0.42, 0.42), vec3(0.72, 0.52, 0.96), vec3(0.28, 0.82, 0.74), vec3(0.98, 0.60, 0.78));
void weed(float i) {
    float was = v;
    vec4 h = four(i, 60.0, 0.0);
    float up = grid.y - 3.0 - c.y, tall = 0.34 * unit * (0.5 + 0.6 * h.y), x = h.x * grid.x;
    if (up < 0.0 || up >= tall || abs(c.x - x) > up * 0.1 + 2.0) return;
    float d = c.x - floor(x + wave(115.0, up * 0.13 + i) * up * 0.1);
    if (d == 0.0) v = 0.32; else if (mod(up, 4.0) == mod(i, 4.0) && d == (mod(up, 8.0) < 4.0 ? 1.0 : -1.0)) v = 0.42;
    made(was, LEAF);
}
float bend(float up, float seed, float tall) { return wave(94.0, up * 0.075 + seed) * up * 0.13 * min(1.0, 85.0 / tall); }
void kelp(float f, float high, float seed) {
    float was = v;
    float x = spot(f), tall = floor(high * min(grid.y, 1.2 * unit)), up = floor(ground + 0.02 * unit) - c.y;
    if (up < -1.0 || up >= tall + 8.0 || abs(c.x - x) > min(up, 85.0) * 0.13 + 10.0) return;
    for (float k = max(floor((up - 9.0) / 6.0), 0.0); k * 6.0 + 2.0 <= min(up + 2.0, tall - 1.0); k += 1.0) {        // leaves: left, right, left...
        float from = k * 6.0 + 2.0, i = (c.x - floor(x + bend(from, seed, tall))) * (mod(k, 2.0) * 2.0 - 1.0);
        if (i >= 1.0 && i <= 7.0 && abs(from + i * 0.75 - wave(136.0, i * 0.4 + from) * 0.5 - up) <= 1.6 * sin(i / 16.0 * TAU) + 0.4) v = 0.42 * (1.15 - 0.06 * i);
    }
    float d = c.x - floor(x + bend(up, seed, tall));
    if (up >= 0.0 && up < tall) { if (d == 0.0) v = 0.42; if (d == 1.0) v = 0.3; }
    made(was, KELP);
}
void grass(float f, float n, float tall) {
    float was = v;
    float x = spot(f), up = floor(ground + 0.03 * unit) - c.y;
    if (up < 0.0 || up >= tall || abs(c.x - x) > n * 0.75 + tall * 0.17 + 2.0) return;
    for (float i = 0.0; i < n; i += 1.0) {
        float high = tall * (0.5 + 0.5 * hash(i, 40.0 + n + 16.0 * bed));
        if (up < high && c.x == floor(x + (i - n * 0.5) * 1.5 + wave(146.0, up * 0.16 + i * 0.5) * up * 0.17)) v = 0.55 * (0.6 + 0.7 * up / high);
    }
    made(was, mix(LEAF, vec3(0.30, 0.76, 0.62), hash(f * 100.0, 3.0)));
}
void rock(float f, float r, float seed) {
    float was = v;
    vec2 d = c - vec2(spot(f), ground + 4.0);
    if (abs(d.x) > 1.65 * r || d.y > 2.0 || d.y < -1.1 * r) return;
    if (length(vec2(d.x / 1.5, d.y)) < r * (0.75 + 0.35 * noise(d * 0.3 + seed + 40.0, 4096.0))) v = 0.22 * (d.y < -0.4 * r ? 1.5 : 1.0) * (0.75 + 0.5 * hash(d.x + seed, d.y));
    made(was, ROCK);
}
void coral(float f, float down, float angle, float size, float lit, int forks) {
    float was = v;
    vec2 root = vec2(spot(f), ground + down) + 0.5; float l = size * min(unit, 135.0);
    if (abs(c.x - root.x) > 2.7 * l || c.y > root.y + 1.0 || c.y < root.y - 3.3 * l) return;
    for (int way = 0; way < (1 << forks); way++) {        // up every way to a tip: left or right at each fork
        vec2 p = root; float a = angle, long_ = l, w = lit;
        for (int i = 0; i < forks; i++) {
            vec2 q = p + long_ * vec2(cos(a), sin(a));
            if ((way & ((1 << (forks - i)) - 1)) == 0) {     // once each
                line(p, q, w); if (forks - i > 2) line(p + vec2(1.0, 0.0), q + vec2(1.0, 0.0), w);
            }
            bool left = ((way >> (forks - 1 - i)) & 1) == 0;
            a += left ? -0.45 : 0.4; long_ *= left ? 0.74 : 0.7; w *= 1.08; p = q;
        }
        if (c == floor(p)) v = w * 1.7;
    }
    made(was, BRIGHT[f < 0.3 ? 6 : f < 0.7 ? 3 : 4]);
}
void brain(float f, float r) {
    float was = v;
    vec2 d = c - vec2(spot(f), ground + 4.0);
    if (d.y <= 0.0 && length(d) < r) v = sin(d.x * 1.1 + sin(d.y * 0.9) * 1.6) > 0.2 ? 0.75 : 0.33;
    made(was, f < 0.5 ? vec3(0.80, 0.82, 0.34) : vec3(0.96, 0.66, 0.36));
}
void fan(float f) {
    float was = v;
    vec2 d = vec2(c.x - spot(f), ground + 2.0 - c.y);
    if (d.y < 0.0 || d.y > 11.0 || abs(d.x) > 14.0) return;
    for (float a = 0.0; a < 18.0; a += 1.0) if (mod(a + d.y, 3.0) != 0.0 && d.x == floor((a - 9.0) * d.y * 0.12)) v = max(v, 0.6);
    made(was, BRIGHT[4]);
}
void anemone(float f, float down, float n, float tall, float lit) {
    float was = v;
    float x = spot(f), up = ground + down - c.y;
    if (up < 0.0 || up >= tall || abs(c.x - x) > n * 1.2 + 3.0) return;
    for (float i = 0.0; i < n; i += 1.0)
        if (c.x == floor(x + (i - n * 0.5) * 1.7 * (1.0 + up * 0.05) + wave(156.0, i * 0.6 + up * 0.25) * up * 0.16)) v = up > tall - 2.0 ? 1.9 * lit : lit;
    made(was, f < 0.3 ? BRIGHT[5] : BRIGHT[6]);
}
void small(vec2 corner, uvec2 what, bool crab) {       // seven dots wide, one bit each, the first four rows and the rest
    float was = v;
    vec2 d = c - floor(corner);
    if (d.x < 0.0 || d.y < 0.0 || d.x > 6.0 || d.y > 6.0) return;
    uint i = uint(d.y * 7.0 + d.x);
    if ((((i < 28u ? what.x : what.y) >> (i % 28u)) & 1u) == 1u) v = !crab && d.y == 3.0 && abs(d.x - 3.0) < 2.0 ? 1.0 : 0.8;
    else if (crab && d.y == 3.0 && abs(d.x - 3.0) == 1.0) v = 0.04;       // its eyes
    made(was, crab ? vec3(0.96, 0.34, 0.24) : BRIGHT[0]);
}
void bubbles(float x) {
    float was = v;
    float rise = floor(5898.0 / grid.y + 0.5) * grid.y / LAP, up = grid.y - c.y, s = c.x - floor(x + sin(c.y * 0.2) * 2.0);
    if (s != 0.0 && s != 1.0) return;
    for (float i = 0.0; i < 5.0; i += 1.0)
        if (c.y == floor(grid.y - mod(time * rise + i * grid.y / 5.0 + x, grid.y))) { if (s == 0.0) v = max(v, 0.85); else if (mod(i, 2.0) == 1.0) v = max(v, 0.6); }
    made(was, vec3(0.76, 0.92, 1.0));
}
vec2 den_(float f) { return vec2((spot(f) - c.x) * (mod(bed, 2.0) == 1.0 ? -1.0 : 1.0), floor(ground + 0.07 * unit) - c.y); }
// The moray lives in a hole in a rock: it looks out, gapes, and goes back in. First the rock, and once the plants round it are there, the eel
void den(float f) {
    vec2 q = den_(f);
    if (abs(q.x) > 28.0 || q.y < 0.0 || q.y > 30.0) return;
    float high = 25.0 * sqrt(max(0.0, 1.0 - q.x * q.x / 784.0)) * (0.78 + 0.34 * noise(vec2(q.x * 0.17 + 30.0, 3.0), 4096.0)), crack = noise(vec2(q.x * 0.2 + q.y * 0.12 + 40.0, q.y * 0.22 - q.x * 0.05 + 9.0), 4096.0);
    if (abs(q.x) < 28.0 && q.y < high) put(high - q.y < 1.3 ? 0.8 : (abs(crack - 0.5) < 0.05 ? 0.14 : 0.3 + 0.22 * q.y / 25.0 + 0.07 * hash(q.x + 90.0, q.y)), ROCK);
    float hole = length((q - vec2(9.0, 10.0)) / vec2(8.0, 7.0)); if (hole < 1.0) put(0.0, ROCK); else if (hole < 1.2) put(0.75, ROCK);
}
void moray(float f) {
    const vec3 SKIN = vec3(0.66, 0.84, 0.32), FLECK = vec3(1.0, 0.88, 0.44);
    vec2 q = den_(f);
    if (q.x < 0.0 || q.x > 58.0 || q.y < 0.0 || q.y > 52.0) return;
    float hole = length((q - vec2(9.0, 10.0)) / vec2(8.0, 7.0));
    float out_ = smoothstep(-0.85, -0.1, wave(29.0, 0.6 + 2.0 * bed) + 0.25 * wave(71.0, 0.0)), len = 4.0 + 29.0 * out_, s = q.x - 5.0, k = clamp(s / 32.0, 0.0, 1.0);
    float mid = 10.0 + 17.0 * k * k * (3.0 - 2.0 * k) * (0.75 + 0.25 * wave(41.0, 1.0)) + wave(83.0, -k * 2.0) * 1.6 * k, d = q.y - mid, e = s - len, g = (0.25 + 0.75 * (0.5 + 0.5 * wave(125.0, 0.0))) * out_;
    float thick = 4.4 + 1.1 * smoothstep(-12.0, -5.0, e);
    if (s >= 0.0 && e < 0.0 && abs(d) <= thick && (hole < 1.0 || q.x > 12.0)) {
        float dots_ = noise(vec2((e + 160.0) * 0.55, d * 0.6 + 70.0), 4096.0);
        put(d > thick - 1.2 ? 1.1 : d < 1.6 - thick ? 0.5 : dots_ > 0.6 ? 1.15 : 0.68, dots_ > 0.6 ? FLECK : SKIN);
    }
    if (e >= 0.0 && e < 12.0) {     // jaws
        float t = e / 12.0, slit = 5.5 * g * t, top = 5.5 * sqrt(1.0 - t * t) * 0.85 + 0.8 + slit * 0.6, low = -5.0 * sqrt(1.0 - t * t) * 0.8 - 0.6 - slit * 0.9;
        if (d <= top && d >= low) {
            bool open_ = d < slit * 0.8 && d > -slit * 0.9;
            if (open_) { put(0.35, vec3(0.96, 0.38, 0.44)); if (mod(floor(e), 2.0) == 1.0 && e > 2.0 && (slit * 0.8 - d < 1.6 || d + slit * 0.9 < 1.3)) put(1.6, vec3(1.0)); }
            else put(d > top - 1.2 ? 1.1 : abs(d) < 0.6 ? 0.25 : 0.75, SKIN);
        }
    }
    vec2 eye = vec2(floor(e) - 1.0, floor(d) - 2.0);
    if (e < 5.0 && s > 4.0 && eye.x >= 0.0 && eye.x < 3.0 && eye.y >= 0.0 && eye.y < 2.0) put(eye.x == 1.0 ? 0.0 : 1.8, vec3(1.0, 0.95, 0.7));
}
// Garden eels: a crowd of thin ones standing in the sand. Each goes down into its hole now and then, and all near the pointer do when it comes
void garden(float f) {
    float base = floor(ground + 0.11 * unit), n = clamp(floor(stretch / 26.0), 5.0, 11.0), x0 = spot(f);
    if (abs(c.x - x0) > n * 4.0 + 12.0 || c.y > base + 2.0 || c.y < base - 42.0) return;
    for (float i = 0.0; i < n; i += 1.0) {
        vec4 h = four(i, 55.0, 2.0 + bed); float low = base - floor(3.0 * h.w), x = x0 + (i - 0.5 * n + 0.5) * 7.5 + 3.0 * h.x, up = low - c.y;
        float away = max(smoothstep(0.72, 0.95, wave(24.0 + floor(20.0 * h.x), h.y * TAU)), lure.z * (1.0 - smoothstep(18.0, 40.0, length(lure.xy - vec2(x, low - 12.0))))), tall = (17.0 + 15.0 * h.z) * (1.0 - 0.93 * away);
        vec3 of = mod(i, 3.0) == 0.0 ? vec3(1.0, 0.64, 0.26) : vec3(0.98, 0.91, 0.76);
        if (up >= -1.0 && up < 1.0 && abs(c.x - x) < 3.5 - up) put(0.55, SANDY);       // the heap round its hole
        float lean = 2.0 * wave(31.0, 0.0), e = c.x - floor(x + (wave(73.0, up * 0.11 + i * 0.5) * 2.6 + lean) * up / 30.0);
        if (up >= 0.0 && up < tall && (e == 0.0 || e == 1.0)) put((mod(floor(tall - up), 5.0) < 2.0 ? 0.5 : 1.0) * (e == 1.0 ? 0.75 : 1.0), of);
        if (tall < 4.0) continue;
        vec2 o = vec2(c.x - floor(x + (wave(73.0, tall * 0.11 + i * 0.5) * 2.6 + lean) * tall / 30.0), up - floor(tall));        // its head
        if (o.x >= 0.0 && o.y >= 0.0 && o.y <= 2.0 && o.x <= (o.y == 2.0 ? 3.0 : o.y == 1.0 ? 4.0 : 2.0)) put(o == vec2(2.0, 1.0) ? 0.0 : 1.15, of);
    }
}
void plants() {
    den(0.47);
    kelp(0.035, 0.62, 1.0); kelp(0.075, 0.45, 2.0); kelp(0.27, 0.36, 3.0); kelp(0.75, 0.5, 4.0); kelp(0.785, 0.66, 5.0); kelp(0.96, 0.55, 6.0);
    grass(0.15, 9.0, 15.0); grass(0.34, 12.0, 12.0); grass(0.45, 8.0, 18.0); grass(0.69, 11.0, 16.0); grass(0.88, 10.0, 13.0);
    rock(0.1, 9.0, 2.2); rock(0.3, 6.0, 5.0); rock(0.72, 8.0, 3.0); rock(0.92, 10.0, 6.0);
    coral(0.2, 3.0, -1.5, 0.085, 0.55, 4); coral(0.62, 4.0, -1.65, 0.1, 0.5, 5); coral(0.85, 2.0, -1.4, 0.075, 0.62, 4);
    brain(0.38, 8.0); brain(0.78, 7.0); fan(0.54); anemone(0.05, 5.0, 8.0, 8.0, 0.6); anemone(0.54, 7.0, 9.0, 7.0, 0.75);
    moray(0.47); garden(0.82);
}
void scene() {
    // light from above
    v = (0.24 - 0.07 * pale) * (1.0 - c.y / grid.y) * (0.35 + 0.9 * noise(vec2((c.x + c.y * 0.5) * 0.06 + time * 80.0 / LAP, 1.0), 80.0)); ink = mix(vec3(0.34, 0.80, 0.92), vec3(0.22, 0.46, 0.86), c.y / grid.y);
    float sand = floor(ground + 0.01 * unit + 4.0 * noise(vec2(c.x * 0.035, 4.0), 4096.0) - 2.0);
    if (c.y >= sand) ink = SANDY, v = c.y < sand + 1.0 ? 0.5 : 0.24 + 0.1 * hash(c.x, c.y) + (sin(c.x * 0.25 + c.y * 1.9) > 0.75 ? 0.09 : 0.0);
    for (float i = 0.0; i < floor(grid.x / 22.0); i += 1.0) weed(i);
    float beds = max(1.0, floor(grid.x / 200.0 + 0.4)), mine; stretch = grid.x / beds; mine = floor(c.x / stretch);
    if (beds > 1.0) { bed = mine + (fract(c.x / stretch) < 0.5 ? -1.0 : 1.0); if (bed >= 0.0 && bed < beds) plants(); }      // what leans over from next door
    bed = mine; plants();
    small(vec2(0.24 * grid.x, grid.y - 9.0), uvec2(0x7dfc408u, 0x89b1cu), false); small(vec2(0.68 * grid.x, grid.y - 8.0), uvec2(0x7dfc408u, 0x89b1cu), false);
    small(vec2(grid.x * (0.5 + 0.28 * wave(13.0, 0.0)), grid.y - 8.0), uvec2(0x54fb1c1u, 0x2add), true);
    if (c.y > ground + 7.0) for (float i = 0.0; i < 9.0; i += 1.0) { vec4 h = four(i, 71.0, 0.0); box(h.x * grid.x, ground + 8.0 + h.y * 0.09 * unit, 2.0, 1.0, 0.75); }
    bubbles(floor(0.31 * grid.x)); bubbles(floor(0.77 * grid.x));
    if (c.y > ground) return;
    float n = clamp(floor(grid.x * grid.y / 830.0), 12.0, 64.0);
    for (float i = 0.0; i < n; i += 1.0) { swim(i, 15.0, 0.1 * grid.y, 0.81 * ground); draw(3.3, 1.12, false, BRIGHT[int(mod(floor(i / 3.0), 7.0))]); }
    for (float i = 0.0; i < floor(n * 0.1); i += 1.0) { swim(i + 100.0, 10.0, 0.18 * grid.y, 0.71 * ground); draw(7.2, 1.3, true, BRIGHT[int(mod(i * 2.0 + 1.0, 7.0))]); }
}
#else
// ---- the deep
// Jellyfish: six kinds. Each pushes, then glides. q counts from the middle of the bell's lower edge, down is more; p is how far it is in its push
float squeeze(float p) { return p < 0.28 ? smoothstep(0.0, 0.28, p) : 1.0 - smoothstep(0.28, 1.0, p); }
void strand(vec2 q, float x0, float len, float amp, float wide, float lit, float seed, vec3 of) {
    if (q.y < 0.0 || q.y >= len) return;
    float k = q.y / len, x = floor(x0 * (1.0 - 0.18 * k) + wave(150.0, seed - q.y * 0.19) * amp * sqrt(k) + 0.5);
    if (abs(q.x - x) <= wide) { float l = lit * (1.0 - 0.72 * k); if (l > v) put(l, of); }
}
void frill(vec2 q, float x0, float len, float amp, float lit, float seed, vec3 of) {
    if (q.y < 0.0 || q.y >= len) return;
    float k = q.y / len, x = x0 * (1.0 - 0.3 * k) + wave(120.0, seed - q.y * 0.13) * amp * k, w = (0.9 + 1.5 * abs(sin(q.y * 0.42 + seed))) * (1.0 - 0.6 * k), e = abs(q.x - floor(x + 0.5));
    if (e <= w) put(lit * (e > w - 1.0 ? 1.0 : 0.62) * (1.0 - 0.6 * k), of);
}
void dome(vec2 q, float a, float b, float lit, vec3 of, out float u, out float h) {       // see-through, brighter at the edge, with a gleam
    float up = -q.y, w = a * sqrt(max(0.0, 1.0 - up * up / (b * b))); u = 9.0; h = up / b;
    if (up < 0.0 || up >= b || abs(q.x) > w) return;
    u = q.x / max(w, 1.0);
    bool edge = w - abs(q.x) < 1.0 || b * sqrt(max(0.0, 1.0 - q.x * q.x / (a * a))) - up < 1.3;
    put(edge ? 1.3 * lit : lit * (0.34 + 0.3 * h + 0.1 * u * u), of);
    if (!edge && length(vec2(q.x / a + 0.42, (h - 0.55) * 0.9)) < 0.13) put(1.5 * lit, mix(of, vec3(1.0), 0.5));
}
void medusa(float kind, vec2 q, float R, float seed, float p) {
    float s = squeeze(p), a = R * (1.0 - 0.2 * s), u, h; vec3 A, B;
    if (kind < 1.5) {                       // moon jelly: a wide saucer with four rings
        A = vec3(0.62, 0.76, 1.0); B = vec3(1.0, 0.58, 0.80);
        a *= 1.25; float b = R * (0.66 + 0.2 * s);
        for (float j = -1.5; j < 2.0; j += 1.0) frill(q, j * a * 0.2, R * 1.05, 2.5, 0.8, seed + j, mix(A, B, 0.35));
        for (float j = -9.0; j <= 9.0; j += 1.0) strand(q, j * a * 0.108, 5.0 + mod(j, 2.0) * 2.0, 1.2, 0.0, 0.8, seed + j * 0.3, A);
        dome(q, a, b, 1.0, A, u, h);
        if (u < 2.0) for (float j = -1.5; j < 2.0; j += 1.0) {
            vec2 o = (q - vec2(j * a * 0.36, -b * (0.43 - 0.05 * j * j))) / vec2(a * 0.15, b * 0.2); float d = length(o);
            if (d < 1.0 && d > 0.35 && !(o.y > 0.3 && abs(o.x) < 0.45)) put(1.15, B);
        }
    } else if (kind < 2.5) {                // sea nettle: stripes, ruffled arms, long threads
        A = vec3(1.0, 0.70, 0.30); B = vec3(0.86, 0.30, 0.20); float b = R * (0.86 + 0.24 * s);
        for (float j = -3.0; j <= 3.0; j += 1.0) strand(q, j * a * 0.3, R * (3.5 - 0.2 * abs(j)), 5.0, 0.0, 0.8, seed + j * 0.7, B);
        for (float j = -1.0; j <= 1.0; j += 1.0) frill(q, j * a * 0.25, R * (2.5 - 0.4 * abs(j)), 5.0, 1.15, seed + j, vec3(1.0, 0.90, 0.76));
        dome(q, a, b, 1.05, A, u, h);
        if (u < 2.0 && h < 0.82 && abs(fract(u * 2.5 + 0.5) - 0.5) < 0.13) put(0.75, B);
        if (q.y == 0.0 && abs(q.x) <= a) put(mod(q.x, 3.0) == 0.0 ? 0.4 : 1.1, A);
    } else if (kind < 3.5) {                // lion's mane: a shaggy beard
        A = vec3(0.98, 0.48, 0.26); B = vec3(0.90, 0.30, 0.30); float b = R * (0.62 + 0.2 * s); a *= 1.15;
        for (float j = -9.0; j <= 9.0; j += 1.0) strand(q, j * a * 0.1, R * (1.3 + 2.1 * hash(j + 20.0, seed * 7.0)), 4.0, 0.0, 0.62 + 0.35 * hash(j, seed * 3.0), seed + j * 0.55, mix(B, vec3(1.0, 0.74, 0.40), hash(j + 9.0, seed * 5.0)));
        for (float j = -1.0; j <= 1.0; j += 1.0) frill(q, j * a * 0.3, R * 1.5, 3.0, 1.0, seed + j, vec3(1.0, 0.72, 0.48));
        dome(q, a, b, 1.0, A, u, h);
        if (u < 2.0 && length(vec2(u, h * 1.1)) < 0.5) put(0.95, B);
        if (q.y >= 0.0 && q.y < 3.0 && abs(q.x) < a && q.y < 2.6 * abs(sin(q.x / a * 4.0 * 3.14159))) put(1.05, A);
    } else if (kind < 4.5) {                // crown jelly: red, lights running round, and one very long thread
        A = vec3(0.92, 0.22, 0.26); B = vec3(0.36, 0.80, 1.0); float b = R * (0.66 + 0.2 * s);
        for (float j = -6.0; j <= 6.0; j += 1.0) strand(q, j * a * 0.17, R * 0.95, 2.5, 0.0, 0.9, seed + j * 0.5, A);
        strand(q, a * 0.4, R * 4.2, 8.0, 0.0, 1.3, seed, vec3(1.0, 0.52, 0.46));
        dome(q, a, b, 0.95, A, u, h);
        if (u < 2.0 && abs(h - 0.42) < 0.5 / b + 0.02) put(0.12, A);         // the groove round it
        float j = floor(q.x / 3.0 + 0.5), l = 0.5 + 0.5 * wave(330.0, j * 0.9 + seed);
        if (q.y >= 0.0 && q.y < 2.0 && abs(q.x) <= a && mod(q.x + 300.0, 3.0) < 1.5) put(0.5 + 1.4 * l * l * l, mix(A, B, l));
    } else if (kind < 5.5) {                // fried egg jelly: a white brim, a yolk, and button tips
        A = vec3(0.98, 0.92, 0.80); B = vec3(1.0, 0.66, 0.18); float b = R * (0.34 + 0.16 * s); a *= 1.3;
        for (float j = -6.0; j <= 6.0; j += 1.0) {
            float len = floor(R * (0.7 + 0.55 * hash(j + 11.0, seed * 9.0)));
            strand(q, j * a * 0.13, len, 1.6, 0.0, 1.0, seed + j * 0.4, A);
            vec2 o = q - vec2(floor(j * a * 0.13 * 0.82 + wave(150.0, seed + j * 0.4 - len * 0.19) * 1.6 + 0.5), len);
            if (abs(o.x) + abs(o.y) <= 1.0) put(1.3, mod(j, 2.0) == 0.0 ? vec3(0.66, 0.46, 1.0) : vec3(0.36, 0.66, 1.0));
        }
        dome(q, a, b, 0.95, A, u, h);
        vec2 o = (q + vec2(0.0, b * 0.75)) / vec2(a * 0.44, R * 0.42);
        if (length(o) < 1.0 && o.y < 0.35) put(length(o + vec2(0.35, 0.4)) < 0.25 ? 1.75 : 1.0 + 0.25 * -o.y, B);
    } else {                                // lantern: a tall bell with a heart of light, and little ones round it
        A = vec3(0.74, 0.50, 1.0); B = vec3(1.0, 0.56, 0.84); float b = R * (1.12 + 0.25 * s); a *= 0.88;
        for (float j = -3.0; j <= 3.0; j += 1.0) strand(q, j * a * 0.3, R * (1.9 - 0.15 * abs(j)), 3.0, 0.0, 0.95, seed + j * 0.6, A);
        for (float j = -0.5; j < 1.0; j += 1.0) frill(q, j * a * 0.45, R * 1.5, 3.0, 0.95, seed + j, B);
        dome(q, a, b, 1.0, A, u, h);
        float g = length((q + vec2(0.0, b * 0.42)) / vec2(a, b) * 2.1);
        if (u < 2.0 && g < 1.0) { float l = (1.0 - g) * (0.9 + 0.7 * s); v = max(v, min(1.9, v + 1.5 * l)); ink = mix(ink, vec3(1.0, 0.80, 0.62), min(1.0, 1.6 * l)); }
        for (float j = 0.0; j < 3.0; j += 1.0) {        // the little ones
            float t = TAU * (j / 3.0) + seed, z = squeeze(fract(p * 2.0 + j * 0.37)); vec2 o = q - floor(vec2(cos(t) * R * 2.0 + wave(40.0, t) * 4.0, sin(t) * R * 1.1 + wave(61.0, t * 2.0) * 5.0 + R * 0.5 - z * 1.5));
            if (o.y <= 0.0 && o.y > -3.0 && abs(o.x) <= (o.y == -2.0 ? 1.0 : 2.0 - z)) put(o.y == -2.0 ? 1.3 : 0.8, B);
            if (o.y > 0.0 && o.y < 4.0 && abs(o.x) == 1.0) put(0.6 - 0.12 * o.y, A);
        }
    }
}
void jelly(float i, float n) {
    float kind = mod(i * 2.0 + floor(mod(i, 6.0) / 3.0), 6.0) + 1.0; vec4 h = four(i, 4.0, 0.0);      // all six of them, before one comes twice
    bool tall = grid.y > 1.05 * grid.x;
    float R = unit * (0.07 + 0.026 * h.x) * (1.0 + 0.16 * thump) * (kind == 6.0 ? 0.85 : 1.0), p = fract(time / LAP * (150.0 + floor(50.0 * h.y)) + h.z);
    vec2 m = vec2(grid.x * (0.13 + 0.92 * i / n) + wave(31.0, i) * 6.0, grid.y * (tall ? 0.06 + 0.11 * mod(i * 2.0 + 2.0, 5.0) : 0.2 + 0.2 * mod(i, 2.0)) + wave(47.0, i * 2.0) * 0.07 * unit);
    m.y -= 4.0 * (p < 0.5 ? smoothstep(0.05, 0.5, p) : 1.0 - smoothstep(0.5, 1.05, p));        // each push lifts it
    vec2 q = c - floor(m);
    if (abs(q.x) < R * 2.6 + 6.0 && q.y > -R * 1.6 && q.y < R * 4.4) medusa(kind, q, R, 1.0 + i * 1.7, p);
}
void vent(float f, float tall) {
    float x = spot(f), low = floor(ground + 0.06 * unit), up = low - c.y;
    if (abs(c.x - x) > 14.0 || up < 0.0) return;
    float was = v;
    if (up > 0.0 && up <= tall) box(x - 3.0 + up * 0.08, c.y, 6.0 - up * 0.16, 1.0, 0.24 + 0.12 * hash(up, 3.0));
    made(was, vec3(0.72, 0.52, 0.44)); was = v;
    box(x - 1.0, low - tall, 3.0, 1.0, 1.7); made(was, vec3(1.0, 0.58, 0.22)); was = v;
    float rise = up - tall, k = 0.4 * unit;
    if (rise >= 0.0 && rise <= k) for (float i = 0.0; i < 34.0; i += 1.0) {       // smoke
        float u = fract(time * 85.0 / LAP + i / 34.0);
        if (rise == floor(u * k) && c.x == floor(x + sin(u * 9.0 + i) * u * 7.0 + u * 5.0)) v = max(v, 0.6 * (1.0 - u));
    }
    made(was, vec3(0.64, 0.66, 0.78));
    float warm = halo(vec2(x, low - tall), 7.0); v = min(2.0, v + 0.5 * warm); ink = mix(ink, vec3(1.0, 0.50, 0.20), min(1.0, 1.5 * warm));
}
void worms(float f) {
    float x = spot(f), up = floor(ground + 0.06 * unit) - c.y;
    if (up < -1.0 || up > 17.0 || abs(c.x - x) > 13.0) return;
    for (float i = 0.0; i < 7.0; i += 1.0) {
        float high = floor(8.0 + 7.0 * hash(i, f * 90.0)), at = x + i * 3.0 - 9.0;
        if (up >= 0.0 && up < high && c.x == floor(at + wave(83.0, up * 0.2 + i))) { v = 0.45; ink = vec3(0.90, 0.86, 0.78); }
        if (abs(c.x - floor(at + wave(83.0, high * 0.2 + i))) + abs(up - high) <= 1.0) ink = vec3(1.0, 0.30, 0.28), v = 1.2 + 0.7 * wave(94.0, i + f * 9.0);
    }
}
// The gulper eel, which really lives down there: nearly all mouth, then a whip of a tail with a light at its tip. Out at one side, back in from there
void gulper() {
    const float L = 74.0; const vec3 SKIN = vec3(0.56, 0.46, 0.84);
    float span = grid.x + 2.0 * L + 30.0, n = time / LAP * floor(LAP * 5.5 / span + 0.5) * 2.0 + 0.42, way = mod(floor(n), 2.0) < 0.5 ? 1.0 : -1.0;
    float s = ((way > 0.0 ? fract(n) * span - 15.0 : grid.x + 15.0 - fract(n) * span) - c.x) * way, y = c.y - ground + unit * (0.1 - 0.03 * wave(23.0, 0.0));       // from its nose, and from its middle
    if (s < 0.0 || s > L + 8.0 || abs(y) > 24.0) return;
    float k = min(s / L, 1.0), d = y - 0.8 * sin(s * 0.13 - TAU * fract(time / LAP * 393.0)) * (1.0 + 6.0 * k);
    if (s < 21.0) {
        float g = 1.0 - s / 21.0, upper = -3.0 - 1.5 * g, lower = 2.5 + (2.0 + 11.0 * smoothstep(-0.5, 0.5, wave(66.0, 0.0))) * sin(min(1.0, s / 20.0) * 0.5 * TAU);
        if (y >= upper && y <= lower) {
            bool lip = y > lower - 1.2 || y < upper + 1.2;
            put(lip ? 1.1 : y < -0.5 ? 0.75 : 0.2 + 0.16 * step(0.5, sin(s * 1.3)), y > 0.0 && !lip ? vec3(0.96, 0.44, 0.52) : SKIN);
        }
        if (floor(s) == 3.0 && floor(y) == floor(upper) + 2.0) put(1.9, vec3(0.7, 1.0, 0.9));
    } else if (s < L) {
        float thick = 3.3 * pow(1.0 - (s - 20.0) / (L - 20.0), 1.4) + 0.5;
        if (abs(d) <= thick) put(0.85 - 0.2 * k + (d < 0.6 - thick ? 0.3 : 0.0), SKIN);
    }
    float l = 1.0 - min(length(vec2(s - L + 2.0, d)) / 7.0, 1.0); l *= l * (0.75 + 0.25 * wave(300.0, 0.0));
    v = min(2.0, v + 1.1 * l); ink = mix(ink, vec3(1.0, 0.46, 0.66), min(1.0, l * 2.0));
}
void floor_() {
    vent(0.2, 17.0); vent(0.27, 11.0); vent(0.71, 20.0);
    worms(0.1); worms(0.42); worms(0.5); worms(0.86);
}
void scene() {
    v = 0.02; ink = vec3(0.28, 0.44, 0.80);
    // specks drifting down, one in each square of twenty dots
    float col = floor(c.x / 20.0), y = c.y - floor(time * 320.0 * (2.0 + floor(3.0 * hash(col, 90.0))) / LAP);
    vec4 h = four(col, mod(floor(y / 20.0), 16.0), 91.0);
    if (mod(y, 20.0) == floor(h.y * 20.0) && mod(c.x, 20.0) == floor(3.5 + 13.0 * h.x + 3.0 * wave(42.0, h.z * TAU))) { v = 0.35; ink = vec3(0.62, 0.80, 0.96); }
    float n = max(4.0, floor(grid.x / 50.0 + 0.5));
    for (float i = 0.0; i < n; i += 1.0) jelly(i, n);
    float sand = floor(ground + unit * (0.06 - 0.1 * noise(vec2(c.x * 0.04, 8.0), 4096.0) - 0.06 * noise(vec2(c.x * 0.13, 2.0), 4096.0)));
    if (c.y >= sand) ink = vec3(0.50, 0.54, 0.76), v = c.y < sand + 1.0 ? 0.4 : 0.1 + 0.1 * hash(c.x, c.y);
    float beds = max(1.0, floor(grid.x / 200.0 + 0.4)), mine; stretch = grid.x / beds; mine = floor(c.x / stretch);
    if (beds > 1.0) { bed = mine + (fract(c.x / stretch) < 0.5 ? -1.0 : 1.0); if (bed >= 0.0 && bed < beds) floor_(); }
    bed = mine; floor_();
    gulper();
    for (float i = 0.0; i < max(2.0, floor(grid.x / 66.0)); i += 1.0) {       // anglerfish
        swim(i + 200.0, 7.0, 0.56 * grid.y, 0.95 * ground); draw(7.0, 0.5, false, mod(i, 2.0) < 1.0 ? vec3(0.44, 0.62, 0.72) : vec3(0.66, 0.50, 0.62));
        vec2 lamp = fish + vec2(facing * 10.85, -4.3);
        if (abs(c.x - lamp.x) > 12.0 || abs(c.y - lamp.y) > 9.0) continue;
        float was = v, near = halo(lamp, 7.0); line(fish + vec2(facing * 3.5, -2.8), lamp, 0.4); made(was, vec3(0.60, 0.66, 0.74));
        v = min(2.0, v + 0.45 * near); ink = mix(ink, vec3(0.50, 1.0, 0.86), min(1.0, 1.4 * near));
        if (length(c - floor(lamp)) <= 1.5 + thump) v = 1.9;
    }
}
#endif

void main() {
    c = floor(qt_TexCoord0 * grid);
    unit = min(grid.y, 0.8 * grid.x);
    ground = floor(grid.y - 0.16 * min(grid.y, 1.25 * unit));
    scene();
    // from the drawing's numbers to what dots.frag makes the same colours of
    v = v < 0.3 ? 1.25 * max(v - 0.03, 0.0) : v < 1.0 ? 0.3375 + 0.3425 * (v - 0.3) / 0.7 : min(0.68 + 0.31 * (v - 1.0), 0.985);
    v = -log(1.0 - max(v, 0.0)) / 2.6;
    fragColor = vec4(mix(v, texture(prev, qt_TexCoord0).r, keep), packed_(ink), 1.0);
}
