#version 440
// (built twice: with OVER defined it's alive-over.frag.qsb, for when something lies over the dots: over.frag)
// A still picture in dots, moving (Alive.qml): film.frag's dots, kept the same as there, with waves or the music passing
// through them. Every dot stays inside its own cell, and with nothing passing the picture is exactly film.frag's.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 res;        // pixels
    float pitch;     // pixels per dot
    float gain;
    float own;       // 1: the video's own colours
    float lightness; // 1: light mode
    vec4 col;
    vec4 hot;
    vec4 bg;
    float contrast;
    float saturation;
    float warmth;
    float soft;      // the blur's sigma, of the height
    float turn;      // the waves' clock, 0 .. 2 pi (they fit into it a whole number of times)
    float waves;     // how strong they are, 0 .. 1
    float swell;     // the music's loudness, 0 .. 1
    vec4 ringAge;    // the last four beats: how far each ring has come, 0 .. 1, and how strong it is
    vec4 ringPow;
#ifdef OVER
    vec2 overGrid;   // the size of "over"
#endif
};
layout(binding = 1) uniform sampler2D film;
#ifdef OVER
layout(binding = 2) uniform sampler2D over;      // another dot to show here, light to add, and how much to leave out (over.frag)
#endif
const vec3 luma = vec3(0.2126, 0.7152, 0.0722);
// contrast (round mid grey), saturation, and warmth that leaves white's lightness as it is
vec3 adjust(vec3 c) {
    c = clamp((c * 1.0 - 0.5) * contrast + 0.5, 0.0, 1.0);
    c = mix(vec3(dot(c, luma)), c, saturation);
    vec3 m = vec3(1.0 + 0.2 * warmth, 1.0, 1.0 - 0.2 * warmth);
    return clamp(c * m / dot(m, luma), 0.0, 1.0);
}
// the dot's own piece, averaged; blurred, from the pieces round it too
vec3 piece(vec2 at) {
    if (soft <= 0.0) return textureLod(film, at, 2.0).rgb;
    float apart = soft * res.y * 1.4, lod = max(2.0, log2(apart * 4.0 / pitch));
    vec3 sum = vec3(0.0);
    for (float x = -1.0; x <= 1.0; x += 1.0)
        for (float y = -1.0; y <= 1.0; y += 1.0)
            sum += textureLod(film, at + vec2(x, y) * apart / res, lod).rgb * (2.0 - abs(x)) * (2.0 - abs(y));
    return sum / 16.0;
}
// how a dot grows or shrinks (-1 .. 1), and which way it's nudged
vec3 passing(vec2 at) {
    vec3 sum = vec3(0.0);
    if (waves > 0.0) {
        vec2 q = at / min(res.x, res.y), d1 = vec2(0.89, 0.456), d2 = vec2(-0.6, 0.8);
        float a = 21.0 * dot(q, d1) + 1.3 * sin(7.0 * dot(q, vec2(-0.5, 0.866)) + 5.0 * turn) - 14.0 * turn;
        float b = 30.0 * dot(q, d2) - 19.0 * turn;
        sum = waves * vec3(0.33 * sin(a) + 0.17 * sin(b), 0.65 * d1 * cos(a) + 0.35 * d2 * cos(b));
    }
    vec2 from = at - 0.5 * res;
    float far = length(from), reach = 0.5 * length(res);
    for (int i = 0; i < 4; i++) {
        if (ringPow[i] <= 0.0 || ringAge[i] >= 1.0) continue;
        float age = ringAge[i], x = (far / reach - 1.1 * age * (1.5 - 0.5 * age)) / 0.085;
        float fade = ringPow[i] * (1.0 - age) * smoothstep(0.0, 0.08, age);
        float crest = exp(-x * x), behind = exp(-(x + 1.7) * (x + 1.7));
        sum += fade * vec3(crest - 0.6 * behind, from / max(far, 1.0) * crest);
    }
    sum.x += 0.6 * swell;
    return vec3(clamp(sum.x, -1.0, 1.0), sum.yz / max(1.0, length(sum.yz)));
}
void main() {
    vec2 px = qt_TexCoord0 * res;
#ifdef OVER
    vec2 c = floor(px / pitch) + 0.5;
    vec4 o = texture(over, c / overGrid);
    float own = own * (1.0 - min(1.0, o.b * 1.5));      // added light is in the accent
    vec3 s = piece(min((c + floor(o.rg + 0.5)) * pitch / res, vec2(1.0)));
#else
    vec3 s = piece(min((floor(px / pitch) + 0.5) * pitch / res, vec2(1.0)));
#endif
    if (contrast != 1.0 || saturation != 1.0 || warmth != 0.0) s = adjust(s);
    float l = dot(s, luma);
    // steep, so a bright video keeps its shapes instead of lighting every dot
    float v = 1.0 - exp(-pow(mix(l, 1.0 - l, lightness), 2.2) * gain);
#ifdef OVER
    v = min(1.0, v * (1.0 - o.a) + o.b);
#endif
    vec3 w = passing((floor(px / pitch) + 0.5) * pitch);
    float r = mix(0.18, 0.92, pow(v, 0.8));
    // the biggest dots fill their cell already: those only shrink, and hardly move
    float lit = mix(0.4, 1.0, smoothstep(0.02, 0.3, v));
    r += r * lit * (w.x > 0.0 ? 0.9 * w.x * (1.0 - r / 0.92) : 0.28 * w.x);
    float room = max(0.0, 1.0 - 1.8 / pitch - r);
    float dd = length((fract(px / pitch) - 0.5) * 2.0 - w.yz * min(0.24, room));
    v = clamp(v * (1.0 + 0.24 * w.x), 0.0, 1.0);
    float a = smoothstep(-0.9, 0.9, (r - dd) * pitch * 0.5);        // softly edged dots
    // the wallpaper's own steps: unlit, low, accent, hot (dots.frag)
    vec3 off = bg.rgb + vec3(mix(0.04, -0.06, lightness));
    vec3 low = mix(col.rgb * 0.38, mix(bg.rgb, col.rgb, 0.72), lightness);
    vec3 k = v < 0.22 ? mix(off, low, v / 0.22) : v < 0.68 ? mix(low, col.rgb, (v - 0.22) / 0.46) : mix(col.rgb, hot.rgb, (v - 0.68) / 0.32);
    // its own colours: the hue at full strength, since the dot's size already says how bright it is
    vec3 hue = s / max(max(s.r, max(s.g, s.b)), 0.06);
    vec3 mine = mix(mix(off, hue, 0.25 + 0.75 * v), mix(bg.rgb, s * 0.8, min(1.0, v * 1.6)), lightness);
    fragColor = vec4(mix(bg.rgb, mix(k, mine, own), a), 1.0) * qt_Opacity;
}
