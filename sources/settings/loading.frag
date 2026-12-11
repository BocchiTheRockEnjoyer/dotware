#version 440
// The accent-change cover's loading wheel, as dither: the screen is a grid of dot cells; a comet circles a faint dotted
// track, its tail thinning out through a 4x4 Bayer pattern, and a slow dithered halo breathes round it.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix; float qt_Opacity;
    vec2 size;      // px
    vec4 color;     // the new accent
    float time;     // s
    float cell;     // dot pitch, px
    float radius;   // the track's radius, px
};
const float PI = 3.14159265;
float bayer(vec2 g) {
    vec2 a = mod(g, 4.0);
    int i = int(a.x) + int(a.y) * 4;
    int m[16] = int[16](0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5);
    return (float(m[i]) + 0.5) / 16.0;
}
void main() {
    vec2 px = qt_TexCoord0 * size;
    vec2 g = floor(px / cell);
    vec2 c = (g + 0.5) * cell - size * 0.5;           // this cell's middle, from the screen's middle
    float r = length(c), ang = atan(c.y, c.x);
    // the comet: its head runs round; behind it the glow falls off over most of a turn
    float head = time * 4.0;
    float behind = mod(head - ang, 2.0 * PI) / (2.0 * PI);       // 0 at the head .. 1 a full turn back
    float tail = pow(1.0 - behind, 2.2);
    float wob = sin(ang * 3.0 + time * 2.0) * 1.5;
    float band = exp(-pow((r - radius - wob) / (cell * (1.6 + 2.2 * tail)), 2.0));
    float comet = tail * band;
    // the track: a sparse dotted circle under it
    float track = exp(-pow((r - radius) / (cell * 0.9), 2.0)) * 0.22;
    // the halo: a soft ring that swells and fades, every 1.6 s
    float ph = fract(time / 1.6);
    float halo = exp(-pow((r - radius - 10.0 - ph * 70.0) / (cell * 2.5), 2.0)) * (1.0 - ph) * 0.45;
    float e = max(comet, max(track, halo));
    float lit = step(bayer(g), e);
    // a round dot inside each cell
    vec2 q = abs(fract(px / cell) - 0.5) * 2.0;
    float dot_ = smoothstep(0.9, 0.62, length(q));
    float a = lit * dot_ * (0.55 + 0.45 * min(1.0, e * 1.6));
    fragColor = vec4(color.rgb * a, a) * qt_Opacity;
}
