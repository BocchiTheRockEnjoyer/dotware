#version 440
// build: see SHADERS.md (integer hashing, which GLSL 100 es lacks)
// Train window: a seat by the window, things on the table, and a long ride through the countryside, villages and highlands that
// comes round to where it began. A scene like houses.frag ("Scenes" in SHADERS.md): 0 unlit, 1 the accent, 2 nearly white, and later
// things are painted over earlier ones.
// Everything outside keeps its place in the land. "way" is how far the train has come: a layer that passes at speed v has moved v * way
// dots, and whatever it's made of comes round a whole number of times in LONG, so the ride can start over without a jump (fit, ripple,
// grain and cells see to that). What moves by itself does the same with "time" and LAP.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 grid;      // dots across and down
    float time;     // seconds, already multiplied by the speed
    float keep;     // how much of the last frame is left (smooths the movement)
    float thump;    // the bass as heard, 0..1 (0 when not listening)
    float sunUp;    // the sun's height in degrees, below 0 at night
    float sunTurn;  // how far round it is: 0 at its highest, -0.5 and 0.5 about where it rises and sets, -1 and 1 at midnight
    float way;      // how far the train has come, 0..LONG
    float season;   // 0 spring, 1 summer, 2 autumn, 3 winter
    float outdoors; // 0 clear, 1 cloudy, 2 rain, 3 storm, 4 snow, 5 fog
    float falling;  // how heavy the rain or snow is, 0..1
    float animals;  // 1: sheep and birds
    float things;   // what's on the table, one bit each, in the order of WIDE
    float light;    // 0 dark mode, 1 light mode
};
layout(binding = 1) uniform sampler2D prev;

const float LAP = 655.36, LONG = 4800.0, PLACES = 1920.0, TAU = 6.2831853, PI = 3.1415927;
// mug, teapot, books, laptop, plant, headphones, cat, lamp, scone, phone, bottle
const float WIDE[11] = float[11](27.0, 40.0, 40.0, 50.0, 42.0, 36.0, 56.0, 36.0, 48.0, 20.0, 16.0);

// ---- chance, always the same for the same place
float h(float x, float y) {
    uint n = uint(int(floor(x))) * 374761393u + uint(int(floor(y))) * 668265263u;
    n = (n ^ (n >> 13u)) * 1274126177u;
    return float((n ^ (n >> 16u)) >> 8u) / 16777216.0;
}
float noise(float x, float y, float round_) {        // goes round after so many steps across
    float a = floor(x), b = floor(y), u = x - a, w = y - b, c = mod(a + 1.0, round_);
    a = mod(a, round_); u = u * u * (3.0 - 2.0 * u); w = w * w * (3.0 - 2.0 * w);
    return mix(mix(h(a, b), h(c, b), u), mix(h(a, b + 1.0), h(c, b + 1.0), u), w);
}
float near(float x) { return floor(x + 0.5); }
// the same along a layer that passes at speed v
float grain(float X, float often, float v, float y) { float n = near(often * v * LONG); return noise(X * n / (v * LONG), y, n); }
float ripple(float X, float often, float v) { return sin(TAU * near(often * v * LONG / TAU) * X / (v * LONG)); }
// and with time
float turned(float often) { return time * near(often * LAP) / LAP; }        // so many a second
float swing(float quick, float from) { return sin(TAU * turned(quick / TAU) + from); }
float up1(float x) { return clamp(x, 0.0, 1.0); }

// ---- painting
float v;            // the dot being painted
vec2 at;            // where it is: in the window, or on the screen
void box(float x, float y, float w, float t, float lit) { if (at.x >= floor(x) && at.x < floor(x + w) && at.y >= floor(y) && at.y < floor(y + t)) v = lit; }
bool on(float x, float y) { return at.x == floor(x) && at.y == floor(y); }
void dot_(float x, float y, float lit) { if (on(x, y)) v = lit; }
void spark(float x, float y, float lit) { if (on(x, y)) v = max(v, lit); }
bool oval(float x, float y, float a, float b) { vec2 d = (at - vec2(x, y)) / vec2(a, b); return dot(d, d) <= 1.0; }
bool line(vec2 a, vec2 b, float thick) {             // a dot wide, or more dots across
    vec2 d = b - a;
    if (abs(d.y) >= abs(d.x)) {
        float k = d.y == 0.0 ? 0.0 : (at.y + 0.5 - a.y) / d.y, x = floor(a.x + d.x * clamp(k, 0.0, 1.0));
        return at.y >= floor(min(a.y, b.y)) && at.y <= floor(max(a.y, b.y)) && at.x >= x && at.x < x + thick;
    }
    float k = (at.x + 0.5 - a.x) / d.x, y = floor(a.y + d.y * clamp(k, 0.0, 1.0));
    return at.x >= floor(min(a.x, b.x)) && at.x < floor(max(a.x, b.x)) + max(thick, 1.0) && at.y == y;
}

// ---- the land
float W, H;         // the window, in dots
float air, lamps;   // how light it is out there; how bright a lit window is in that
int s;              // the season
bool grey;          // no sun or moon
vec3 land(float X) {        // how much of each there is here: countryside, villages, highlands
    float c = mod(X / PLACES * 3.0, 3.0); vec3 q = abs(vec3(c) - vec3(0.5, 1.5, 2.5));
    q = clamp((0.8 - min(q, 3.0 - q)) / 0.6, 0.0, 1.0); q = q * q * (3.0 - 2.0 * q);
    return q / (q.x + q.y + q.z);
}
vec3 landAt(float X, float speed) { return land(2.0 * (X - W * 0.5) / speed + W * 0.5); }       // where something nearer or further goes by
float hill(float X) {
    float k = land(X).z;
    return H * (0.34 + 0.17 * ripple(X, 0.021, 2.0) * (1.0 - 0.35 * k) + 0.14 * grain(X, 0.035, 2.0, 3.0) - 0.1 * k - 0.05 * k * abs(ripple(X, 0.047, 2.0)));
}
float speedAt(float k) { return near((7.0 + max(0.0, k - 0.6) * 62.0) * 16.0) / 16.0; }        // how fast the ground passes, further down faster
float among(float x, float n) { return x - n * floor(x / n); }
float tri(float a) { return 1.0 - abs(mod(a, 2.0) - 1.0); }

