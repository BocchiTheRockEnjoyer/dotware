#version 440
// Life: Conway's Game of Life. A dot with three lit neighbours is born, one with two or three lives on, the rest die.
// Blue keeps each dot's age in generations (0: dead), so newborn dots flare and old ones cool to embers; red is what's
// drawn, and fades out slowly where a dot has died. Left alone, a game of Life settles into still blocks, so a dot also
// dies of old age, and a few new ones land somewhere every few seconds (and on each hit of the music, when it's heard).
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 grid;      // dots across and down
    float keep;     // how much of the last frame's light is left
    float turn;     // 1 on the frames where a generation passes
    float sow;      // 1 to start over with dots everywhere
    vec4 patch_;    // new dots: where (in dots), how far around, and a seed; nothing while the reach is 0
    float thump;    // the bass as heard, 0..1
};
layout(binding = 1) uniform sampler2D prev;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float age(vec2 c) { return texture(prev, (mod(c, grid) + 0.5) / grid).b; }      // the edges join up

void main() {
    vec2 c = floor(qt_TexCoord0 * grid);
    vec4 was = texture(prev, (c + 0.5) / grid);
    float a = was.b;
    if (turn > 0.5) {
        float n = 0.0;
        for (float y = -1.0; y <= 1.0; y += 1.0) for (float x = -1.0; x <= 1.0; x += 1.0)
            if (x != 0.0 || y != 0.0) n += step(0.5, age(c + vec2(x, y)));
        bool lit = a > 0.5;
        if (lit) a = (n > 1.5 && n < 3.5 && a < 160.0 + 120.0 * hash(c)) ? a + 1.0 : 0.0;
        else a = (n > 2.5 && n < 3.5) ? 1.0 : 0.0;
    }
    if (patch_.z > 0.0 && distance(c, patch_.xy) < patch_.z && hash(c + patch_.w) < 0.4) a = 1.0;
    if (sow > 0.5) a = hash(c + 3.0) < 0.12 ? 1.0 : 0.0;
    float light = a < 0.5 ? 0.0 : (0.07 + 0.15 * exp(-(a - 1.0) / 5.0) + 0.05 * exp(-a / 60.0)) * (1.0 + 1.2 * thump);
    fragColor = vec4(max(light, was.r * keep), 0.0, a, 1.0);
}
