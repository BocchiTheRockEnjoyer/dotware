#version 440
// Fades the lyrics out towards the top and bottom edges
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf { mat4 qt_Matrix; float qt_Opacity; };
layout(binding = 1) uniform sampler2D source;
void main() {
    float y = qt_TexCoord0.y;
    float a = smoothstep(0.0, 0.1, y) * smoothstep(1.0, 0.55, y);
    fragColor = texture(source, qt_TexCoord0) * a * qt_Opacity;
}