// a castle on a crag that grows out of the hill: the same light and haze as the land round it, and pines and mist in front of its foot
float sky, stone;
void tower(float i, float j, float x, float w, float t) {        // from x, w wide and t high, lit from the right
    float u = i - x;
    if (u < 0.0 || u >= w || j < 0.0 || j >= t || (j >= t - 1.0 && mod(u, 2.0) > 0.5)) return;
    float lit = u < w * 0.3 ? 0.09 : u >= w - 2.0 ? 0.42 : 0.19;
    v = mix(lit * stone + (j == t - 2.0 ? 0.08 : 0.0) + (h(u + x, j) > 0.86 ? 0.06 : 0.0), sky, 0.14);
}
void roof(float i, float j, float x, float w, float t, float tall) {
    float k = (j - t) / tall, u = i - x - w * 0.5 + 0.5;
    if (k >= 0.0 && k < 1.0 && abs(u) <= (w * 0.5 + 0.6) * (1.0 - k)) v = mix(s == 3 ? 0.85 : u > 0.5 ? 0.42 : 0.14, sky, 0.15);
}
void castle(float X, float line_) {
    float z = at.y - line_;
    if (land(X).z < 0.02 || z > 14.0) return;
    for (float u = floor((X - 50.0) / 96.0) - 1.0; u <= floor((X + 16.0) / 96.0); u += 1.0) {
        float who = among(u, 100.0), P = u * 96.0 + h(who, 21.0) * 48.0, q0 = h(who, 22.0); vec3 K = land(P);
        if (mod(who, 3.0) != 1.0 || q0 < K.y * 0.95 || q0 >= K.y * 0.95 + K.z * 0.9) continue;
        float i = at.x - near(P - way * 2.0), flat_ = near(min(hill(P + 2.0), min(hill(P + 15.0), hill(P + 28.0)))) - 2.0;
        if (i < -16.0 || i > 46.0 || flat_ < 24.0) continue;
        float off = max(0.0, max(-1.0 - i, i - 31.0)), top = flat_ + off * (0.7 + 0.05 * off) + floor(3.0 * h(floor(i * 0.5), who)) * min(1.0, off * 0.5) - (abs(i - 15.0) > 2.0 ? floor(2.9 * h(floor(i / 3.0), who + 1.0)) : 0.0), j = flat_ - 1.0 - at.y;
        sky = v; stone = s == 3 ? 1.25 : 1.0;
        if (at.y >= top) {                           // the crag, which fades into the hill
            if (z > 0.0 && h(i + 20.0, at.y - flat_) < z / 13.0) continue;
            float crack = sin(i * 0.9 + 2.5 * sin(at.y * 0.55 + who) + (at.y - flat_) * 0.7);
            v = at.y < top + 1.0 ? (s == 3 ? 0.8 : 0.34) : crack > 0.45 ? (s == 3 ? 0.5 : 0.33) : crack < -0.5 ? 0.12 : s == 3 ? 0.34 : 0.21;
            if (i >= 13.0 && i < 17.0 + 0.5 * (at.y - flat_) && abs(i - 15.0 - 3.0 * sin((at.y - flat_) * 0.5)) < 1.0) v = s == 3 ? 0.7 : 0.45;      // the way up
            continue;
        }
        if (z >= 0.0) continue;
        tower(i, j, 11.0, 9.0, 13.0); tower(i, j, 17.0, 4.0, 16.0); roof(i, j, 17.0, 4.0, 16.0, 4.0);
        tower(i, j, 4.0, 23.0, 6.0); tower(i, j, 0.0, 6.0, 10.0); tower(i, j, 25.0, 6.0, 8.0); roof(i, j, 25.0, 6.0, 8.0, 5.0);
        if (j >= 0.0 && j < 4.0 && abs(i - 15.0) < (j < 3.0 ? 2.0 : 1.0)) v = lamps > 0.4 ? 0.9 * lamps : 0.06;
        float lit = max(0.07, 1.5 * lamps);
        box(at.x - i + 14.0, flat_ - 10.0, 1.0, 2.0, lit); box(at.x - i + 18.0, flat_ - 14.0, 1.0, 2.0, lit); box(at.x - i + 2.0, flat_ - 8.0, 1.0, 2.0, lit); box(at.x - i + 28.0, flat_ - 6.0, 1.0, 2.0, lit);
        if (i == 2.0 && j >= 10.0 && j < 15.0) v = 0.3;
        if (i > 2.0 && i < 6.0 && abs(j - 13.5 - 0.5 * swing(3.0, i)) < 1.0) v = 0.8;
    }
}

// what's further than the fields: folds in the hills, mist, birds, pines, hedges, sheep, and wind turbines or a village
void sights(float line_, float field) {
    float X = at.x + way * 2.0, z = at.y - line_, lit = 1.5 * lamps, wall = s == 3 ? 0.3 : 0.42;
    castle(X, line_);
    vec3 K = land(X);
    if (K.z >= 0.04) {
        if (at.y >= floor(line_)) {
            if (grain(X + z * 0.4, 0.05, 2.0, z * 0.05 + 7.0) > 1.0 - 0.42 * K.z) v *= 0.62; else if (z < 2.0) v = s == 3 ? 0.75 : 0.42;
        }
        float q = (z + H * 0.035) / (H * 0.04);
        if (z < 2.0 && q > -3.0) v = mix(v, 0.5, 0.75 * exp(-q * q) * K.z * up1(grain(at.x + way * 1.6, 0.022, 1.6, 4.0) * 2.2 - 0.55));
        q = (at.y - field + H * 0.03) / (H * 0.035);
        if (q > -3.0) v = mix(v, 0.46, 0.8 * exp(-q * q) * K.z * up1(grain(at.x + way * 4.4, 0.018, 4.4, 9.0) * 2.4 - 0.7));
    }
    if (animals > 0.5 && !grey && at.y < H * 0.16 + 6.0 && at.y > H * 0.16 - 7.0) {
        float n = near(1.35 * LONG / (W * 1.9)), wide = 1.35 * LONG / n, D = at.x + way * 1.35;
        for (float u = floor((D - wide * 0.5 - 24.0) / wide); u <= floor((D + 2.0) / wide); u += 1.0) {
            float who = among(u, n), x = u * wide + h(who, 61.0) * wide * 0.5 - way * 1.35;
            for (float i = 0.0; i < 5.0; i += 1.0) {
                float a = near(x + i * 5.0), b = near(H * 0.16 + sin(i * 2.0 + who) * 4.0), f = swing(5.0, i) > 0.0 ? 1.0 : 0.0;
                dot_(a, b, 0.9); dot_(a - 1.0, b - f, 0.7); dot_(a + 1.0, b - f, 0.7);
            }
        }
    }
    if (z > -26.0 && z < 12.0) for (float u = floor((X - 5.0) / 4.0); u <= floor((X + 3.0) / 4.0); u += 1.0) {
        float who = among(u, LONG * 0.5), P = u * 4.0 + h(who, 31.0) * 2.0; K = land(P);
        if (grain(P, 0.02, 2.0, 5.0) < 0.42 + 0.2 * K.y || h(who, 34.0) > K.x + 0.35 * K.y + 0.75 * K.z) continue;
        float tall = 4.0 + floor(5.0 * h(who, 32.0)), j = at.y - near(hill(P) + 1.0 - tall), i = at.x - near(P - way * 2.0), k = floor(j * 0.42);
        if (j >= 0.0 && j < tall && abs(i) <= k) v = s == 3 ? (j < 2.0 || abs(i) > j * 0.42 - 1.0 ? 0.8 : 0.14) : s == 2 && h(who, 33.0) > 0.5 ? 0.6 : i > 0.0 ? 0.17 : 0.07;
    }
    K = land(X);
    if (K.x > 0.0 && at.y >= floor(line_) + 3.0) {
        float k = z / H, a = sin(k * 46.0 + TAU * 147.0 * X / 9600.0), b = sin(TAU * 199.0 * X / 9600.0 + k * 30.0 + floor(k * 7.3) * 2.0);
        if (h(among(floor(X * 0.25), 2400.0), floor(k * 46.0 / PI)) <= K.x * 1.15 && (abs(a) < 0.13 || (abs(b) < 0.07 && mod(floor(k * 7.3), 2.0) == 0.0)))
            v = s == 3 ? 0.2 : h(among(floor(X), 9600.0), at.y) > 0.35 ? 0.05 : 0.16;
    }
    if (animals > 0.5 && z > -H * 0.1 && z < H * 0.3) {
        float n = near(9600.0 / 46.0), wide = 9600.0 / n;
        for (float u = floor((X - 24.0 - wide * 0.5) / wide); u <= floor((X + 1.0) / wide); u += 1.0) {
            float who = among(u, n), P = u * wide + h(who, 41.0) * wide * 0.5; K = land(P);
            if (h(who, 44.0) > K.x * 0.9 + K.z * 0.3) continue;
            float y0 = hill(P) + 0.09 * H;
            for (float q = 0.0; q < 4.0; q += 1.0) {
                float a = near(P - way * 2.0 + q * 6.0 + 3.0 * h(who, q)), y = near(y0 + mod(q, 2.0) * 4.0 + 2.0 * h(q, who));
                box(a, y, 3.0, 2.0, s == 3 ? 0.95 : 1.15); dot_(a + (h(who, q + 5.0) > 0.5 ? 3.0 : -1.0), y, 0.05);
            }
        }
    }
    if (z > -H * 0.24 - 26.0 && z < H * 0.24 + 18.0) for (float u = floor((X + 9.0) / 96.0) - 1.0; u <= floor((X + 9.0) / 96.0); u += 1.0) {
        float who = among(u, 100.0), P = u * 96.0 + h(who, 21.0) * 48.0, q0 = h(who, 22.0), x = near(P - way * 2.0), i = at.x - x; K = land(P);
        if (q0 < K.y * 0.95) {                                                                      // a village, with its church
            for (float q = max(0.0, floor((i + 1.0) / 7.0) - 1.0); q <= min(7.0, floor((i + 1.0) / 7.0)); q += 1.0) {
                float o = q * 7.0 + 3.0 * h(who, q), y = near(hill(P + o) + 10.0 + 7.0 * h(q, who)); o = near(x + o);
                if (q == 4.0) {
                    box(o, y - 12.0, 4.0, 12.0, wall); float j = y - 13.0 - at.y; if (j >= 0.0 && j < 6.0) box(near(o + j * 0.4), at.y, near(4.0 - j * 0.8), 1.0, 0.7);
                    box(o + 1.0, y - 9.0, 2.0, 2.0, lit);
                } else {
                    box(o, y - 4.0, 6.0, 4.0, wall); float j = y - 5.0 - at.y; if (j >= 0.0 && j < 3.0) box(o - 1.0 + j, at.y, 8.0 - 2.0 * j, 1.0, s == 3 ? 0.9 : 0.2);
                    box(o + 1.0, y - 3.0, 1.0, 2.0, lit); box(o + 4.0, y - 3.0, 1.0, 2.0, h(q, who + floor(turned(0.15))) > 0.4 ? lit : 0.1);
                }
            }
        } else if (q0 >= K.y * 0.95 + K.z * (mod(who, 3.0) == 1.0 ? 0.9 : 0.0) && h(who, 23.0) < K.x * 0.3) {                                                      // wind turbines
            for (float q = 0.0; q < 3.0; q += 1.0) {
                float o = near(x + q * 17.0), y = near(hill(P + q * 17.0) + 2.0), l = 17.0 - q * 2.0;
                if (abs(at.x - o) > 9.0 || at.y > y || at.y < y - l - 9.0) continue;
                box(o, y - l, 1.0, l + 1.0, s == 3 ? 0.12 : 0.75);
                for (float b = 0.0; b < 3.0; b += 1.0) {
                    float a = TAU * turned((1.1 + 0.1 * q) / TAU) + q + b * TAU / 3.0;
                    if (line(vec2(o + 0.5, y - l + 0.5), vec2(o + 0.5, y - l + 0.5) + 8.0 * vec2(cos(a), sin(a)), 1.0)) v = s == 3 ? 0.1 : 0.95;
                }
                dot_(o, y - l, swing(2.0, q) > 0.6 ? 1.8 : 0.9);
            }
        }
    }
}

