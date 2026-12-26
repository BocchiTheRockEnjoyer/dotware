#version 440
// The installer's picture of a window coming or going in dots, like the window animations do (t: 0 gone, 1 there).
//   qsb --glsl "100 es,120,150" --hlsl 50 --msl 12 -o dots.frag.qsb dots.frag
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float t;
    vec2 cells;     // how many dots across and down
};
layout(binding = 1) uniform sampler2D source;
void main() {
    vec2 g = qt_TexCoord0 * cells, i = floor(g);
    float n = fract(sin(dot(i, vec2(12.9898, 78.233))) * 43758.5453);
    float r = 0.8 * smoothstep(n * 0.5, n * 0.5 + 0.5, t);
    fragColor = texture(source, qt_TexCoord0) * (1.0 - smoothstep(r - 0.1, r, length(g - i - 0.5))) * step(0.002, t) * qt_Opacity;
}
