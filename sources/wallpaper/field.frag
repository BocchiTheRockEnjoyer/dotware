#version 440
// build: qsb --glsl "300es,330" --hlsl 50 --msl 12 (it uses integer hashing, which GLSL 100 es lacks)
// The black hole's dots, one pixel per dot. Recreates the old web wallpaper's particles: each one starts somewhere in the
// disc, spirals inwards faster and faster, and piles up at the edge of the hole. Where a particle is depends only on the
// time, so nothing has to be stored: every dot looks up the few particles that can be near it.
// The previous frame is fed back in and faded, which gives the same short glowing trails.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 grid;      // dots across and down
    float time;     // seconds, already multiplied by the speed
    float keep;     // how much of the last frame is left
    float inject;   // how strongly new particles light up
    float holeSize; // hole radius as a share of the width
    float bend;
    float ring;
    float stars;
    float spread;
    float flat_;
    float tilt;
    vec2 centre;
    float grow;     // how wide each particle is drawn (1 normally; more while diving in, so they streak)
};
layout(binding = 1) uniform sampler2D prev;

const float EDGE = 1.22;        // particles end here, in hole radii
const float K = 0.211;          // inward speed: dr/dt = -K (r - EDGE)^0.2
const float ROW = 0.01;         // seconds between particle rows
const float PER = 7.0;          // particles in each row (700 a second, about 14000 in the disc)
const float TAU = 6.2831853;

uint pcg(uint v) { uint st = v * 747796405u + 2891336453u; uint w = ((st >> ((st >> 28u) + 4u)) ^ st) * 277803737u; return (w >> 22u) ^ w; }
float hash(vec2 p) { return float(pcg(uint(int(p.x)) * 1597334677u ^ pcg(uint(int(p.y)) + 3812015801u))) / 4294967295.0; }
float hashi(float a, float b) { return float(pcg(pcg(uint(a)) ^ uint(b) * 2654435761u)) / 4294967295.0; }

// time left before a particle at radius r reaches the edge, and back
float sigma(float r) { return pow(max(r - EDGE, 0.0), 0.8) / (0.8 * K); }
float radiusAt(float s) { return EDGE + pow(max(s, 0.0) * 0.8 * K, 1.25); }
// orbits follow Kepler: the angular speed falls as r^-1.5 (same speed as before at the inner edge)
float spin(float r) { return 1.79 * pow(max(r, 0.5), -1.5); }
// how far a particle at radius r still turns before it reaches the edge
float turns(float r) {
    float s1 = pow(max(r - EDGE, 0.0), 0.8), h = s1 / 6.0, a = 0.0;
    for (int i = 0; i <= 6; i++) { float w = (i == 0 || i == 6) ? 1.0 : (i % 2 == 1 ? 4.0 : 2.0); a += w * spin(EDGE + pow(float(i) * h, 1.25)); }
    return a * h / 3.0 / (0.8 * K);
}

const float PLUNGE = 0.55;      // seconds a particle takes to spiral from the edge to the shadow
// how long after passing the edge a plunging particle is at radius r
float plungeAge(float r) { return PLUNGE * pow(clamp((EDGE - r) / (EDGE - 0.98), 0.0, 1.0), 1.0 / 1.6); }

// the light this dot gets from the particles of one row, now at radius r, still to turn tr before the edge
// (negative once past it), dimmed by "dim"
float row(vec2 cell, vec2 ctr, float Rh, float c, float s, float q, float b2, float r, float tr, float jm, float thc, float dim) {
    float e = 0.0;
    // the angle a particle needs to be at this dot now, then the nearest particles in the row
    float m0 = floor((thc + tr) / TAU * PER);
    for (float k = -1.0; k <= 1.0; k += 1.0) {
        float m = m0 + k, mm = mod(m, PER);
        float id = jm * PER + mm; float h1 = hashi(id, 1.0), h2 = hashi(id, 2.0), h3 = hashi(id, 3.0), h4 = hashi(id, 4.0);
        float out_ = (2.2 + 6.5 * pow(h1, 1.4)) * spread;
        if (r > EDGE + out_) continue;           // not born yet
        float uu = 1.0 - pow(max(r - EDGE, 0.0) / out_, 0.8);
        float th = (m + h2) / PER * TAU - tr;
        float X = r * cos(th), Z = r * sin(th);
        float x = X, y = Z * q + (h4 - 0.5) * 0.12;
        float R = sqrt(x * x + y * y) + 1e-4, back = clamp(-Z * 1.2 + 0.15, 0.0, 1.0);
        float Lp = (R + sqrt(R * R + 4.0 * b2 * back)) / 2.0;
        if (Z < 0.0 && Lp < 1.02) continue;       // hidden behind the hole
        x *= Lp / R; y *= Lp / R;
        vec2 p = ctr + vec2(x * c - y * s, x * s + y * c) * Rh;
        float pw = 1.45 * max(grow, 1.0);
        vec2 t = max(vec2(0.0), 1.0 - abs(p - cell) / pw) / 1.45;       // a little wider than one dot, so particles glide instead of hopping
        float a = (0.35 + 0.65 * pow(h3, 1.6)) * min(1.0, uu * 6.0) * pow(3.2 / (r + 1.2), 1.25);
        e += a * t.x * t.y * max(grow, 1.0) * dim;  // spread wider while diving, so a bit brighter to make up
    }
    return e;
}