// ---- trees, "at" counting from the foot of the trunk (up is minus)
float leaf(float q) { return s == 0 ? 0.7 + (q > 0.55 ? 0.75 : 0.0) : s == 1 ? 0.34 + 0.3 * q : 0.5 + 0.75 * q; }
void bare(float tall, float id, float levels) {      // branches that fork: down one path after another, leaving out what doesn't come near
    for (float path = 0.0; path < 16.0; path += 1.0) {
        vec2 p = vec2(0.0, -tall * 0.4); float a = -1.57, l = tall * 0.2, turns = path;
        for (float n = 5.0; n > 5.0 - levels; n -= 1.0) {
            vec2 q = p + l * vec2(cos(a), sin(a));
            if (line(p, q, n > 3.0 ? 2.0 : 1.0)) v = s == 3 ? 0.1 : 0.3;
            if (s == 3 && on(q.x, q.y - 1.0)) { v = 0.75; return; }
            if (length(at - q) > l * 1.95 + 2.0) { path += exp2(n - 1.0) - 1.0 - mod(path, exp2(n - 1.0)); break; }
            bool right = mod(floor(turns / exp2(n - 2.0)), 2.0) > 0.5;
            p = q; a += right ? 0.45 : -0.42 - 0.2 * h(n, id); l *= right ? 0.7 : 0.72;
        }
    }
}
void leafy(float tall, float id) {
    float R = tall * 0.2;
    if (at.x >= -1.0 && at.x < 2.0 && at.y >= -floor(tall * 0.5) && at.y < 0.0) v = 0.3;
    if (at.y < -tall * 0.3) bare(tall, id, s == 3 ? 5.0 : 2.0);
    if (s == 3) return;
    const vec3 PUFF[6] = vec3[6](vec3(0.0, -0.98, 0.7), vec3(0.17, -0.84, 0.9), vec3(-0.15, -0.82, 0.9), vec3(0.28, -0.58, 0.85), vec3(-0.27, -0.56, 0.85), vec3(0.0, -0.66, 1.1));
    for (int n = 0; n < 6; n++) {                    // the one in front first
        vec3 p = PUFF[n]; float r = R * p.z, j = at.y - floor(p.y * tall - r) - r;
        if (abs(j) > r) continue;
        float i = at.x - floor(p.x * tall - r * 1.15 + swing(1.1, floor(j) * 0.2) * 0.5) - r * 1.15;
        if (abs(i) > r * 1.15) continue;
        float q = h(i + id * 7.0, j + p.x * 50.0);
        if (length(vec2(i / 1.15, j)) / r < 0.72 + 0.4 * q && q > (s == 2 ? 0.36 : 0.2) + (j > r * 0.45 ? 0.25 : 0.0)) {
            v = leaf(q) * (0.5 + 0.75 * up1(-j / r * 0.7 + 0.35 - i / r * 0.25)); break;
        }
    }
}
void petals(float tall, float id) {                  // blossom and leaves in the wind
    if (s != 0 && s != 2) return;
    for (float i = 0.0; i < 10.0; i += 1.0) {
        float u = fract(turned(0.11) + h(i, id));
        spark((h(i, id + 1.0) - 0.5) * tall * 0.9 + sin(u * 9.0 + i) * 4.0 + u * 9.0, -tall * 0.6 * (1.0 - u), s == 0 ? 1.15 : 0.85);
    }
}
void pine(float tall, float id) {
    float y = at.y + 2.0 + tall, u = y / tall, w = (u * 0.8 + 0.05) * tall * 0.29, a = abs(at.x);
    if (y >= 0.0 && y < tall && a <= w) {
        float P = max(5.0, tall * 0.12), t = mod(y - a * 0.55 + tall, P) / P, A = a / w, k = t > 0.72 ? 1.0 : t > 0.45 ? 0.45 : 0.12;
        if (A <= 0.62 + 0.4 * t + (h(y, id + (at.x > 0.0 ? 1.0 : 0.0)) - 0.5) * 0.2)
            v = s == 3 && t > 0.7 ? 0.5 + 0.3 * h(at.x, y) : 0.3 * (0.5 + 0.9 * k) + (at.x > 0.0 ? 0.3 * k * (0.45 + 0.7 * A) : 0.0);
    }
    box(-1.0, -4.0, 3.0, 5.0, s == 3 ? 0.1 : 0.55);
}
void rock(float id, float big) {
    if (h(id, 1.0) < 0.3) return;
    float R = big * (0.6 + 0.9 * h(id, 2.0)), j = -at.y, i = at.x;
    if (j >= 0.0 && j <= floor(R * 0.8) && abs(i) / R + pow(j / (R * 0.85), 2.0) * (0.8 + 0.4 * h(id, 3.0)) < 1.0)
        v = (s == 3 && j > R * 0.45 ? 0.95 : i - j * 0.6 > R * 0.15 ? 0.2 : 0.5) + 0.08 * h(i + id, at.y);
}
void bush(float id, float big) {
    if (h(id, 1.0) < 0.35 || at.y > 0.0) return;
    float R = big * (0.7 + 0.6 * h(id, 2.0));
    for (int n = 0; n < 3; n++) {
        vec2 p = n == 0 ? vec2(-0.8, 0.7) : n == 1 ? vec2(0.0, 1.0) : vec2(0.85, 0.75);
        float r = R * p.y, i = floor(at.x - p.x * R + 0.5), j = at.y, q = h(i + id, j + p.x * 9.0);
        if (length(vec2(i, j)) < r * (0.8 + 0.3 * q))
            v = s == 3 ? (j < -r * 0.45 ? 0.9 : 0.24) : (0.3 + 0.25 * q + (j < -r * 0.5 ? 0.22 : 0.0)) * (s == 2 ? 1.35 : 1.0) + (s < 2 && q > 0.93 ? 1.0 : 0.0);
    }
}
void house(float kind, float id) {                   // from its bottom left corner, lit from the right like the trees
    float w = kind == 0.0 ? 26.0 : kind == 1.0 ? 34.0 : 18.0, t = kind == 0.0 ? 13.0 : kind == 1.0 ? 11.0 : 12.0, roof = s == 3 ? 0.9 : 0.15 + 0.07 * h(floor((at.x + mod(at.y, 2.0) * 2.0) * 0.25), at.y + id), lit = 1.4 * lamps, j, k;
    if (oval(w * 0.5 + 3.0, 1.0, w * 0.5 + 12.0, 3.0)) v = s == 3 ? 0.34 : 0.04;      // its shadow on the grass
    float wall = (s == 3 ? 0.3 : 0.26) + 0.16 * up1(at.x / w) + 0.05 * h(floor(at.x * 0.34) + id, at.y);
    box(0.0, -t, w, t, mod(at.y, 3.0) == 0.0 ? wall - 0.06 : wall); box(0.0, -t, w, 2.0, 0.12);
    j = -t - 1.0 - at.y; k = j * (kind == 1.0 ? 1.0 : w / 22.0);
    if (j >= 0.0 && j < 9.0) box(-3.0 + k, at.y, w + 6.0 - 2.0 * k, 1.0, j == 0.0 ? (s == 3 ? 0.9 : 0.4) : roof + (at.x > w + 1.0 - k ? 0.2 : 0.0));
    vec3 panes = kind == 0.0 ? vec3(4.0, 18.0, 18.0) : kind == 1.0 ? vec3(5.0, 13.0, 25.0) : vec3(3.0, 11.0, 11.0);
    float y = kind == 0.0 ? -10.0 : kind == 1.0 ? -8.0 : -9.0;
    if (kind == 2.0) {
        box(w, -24.0, 9.0, 24.0, at.x < w + 2.0 ? 0.16 : at.x > w + 6.0 ? 0.46 : 0.32 + 0.05 * h(at.x, at.y)); j = -24.0 - at.y; if (j >= 0.0 && j < 11.0) box(w + j * 0.4, at.y, 9.0 - j * 0.8, 1.0, s == 3 ? 0.9 : at.x > w + 4.0 ? 0.36 : 0.16);
        box(w + 4.0, -39.0, 1.0, 5.0, 0.7); box(w + 3.0, -37.0, 3.0, 1.0, 0.7); box(w + 3.0, -20.0, 3.0, 5.0, lit);
    }
    for (int n = 0; n < 3; n++) { box(panes[n], y, 4.0, 4.0, lit); box(panes[n] + 2.0, y, 1.0, 4.0, 0.3); }
    if (kind == 0.0) {
        box(11.0, -8.0, 5.0, 8.0, 0.15); box(20.0, -t - 12.0, 3.0, 8.0, at.x > 21.0 ? 0.45 : 0.25);
        k = (-t - 13.0 - at.y) / 13.0;
        if (k >= -0.08 && k < 1.0) for (float i = 0.0; i < 16.0; i += 1.0) { float u = fract(turned(0.25) + i / 16.0); spark(21.0 + u * 16.0 + sin(u * 8.0 + i) * 2.0, -t - 13.0 - u * 13.0, 0.55 * (1.0 - u)); }
    }
    if (kind == 1.0) { if (at.x >= w + 3.0 && at.x < w + 21.0 && mod(at.x - w - 3.0, 4.0) == 0.0) box(at.x, -5.0, 1.0, 5.0, 0.5); box(w + 3.0, -4.0, 18.0, 1.0, 0.45); }
    // shrubs by the walls and grass over their foot, and a path from the door
    for (float i = 0.0; i < 5.0; i += 1.0) {
        float R = 2.0 + 2.5 * h(id, i), X = i * (w + 10.0) * 0.25 - 4.0 + 3.0 * h(i, id), q = h(at.x + id, at.y + i);
        if (kind == 0.0 && abs(X - 13.5) < R + 3.0) continue;
        if (at.y <= 0.0 && length(vec2(at.x - floor(X), at.y * 1.2)) < R * (0.8 + 0.35 * q)) v = s == 3 ? (at.y < -R * 0.4 ? 0.85 : 0.25) : 0.2 + 0.28 * q + (at.x > X ? 0.1 : 0.0) + (s < 2 && q > 0.92 ? 0.9 : 0.0);
    }
    if (at.x >= -6.0 && at.x < w + 12.0 && at.y <= 0.0 && at.y > -1.0 - 2.0 * h(at.x + id, 3.0) && h(at.x, id) > 0.35) v = s == 3 ? 0.7 : 0.22 + 0.2 * h(at.x, id + 1.0);
    if (kind == 0.0 && at.y > 0.0 && at.y < 5.0 && abs(at.x - 13.5 + at.y) < 2.0 + at.y * 0.3) v = s == 3 ? 0.6 : 0.3;
}

