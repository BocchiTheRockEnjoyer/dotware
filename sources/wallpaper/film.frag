#version 440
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
};
layout(binding = 1) uniform sampler2D film;
void main() {
    vec2 px = qt_TexCoord0 * res;
    vec3 s = textureLod(film, min((floor(px / pitch) + 0.5) * pitch / res, vec2(1.0)), 2.0).rgb;    // the dot's own piece, averaged
    float l = dot(s, vec3(0.2126, 0.7152, 0.0722));
    // steep, so a bright video keeps its shapes instead of lighting every dot
    float v = 1.0 - exp(-pow(mix(l, 1.0 - l, lightness), 2.2) * gain);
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
