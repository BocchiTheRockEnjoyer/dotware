#version 440
// Draws each dot from its brightness. The same look as the old web wallpaper.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 grid;
    vec2 res;       // pixels
    float pitch;
    float size;
    float unlit;
    float square;
    float gain;
    float fade;     // darker towards the right, as in the original
    vec4 ink;       // light mode: colour of the hole
    vec4 col;
    vec4 hot;
    vec4 bg;
    float time;     // the wallpaper's clock (stops while it's paused)
    float weather;  // 0 none, 1 rain, 2 snow
    float wet;      // how heavy, 0..1
    float flash;    // storm lightning, 0..1
};
layout(binding = 1) uniform sampler2D field;
float hash(float n) { return fract(sin(n * 12.9898) * 43758.5453); }
// Rain: columns carry falling streaks of dots, brightest at the head; heavier rain, more columns and more streaks
float rain(vec2 c) {
    if (hash(c.x * 1.31 + 7.0) > 0.15 + 0.45 * wet) return 0.0;
    float v = 0.0, len = 3.0 + floor(4.0 * hash(c.x + 9.1)), span = grid.y + 24.0;
    for (float j = 0.0; j < 3.0; j += 1.0) {
        if (j > 0.5 + 2.0 * wet) break;
        float speed = 18.0 + 14.0 * hash(c.x + 3.7 + j), head = mod(hash(c.x + 1.9 + j * 5.3) * span + time * speed, span) - 12.0;
        float d = head - c.y;
        if (d >= 0.0 && d < len) v = max(v, 1.0 - d / len * 0.75);
    }
    return v;
}
// Snow: flakes drift down slowly, swaying, one dot each
float snow(vec2 c) {
    float v = 0.0;
    for (float k = -2.0; k <= 2.0; k += 1.0) {
        float lane = c.x + k;
        if (mod(lane, 2.0) != 0.0 || hash(lane * 0.71 + 2.0) > 0.35 + 0.6 * wet) continue;
        for (float j = 0.0; j < 3.0; j += 1.0) {
            float ph = hash(lane * 3.1 + j * 17.0), span = grid.y + 6.0;
            float y = floor(mod(ph * span + time * (2.5 + 2.0 * hash(lane + j)), span)) - 3.0;
            float x = lane + floor(sin(time * 0.8 + ph * 6.283) * 1.6 + 0.5);
            if (x == c.x && y == c.y) v = 1.0;
        }
    }
    return v;
}
void main() {
    vec2 px = qt_TexCoord0 * res;
    vec2 c = floor(px / pitch);
    float fc = clamp(1.0 + 0.15 * min(1.0, fade / 50.0) - (c.x / grid.x) * 1.05 * fade / 100.0, 0.1, 1.0);
    vec4 fv = texture(field, (c + 0.5) / grid);
    float e = fv.r * gain * fc;
    float v = 1.0 - exp(-e);
    vec2 q = abs(fract(px / pitch) - 0.5) * 2.0;
    float dd = mix(length(q), max(q.x, q.y), square);
    float r = mix(0.18 + 0.12 * unlit, size, pow(v, 0.75));
    float a = smoothstep(-0.9, 0.9, (r - dd) * pitch * 0.5);        // softly edged dots
    float lt = smoothstep(0.25, 0.75, dot(bg.rgb, vec3(0.333)));
    vec3 off = bg.rgb + vec3(mix(0.11, -0.14, lt)) * unlit;
    vec3 low = mix(col.rgb * 0.38, mix(bg.rgb, col.rgb, 0.72), lt);
    vec3 k = v < 0.22 ? mix(off, low, v / 0.22) : v < 0.68 ? mix(low, col.rgb, (v - 0.22) / 0.46) : mix(col.rgb, hot.rgb, (v - 0.68) / 0.32);
    float vis = max(step(0.004, v), step(0.001, unlit));
    // light mode: the hole stays dark, so the shape still reads as a black hole
    float h = step(0.5, fv.g) * lt;
    float ah = clamp((0.86 - dd) * pitch * 0.5 + 0.5, 0.0, 1.0);
    vec3 outc = mix(bg.rgb, k, a * vis);
    outc = mix(outc, mix(bg.rgb, ink.rgb, ah), h);
    // the weather where you are: small grey dots over the picture
    if (weather > 0.5) {
        float w = weather < 1.5 ? rain(c) : snow(c);
        if (w > 0.0) {
            float aw = smoothstep(-0.9, 0.9, ((weather < 1.5 ? 0.42 : 0.5) - dd) * pitch * 0.5);     // a small, softly edged dot
            vec3 drop = mix(vec3(0.78), vec3(0.32), lt);
            outc = mix(outc, drop, aw * w * (0.55 + 0.25 * wet));
        }
    }
    outc = mix(outc, mix(outc + vec3(0.10), outc * 0.9, lt), flash);     // lightning
    fragColor = vec4(outc, 1.0) * qt_Opacity;
}