// ---- rows of things that stand at one height in the window, "deep" (0..1) down it
float pace, wide, many, along;
void cells(float deep, float apart) { pace = speedAt(deep); many = near(pace * LONG / apart); wide = pace * LONG / many; along = at.x + way * pace; }
void trees(float deep, float size, float apart, float row, float lakeAt, float lakeWide) {
    vec2 here = at; cells(deep, apart);
    float b = near(H * deep), most = H * size * 1.2;
    if (at.y < b - most * 1.15 || at.y > b + 3.0) return;
    for (float u = floor((along - 0.6 * wide - most * 0.5 - 14.0) / wide); u <= floor((along + most * 0.5 + 4.0) / wide); u += 1.0) {
        float who = among(u, many), id = mod(who, 50.0) + row * 50.0, X = u * wide + h(who, 2.0 + row) * wide * 0.6; vec3 K = landAt(X, pace);
        if (h(id, 4.0) < (row == 0.0 ? 0.3 : row == 1.0 ? 0.42 : 0.5) + 0.22 * K.y || abs(X - way * pace - lakeAt) < lakeWide) continue;
        float tall = near(H * size * (0.8 + 0.4 * h(id, 5.0)));
        at = here - vec2(near(X - way * pace), b);
        if (oval(0.0, 0.0, max(3.0, tall * 0.3), max(1.0, tall * 0.05))) v = s == 3 ? 0.3 : 0.03;
        if (h(id, 6.0) > 0.3 + 0.66 * K.z) {
            float t = tall * 0.42, j = -at.y;
            if (abs(at.x) < tall * 0.5 + 1.0) leafy(tall, id);
            petals(tall, id);
            if (j >= 0.0 && j < t) box(j < 2.0 ? -2.0 : -1.0, at.y, j < 2.0 ? 5.0 : row > 0.0 ? 3.0 : 2.0, 1.0, s == 3 ? 0.1 : 0.62 - 0.2 * j / t);
        } else pine(tall, id);
        float i = floor(at.x + tall * 0.18);
        if (i >= 0.0 && i < tall * 0.35 && at.y == (h(i, id) > 0.5 ? -1.0 : 0.0)) v = s == 3 ? 0.75 : 0.42;
    }
    at = here;
}
void low(float deep, float apart, float row, float big) {
    vec2 here = at; cells(deep, apart);
    float b = near(H * deep);
    if (at.y > b || at.y < b - big * 1.5) return;
    for (float u = floor((along - 0.7 * wide - big * 2.2) / wide); u <= floor((along + big * 2.2) / wide); u += 1.0) {
        float who = among(u, many), id = mod(who, 60.0) + row * 60.0, X = u * wide + h(who, row) * wide * 0.7;
        at = here - vec2(near(X - way * pace), b);
        if (h(id, 8.0) < landAt(X, pace).z) rock(id, big); else bush(id, big);
    }
    at = here;
}

