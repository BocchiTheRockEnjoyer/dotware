#version 440
// build: see SHADERS.md (integer hashing, which GLSL 100 es lacks)
// Starfield: you drift slowly through the stars. There are five shells of them, each coming closer and passing in its turn,
// so near stars move faster than far ones; a soft band of haze (the Milky Way) lies behind. Some stars twinkle, and the
// brightest have a small cross. With music the haze and the twinkling get a little brighter ("gale", "thump").
// Each shell goes round a whole number of times in 655.36 seconds, so the clock can start over without a jump.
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
};
layout(binding = 1) uniform sampler2D prev;

const float LAP = 655.36, TAU = 6.2831853;
const float SHELLS = 5.0, ROUNDS = 8.0;      // each shell takes 82 seconds to come and pass

uint pcg(uint v) { uint st = v * 747796405u + 2891336453u; uint w = ((st >> ((st >> 28u) + 4u)) ^ st) * 277803737u; return (w >> 22u) ^ w; }
vec4 four(vec2 a, float b) {
    uint h = pcg(uint(int(a.x) + 4096) ^ pcg(uint(int(a.y) + 4096) ^ pcg(uint(int(b)))));
    return vec4(h & 255u, (h >> 8u) & 255u, (h >> 16u) & 255u, h >> 24u) / 255.0;
}
float noise(vec2 p) {
    vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
    return mix(mix(four(i, 5.0).x, four(i + vec2(1.0, 0.0), 5.0).x, f.x), mix(four(i + vec2(0.0, 1.0), 5.0).x, four(i + vec2(1.0, 1.0), 5.0).x, f.x), f.y);
}
float fbm(vec2 p) { return (noise(p) + 0.5 * noise(p * 2.03 + 17.0) + 0.25 * noise(p * 4.1 + 31.0)) / 1.75; }

void main() {
    vec2 cell = floor(qt_TexCoord0 * grid), centre = vec2(0.42, 0.46) * grid;
    float unit = min(grid.x, grid.y);
    vec2 p = cell + 0.5 - centre;                        // in dots, from the point we drift towards
    float turn = time / LAP, v = 0.0;

    // the haze: a slanting band, dark dust along its middle, turning over very slowly
    vec2 q = p / unit, drift = 0.35 * vec2(cos(turn * TAU), sin(turn * TAU));
    float along = q.x * 0.87 - q.y * 0.5, off = q.x * 0.5 + q.y * 0.87 - 0.06;
    float cloud = fbm(vec2(along * 3.0, off * 5.0) + drift + 40.0);
    off += 0.25 * (cloud - 0.5);
    float band = exp(-pow(off / 0.2, 2.0));
    float dust = smoothstep(0.38, 0.62, fbm(vec2(along * 3.5 + 9.0, off * 11.0) - drift + 60.0)) * exp(-pow(off / 0.1, 2.0));
    v += band * smoothstep(0.25, 0.85, cloud) * (1.0 - 0.8 * dust) * (0.26 + 0.10 * gale + 0.08 * thump);

    for (float s = 0.0; s < SHELLS; s += 1.0) {
        float when = turn * ROUNDS + s / SHELLS, n = mod(floor(when), ROUNDS), near = fract(when);
        float zoom = unit * 0.075 / (1.0 - 0.8 * near);  // the size of a patch of sky with one star, in dots; it grows as it nears
        vec2 at = p / zoom, id = floor(at);
        vec4 h = four(id, n * 8.0 + s);
        vec2 gap = abs((id + 0.2 + 0.6 * h.xy) * zoom - p);
        float bright = pow(h.z, 5.0);                    // a few bright ones, many faint
        float shown = smoothstep(0.0, 0.2, near) * smoothstep(1.0, 0.85, near);
        float beat = sin((turn * (90.0 + floor(200.0 * h.w)) + h.x) * TAU);
        float light = (0.09 + 0.16 * h.z + 1.1 * bright) * (1.0 + (0.35 + 0.25 * thump) * beat) * shown;
        vec2 soft = smoothstep(1.0, 0.0, gap);           // shared between the dots around it, so it glides
        v += soft.x * soft.y * light * 1.2;
        if (bright > 0.7) v += (soft.x * exp(-gap.y * 0.8) + soft.y * exp(-gap.x * 0.8)) * light * 0.3;
    }
    v = mix(max(v, 0.0), texture(prev, qt_TexCoord0).r, keep);
    fragColor = vec4(v, 0.0, 0.0, 1.0);
}
