#version 440
// build: see SHADERS.md
// Ocean waves: the sea from just above the water. Ten swells roll in from the horizon, growing as they come; each is a
// skyline of its own with a bright, broken crest and a darker back, and hides what's behind it. Low light on the horizon
// leaves a path of glints on the water. With music the swell gets a little higher ("gale") and the crests catch more
// light ("thump"); the pointer smooths the water under it.
// Everything goes round a whole number of times in 655.36 seconds, so the clock can start over without a jump.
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
};
layout(binding = 1) uniform sampler2D prev;

const float LAP = 655.36, TAU = 6.2831853;
const float HORIZON = 0.44, SWELLS = 10.0, COMING = 160.0;       // how many swells arrive in a lap

uint pcg(uint v) { uint st = v * 747796405u + 2891336453u; uint w = ((st >> ((st >> 28u) + 4u)) ^ st) * 277803737u; return (w >> 22u) ^ w; }
float hash(vec2 p) { return float(pcg(uint(int(p.x) + 4096) ^ pcg(uint(int(p.y) + 4096)))) / 4294967295.0; }
vec4 four(float a) { uint h = pcg(uint(int(a) + 77)); return vec4(h & 255u, (h >> 8u) & 255u, (h >> 16u) & 255u, h >> 24u) / 255.0; }
float noise(vec2 p) {
    vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
    return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void main() {
    vec2 cell = floor(qt_TexCoord0 * grid);
    vec2 p = vec2(cell.x + 0.5 - 0.5 * grid.x, cell.y + 0.5) / grid.y;
    float turn = time / LAP, d = p.y - HORIZON, v = 0.0;
    float when = turn * COMING, part = fract(when), first = floor(when);
    float s = min(grid.x / grid.y, 1.0);                           // smaller on tall screens
    vec2 sun = vec2(p.x - 0.22 * min(grid.x / grid.y, 1.5), d + 0.035 * s) / s;
    float touch = length(cell - pointer) / grid.y, still_ = exp(-pow(touch / 0.10, 2.0));
    if (d > 0.0) v = 0.12;                                           // far water, before the first swell stands out

    // from the front: the first swell whose skyline is above this dot is the one you see
    for (float j = SWELLS - 1.0; j >= 0.0; j -= 1.0) {
        float near = (j + part) / SWELLS;                           // 0 at the horizon, 1 passing under you
        float base = 0.010 * pow(110.0, near);                       // how far below the horizon it is
        vec4 h = four(mod(first - j, COMING));                      // which swell this is
        float x = p.x / (base + 0.07);                              // along the crest
        float roll = 0.5 + 0.30 * sin(x * 1.15 + (h.x + turn * 37.0) * TAU) + 0.20 * sin(x * 2.9 + (h.y - turn * 53.0) * TAU);
        float lift = pow(roll, 1.5);                                // sharper tops, flatter troughs
        float high = base * 0.36 * (1.0 + 0.3 * gale) * lift * (1.0 - 0.8 * still_);
        float under = d - base + high;                              // how far below this crest the dot is
        if (under < 0.0) continue;
        float face = under / base;                                  // down the front of the swell
        float rough = noise(vec2(x * 7.0 + h.z * 90.0, face * 16.0 - j - part));
        float edge = 0.55 / grid.y + 0.022 * base;
        float crest = exp(-under / edge) * (0.12 + 1.15 * lift) * (0.45 + 0.8 * rough);       // breaks up along the top
        float slope = exp(-face * 5.0) * (0.10 + 0.32 * lift) * (0.35 + 0.9 * rough);
        // the light's path: glints where the water tips towards it
        float path = exp(-pow(sun.x / (0.07 + 0.35 * d / s), 2.0)) * smoothstep(0.45, 0.85, rough) * 0.55 * exp(-d * 2.0);
        float w = 0.025 + crest * (0.8 + 0.5 * thump) + slope + path;
        v = mix(v, w * mix(0.55, 1.0, smoothstep(0.0, 0.3, near)), smoothstep(0.0, 0.12, near)) * (1.0 - 0.6 * still_);
        v += 0.3 * exp(-pow((touch - 0.085) / 0.012, 2.0)) * rough;       // a ripple round the pointer
        break;
    }
    if (d <= 0.0) {
        // the low sun, a little brighter towards the water, and its glow
        float r = length(sun), disc = smoothstep(0.112, 0.105, r);
        v = disc * (0.30 + 2.2 * max(sun.y + 0.06, 0.0)) + (1.0 - disc) * 0.10 * exp(-(r - 0.11) * 9.0);
    }
    v = mix(max(v, 0.0), texture(prev, qt_TexCoord0).r, keep);
    fragColor = vec4(v, 0.0, 0.0, 1.0);
}
