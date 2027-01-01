#version 440
// build: see SHADERS.md (integer hashing, which GLSL 100 es lacks)
// Old brick houses: a row of them with a gap between, a water tank, fire escapes and washing on the line. Behind the tall
// windows live sixteen kinds of neighbours. The first of the scene patterns; "Scenes" in SHADERS.md says how they're made.
// How lit a dot is counts as in the drawing: 0 unlit, 1 the accent, 2 nearly white. Later things are painted over earlier ones.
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
    vec2 pointer;   // in dots; far away when the pointer isn't over the desktop
    float thump;    // the bass as heard, 0..1 (0 when not listening)
    float sunUp;    // the sun's height in degrees, below 0 at night
    float sunTurn;  // how far round it is: 0 at its highest, -0.5 and 0.5 about where it rises and sets, -1 and 1 at midnight
    float homes;    // how many windows are lit, 0..1
    float tonight;  // which night it is: other neighbours are in
    float pale;     // 0 dark mode, 1 light, where more lit is more ink
};
layout(binding = 1) uniform sampler2D prev;

const float LAP = 655.36, TAU = 6.2831853, GAP = 14.0;
const uint PERSON = 0x66ff66u, CAT = 0xfefc789u, DOG = 0x293fff40u;       // one bit a dot, from the top left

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
float wave(float rounds, float from) { return sin(TAU * (time / LAP * rounds) + from); }

float v;            // the dot being painted
vec3 ink = vec3(0.8);       // and its own colour, for those who want more than one (dots.frag mixes it with theirs or not)
void made(float was, vec3 of) { if (v != was) ink = of; }
// three numbers in two, as dots.frag reads them: hue and saturation in one, and how bright it is below a half in the other
vec2 packed_(vec3 c) {
    float top = max(c.r, max(c.g, c.b)), d = top - min(c.r, min(c.g, c.b)), hue = d <= 0.0 ? 0.0 : top == c.r ? mod((c.g - c.b) / d, 6.0) : top == c.g ? (c.b - c.r) / d + 2.0 : (c.r - c.g) / d + 4.0;
    return vec2(0.49 * top, 1.0 + 31.0 * mod(floor(hue / 6.0 * 64.0 + 0.5), 64.0) + floor(d / max(top, 0.001) * 30.0 + 0.5));
}
const vec3 LAMP = vec3(1.0, 0.76, 0.36), WOOD = vec3(0.68, 0.46, 0.30), IRON = vec3(0.50, 0.62, 0.66), SHADE = vec3(0.56, 0.42, 0.44), SCREEN = vec3(0.46, 0.74, 1.0), SAND = vec3(0.88, 0.76, 0.58);
const vec3 BRICKS[4] = vec3[4](vec3(0.86, 0.44, 0.33), vec3(0.84, 0.60, 0.40), vec3(0.72, 0.38, 0.36), vec3(0.80, 0.52, 0.36));
const vec3 CLOTH[5] = vec3[5](vec3(0.93, 0.32, 0.29), vec3(0.34, 0.60, 0.94), vec3(0.96, 0.78, 0.30), vec3(0.32, 0.72, 0.52), vec3(0.94, 0.56, 0.72));
vec2 at;            // where it is: on the screen, or in its window
vec2 size;          // the window
bool in_(float x, float y, float w, float h) { return at.x >= floor(x) && at.x < floor(x + w) && at.y >= floor(y) && at.y < floor(y + h); }
void box(float x, float y, float w, float h, float lit) { if (in_(x, y, w, h)) v = lit; }
void box(float x, float y, float w, float h, float lit, vec3 of) { if (in_(x, y, w, h)) { v = lit; ink = of; } }
void sprite(float x, float y, uint what, float w, float h, float lit) {
    if (in_(x, y, w, h) && ((what >> uint((at.y - floor(y)) * w + at.x - floor(x))) & 1u) == 1u) { v = lit; ink = SHADE; }
}
float halo(vec2 c, float r) { float d = 1.0 - min(length(at - c) / r, 1.0); return d * d; }

float dark;         // what stands in a window's light
void part(float x, float y, float w, float h) { box(x, y, w, h, dark, SHADE); }
void person(float x, float up) { sprite(x, size.y - 6.0 - up, PERSON, 4.0, 6.0, 0.04); }

