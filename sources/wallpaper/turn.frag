#version 440
// From one wallpaper to the next (Turn.qml): the still of the old one breaks into dots, from the middle outwards, and the
// new one, under it, shows through.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 res;        // pixels
    float pitch;     // pixels per dot
    float t;         // 0: all of the old one, 1: none of it
};
layout(binding = 1) uniform sampler2D old;
void main() {
    vec2 px = qt_TexCoord0 * res;
    vec2 cell = (floor(px / pitch) + 0.5) * pitch;
    float far = length(cell - res * 0.5) / length(res * 0.5);
    float chance = fract(sin(dot(floor(px / pitch), vec2(12.9898, 78.233))) * 43758.5453);
    float p = clamp(t * 1.7 - (0.55 * far + 0.15 * chance), 0.0, 1.0);        // this dot's own progress
    float dd = length(px - cell) / pitch;                                     // 0 in the middle, 0.71 in a corner
    float r = 0.75 * (1.0 - smoothstep(0.0, 1.0, p));                          // from covering its square to nothing
    float a = p <= 0.0 ? 1.0 : p >= 1.0 ? 0.0 : clamp((r - dd) * pitch + 0.5, 0.0, 1.0);
    fragColor = texture(old, qt_TexCoord0) * a * qt_Opacity;
}
