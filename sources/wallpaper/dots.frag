#version 440
// Draws each dot from its brightness. The same look as the old web wallpaper. While diving (black hole into dunes),
// "sand" blends from the black hole's picture (field) to the dunes' (field2).
// Built twice: with OVER defined it's dots-over.frag.qsb, for when something lies over the dots (over.frag).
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
    vec2 ptr;       // the pointer, in pixels
    float pull;     // 0 off; how strongly the dots part around it
    float sand;     // 0 black hole only, 1 dunes only
    vec2 sandFocus; // while diving, the dunes come towards you from this point (in dots)...
    float sandScale;// ...this much enlarged (1 = normal)...
    float sandDrop; // ...and this many dots lower, rising into place
    float time;     // the wallpaper's clock (stops while it's paused)
    float weather;  // 0 none, 1 rain, 2 snow
    float wet;      // how heavy, 0..1
    float flash;    // storm lightning, 0..1
    float paint;    // scenes that say what colour each dot has: 0 yours all the same, 1 theirs
#ifdef OVER
    vec2 overGrid;  // the size of "over"
    float cleared;  // 1: an animation has the screen to itself, so the black hole makes way
#endif
};
layout(binding = 1) uniform sampler2D field;
layout(binding = 2) uniform sampler2D field2;
#ifdef OVER
layout(binding = 3) uniform sampler2D over;     // another dot to show here, light to add, and how much to leave out (over.frag)
#endif
// a scene's own colour of a dot: hue and saturation in blue, and how bright it is, below a half, in green (packed_() in train.frag)
vec3 own(vec4 f) {
    float n = floor(f.b + 0.5) - 1.0, hue = floor(n / 31.0) / 64.0 * 6.0, sat = mod(n, 31.0) / 30.0;
    vec3 c = clamp(abs(mod(vec3(hue, hue + 4.0, hue + 2.0), 6.0) - 3.0) - 1.0, 0.0, 1.0);
    return f.g / 0.49 * mix(vec3(1.0), c, sat);
}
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
    // The pointer is a small black hole of its own. It bends the light of what's behind it, like a point mass: a dot at
    // distance r from it shows what is really at r - RE^2/r along the same line (RE: the Einstein radius). So the picture
    // stretches round it, and just outside the shadow there's a flipped second image. In the middle the shadow, edged by
    // a thin photon ring.
    // (worked out per dot, from its centre, so dots are lit or dark whole, like everywhere else)
    vec2 c = floor(px / pitch), pc = (c + 0.5) * pitch;
    vec2 dp = pc - ptr; float pr = length(dp);
    float RE = 0.032 * res.y, rsh = 0.5 * RE;
    vec2 seen = pc - pull * dp * (RE * RE) / max(pr * pr, rsh * rsh);
    vec2 cs = floor(seen / pitch);
#ifdef OVER
    vec4 o = texture(over, (c + 0.5) / overGrid);
    cs += floor(o.rg + 0.5);
#endif
    float shadow = pull * step(pr, rsh);
    float photon = pull * exp(-pow((pr - rsh * 1.12) / (0.14 * rsh), 2.0));
    float fc = clamp(1.0 + 0.15 * min(1.0, fade / 50.0) - (c.x / grid.x) * 1.05 * fade / 100.0, 0.1, 1.0);
    vec2 c2 = sandFocus + (cs - sandFocus) / sandScale - vec2(0.0, sandDrop);
    vec4 fa = texture(field, (cs + 0.5) / grid), fb = texture(field2, (floor(c2) + 0.5) / grid);
    fb.r *= step(0.0, c2.y);                                             // nothing above the dunes' own top edge
    vec4 fv = vec4(mix(fa.r, fb.r, sand), fa.g * (1.0 - sand), 0.0, 1.0);
    // lensing also changes brightness: the picture is concentrated (brighter) near the Einstein ring, and the flipped
    // inner image is squeezed and dimmer. For a point lens that's 1 / |1 - (RE/r)^4|.
    float mag = mix(1.0, min(2.6, 1.0 / max(abs(1.0 - pow(RE / max(pr, 1.0), 4.0)), 0.05)), pull);
    float e = fv.r * gain * fc * mag * (1.0 - shadow) + 1.1 * photon;
    float v = 1.0 - exp(-e);
#ifdef OVER
    v = min(1.0, v * (1.0 - o.a) + o.b);
#endif
    vec2 q = abs(fract(px / pitch) - 0.5) * 2.0;
    float dd = mix(length(q), max(q.x, q.y), square);
#ifdef OVER
    float r = mix(0.18 + 0.12 * unlit, mix(size, max(size, 0.82), min(1.0, o.b * 1.5)), pow(v, 0.75));      // added light: full-size dots in every pattern
#else
    float r = mix(0.18 + 0.12 * unlit, size, pow(v, 0.75));
#endif
    float a = smoothstep(-0.9, 0.9, (r - dd) * pitch * 0.5);        // softly edged dots
    float lt = smoothstep(0.25, 0.75, dot(bg.rgb, vec3(0.333)));
    vec3 off = bg.rgb + vec3(mix(0.11, -0.14, lt)) * unlit;
    vec3 mine = col.rgb, most = hot.rgb;
    if (paint > 0.0 && fa.b > 0.5) {
        mine = mix(mine, own(fa), paint);
        float pale = mix(0.84, 0.6, clamp(3.0 * (max(mine.r, max(mine.g, mine.b)) - min(mine.r, min(mine.g, mine.b))), 0.0, 1.0));
        most = mix(mix(mine, vec3(1.0), 0.72), mine * mix(vec3(pale), vec3(0.97, 0.76, 0.5), clamp(2.5 * (min(mine.r, mine.g) - mine.b), 0.0, 1.0)), lt);      // (gold gets darker as amber, not as mud, and snow stays light)
    }
    vec3 low = mix(mine * 0.38, mix(bg.rgb, mine, 0.72), lt);
    vec3 k = v < 0.22 ? mix(off, low, v / 0.22) : v < 0.68 ? mix(low, mine, (v - 0.22) / 0.46) : mix(mine, most, (v - 0.68) / 0.32);
#ifdef OVER
    k = mix(k, fv.g > 0.5 && cleared < 0.5 ? mix(col.rgb, bg.rgb, 0.75) : k * 0.55, lt * min(1.0, o.b * 1.6));      // light mode: what is added is darker than the picture around it, and pale on the black hole
#endif
    float vis = max(step(0.004, v), step(0.001, unlit)) * (1.0 - shadow);     // the shadow hides even the unlit dots
    // light mode: the hole stays dark, so the shape still reads as a black hole
    float h = step(0.5, fv.g) * lt;
#ifdef OVER
    h *= (1.0 - smoothstep(0.78, 0.92, o.a)) * (1.0 - min(1.0, o.b * 2.0));
#endif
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
