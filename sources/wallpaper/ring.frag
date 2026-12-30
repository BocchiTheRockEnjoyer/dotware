#version 440
// Dot Search has opened: one soft ripple from its box's outline, and a little light round it. An item in Over.qml's sheet:
// over.frag says what the colours mean. It's seen through Dot Search's dark, blurred background, so its light is stronger than it looks.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 grid;       // dots
    vec4 box;        // left, top, width, height, in dots
    float since;     // seconds since the ripple set off, below 0: none
    float halo;      // 0 .. 1
    float fade;      // the ripple too, when the box closes
};
void main() {
    vec2 p = floor(qt_TexCoord0 * grid) + 0.5 - box.xy - box.zw * 0.5;
    float k = max(grid.x, grid.y) / 224.0, r = box.w * 0.28;
    vec2 e = max(abs(p) - box.zw * 0.5 + r, 0.0);
    float l = length(e), d = l - r;
    if (d <= 0.0) { fragColor = vec4(0.0); return; }
    float light = halo * 0.8 * exp(-d / (4.5 * k));
    vec2 move = vec2(0.0);
    if (since >= 0.0) {
        float b = (since * 58.0 * k - d) / ((4.0 + since * 3.5) * k);
        float w = exp(-b * b) * exp(-since * 1.5) * min(1.0, since * 5.0) * fade;
        move = -e / l * sign(p) * w * 3.4 * k;
        light += w * 1.3;
    }
    fragColor = vec4(move, min(light, 1.0), 0.0) * qt_Opacity;
}