// ---- out of the window
void outside(float day, float dusk, float night) {
    float X = at.x + way * 2.0, y = at.y, k = y / H, line_ = hill(X), f = line_ / H, flash = 0.0;
    float field = H * (0.6 + 0.11 * ripple(at.x + way * 7.0, 0.03, 7.0) + 0.1 * grain(at.x + way * 7.0, 0.05, 7.0, 9.0)), n = field / H;
    float bolt = LAP / 87.0, since = mod(time, bolt), strike = floor(time / bolt);
    if (outdoors == 3.0) flash = since < 0.12 || (since > 0.24 && since < 0.42) ? 1.0 : since < 0.9 ? max(0.0, 0.5 - since * 0.55) : 0.0;
    float light = 0.5 + 0.84 * sunTurn, high = 0.46 - 0.33 * sin(clamp(sunUp / 40.0, -0.4, 1.0) * PI * 0.5), big = min(H * 0.075, W * 0.05);
    bool moon = sunUp < -3.0;
    if (moon) { light = 0.5 + 0.84 * (sunTurn > 0.0 ? sunTurn - 1.0 : sunTurn + 1.0); high = 0.46 - 0.31 * sin(clamp(-sunUp / 25.0, -0.2, 1.0) * PI * 0.5); }
    vec2 orb = floor(vec2(light * W, high * H) + 0.5);
    if (k < f) {
        v = (mix(0.10 * (1.0 - night) + 0.045 * night, 0.26, day * (1.0 - dusk)) + mix(0.5 - 0.26 * night, 0.3, day * (1.0 - dusk)) * exp((k - f) * 5.5)) * (grey ? 0.45 : 1.0) / air;
        if (grey) {
            float c = noise(at.x * 0.03 + turned(0.06), y * 0.075, 39.0) * 0.62 + noise(at.x * 0.08 + turned(0.24), y * 0.17, 157.0) * 0.38;
            v = mix(v, (0.06 + 0.32 * c) * (1.0 + 0.3 * day) * (1.0 + flash * 2.2), up1((c - (outdoors == 1.0 ? 0.42 : 0.22)) * 3.0));
        } else {
            if (h(at.x, y + 300.0) > 0.99) v = max(v, night * (0.35 + 0.65 * h(y, at.x)) * (0.75 + 0.25 * swing(2.0, h(at.x, y) * TAU)) / air);
        }
    } else if (k < n) {
        float x = among(floor(X), 9600.0);
        bool step_ = sin((k - f) * 70.0 + grain(floor(X), 0.05, 2.0, 2.0) * 5.0) > 0.8;
        v = (s == 3 ? 0.44 - 0.3 * (k - f) : 0.25 - 0.16 * (k - f)) + (step_ ? (s == 3 ? -0.16 : 0.08) : 0.0);
        float q = h(x, y);
        if (s == 2 && grain(floor(X), 0.22, 2.0, y * 0.35) > 0.5) v += 0.13;
        if (s == 0 && q > 0.975) v += 0.5;
        if (q > 0.988) v = 1.3;
        v += flash * 0.15;
    } else {
        float pass = speedAt(k), q = h(among(floor(at.x + way * pass), pass * LONG), y);
        bool row = sin((k - n) * 95.0 + TAU * near(0.02 * 7.0 * LONG / TAU) * (at.x + way * 7.0) / (7.0 * LONG)) > 0.55;
        v = s == 3 ? 0.52 - 0.42 * (k - n) + 0.06 * q : s == 1 ? 0.09 + (row ? 0.16 : 0.0) + (q > 0.93 ? 0.3 : 0.0)
          : s == 0 ? 0.09 + 0.05 * q + (q > 0.955 ? 0.85 : 0.0) : 0.1 + (row ? 0.13 : 0.0) + (q > 0.965 ? 0.4 : 0.0);
        v += flash * 0.15;
    }
    // two ranges of mountains, the further one slower; they grow out of the haze and sink back
    float seen = !grey && length(at - orb) <= big && !(moon && length(at - orb - vec2(big * 0.55, -1.0)) < big * 0.85) ? 1.0 : 0.0;
    if (y < line_) for (int m = 0; m < 2; m++) {
        float p = m == 0 ? 0.55 : 1.05, far = m == 0 ? 0.62 : 1.0, id = m == 0 ? 11.0 : 37.0, D = at.x + way * p, long_ = p * LONG, slope = m == 0 ? 56.0 : 172.0;
        float up = near((m == 0 ? 0.0052 : 0.0068) * long_), rise = up1((noise(D * up / long_ + id * 0.37, id, up) - 0.3) * 2.4), hi = landAt(D, p).z;
        float E = max(rise * rise * (3.0 - 2.0 * rise) * 0.45, hi * (0.75 + 0.35 * rise));
        if (E < 0.03) continue;
        float peak = 0.18 + 0.62 * max(tri(D * slope / long_ + id), 0.8 * tri(D * (m == 0 ? 96.0 : 296.0) / long_ + id * 2.1)) + 0.14 * grain(D, 0.11, p, id) + 0.06 * grain(D, 0.4, p, id);
        float z = y - max(0.0, floor(H * (0.45 - 0.05 * hi) - H * (m == 0 ? 0.3 : 0.2) * E * peak * (1.35 + 0.2 * hi)));
        if (z < 0.0) continue;
        seen *= 1.0 - smoothstep(0.05, 0.2, E);
        float body = (z < H * (s == 3 ? 0.11 : 0.035) * E * (0.5 + grain(D, 0.35, p, id)) ? 0.62 * far + 0.1
                      : sin(TAU * near(0.24 * long_ / TAU) * D / long_ + z * 0.32 + 3.0 * grain(D, 0.06, p, id)) > 0.25 ? 0.21 : 0.13) + flash * 0.1;
        v = mix(v, body, up1(E * 1.6) * (1.0 - 0.72 * up1(z / (H * 0.3))) * (grey ? 0.45 : 1.0) * (0.6 + 0.4 * far));
    }
    if (y < line_) v = mix(v, (moon ? 1.25 : 1.6) / air, seen);
    if (y < field) sights(line_, field);

    // a lake now and then; the furthest trees keep out of it
    cells(0.765, W * 2.7);
    float u = floor(along / wide), who = among(u, many), a = W * (0.27 + 0.1 * h(who, 91.0)), c = u * wide + wide * 0.55 - way * pace, b = H * 0.062, x = at.x - c, q = (y - H * 0.735) / b;
    if (abs(q) <= 1.0) {
        float w = a * sqrt(1.0 - q * q) * (1.0 + 0.05 * sin(y * 2.1)), rip = noise(x * 0.13 + 40.0 + turned(0.4), y * 1.3 + who, 262.0);
        if (abs(x) <= w) v = w - abs(x) < 2.0 ? (s == 3 ? 0.75 : 0.5) : s == 3 ? 0.62 + (rip > 0.6 ? 0.1 : 0.0)
            : 0.2 + 0.11 * (1.0 - q) + (rip > 0.66 ? 0.42 : 0.0) + (!grey && abs(at.x - orb.x) < 4.0 && rip > 0.4 ? 0.9 : 0.0);
    }
    float j = near((x + a * 0.8) / 2.2), l = H * 0.735 + b * 0.8 - y;
    if (j >= 0.0 && j < 9.0 && l >= 0.0 && l < 5.0 + 4.0 * h(j, who) && at.x == floor(c - a * 0.8 + j * 2.2 + swing(1.0, j) * 0.4)) v = 0.5;

    trees(0.765, 0.13, 17.0, 0.0, c, a + 3.0);
    trees(0.82, 0.22, 30.0, 1.0, 0.0, -1.0);
    vec2 here = at;
    cells(0.835, 78.0); b = near(H * 0.835);
    if (y > b - 40.0 && y <= b + 5.0) for (u = floor((along + 4.0) / wide) - 1.0; u <= floor((along + 4.0) / wide); u += 1.0) {
        who = among(u, many); X = u * wide + h(who, 96.0) * wide * 0.5;
        if (h(who, 95.0) > dot(landAt(X, pace), vec3(0.14, 0.8, 0.05))) continue;
        at = here - vec2(near(X - way * pace), b); house(mod(who, 3.0), who);
    }
    at = here;
    low(0.86, 34.0, 7.0, 5.0);
    trees(0.9, 0.36, 52.0, 2.0, 0.0, -1.0);
    low(0.925, 46.0, 8.0, 7.0);
    if (s < 2) {
        cells(0.915, 9.0); b = near(H * 0.915); u = floor((along + 1.0) / wide); who = among(u, many);
        float id = mod(who, 60.0) + 540.0, tall = 3.0 + 4.0 * h(id, 5.0), lit = 1.0 + 0.8 * h(id, 6.0);
        X = u * wide + h(who, 9.0) * wide * 0.7;
        if (y <= b && y >= b - 9.0 && h(id, 7.0) >= landAt(X, pace).z * 1.1 && h(floor(id / 5.0), 3.0) >= 0.35) {
            x = near(X - way * pace); l = b - y;
            if (at.x == x && l < tall) v = 0.45;
            y = floor(b - tall); spark(x, y, lit); lit *= 0.8; spark(x - 1.0, y, lit); spark(x + 1.0, y, lit); spark(x, y - 1.0, lit); spark(x, y + 1.0, lit);
        }
    }
    v *= air;
    // beside the line: a rail, and the poles with their wire
    box(0.0, H * 0.93, W, 1.0, 0.3);
    many = near(60.0 * LONG / (W * 1.76)); wide = 60.0 * LONG / many; along = at.x + way * 60.0; x = along - wide * floor((along + 4.0) / wide);
    if (x >= 0.0 && x < 2.0) v = 0.6;
    if (x >= -4.0 && x < 6.0 && at.y == floor(H * 0.07)) v = 0.6;
    if (at.y == floor(H * (0.09 + 0.05 * abs(sin(along / wide * PI))))) v = 0.4;

    if (flash > 0.45 && at.y < H * 0.42) {
        x = W * 0.15 + h(strike, 4.0) * (W + 40.0) * 0.5;
        for (float i = 0.0; i <= at.y; i += 6.0) {
            float to = x + (h(i, strike) - 0.5) * 13.0;
            if (line(vec2(x, i), vec2(to, i + 6.0), 1.0)) v = 1.95; else if (line(vec2(x + 1.0, i), vec2(to + 1.0, i + 6.0), 1.0)) v = max(v, 1.3);
            x = to;
        }
    }
    // rain slants past in plain lines, and runs across the glass; each line stays in its own slanting lane
    if (outdoors == 2.0 || outdoors == 3.0) {
        for (float n2 = 0.0; n2 < 2.0; n2 += 1.0) {
            float lane = floor(at.x + 0.75 * at.y) + n2 * 1000.0, d = 0.6 + 0.8 * h(lane, 3.0), fallen = (h(lane, 2.0) + time * 105.0 * d / (H * 1.2)), tail = fract(fallen) * H * 1.2 - H * 0.1 - at.y;
            if (tail >= 0.0 && tail < 4.0 + 3.0 * d && h(lane, 9.0 + floor(fallen)) < (outdoors == 3.0 ? 0.7 : 0.46) * falling) v = min(2.0, v + 0.3 * d);
        }
        float lane = floor(at.y + 0.75 * at.x), gone = h(lane, 1.0) + time * (60.0 + 60.0 * h(lane, 2.0)) / (W * 1.1), from = (1.0 - fract(gone)) * W * 1.1 - W * 0.05;
        if (at.x >= from && at.x < from + 5.0 + floor(h(lane, 2.0) * 4.0) && h(lane, 9.0 + floor(gone)) < 0.46 * falling) v = max(v, 0.62);
    }
    // round flakes, one to a square, in five sheets: near ones big and quick
    if (outdoors == 4.0) for (float i = 0.0; i < 5.0; i += 1.0) {
        float d = 0.45 + 0.2 * i, across = near(95.0 * d * LAP / 1280.0) * 1280.0 / LAP, down = near(20.0 * d * LAP / 1280.0) * 1280.0 / LAP;
        vec2 p = at + vec2(time * across, -time * down) + i * vec2(7.0, 11.0), cell = mod(floor(p / 20.0), 64.0);
        p = floor(mod(p, 20.0)); float who2 = cell.x + 64.0 * cell.y + 4096.0 * i, w = d > 0.95 ? 2.0 : 1.0;
        vec2 f2 = floor(vec2(h(who2, 1.0) * 18.0, 2.5 + h(who2, 2.0) * 13.0 + swing(2.0, h(who2, 3.0) * TAU) * 2.4));
        if (h(who2, 4.0) < 0.3 + falling && p.x >= f2.x && p.x < f2.x + w && p.y >= f2.y && p.y < f2.y + w) v = max(v, 0.3 + 0.8 * d);
    }
    if (outdoors == 5.0) v = mix(v, 0.3, 0.88 * up1(noise(at.x * 0.022 + turned(0.12), at.y * 0.075 + swing(0.1, 0.0) + 2.0, 79.0) * 1.25 - 0.12) * up1(at.y / H * 2.2));
}

