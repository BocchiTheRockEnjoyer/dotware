#version 440
// Dunes: a slow weather of dots at the foot of the screen. Rolling hills of haze drift sideways, a few stray dots hang
// above them, and the pointer parts them as it passes. "gale" goes from 0 (calm) to 1 while music plays: the hills rise
// a little and the haze thickens (the time itself runs faster too, set from QML). When the music can be heard as well,
// "thump" (the bass) lifts and brightens the dunes, "kick" makes the crests flare on each hit, and each hit throws a
// spray of sparks up from the crests (the last four sprays: their ages, seeds and strengths).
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
float fbm(vec2 p) { float s = 0.0, a = 0.5; for (int i = 0; i < 5; i++) { s += a * noise(p); p = p * 2.03 + 17.0; a *= 0.5; } return s / 0.97; }

void main() {
    vec2 cell = floor(qt_TexCoord0 * grid);
    vec2 uv = (cell + 0.5) / grid;               // 0..1, y downwards
    float x = uv.x * grid.x / grid.y, t = time;
    // the skyline: two layers of hills, the far one fainter
    float far = 0.60 - 0.10 * gale - 0.05 * thump + 0.10 * (fbm(vec2(x * 0.7 + t * 0.003, 3.1)) - 0.5);
    float near = 0.74 - 0.09 * gale - 0.07 * thump + 0.12 * (fbm(vec2(x * 1.6 - t * 0.008, 7.7)) - 0.5);
    float horizon = far;
    float inFar = smoothstep(-0.01, 0.06, uv.y - far), inNear = smoothstep(-0.01, 0.10, uv.y - near);
    float below = uv.y - far;
    float body = inFar;
    // haze, stretched sideways and folded over itself: this is what drifts
    vec2 q = vec2(x * 2.2 - t * 0.03, uv.y * 9.0);
    vec2 w = vec2(fbm(q + vec2(0.0, t * 0.02)), fbm(q + vec2(5.2, -t * 0.013)));
    float haze = fbm(q + (2.0 + 1.4 * gale) * w);
    haze = smoothstep(0.34, 0.86, haze); haze *= haze;           // dark gaps between the drifts
    // far hills: sparse and dim; near hills: full, with their crests catching the light
    float crest = exp(-pow((uv.y - near) / 0.025, 2.0)) * (0.5 + 0.5 * haze) * (1.0 + 2.5 * kick);
    float v = inFar * (1.0 - inNear) * (0.03 + 0.35 * haze)
            + inNear * (0.07 + (0.75 + 0.6 * gale + 0.7 * thump + 0.5 * kick) * haze * (0.5 + 0.5 * smoothstep(0.0, 0.3, uv.y - near)))
            + crest * 0.25;
    // stray dots above the hills, thinner higher up, slowly breathing
    float h = hash(cell);
    float stray = step(0.994, h) * smoothstep(horizon - 0.5, horizon, uv.y) * (0.55 + 0.45 * sin(t * 0.7 + hash(cell + 3.0) * 6.283));
    v += stray * 0.5 * (1.0 - body);
    // while music plays, embers rise out of the dunes, thinning out as they climb
    float climb = t * 0.9 + hash(vec2(cell.x, 7.0)) * 40.0;          // each column of embers at its own pace
    float ember = step(1.0 - 0.009 * gale, hash(vec2(cell.x, cell.y + floor(climb)))) * gale
                * smoothstep(horizon - 0.42, horizon + 0.02, uv.y) * (1.0 - inFar);
    v += ember * 0.9;
    // sprays: on each hit, some columns shoot a spark up from the crest; it slows as it climbs and fades out
    for (int i = 0; i < 4; i++) {
        float age = sprayAge[i];
        if (age > 1.3) continue;
        float hc = hash(vec2(cell.x, spraySeed[i]));
        if (hc < 1.0 - 0.06 * sprayPow[i]) continue;                    // harder hits, more sparks
        float speed = 0.35 + 0.35 * hash(vec2(cell.x + 5.0, spraySeed[i]));  // fraction of the screen per second
        float y = near - 0.02 - speed * (age - 0.35 * age * age);
        float d = abs(uv.y - y) * grid.y;                                   // in dots
        v += step(d, 0.75) * (1.0 - age / 1.3) * (0.6 + 0.6 * sprayPow[i]) * (1.0 - inNear * 0.6);
    }
    // the pointer parts the dots, which bank up around it
    float r = length(cell - pointer) / grid.y;
    float hole = smoothstep(0.045, 0.11, r);
    float bank = exp(-pow((r - 0.1) / 0.02, 2.0)) * body;
    v = v * mix(1.0, hole, body * 0.92) + bank * 0.35 * haze;
    v = mix(max(v, 0.0), texture(prev, qt_TexCoord0).r, keep);
    fragColor = vec4(v, 0.0, 0.0, 1.0);
}