void main() {
    vec2 cell = floor(qt_TexCoord0 * grid);
    float Rh = max(2.0, holeSize * grid.x), c = cos(tilt), s = sin(tilt), q = 1.0 - flat_, b2 = 1.15 * bend;
    vec2 ctr = centre * grid;

    // where this dot is in the disc (radius and angle), undoing the tilt, the flattening and the bending of light
    vec2 d = cell - ctr;
    vec2 u = vec2(d.x * c + d.y * s, -d.x * s + d.y * c) / Rh;
    float L = length(u) + 1e-4, rc, thc;
    if (u.y >= 0.0) { vec2 P = vec2(u.x, u.y / q); rc = length(P); thc = atan(P.y, P.x); }
    else {
        float back = 1.0;
        for (int i = 0; i < 3; i++) { float R = max(L - b2 * back / L, 1e-3); back = clamp(-(u.y * R / L) / q * 1.2 + 0.15, 0.0, 1.0); }
        float R = max(L - b2 * back / L, 1e-3); vec2 w = u * (R / L); vec2 P = vec2(w.x, w.y / q); rc = length(P); thc = atan(P.y, P.x);
    }

    float e = 0.0;
    if (rc > 0.95 && rc < 12.0) {
        float dr = 1.6 * max(grow, 1.0) / Rh;
        // the disc: rows of particles that are within about a dot and a half of this radius now
        if (rc > EDGE - 0.05) {
            float sLo = sigma(rc - dr), sHi = sigma(rc + dr);
            float j0 = floor((time + sLo) / ROW), j1 = min(floor((time + sHi) / ROW), j0 + 90.0);
            for (float j = j0; j <= j1; j += 1.0) {
                float jm = mod(j, 65536.0);
                float left = (j + hashi(jm, 17.0)) * ROW - time;     // time until this row reaches the edge
                if (left < 0.0) continue;
                float r = radiusAt(left);
                e += row(cell, ctr, Rh, c, s, q, b2, r, turns(r), jm, thc, 1.0);
            }
        }
        // the plunge: past the edge (the innermost stable orbit) no orbit holds, so each particle whips round in a
        // tightening spiral down to the shadow, fading as it goes (its light loses energy climbing out: redshift)
        if (rc < EDGE + dr) {
            float aLo = plungeAge(rc + dr), aHi = plungeAge(rc - dr);
            float j0 = floor((time - aHi) / ROW) - 1.0, j1 = min(floor((time - aLo) / ROW) + 1.0, j0 + 40.0);
            for (float j = j0; j <= j1; j += 1.0) {
                float jm = mod(j, 65536.0);
                float age = time - (j + hashi(jm, 17.0)) * ROW;     // time since this row passed the edge
                if (age < 0.0 || age > PLUNGE) continue;
                float f = age / PLUNGE;
                float r = EDGE - (EDGE - 0.98) * pow(f, 1.6);
                e += row(cell, ctr, Rh, c, s, q, b2, r, -TAU * 1.5 * pow(f, 1.25), jm, thc, pow(1.0 - f, 1.5));
            }
        }
    }
    float v = texture(prev, qt_TexCoord0).r * keep + e * inject;

    // the bright ring hugging the hole, and a few faint stars, as in the original
    float dd = length(cell + 0.5 - ctr) / Rh, wd = max(0.085 / max(grow, 1.0), 0.62 / Rh);    // the ring stays crisp as it grows
    float glow = exp(-pow((dd - 1.14) / wd, 2.0)) * 0.95 + (dd > 1.1 ? exp(-max(0.0, dd - 1.14) * 4.2) * 0.16 : 0.0);
    if (glow > 0.02) v = max(v, glow * ring);
    float hs = hash(cell + 3.0);
    if (dd > 1.3 && hs > 1.0 - 0.012 * stars) v = max(v, (0.05 + 0.16 * fract(hs * 91.0)) * (0.75 + 0.25 * sin(time * 1.3 + hs * 40.0)));
    // the hole's shadow: inside the ring and not lit by the disc in front
    float hole = step(dd, 1.42) * step(v, 0.035);    // dark cells inside the ring, including the thin gaps beside the hole
    fragColor = vec4(v, hole, 0.0, 1.0);
}
