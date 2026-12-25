#version 440
// Shows the installer's pictures in another accent colour: what's orange in them takes it, everything else stays.
//   qsb --glsl "100 es,120,150" --hlsl 50 --msl 12 -o tint.frag.qsb tint.frag
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float keepFrom;     // the part across that keeps its colours (the browser's icon in the dock)
    float keepTo;
    vec4 accent;
};
layout(binding = 1) uniform sampler2D source;
void main() {
    vec4 p = texture(source, qt_TexCoord0);
    vec3 c = p.a > 0.0 ? p.rgb / p.a : vec3(0.0);
    float mx = max(c.r, max(c.g, c.b)), mn = min(c.r, min(c.g, c.b)), s = mx > 0.0 ? (mx - mn) / mx : 0.0;
    float hue = mx > mn ? (c.g - c.b) / (mx - mn) : 0.0;        // 0 red, 1 yellow; the accent's own is 0.26
    float on = c.r >= mx ? smoothstep(0.02, 0.1, hue) * (1.0 - smoothstep(0.45, 0.6, hue)) * smoothstep(0.1, 0.25, s) : 0.0;
    if (qt_TexCoord0.x > keepFrom && qt_TexCoord0.x < keepTo) on = 0.0;
    vec3 to = mx / 0.953 * mix(vec3(1.0), accent.rgb, min(1.0, s / 0.893));
    fragColor = vec4(mix(c, min(to, vec3(1.0)), on) * p.a, p.a) * qt_Opacity;
}
