#version 440
// Plain pass-through. KWin needs the glow to bring its own vertex shader, with the same uniforms as glow.frag.
layout(location = 0) in vec4 qt_Vertex;
layout(location = 1) in vec2 qt_MultiTexCoord0;
layout(location = 0) out vec2 qt_TexCoord0;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix; float qt_Opacity;
    vec2 size; vec4 rectA; vec4 rectB; vec4 color; float time; float flyP; float cell; float gap; float ripple; vec2 origin;
    vec4 c0; vec4 c1; vec4 c2; vec4 c3; vec4 c4; vec4 c5; vec4 c6; vec4 c7;
    float dissolve;
    float ring;
};
void main() { qt_TexCoord0 = qt_MultiTexCoord0; gl_Position = qt_Matrix * qt_Vertex; }