// Behind a lit window. "at" counts from its top left corner; "kind" says who lives there
void room(float kind, float id, float lit) {
    float w = size.x, B = size.y, cx = floor(w * 0.5), up, k;
    v = lit * (0.78 + 0.34 * (1.0 - length(at - vec2(w * 0.5, B * 0.25)) / w));
    dark = 0.05;
    ink = mix(LAMP, mix(vec3(1.0, 0.60, 0.30), vec3(0.98, 0.88, 0.58), fract(id * 0.37)), 0.6);
    if (kind < 1.0) person(1.0 + (wave(36.0, id) * 0.5 + 0.5) * (w - 6.0), 0.0);                       // up and down the room
    else if (kind < 2.0) {                                                                             // a cat on the sill
        k = mod(id, 3.0); sprite(2.0 + k, B - 4.0, CAT, 7.0, 4.0, 0.04);
        part(9.0 + k, B - 4.0 - (wave(209.0, id) > 0.0 ? 2.0 : 1.0), 1.0, 3.0);
    } else if (kind < 3.0) {                                                                           // television in the dark
        k = 0.5 + 0.9 * noise(vec2(time * 5.0, id), 4096.0);
        v = 0.16 + 0.5 * k * halo(vec2(cx, B * 0.4), floor(w * 0.7)); ink = vec3(0.40, 0.58, 0.96);
        box(cx - 4.0, B * 0.25, 8.0, 5.0, k * 1.3, SCREEN); part(cx - 1.0, B - 3.0, 4.0, 3.0);
    } else if (kind < 4.0) {                                                                           // hanging plants
        for (float i = 0.0; i < 3.0; i += 1.0) {
            k = 2.0 + i * floor(w / 3.0); part(k, 0.0, 1.0, 3.0); part(k - 1.0, 3.0, 3.0, 2.0);
            up = at.y - 5.0; if (up >= 0.0 && up < (i == 1.0 ? 6.0 : 3.0)) part(k + (mod(up, 2.0) == 1.0 ? 1.0 : -1.0), at.y, 1.0, 1.0);
        }
    } else if (kind < 5.0) {                                                                           // bookshelves
        for (float j = 0.0; j < 3.0; j += 1.0) {
            float y = 3.0 + j * 4.0; vec4 h = four(at.x, id, j);
            part(0.0, y + 1.0, w, 1.0); if (h.x > 0.25) box(at.x, y - (h.y > 0.5 ? 3.0 : 2.0), 1.0, 3.0, 0.1 + 0.5 * h.z, CLOTH[int(h.w * 4.99)]);
        }
    } else if (kind < 6.0) {                                                                           // blinds, half down
        if (at.y < B * 0.55 && mod(at.y, 2.0) == 0.0) v = 0.28;
        box(cx, 0.0, 1.0, B * 0.65, 0.2);
    } else if (kind < 7.0) {                                                                           // curtains and a lamp
        k = at.y < floor(B * 0.6) ? 3.0 + floor(at.y * 0.2) : 1.0;
        if (at.x < k || at.x >= w - k) { v = 0.42; ink = CLOTH[int(mod(id, 5.0))]; }
        part(cx - 1.0, B - 5.0, 3.0, 5.0); box(cx - 2.0, B - 7.0, 5.0, 2.0, 1.5);
    } else if (kind < 8.0) {                                                                           // at a computer
        part(0.0, B - 3.0, w, 1.0); person(2.0, 1.0); box(8.0, B - 6.0, 5.0, 3.0, 1.8, SCREEN); part(7.0, B - 4.0, 7.0, 1.0);
    } else if (kind < 9.0) {                                                                           // cooking
        part(cx, 0.0, 1.0, 3.0); box(cx - 2.0, 3.0, 5.0, 2.0, 1.8); part(cx + 1.0, B - 4.0, 6.0, 3.0); part(cx + 1.0, B - 1.0, w, 1.0);
        person(1.0, 0.0);
        up = B - 6.0 - at.y; if (up >= 0.0 && up < 5.0) box(cx + 3.0 + wave(209.0, up) * 1.4, at.y, 1.0, 1.0, 0.45, vec3(0.90, 0.86, 0.82));
    } else if (kind < 10.0) {                                                                          // dinner for two, by candle
        part(cx - 4.0, B - 4.0, 9.0, 1.0); part(cx, B - 3.0, 1.0, 3.0); person(max(cx - 8.0, 0.0), 0.0); person(min(cx + 5.0, w - 4.0), 0.0);
        box(cx, B - 6.0, 1.0, 2.0, 1.8, vec3(1.0, 0.62, 0.24));
    } else if (kind < 11.0) {                                                                          // fairy lights
        k = floor(2.0 + abs(sin(at.x * 0.45)) * 2.0); up = at.x / 3.0;
        if (at.y == k) v = 0.4;
        if (at.y == k + 1.0 && fract(up) < 0.1) v = mod(floor(time * 2.0) + floor(up + 0.1), 2.0) > 0.5 ? 1.9 : 0.7, ink = CLOTH[int(mod(floor(up + 0.1), 5.0))];
        person(3.0 + mod(id, 4.0), 1.6 * thump);
    } else if (kind < 12.0) {                                                                          // dancing: faster to music, higher on the beat
        up = max(mix(abs(wave(313.0, id)), abs(wave(626.0, id)), gale) * 2.0, 2.5 * thump);
        k = max(mix(2.0 - abs(wave(313.0, id)) * 2.0, 2.0 - abs(wave(626.0, id)) * 2.0, gale), 2.5 * thump);
        person(cx - 5.0, up); person(cx + 2.0, k); part(cx - 6.0, B - 7.0 - up, 1.0, 3.0); part(cx + 6.0, B - 7.0 - k, 1.0, 3.0);
    } else if (kind < 13.0) {                                                                          // reading under a lamp
        v = 0.3 + 0.9 * halo(vec2(w - 4.0, 5.0), 9.0);
        part(w - 4.0, 6.0, 1.0, B); box(w - 6.0, 3.0, 5.0, 3.0, 1.8); part(1.0, B - 5.0, 7.0, 5.0);
    } else if (kind < 14.0) {                                                                          // a picture and an armchair
        box(3.0, 2.0, 6.0, 5.0, 0.35, WOOD); box(4.0, 3.0, 4.0, 3.0, 1.6, CLOTH[int(mod(id, 5.0))]); part(cx + 3.0, B - 5.0, 5.0, 5.0); part(cx + 2.0, B - 3.0, 7.0, 3.0);
    } else if (kind < 15.0) {                                                                          // a fish tank
        v = 0.25; ink = vec3(0.36, 0.62, 0.80); box(2.0, B - 8.0, w - 4.0, 6.0, 0.85, vec3(0.24, 0.74, 0.86));
        for (float i = 0.0; i < 3.0; i += 1.0) box(3.0 + mod(time * (1.5 + i * 0.6) + i * 4.0, w - 7.0), B - 7.0 + i * 2.0, 2.0, 1.0, 1.9, vec3(1.0, 0.56, 0.22));
        part(1.0, B - 2.0, w - 2.0, 2.0);
    } else {                                                                                           // a dog, pleased
        sprite(3.0, B - 4.0, DOG, 8.0, 4.0, 0.04); part(2.0, B - 5.0 - (wave(939.0, id) > 0.0 ? 1.0 : 0.0), 1.0, 2.0);
        part(w - 4.0, B - 8.0, 1.0, 8.0); part(w - 6.0, B - 10.0, 5.0, 3.0);
    }
}

