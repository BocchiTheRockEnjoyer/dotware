#version 440
// Jet: for tall screens. A black hole seen almost side-on, its disc a thin bright band across the middle, firing a jet
// straight up and down out of its poles (as real ones do: M87's is about 5,000 light-years long). The disc's far side
// shows as glowing arcs above and below the shadow, its light bent round the hole; a thin photon ring hugs the shadow.
// The jets are narrow beams that widen slowly and shimmer as the plasma streams out, with bright knots travelling along
// them. With music they brighten and stream faster ("gale"), the bass ("thump") swells them, each hit ("kick") flashes
// the core, and fires a bright knot up and down the beams (the last four hits: their ages, seeds and strengths).
// Kept evenly lit, like the other black holes (a real jet coming towards you is brighter than the one going away).
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 grid;      // dots across and down
    float time;     // seconds, already multiplied by the speed
    float keep;     // how much of the last frame is left (smooths the movement)
    float gale;     // 0 calm, 1 while music plays
    vec2 pointer;   // unused here
    float thump;    // the bass as heard, 0..1 (0 when not listening)
    float kick;     // a flash on each hit, fading out
    vec4 sprayAge;  // seconds since each of the last four hits (9: none)
    vec4 spraySeed;
    vec4 sprayPow;  // how hard each hit was, 0.3..1
};
layout(binding = 1) uniform sampler2D prev;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
    vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
    return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}
float fbm(vec2 p) { float s = 0.0, a = 0.5; for (int i = 0; i < 4; i++) { s += a * noise(p); p = p * 2.03 + 17.0; a *= 0.5; } return s / 0.94; }

void main() {
    vec2 cell = floor(qt_TexCoord0 * grid);
    vec2 uv = (cell + 0.5) / grid;
    float aspect = grid.x / grid.y;
    vec2 p = (uv - 0.5) * vec2(aspect, 1.0);          // y down, the screen's height is 1
    float s = min(aspect, 1.0);                        // the screen's width, the scale for the hole and disc
    float t = time;
    float Rh = 0.085 * s;                              // the shadow's radius
    float r = length(p);
    float v = 0.0;

    // ---- the disc, almost edge-on: an ellipse 17% as tall as it is wide, turning (inner parts faster) ----
    float A = 0.48 * s, flat_ = 0.17;
    vec2 q = vec2(p.x, p.y / flat_);                   // round again, in the disc's own plane
    float rd = length(q), ang = atan(q.y, q.x);
    float front = step(0.0, p.y);                      // the near half lies over the shadow, the far half behind it
    float near = 0.0;
    if (rd > 1.5 * Rh && rd < A) {
        float x = rd / A;
        float spin = ang - t * 0.25 * pow(max(x, 0.2), -1.5);
        float gas = pow(fbm(vec2(spin * 3.0, x * 11.0)), 2.0) * 1.4 + 0.1;
        float edge = smoothstep(1.0, 0.6, x) * smoothstep(1.5 * Rh / A, 2.4 * Rh / A, x);
        float d = gas * edge * (0.22 + 0.9 * pow(1.0 - x, 2.5)) * (1.0 + 0.3 * gale + 0.4 * thump);
        if (front > 0.5) near = d; else v += d;
    }
    // ---- the shadow, the photon ring, and the far side of the disc bent up over it and down under it ----
    float shadow = 1.0 - smoothstep(Rh * 0.97, Rh * 1.02, r);
    float ring = exp(-pow((r - 1.08 * Rh) / (0.02 * Rh + 0.5 / grid.y), 2.0)) * 0.9;
    float c = abs(p.y) / max(r, 1e-4);                 // 1 straight above or below the hole, 0 beside it
    float lensed = exp(-pow((r - 1.3 * Rh) / (0.14 * Rh), 2.0)) * (0.05 + 0.95 * pow(c, 2.0))
                   * (0.75 + 0.5 * fbm(vec2(atan(p.y, p.x) * 4.0 - t * 0.6, 3.0))) * (1.0 + 0.4 * gale);
    v += ring + lensed * 0.75;
    v *= 1.0 - shadow;
    v += near;                                         // the disc's near side crosses in front of the shadow
    shadow *= 1.0 - smoothstep(0.02, 0.08, near);     // and shows there in light mode too

    // ---- the jets: out of both poles, to the top and bottom of the screen ----
    float pole = 1.12 * Rh;
    float dist = abs(p.y) - pole;                      // along the jet, from its base
    if (dist > 0.0) {
        float w = (0.007 * s + 0.045 * dist) * (1.0 + 0.35 * thump);       // narrow, widening slowly
        float wob = w * 0.35 * sin(dist * 22.0 - t * 2.2) * smoothstep(0.0, 0.1, dist);   // a slow helical twist
        float xj = (p.x - wob) / w;
        float flow = t * (0.6 + 0.9 * gale);           // the plasma streams outwards
        float side = sign(p.y);
        float tex = fbm(vec2(xj * 1.4 + side * 7.0, dist * 14.0 - flow * 3.0));
        float core = exp(-xj * xj * 1.6);
        float sheath = exp(-xj * xj * 0.35) * 0.35;
        float fall = 1.0 / (1.0 + 9.0 * dist) * smoothstep(0.0, 0.03, dist);
        float jet = (core * (0.35 + 0.7 * tex * tex) + sheath * tex * 0.5) * fall * (0.6 + 0.35 * gale + 0.5 * thump);
        // knots: bright blobs travelling out along the beam, slowing as they go
        for (int k = 0; k < 3; k++) {
            float ph = fract(t * 0.05 + float(k) / 3.0 + side * 0.17);
            float kd = 0.5 * (1.0 - pow(1.0 - ph, 1.6));
            v += exp(-pow((dist - kd) / (0.010 + 0.02 * kd), 2.0)) * core * (1.0 - ph) * 0.35;
        }
        // on each hit, a fast bright knot fires up and down the jets
        for (int i = 0; i < 4; i++) {
            float age = sprayAge[i];
            if (age > 2.0) continue;
            float kd = 0.55 * (1.0 - exp(-age * 1.6));
            v += exp(-pow((dist - kd) / (0.01 + 0.025 * kd), 2.0)) * core * (1.0 - age / 2.0) * (0.4 + 0.6 * sprayPow[i]);
        }
        v += jet;
    }
    // the core flashes on each hit
    v += kick * 0.4 * exp(-pow(r / (2.2 * Rh), 2.0)) * (1.0 - shadow);

    // ---- a few stars ----
    float st = hash(cell + 3.7);
    if (st > 0.994) v += 0.18 + 0.25 * sin(t * (0.5 + st * 3.0) + st * 40.0) * 0.5;

    v = mix(max(v, 0.0), texture(prev, qt_TexCoord0).r, keep);
    fragColor = vec4(v, shadow, 0.0, 1.0);
}