// ---- on the table. x goes right and y up from the thing's bottom left corner, and z is its size
vec2 foot; float z; vec2 e;
void R(float x, float y, float w, float t, float lit) {
    vec2 a = vec2(near(foot.x + x * z), near(foot.y - (y + t) * z));
    if (at.x >= a.x && at.y >= a.y && at.x < a.x + max(1.0, near(w * z)) && at.y < a.y + max(1.0, near(t * z))) v = lit;
}
bool E(float x, float y, float a, float b) { e = (at - vec2(near(foot.x + x * z), near(foot.y - y * z))) / (vec2(a, b) * z); return dot(e, e) <= 1.0; }
void O(float x, float y, float a, float b, float lit) { if (E(x, y, a, b)) v = lit; }
void hoop(float x, float y, float a, float b, float lit, float cut) { if (E(x, y, a, b) && length(e) >= cut) v = lit; }
void L(float a, float b, float c, float d, float lit, float w) { if (line(foot + z * vec2(a, -b), foot + z * vec2(c, -d), max(1.0, ceil(w * z)))) v = lit; }
void steam(float x, float y, float n) {
    float i = (foot.y - y * z - at.y) / z;
    if (i >= 0.0 && i < 15.0) for (float k = 0.0; k < n; k += 1.0) if (at.x == floor(foot.x + (x + k * 3.5 + sin(i * 0.42 - TAU * turned(0.35) + k) * 1.5) * z)) v = max(v, 0.75 * (1.0 - i / 15.0));
}
void book(float x, float y, float w, float t, float lit, float band) {
    R(x, y, w, t, lit); R(x + w - 3.0, y + 1.0, 3.0, t - 2.0, 1.15);
    for (float i = 2.0; i < t - 1.0; i += 2.0) R(x + w - 3.0, y + i, 3.0, 0.6, 0.6);
    R(x + 4.0, y, 1.4, t, band); R(x + 8.0, y, 1.4, t, band); R(x + 14.0, y + t * 0.42, w * 0.36, 1.3, band);
}
void cake(vec2 p, float x, float w, float t) {
    float u = (p.y - 3.0) / t, k = w * 0.5 * (1.0 - 0.072 * sin(u * PI * 3.0) - (u > 0.72 ? (u - 0.72) * 0.75 : 0.0));
    if (u >= 0.0 && u < 1.0 && abs(p.x - x) < k) v = u > 0.8 ? 0.92 : u > 0.42 && u < 0.56 ? 0.34 : 0.62 - 0.1 * abs(u - 0.5);
    for (float i = 0.0; i < 9.0; i += 1.0) R(x - w * 0.36 + w * 0.72 * h(i, x), 4.0 + (t - 3.0) * h(i, x + 1.0), 1.0, 1.0, 0.4);
}
float fur(vec2 a) { return 0.55 - 0.2 * a.y - (sin(a.x * 13.0 + a.y * 2.0) > 0.62 && a.y < 0.35 ? 0.27 : 0.0); }
uint note(float kind, float row) {                   // one bit a dot, from the left
    if (kind > 0.5) return row < 1.0 ? 0xcu : row < 2.0 ? 0x14u : row < 4.0 ? 0x24u : row < 5.0 ? 0x14u : row < 6.0 ? 4u : row < 7.0 ? 6u : row < 8.0 ? 15u : row < 9.0 ? 7u : 0u;
    return row < 2.0 ? 0x3fcu : row < 7.0 ? 0x204u : row < 8.0 ? 0x306u : row < 9.0 ? 0x78fu : row < 10.0 ? 0x387u : 0u;
}
void thing(int kind) {
    vec2 p = vec2(at.x + 0.5 - foot.x, foot.y - at.y - 0.5) / z;       // where in it
    if (kind == 0) {
        O(11.0, 1.0, 13.0, 2.0, 0.4); hoop(20.0, 11.0, 5.0, 6.0, 0.75, 0.62); R(2.0, 2.0, 17.0, 17.0, 0.62); R(2.0, 2.0, 4.0, 17.0, 0.85); R(16.0, 2.0, 3.0, 17.0, 0.45);
        R(4.0, 1.0, 13.0, 1.0, 0.5); O(10.5, 19.0, 8.5, 2.2, 0.95); O(10.5, 18.7, 7.0, 1.4, 0.25); R(2.0, 12.0, 17.0, 1.2, 1.0); R(2.0, 8.0, 17.0, 1.2, 1.0);
        for (float i = 0.0; i < 4.0; i += 1.0) O(4.6 + i * 4.0, 10.6, 0.9, 0.9, 1.2);
        steam(7.0, 22.0, 3.0);
    } else if (kind == 1) {
        hoop(35.0, 12.0, 5.0, 7.0, 0.7, 0.62); L(9.0, 9.0, 2.0, 19.0, 0.62, 4.0);
        if (E(20.0, 11.0, 13.0, 11.0)) v = 0.5 - 0.35 * (e.x * 0.6 + e.y * 0.5) + (abs(e.y + 0.05) < 0.1 ? 0.45 : 0.0);
        R(13.0, 0.0, 14.0, 2.0, 0.42); O(20.0, 21.0, 8.0, 2.4, 0.85); O(20.0, 24.5, 2.0, 1.8, 1.1); steam(0.0, 22.0, 1.0);
    } else if (kind == 2) {
        book(1.0, 0.0, 38.0, 8.0, 0.42, 0.95); book(4.0, 8.0, 33.0, 7.0, 0.68, 0.25); book(2.0, 15.0, 30.0, 6.0, 0.3, 0.85); R(26.0, 7.0, 2.0, 2.0, 1.5);
    } else if (kind == 3) {
        R(5.0, 4.0, 40.0, 27.0, 0.5); R(6.5, 5.5, 37.0, 24.0, 0.1); R(6.5, 27.0, 37.0, 2.5, 0.32); R(8.0, 7.0, 8.0, 18.0, 0.2);
        for (float i = 0.0; i < 3.0; i += 1.0) R(8.0 + i * 2.4, 27.8, 1.2, 1.2, 1.0);
        for (float i = 0.0; i < 5.0; i += 1.0) R(9.0, 22.0 - i * 3.3, 5.0 + mod(i, 2.0), 1.0, 0.55);
        float i = floor(p.x - 19.0);
        if (i >= 0.0 && i < 22.0 && p.y >= 8.0 && p.y < 11.0 + 9.0 * (0.5 + 0.5 * swing(1.4, i * 0.55)) * (0.5 + 0.5 * h(i, 3.0))) v = 1.05;
        R(19.0, 23.0, 15.0, 1.2, 0.85); R(19.0, 20.7, 10.0, 1.0, 0.5); R(0.0, 1.5, 50.0, 2.5, 0.72); R(1.0, 0.0, 48.0, 1.5, 0.35); R(21.0, 3.0, 8.0, 1.0, 0.35);
    } else if (kind == 4) {
        const vec3 LEAF[6] = vec3[6](vec3(-1.15, 24.0, 1.0), vec3(-0.72, 31.0, 1.1), vec3(-0.25, 37.0, 1.15), vec3(0.2, 33.0, 1.1), vec3(0.66, 34.0, 1.1), vec3(1.12, 25.0, 1.0));
        for (int n = 0; n < 6; n++) {
            vec3 l = LEAF[n]; float a = sin(l.x), b = cos(l.x); vec2 tip = vec2(21.0 + a * l.y * 0.72 + swing(0.8, 0.0) * 0.8, 15.0 + b * l.y * 0.95), d = p - tip;
            L(21.0, 14.0, tip.x, tip.y, 0.36, 1.0);
            float i = (d.x * a + d.y * b) / 0.9, j = d.x * b - d.y * a, u = (i + 9.0 * l.z) / (15.0 * l.z);
            if (u >= 0.0 && u <= 1.0 && abs(j) <= 4.6 * l.z * pow(sin(u * PI), 0.8) + 0.3) v = abs(j) < 0.55 ? 0.24 : (j < 0.0 ? 0.85 : 0.52) * (0.75 + 0.35 * u);
        }
        float i = 13.0 - p.y; if (i >= -0.5 && i < 13.0 && p.x >= 13.0 + i * 0.22 && p.x < 30.0 - i * 0.22) v = 0.68 - (mod(floor(i), 4.0) == 3.0 ? 0.12 : 0.0);
        R(12.0, 13.0, 19.0, 3.0, 0.95);
    } else if (kind == 5) {
        if (E(18.0, 17.0, 15.0, 17.0) && length(e) >= 0.8 && e.y <= 0.05) v = e.x < 0.0 ? 0.85 : 0.6;
        for (float n = 0.0; n < 2.0; n += 1.0) {
            float x = n > 0.5 ? 26.0 : 3.0;
            R(x + 1.0, 0.0, 7.0, 17.0, 0.62); R(x, 2.0, 9.0, 13.0, 0.62); R(n > 0.5 ? x - 1.0 : x + 8.0, 2.0, 3.0, 13.0, 0.3); R(n > 0.5 ? x + 6.0 : x + 1.0, 4.0, 2.0, 9.0, 1.05);
            O(x + (n > 0.5 ? 5.0 : 4.0), 8.5, 1.6, 2.4, 0.25);
        }
        float big = z > 1.6 ? 2.0 : 1.0;
        for (float i = 0.0; i < 3.0; i += 1.0) {
            float u = fract(turned(0.17) + i / 3.0);
            vec2 n = floor((at - floor(foot + vec2(15.0 + (i - 1.0) * 13.0 + sin(u * 6.0 + i * 2.0) * 4.0, -35.0 - u * 30.0) * z - vec2(0.0, 9.0 * big))) / big);
            if (n.x >= 0.0 && n.y >= 0.0 && n.x < 11.0 && n.y < 10.0 && (note(i == 1.0 ? 1.0 : 0.0, n.y) >> uint(n.x) & 1u) == 1u) v = max(v, 1.5 * min(1.0, sin(u * PI) * 1.6));
        }
    } else if (kind == 6) {
        if (E(32.0, 10.0, 21.0, 11.0 + swing(1.5, 0.0) * 0.42)) v = fur(e);
        if (E(43.0, 8.5, 11.0, 8.5)) v = 0.6 - 0.12 * e.y;
        for (float i = 0.0; i < 4.0; i += 1.0) O(50.0 - i * 1.05, 2.4 + (4.0 - i) * 1.2, 2.1, 2.1, 0.72);
        float d = 1.0 - pow((p.y - 2.4) / 2.1, 2.0);
        if (d > 0.0) { d = 2.1 * sqrt(d); float i = min(33.0, floor((50.0 - p.x + d) / 1.05)); if (i >= 4.0 && 50.0 - i * 1.05 - d <= p.x) v = mod(floor(i / 4.0), 2.0) > 0.5 ? 0.36 : 0.72; }
        if (E(12.5, 10.0, 10.5, 8.5)) v = 0.68 - 0.14 * e.y - (abs(e.x) < 0.14 && e.y < -0.45 ? 0.3 : 0.0);
        for (float n = -1.0; n < 2.0; n += 2.0) {
            float i = p.y - 16.0; if (i >= 0.0 && i < 6.0 && abs(p.x - 12.5 - n * 6.5) < (6.0 - i) * 0.55) v = 0.68;
            R(12.5 + n * 4.6 - 2.0, 9.6, 1.0, 1.0, 0.05); R(12.5 + n * 4.6 + 2.0, 9.6, 1.0, 1.0, 0.05); R(12.5 + n * 4.6 - 1.0, 8.6, 3.0, 1.0, 0.05);
            L(12.5 + n * 8.0, 7.0, 12.5 + n * 14.0, 7.6 + n * 0.2, 0.95, 1.0); L(12.5 + n * 8.0, 5.6, 12.5 + n * 13.5, 4.8, 0.95, 1.0);
        }
        R(11.7, 7.2, 2.0, 1.2, 0.05); R(12.3, 6.0, 0.8, 1.0, 0.05);
        for (float k = 0.0; k < 3.0; k += 1.0) {     // fast asleep
            float u = fract(turned(0.35) + k / 3.0), x = 16.0 + u * 11.0, y = 22.0 + u * 20.0, q = 2.5 + u * 3.0, lit = 1.1 * sin(u * PI);
            if (lit > 0.35) { R(x, y + q, q, 0.9, lit); L(x + q, y + q, x, y, lit, 1.0); R(x, y, q, 0.9, lit); }
        }
    } else if (kind == 7) {
        O(18.0, 1.5, 10.0, 2.0, 0.55); R(16.8, 2.0, 2.6, 26.0, 0.6); O(18.0, 14.0, 2.8, 4.5, 0.72);
        float i = p.y - 25.0; if (i >= 0.0 && i < 17.0 && abs(p.x - 18.0) < 15.0 - i * 0.475) { i = floor(i); v = 1.75 - 0.045 * i - (i == 0.0 || i == 16.0 ? 0.55 : 0.0); }
        L(24.0, 25.0, 24.0, 18.0, 0.6, 1.0); R(23.5, 17.0, 2.0, 2.0, 1.0);
    } else if (kind == 8) {
        O(24.0, 1.5, 24.0, 2.2, 0.6); O(24.0, 2.3, 19.0, 1.3, 0.3);
        cake(p, 13.0, 20.0, 15.0); R(5.0, 17.4, 16.0, 1.0, 1.0); cake(p, 35.0, 20.0, 8.0); R(26.0, 10.6, 18.0, 2.0, 1.0);
        for (float i = 0.0; i < 5.0; i += 1.0) R(27.0 + i * 3.8, 9.0 - mod(i, 2.0) * 1.3, 2.0, 2.4, 1.0);
        if (E(35.0, 14.0, 7.5, 3.0)) v = e.y > 0.45 ? 1.4 : 1.95;
        O(35.0, 17.0, 4.0, 2.0, 1.95); O(36.0, 19.3, 2.0, 1.6, 1.05);
    } else if (kind == 9) {
        R(2.0, 1.0, 16.0, 32.0, 0.62); R(1.0, 2.0, 18.0, 30.0, 0.62); R(2.5, 3.0, 15.0, 28.0, 0.1); R(8.0, 29.3, 4.0, 1.0, 0.5); R(5.0, 13.0, 10.0, 10.0, 0.8);
        O(10.0, 18.0, 3.4, 3.4, 0.2); O(10.0, 18.0, 1.1, 1.1, 1.4); R(5.0, 25.5, 3.0, 2.2, 1.5); R(9.0, 25.5, 1.0, 2.2, 1.5); R(11.0, 25.5, 4.0, 2.2, 1.5);
        R(5.0, 10.4, 8.0, 1.0, 1.0); R(5.0, 8.2, 10.0, 0.9, 0.35); R(5.0, 8.2, 10.0 * fract(turned(0.05)), 0.9, 1.5); R(9.0, 4.5, 0.9, 2.0, 1.2); R(10.8, 4.5, 0.9, 2.0, 1.2);
        R(5.5, 5.0, 1.4, 1.0, 0.8); R(13.2, 5.0, 1.4, 1.0, 0.8); R(0.0, 0.0, 20.0, 1.0, 0.4);
    } else {
        R(1.0, 0.0, 14.0, 24.0, 0.3); R(1.0, 0.0, 14.0, 15.0, 0.55); R(1.0, 14.5 + swing(5.0, 0.0) * 0.3, 14.0, 1.0, 1.1); R(2.5, 2.0, 1.5, 20.0, 1.1); R(12.0, 2.0, 1.6, 20.0, 0.4);
        float i = p.y - 24.0; if (i >= 0.0 && i < 5.0 && p.x >= 1.0 + i * 0.9 && p.x < 15.0 - i * 0.9) v = 0.4;
        R(4.5, 29.0, 7.0, 5.0, 0.95); for (i = 0.0; i < 4.0; i += 1.0) R(5.0 + i * 1.8, 29.0, 0.7, 5.0, 0.6);
        R(1.0, 8.0, 14.0, 4.0, 0.8);
    }
}
void shine(vec2 c, float r, float lit) { float d = length(at - floor(c)) / floor(r); if (d < 1.0) v = min(2.0, v + lit * (1.0 - d) * (1.0 - d)); }

