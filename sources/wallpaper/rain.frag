#version 440
// build: see SHADERS.md (integer hashing, which GLSL 100 es lacks)
// Rain: drops fall on wet ground that reaches back to a horizon. The ground is split into rows, each nearer one wider, and
// a row into patches. Each patch gets one drop at a time: it falls as a short streak, lands somewhere in the patch, throws
// up a little crown and leaves a ring that widens and fades. So a dot only has to look at one patch in each row.
// While music plays it rains a little harder ("gale"), and the bass ("thump") brightens the rings. "wet" is how hard it
// rains where you are, if the weather is shown. The pointer is an umbrella.
// Every patch goes round a whole number of times in 655.36 seconds, so the clock can start over without a jump.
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
    float wet;      // real rain, 0..1
    float stride;   // seconds since the last frame, multiplied by the speed too
};
layout(binding = 1) uniform sampler2D prev;

const float LAP = 655.36;
const float HORIZON = 0.66;
const float ROWS = 14.0;
const float FIRST = 0.010, STEP = 1.29;     // how far below the horizon the first row starts, and how much wider each one is

uint pcg(uint v) { uint st = v * 747796405u + 2891336453u; uint w = ((st >> ((st >> 28u) + 4u)) ^ st) * 277803737u; return (w >> 22u) ^ w; }
vec4 four(float a, float b, float c) {       // four random numbers for a patch
    uint h = pcg(uint(int(a) + 4096) ^ pcg(uint(int(b)) ^ pcg(uint(int(c)))));
    return vec4(h & 255u, (h >> 8u) & 255u, (h >> 16u) & 255u, h >> 24u) / 255.0;
}

void main() {
    vec2 cell = floor(qt_TexCoord0 * grid);
    vec2 p = vec2(cell.x + 0.5 - 0.5 * grid.x, cell.y + 0.5) / grid.y;      // x from the middle, y down; the height is 1
    float dot_ = 1.0 / grid.y, d = p.y - HORIZON, v = 0.0;
    float hard = min(0.7 + 0.15 * gale + 0.3 * wet, 1.0);

    // the ground: a sheen that fades towards you, and mist along the horizon
    v += d > 0.0 ? 0.02 + 0.08 * exp(-d * 12.0) : 0.10 * exp(d * 14.0);

    for (float j = 0.0; j < ROWS; j += 1.0) {
        float far = FIRST * pow(STEP, j), deep = far * (STEP - 1.0), wide = far * 1.25;      // the row's top edge, height and patch width
        float lean = 0.05 * (HORIZON + far - p.y);                     // the rain slants
        float px = p.x + max(lean, 0.0), i = floor(px / wide + 0.37 * j);
        if (d > far + deep) continue;                                  // nearer rows only: nothing falls below where it lands
        vec4 own = four(i, j, 911.0);
        float rounds = floor(LAP / (1.5 + 0.9 * own.x));               // a drop every 1.5 to 2.4 seconds
        float when = time / LAP * rounds + own.y, n = mod(floor(when), rounds), age = fract(when) * LAP / rounds;
        vec4 h = four(i, j, n);
        float depth = j / (ROWS - 1.0);                                // 0 far, 1 near
        if (h.w > hard - 0.25 * depth) continue;
        vec2 land = vec2((i - 0.37 * j + 0.38 + 0.24 * h.x) * wide, far + deep * (0.35 + 0.3 * h.y));
        float fall = 0.75, y = d - land.y, x = px - land.x;           // y below where it lands
        float before = fall - age;                                     // seconds until it lands
        if (before > 0.0) {
            float speed = 0.7 + 0.6 * depth, tail = max(0.03 + 0.07 * depth, speed * stride);
            float up = -y - before * speed;                            // how far up the streak this dot is
            if (up > -dot_ && up < tail && abs(x) < 0.5 * dot_)
                v += pow(1.0 - up / tail, 1.5) * (0.35 + 1.1 * depth);
        } else {
            float since = -before, life = 0.7 + 0.5 * depth;
            if (since < life) {
                // the ring, seen at a slant
                float big = wide * (0.20 + 0.22 * h.z) * (1.0 - exp(-since * 3.0)), r = length(vec2(x, y * 3.0));
                float thick = 0.7 * dot_ + 0.03 * wide * since, fade = 1.0 - since / life;
                v += exp(-pow((r - big) / thick, 2.0)) * fade * fade * (0.5 + 0.7 * depth) * (1.0 + 0.8 * thump);
                // the crown: a few dots thrown up
                float hop = since / (0.22 + 0.14 * depth);
                if (hop < 1.0 && j > 4.0) {
                    float side = floor(x / dot_ + 0.5), k = abs(side), reach = 1.0 + floor(hop * (1.0 + 4.0 * depth));
                    float top = (0.02 + 0.05 * depth) * 4.0 * hop * (1.0 - hop) * (k == 0.0 ? 1.0 : 0.6);
                    if ((k == reach || k == 0.0) && abs(-y - top) < 0.6 * dot_) v += 0.7 * (1.0 - hop);
                }
            }
        }
    }
    // the pointer keeps the rain off a small patch below it
    vec2 u = (cell - pointer) / grid.y;
    float under = smoothstep(0.075, 0.06, abs(u.x)) * smoothstep(-0.03, 0.0, u.y + 0.35 * abs(u.x)) * smoothstep(0.3, 0.05, u.y);
    v *= 1.0 - 0.9 * under;
    v += 0.45 * step(abs(u.x), 0.07) * step(abs(u.y + 0.04 - 6.0 * u.x * u.x), 0.6 * dot_);       // and its rim
    v = mix(max(v, 0.0), texture(prev, qt_TexCoord0).r, keep);
    fragColor = vec4(v, 0.0, 0.0, 1.0);
}
