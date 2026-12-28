#version 440
// A live wallpaper as it is, with its colour controls (ui/Colour.qml). Brightness is here only above 100%%.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float gain;
    float contrast;
    float saturation;
    float warmth;
};
layout(binding = 1) uniform sampler2D source;
const vec3 luma = vec3(0.2126, 0.7152, 0.0722);
// contrast (round mid grey), saturation, and warmth that leaves white's lightness as it is
vec3 adjust(vec3 c) {
    c = clamp((c * gain - 0.5) * contrast + 0.5, 0.0, 1.0);
    c = mix(vec3(dot(c, luma)), c, saturation);
    vec3 m = vec3(1.0 + 0.2 * warmth, 1.0, 1.0 - 0.2 * warmth);
    return clamp(c * m / dot(m, luma), 0.0, 1.0);
}
void main() {
    vec4 s = texture(source, qt_TexCoord0);
    fragColor = vec4(adjust(s.rgb / max(s.a, 0.001)) * s.a, s.a) * qt_Opacity;
}