void main() {
    vec2 c = floor(qt_TexCoord0 * grid);
    bool tall = grid.y > grid.x * 1.05;
    vec2 corner = floor(grid * vec2(0.07, 0.05)); W = floor(grid.x * 0.86); H = floor(grid.y * 0.63);
    s = int(season + 0.5); grey = outdoors > 0.5;
    float day = clamp(sunUp / 14.0 + 0.35, 0.0, 1.0), dusk = exp(-pow(sunUp / 7.0, 2.0)), night = 1.0 - smoothstep(-10.0, -2.0, sunUp);
    air = mix(1.0 - 0.28 * night, 1.12, day * (1.0 - dusk)); lamps = mix(1.0, 0.75, day * (1.0 - dusk)) / air;

    // the window, round at the corners, in the wall
    float round_ = min(grid.x, grid.y) * 0.09;
    vec2 d = max(max(corner + round_ - c, c - (corner + vec2(W, H) - 1.0 - round_)), 0.0); float o = length(d);
    if (o <= round_ - 0.5) { at = c - corner; outside(day, dusk, night); at = c; }
    else v = o > round_ + 3.0 ? 0.07 + 0.025 * mod(c.x + c.y, 2.0) : o > round_ + 1.6 ? 0.3 : 0.6;
    at = c;
    float a = min(c.x, grid.x - 1.0 - c.x);
    if (a < grid.x * 0.06 && c.y < grid.y * 0.78) v = 0.16 + 0.13 * sin(a * 1.1 + sin(c.y * 0.05 + TAU * turned(0.6 / TAU)) * 0.8);

    float top = floor(grid.y * (tall ? 0.8 : 0.88)) + near(swing(9.0, 0.0) * 0.4 * (1.0 + thump));
    if (c.y >= top) v = c.y < top + 2.0 ? 0.62 : c.y > top + 2.0 && noise(c.x * 0.05, c.y * 0.9, 4096.0) > 0.6 ? 0.23 : 0.17;
    // as many things as were picked, spread over the table; on a tall screen the low ones in a row of their own in front
    uint picked = uint(things + 0.5), low_ = tall ? 325u : 0u;
    vec2 n = vec2(0.0), sum = vec2(0.0);
    for (int i = 0; i < 11; i++) if ((picked >> uint(i) & 1u) == 1u) { int row = int(low_ >> uint(i) & 1u); n[row] += 1.0; sum[row] += WIDE[i]; }
    vec2 room = grid.x * 0.93 / max(sum + n * 5.0, vec2(1.0));
    z = min(min(grid.x / (tall ? 170.0 : 250.0), (floor(grid.y * (tall ? 0.8 : 0.88)) - corner.y - H - 5.0) / 42.0), min(room.x, room.y));      // (and no higher than the window's edge; only the plant and the steam are)
    vec2 gap = (grid.x - sum * z) / (n + 1.0), x = gap;
    if (c.y > top - 90.0 * z) for (int j = 0; j < (tall ? 22 : 11); j++) {
        int i = j < 11 ? j : j - 11, row = j < 11 ? 0 : 1;
        if ((picked >> uint(i) & 1u) == 0u || int(low_ >> uint(i) & 1u) != row) continue;
        foot = vec2(x[row], top + (row == 1 ? floor(30.0 * z) : 0.0));
        if (i == 7) shine(foot + vec2(18.0, -30.0) * z, 58.0 * z, 0.5);
        if (i == 3) shine(foot + vec2(25.0, -18.0) * z, 36.0 * z, 0.16);
        if (c.x >= foot.x - 14.0 * z && c.x <= foot.x + (WIDE[i] + 14.0) * z) thing(i);
        x[row] += WIDE[i] * z + gap[row];
    }

    // from the drawing's numbers to what dots.frag makes the same colours of
    // (there every dot is as big as the next; here dim ones are small too, and the dusk would drown in the dark. Light mode has no such trouble)
    float pale = v < 0.3 ? 1.25 * max(v - 0.03, 0.0) : v < 1.0 ? 0.3375 + 0.3425 * (v - 0.3) / 0.7 : min(0.68 + 0.31 * (v - 1.0), 0.985);
    v = mix(v < 1.0 ? 0.79 * pow(max(v - 0.03, 0.0) / 0.97, 0.4) : min(0.79 + 0.195 * (v - 1.0), 0.985), pale, light);
    v = -log(1.0 - max(v, 0.0)) / 2.6;
    fragColor = vec4(mix(v, texture(prev, qt_TexCoord0).r, keep), 0.0, 0.0, 1.0);
}
