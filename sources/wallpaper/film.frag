#version 440
// (built twice: with OVER defined it's film-over.frag.qsb, for when something lies over the dots: over.frag)
// My video, dotted: each dot is as big and bright as the piece of video behind it (as dark, in light mode), in the accent
// colour or the video's own.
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
    float dd = length(abs(fract(px / pitch) - 0.5) * 2.0);
    float r = mix(0.18, 0.92, pow(v, 0.8));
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