// Behind a dark one: curtains, blinds or, now and then, the cat
void asleep(float how, float day) {
    v = 0.03 + 0.07 * day; ink = vec3(0.44, 0.56, 0.80);
    if (how < 0.33) ink = CLOTH[int(how * 15.1)], v = mod(at.x, 3.0) == 1.0 ? 0.07 + 0.08 * day : 0.12 + 0.10 * day;
    else if (how < 0.66) { if (at.y < size.y * 0.7 && mod(at.y, 2.0) == 0.0) v = 0.13 + 0.12 * day; }
    else if (how < 0.80) sprite(2.0, size.y - 4.0, CAT, 7.0, 4.0, day > 0.4 ? 0.2 : 0.4);
}

void sky(vec2 c, float day, float dusk) {
    float roof = 0.42 * grid.y, y = c.y / grid.y;
    float cloud = noise(vec2(c.x * 0.028 + time * 32.0 / LAP, c.y * 0.085), 32.0) * 0.68 + noise(vec2(c.x * 0.09 + time * 64.0 / LAP, c.y * 0.2), 64.0) * 0.32;
    float low = exp(-max(c.y - roof, 0.0) / (0.3 * grid.y));          // between the houses it's darker further down
    v = (day * (0.20 + 0.10 * min(y / 0.42, 1.0)) * (0.5 + 0.5 / low) + dusk * 0.62 * exp(min(c.y - roof, 0.0) / (0.30 * grid.y))) * low
        + day * 0.5 * clamp((cloud - 0.56) * 4.0, 0.0, 1.0) * clamp((roof - c.y) / 12.0, 0.0, 1.0);
    float night = 1.0 - smoothstep(-9.0, -2.0, sunUp), was = v;
    ink = mix(mix(mix(vec3(0.32, 0.66, 0.95), vec3(0.74, 0.48, 0.72), dusk), vec3(0.32, 0.38, 0.80), night), vec3(1.0, 0.54, 0.29), dusk * min(1.0, 1.2 * exp(min(c.y - roof, 0.0) / (0.30 * grid.y))));
    ink = mix(ink, mix(vec3(0.90, 0.94, 0.98), vec3(1.0, 0.70, 0.58), dusk), day * clamp((cloud - 0.56) * 4.0, 0.0, 1.0) * clamp((roof - c.y) / 12.0, 0.0, 1.0));
    vec4 h = four(c.x, c.y, 77.0);
    if (h.x < 0.012) v = max(v, night * (0.35 + 0.65 * h.y) * (0.75 + 0.25 * wave(209.0, h.z * TAU)));
    made(was, vec3(0.90, 0.92, 1.0));
    // the sun, and the moon across from it
    float big = min(grid.y, 0.7 * grid.x);
    vec2 s = vec2(0.5 + 0.84 * sunTurn, 0.42 - 0.34 * sin(clamp(sunUp / 40.0, -0.2, 1.0) * 0.25 * TAU));
    if (sunUp > -6.0 && length(c - s * grid) <= 0.055 * big) { v = 1.75; ink = mix(vec3(1.0, 0.84, 0.38), vec3(1.0, 0.56, 0.24), dusk); }
    vec2 m = vec2(0.5 + 0.84 * (sunTurn > 0.0 ? sunTurn - 1.0 : sunTurn + 1.0), 0.42 - 0.31 * sin(clamp(-sunUp / 25.0, -0.2, 1.0) * 0.25 * TAU));
    if (sunUp < 3.0 && length(c - m * grid) <= 0.045 * big && length(c - m * grid - vec2(0.03 * big, -1.0)) > 0.04 * big) { v = 1.15; ink = vec3(1.0, 0.90, 0.66); }
}

