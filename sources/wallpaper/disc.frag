#version 440
// The accretion disc, from inside it: where the "Black hole → Disc" dive comes out. We're just above the disc's plane, so
// the glowing gas spreads out below us to a bright horizon line, streaming sideways as it orbits the hole, drawn out
// into long filaments (orbits shear the gas: the inner parts lap the outer ones). Above the horizon, a faint glow (the
// far side of the disc, its light bent over the top) and the stars.
// With music, the gas flows faster and glows brighter ("gale"); the bass ("thump") makes the horizon pulse and the gas
// churn harder; and each hit sets off a flare (a bright knot that flashes and streams away with the orbit; real discs
// flare like this, Sagittarius A* several times a day) and sends a ripple across the disc from the horizon towards you.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 grid;      // dots across and down
    float time;     // seconds, already multiplied by the speed (runs faster with music)
    float keep;     // how much of the last frame is left
    float gale;     // 0 calm, 1 while music plays
    float thump;    // the bass as heard, 0..1
    float kick;     // a flash on each hit, fading out
    vec4 sprayAge;  // seconds since each of the last four hits (9: none)
    vec4 spraySeed;
    vec4 sprayPow;  // how hard each hit was, 0.3..1
    float horizon;  // where the horizon sits, 0 top .. 1 bottom
};
layout(binding = 1) uniform sampler2D prev;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
    vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
    return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}
float fbm(vec2 p) { float s = 0.0, a = 0.5; for (int i = 0; i < 5; i++) { s += a * noise(p); p = p * 2.03 + 17.0; a *= 0.5; } return s / 0.97; }

void main() {
    vec2 cell = floor(qt_TexCoord0 * grid);
    vec2 uv = (cell + 0.5) / grid;
    float aspect = grid.x / grid.y, x = (uv.x - 0.5) * aspect, t = time;
    float below = uv.y - horizon;
    float v = 0.0;
    if (below > 0.0) {
        // the disc's surface in perspective: a row this far below the horizon shows gas at depth z. The pattern is laid out
        // on log(depth), so it keeps the same amount of detail all the way to the horizon instead of crowding into stripes
        float z = 0.12 / below, lz = log(z);
        float side = x * z / (0.6 + 0.4 * z);                       // sideways, squeezed a little with distance
        // orbiting: the gas streams sideways, inner (farther) rings faster than outer ones, so it shears into filaments
        float flow = t * (0.35 + 0.12 * lz);
        vec2 q = vec2(side * 4.0 - flow * 2.0, lz * 1.7);       // streaming right: the near side of the black hole turns that way
        vec2 w = vec2(fbm(q * 0.7 + vec2(0.0, t * 0.05)), fbm(q * 0.7 + vec2(4.3, -t * 0.04)));
        float gas = fbm(q * vec2(0.55, 1.0) + (2.6 + 1.8 * thump) * (w - 0.5));
        gas = smoothstep(0.38, 0.85, gas);
        float hot = gas * gas * (0.7 + 0.45 * gale + 0.9 * thump);
        // farther away it all blends into the bright line of the horizon
        float far = exp(-below * 14.0);
        v = mix(hot, 0.5 + 0.25 * gale + 0.6 * thump, far * 0.75);
        // flares: on each hit, a bright knot at a spot in the disc, flashing and streaming away with the orbit
        for (int i = 0; i < 4; i++) {
            float age = sprayAge[i];
            if (age > 1.6) continue;
            float fx = (hash(vec2(spraySeed[i], 1.0)) - 0.5) * aspect * 0.9, fy = 0.05 + 0.2 * hash(vec2(spraySeed[i], 2.0));
            vec2 d = vec2((x - fx - age * 0.12) * 0.6, below - fy) / (0.035 + 0.05 * fy);
            float knot = exp(-dot(d, d) * 0.6) * (1.0 - age / 1.6) * (0.9 + 1.0 * sprayPow[i]);
            v += knot * (1.0 + 2.5 * exp(-age * 6.0));
            // the ripple: a bright wave running across the disc from the horizon towards you, lighting up the gas it crosses
            float at = age * age * 0.9 + age * 0.12;                         // speeds up as it comes closer (perspective)
            float wave = exp(-pow((below - at) / (0.006 + 0.03 * at), 2.0)) * (1.0 - age / 1.6) * sprayPow[i];
            v += wave * (0.35 + 0.9 * gas);
        }
    } else {
        float up = -below;
        // the far side of the disc, its light bent up over the top: a soft glow hugging the horizon
        v = exp(-up * (22.0 - 8.0 * thump)) * (0.45 + 0.2 * gale + 0.5 * thump) + exp(-up * 5.0) * (0.06 + 0.08 * thump);
        // the stars
        float h = hash(cell + 7.0);
        if (h > 0.993) v = max(v, (0.06 + 0.18 * fract(h * 91.0)) * (0.75 + 0.25 * sin(t * 1.1 + h * 40.0)));
    }
    v += kick * 0.5 * exp(-abs(below) * 12.0);           // the horizon flashes on each hit
    v = mix(max(v, 0.0), texture(prev, qt_TexCoord0).r, keep);
    fragColor = vec4(v, 0.0, 0.0, 1.0);
}
