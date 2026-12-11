#version 440
// A soft oval of the wallpaper's own background colour, strongest in the middle and gone at the edges, so the
// words read clearly without a box around them
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf { mat4 qt_Matrix; float qt_Opacity; vec4 col; float strength; };
void main() {
    vec2 d = (qt_TexCoord0 - vec2(0.5, 0.42)) * vec2(2.0, 2.3);
    float a = strength * (1.0 - smoothstep(0.15, 1.0, length(d)));
    fragColor = vec4(col.rgb, 1.0) * a * qt_Opacity;
}