// where one house ends and the next begins; every other one is a little wider
float between(float i, float n) { return floor(grid.x * (floor(i * 0.5) + 0.47 * mod(i, 2.0)) / (floor(n * 0.5) + 0.47 * mod(n, 2.0))); }

void main() {
    vec2 c = floor(qt_TexCoord0 * grid);
    float day = clamp(sunUp / 14.0 + 0.35, 0.0, 1.0), dusk = exp(-pow(sunUp / 7.0, 2.0)), wall = 0.12 + 0.10 * day;
    float n = max(2.0, floor(grid.x / 100.0 + 0.5)), i = 0.0;
    for (; i < n - 1.0; i += 1.0) if (c.x < between(i + 1.0, n)) break;
    float left = i > 0.0 ? between(i, n) + GAP * 0.5 : 0.0, right = i < n - 1.0 ? between(i + 1.0, n) - GAP * 0.5 - 2.0 : grid.x;
    bool iron = mod(i, 2.0) == 1.0;             // this one has the fire escape
    vec4 own = four(i, 3.0, 8.0);
    float top = floor(iron ? grid.y * (0.12 + (i > 1.0 ? 0.07 * own.x : 0.0)) : max(grid.y * (0.24 - (i > 1.0 ? 0.06 * own.x : 0.0)), 27.0));
    sky(c, day, dusk); at = c;
    bool dark = false;                          // behind this pane nobody's up

    if (c.y >= top && c.x >= left && c.x < right) {
        wall += iron ? 0.04 : 0.0;
        vec3 brick = BRICKS[int(mod(i, 4.0))] * (0.92 + 0.16 * hash(floor((c.x + mod(floor(c.y / 3.0), 2.0) * 3.0) / 6.0) + 50.0 * i, floor(c.y / 3.0)));
        ink = brick;
        v = mod(c.y, 3.0) == 0.0 || mod(c.x + mod(floor(c.y / 3.0), 2.0) * 3.0, 6.0) == 0.0 ? wall * 0.6 : wall;
        float columns = max(1.0, floor((right - left - 4.0) / 20.0)), wide = floor((right - left - 5.0) / columns), tall = iron ? 23.0 : 24.0;
        float x0 = left + (iron ? 6.0 : 4.0), y0 = top + 7.0, first = columns > 2.0 ? 1.0 : 0.0;
        float a = x0 + first * wide - 2.0, w = min(wide + 14.0, right - a - 2.0);      // the fire escape
        if (iron) {
            float down = mod(c.y - y0 - 18.0, tall), from = floor((c.y - y0 - 18.0) / tall), j = down / 1.1;
            if (from >= 0.0 && j < 18.0) box(a + w - 8.0 - (mod(from, 2.0) == 1.0 ? j : 17.0 - j) * 0.8, c.y, 2.0, 1.0, 0.5, IRON);
        }
        vec2 cell = vec2(floor((c.x - x0 + 2.0) / wide), floor((c.y - y0 + 2.0) / tall));
        if (cell.x >= 0.0 && cell.x < columns && cell.y >= 0.0) {
            vec2 corner = vec2(x0, y0) + cell * vec2(wide, tall);
            bool odd = mod(cell.x, 2.0) == 1.0;
            size = iron ? (odd ? vec2(17.0, 14.0) : vec2(12.0, 16.0)) : vec2(cell.x == 1.0 ? 16.0 : 12.0, 16.0);
            at = c - corner;
            vec2 mouse = pointer - corner;
            vec4 who = four(cell.x + 16.0 * i, cell.y, 100.0 + tonight), when = four(cell.x + 16.0 * i, cell.y, 31.0);
            // the pointer puts the light on
            bool lit = when.x < homes || (mouse.x >= 0.0 && mouse.y >= 0.0 && mouse.x < size.x && mouse.y < size.y);
            // four by four windows, all different, dealt out another way in each house every night
            float deal = 4.0 * mod(cell.y, 4.0) + mod(cell.x + floor(cell.y / 4.0), 4.0);
            float kind = float((uint(deal) * 5u + 3u) & 15u ^ uint(four(i, floor(cell.x / 4.0), 200.0 + tonight).x * 16.0)), id = floor(who.x * 64.0);
            if (at.x >= 0.0 && at.y >= 0.0 && at.x < size.x && at.y < size.y) {
                if (lit) room(kind, id, who.y < 0.25 ? 0.6 : who.y < 0.5 ? 0.75 : who.y < 0.75 ? 0.95 : 1.1); else { asleep(who.z, day); dark = true; }
                if (iron && odd ? at.x == floor(size.x * 0.5) : at.y == floor(size.y * 0.45)) { v = 0.3 + 0.12 * day; ink = SAND; dark = false; }
            } else {
                if (lit && kind == 2.0) ink = mix(ink, SCREEN, 0.5 * halo(vec2(floor(size.x * 0.5), size.y * 0.4), floor(size.x * 0.7))), v += 0.4 * halo(vec2(floor(size.x * 0.5), size.y * 0.4), floor(size.x * 0.7));
                if (lit && kind == 12.0) v += 0.9 * halo(vec2(size.x - 4.0, 5.0), 9.0);
                if (at.x >= -1.0 && at.y >= -1.0 && at.x <= size.x && at.y <= size.y) ink = SAND, v = (0.3 + 0.12 * day) * (at.y == size.y ? 1.35 : 1.0);
            }
            if (iron) {
                at = vec2(c.x - a, c.y - corner.y);
                if (at.x >= 0.0 && at.x < w) {
                    if (at.y == 13.0 || at.y == 18.0 || at.y > 13.0 && at.y < 18.0 && mod(at.x, 3.0) == 0.0) ink = IRON;
                    if (at.y == 13.0) v = 0.55;
                    if (at.y >= 14.0 && at.y < 18.0 && mod(at.x, 3.0) == 0.0) v = 0.45;
                    if (at.y == 18.0) v = 0.62;
                }
            }
        }
        at = c;
    }
    bool built = c.y >= top && c.x >= left && c.x < right;
    float before = v;
    // along the roof: the cornice, and on the lower houses a water tank or two chimneys
    // (against a bright sky they'd vanish: there the roof's edge catches the light, and what stands on it is dark)
    float bright = max(day, dusk), body = mix(0.3, 0.09, bright), line = mix(0.42, 0.04, bright);
    float edge = left - (i > 0.0 ? 2.0 : 0.0), end = right + (i < n - 1.0 ? 2.0 : 0.0);
    box(edge, top - 3.0, end - edge, 3.0, 0.36 + 0.26 * bright, SAND);
    if (mod(c.x - edge, 4.0) < 2.0) box(edge, top, end - edge, 2.0, 0.36 + 0.14 * bright, SAND);
    if (!iron) {
        float x = floor(mix(left, right, 0.36));
        if (i < 1.0 || own.y > 0.6) {
            if (mod(c.x - x, 4.0) == 0.0) box(x, top - 9.0, 13.0, 6.0, line, WOOD);
            box(x - 1.0, top - 18.0, 15.0, 9.0, mod(c.x - x + 1.0, 3.0) == 0.0 ? body * 0.67 : body, WOOD);
            for (float j = 0.0; j < 5.0; j += 1.0) box(x + j * 1.5 - 1.0, top - 19.0 - j, 15.0 - j * 3.0, 1.0, line, IRON);
        } else {
            box(x, top - 11.0, 7.0, 8.0, body * 0.8, BRICKS[2]); box(x - 1.0, top - 12.0, 9.0, 1.0, line, SAND);
            box(x + 28.0, top - 8.0, 5.0, 5.0, body * 0.8, BRICKS[2]); box(x + 27.0, top - 9.0, 7.0, 1.0, line, SAND);
        }
    }
    // light mode, or it would look like a negative: the houses are ink, and a lit window is bare paper with somebody dark in it
    if (built || v != before) v = mix(v, dark ? mix(0.9, 0.7, day) - 0.5 * v : 0.66 * pow(max(0.0, 1.0 - v / 0.95), 1.3) * (built ? 1.0 - 0.45 * day : 1.0), pale);
    // the washing, across the gaps
    for (float g = max(i, 1.0); g <= min(i + 1.0, n - 1.0); g += 1.0) {
        float x = between(g, n), y = floor(grid.y * 0.5) + (g > 1.0 ? floor(26.0 * own.z) : 0.0);
        y += 58.0 * max(0.0, floor((c.y - y + 4.0) / 58.0));       // more of it further down on tall screens
        if (c.x >= x - 9.0 && c.x <= x + 7.0) box(c.x, y - 1.0 - floor((c.x - x + 9.0) / 9.0), 1.0, 1.0, 0.55, SAND);
        for (float j = 0.0; j < 3.0; j += 1.0) box(x - 7.0 + j * 5.0, y, 4.0, 5.0 + wave(209.0, j + g) * 1.2, j == 0.0 ? 0.8 : j == 1.0 ? 0.55 : 1.1, j == 0.0 ? CLOTH[int(mod(g - 1.0, 2.0)) * 2] : j == 1.0 ? CLOTH[1] : vec3(0.95, 0.93, 0.88));
    }

    // from the drawing's numbers to what dots.frag makes the same colours of
    v = v < 0.3 ? 1.25 * max(v - 0.03, 0.0) : v < 1.0 ? 0.3375 + 0.3425 * (v - 0.3) / 0.7 : min(0.68 + 0.31 * (v - 1.0), 0.985);
    v = -log(1.0 - max(v, 0.0)) / 2.6;
    fragColor = vec4(mix(v, texture(prev, qt_TexCoord0).r, keep), packed_(ink), 1.0);
}
