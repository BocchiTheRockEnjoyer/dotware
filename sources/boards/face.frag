#version 440
// The calendar, system and countdown boards: "face" is a small picture with a square of colour for every lit dot (clear
// where a dot is unlit), and this draws each as a round dot at the board's real size.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 grid;      // dots across and down
    float pitch;    // pixels from dot to dot
    float unlit;    // 1: draw the unlit dots too
    vec4 gridInk;
};
layout(binding = 1) uniform sampler2D face;
void main() {
    vec2 g = qt_TexCoord0 * grid, cell = floor(g);
    vec4 c = texture(face, (cell + 0.5) / grid);
    float on = step(0.01, c.a);
    vec2 in_ = step(vec2(1.0), cell) * step(cell, grid - 2.0);      // none along the edge
    vec4 col = mix(gridInk * unlit, c, on) * in_.x * in_.y;
    float d = length(fract(g) - 0.5), r = mix(0.38, 0.42, on);
    fragColor = col * clamp((r - d) * pitch + 0.5, 0.0, 1.0) * qt_Opacity;
}
