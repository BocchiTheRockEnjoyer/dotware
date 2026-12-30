#version 440
#extension GL_GOOGLE_include_directive : enable
// The clock's dots while they fly (Over.qml): each is a small square of its own in a very long, thin mesh, four columns wide
// (its left and right side, and a point at each end so that nothing is drawn between two of them).
layout(location = 0) in vec4 qt_Vertex;
layout(location = 1) in vec2 qt_MultiTexCoord0;
layout(location = 0) flat out float light;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 grid;       // dots
    vec4 digits;
    vec2 at;         // the clock's top left corner, in dots
    float cell;      // dots per cell of a digit
    float columns;   // the mesh's
    float loose;     // 0: they're the time, 1: they all fly
    float kind;      // 0 starlings, 1 fireflies
    float t;         // seconds
};
#include "clock.glsl"
const int SIDE = 6, EACH = 19 * SIDE * SIDE;     // squares per side of a cell; per digit (an 0 has the most cells, 19)
float ease(float t) { t = clamp(t, 0.0, 1.0); return t * t * (3.0 - 2.0 * t); }
float hash(float i, float k) { return fract(sin(i * 12.9898 + k * 78.233) * 43758.5453); }
// where one belongs: its digit's n-th lit cell, starting over when there are fewer
vec2 home(int i) {
    int sub = i % (SIDE * SIDE), which = i / EACH;
    ivec2 c = ivec2(12, 2 + 2 * ((i / (SIDE * SIDE)) % 2));                // the colon
    if (which < 4) {
        if (digit(which) > 9) which = 1;                                    // no first digit: they join the second
        int n = digit(which), all = 0;
        for (int j = 0; j < 35; j++) if (on(n, j % 5, j / 5)) all++;
        int left = ((i % EACH) / (SIDE * SIDE)) % max(all, 1);
        for (int j = 0; j < 35; j++) if (on(n, j % 5, j / 5) && left-- == 0) { c = ivec2(START[which] + j % 5, j / 5); break; }
    }
    return at + vec2(c) * cell + floor(vec2(sub % SIDE, sub / SIDE) * cell / float(SIDE));
}
void main() {
    int column = int(qt_MultiTexCoord0.x * columns + 0.5), i = column / 4, corner = column % 4;
    float f = float(i), r1 = hash(f, 1.0), r2 = hash(f, 2.0), a = r1 * 6.2831853;
    vec3 fly;        // where to, and how bright
    if (kind < 0.5) {                                                       // one flock that folds and stretches
        vec2 q = vec2(cos(a), sin(a)) * sqrt(r2);
        float w = 1.0 + 0.45 * sin(t * 1.1 + q.x * 2.4);
        fly.x = 0.5 + 0.24 * sin(t * 0.55) + 0.24 * q.x * w + 0.05 * sin(q.y * 4.0 + t * 1.6);
        fly.y = 0.5 + 0.1 * sin(t * 0.83 + 1.0) + 0.2 * q.y / w + 0.13 * sin(q.x * 3.4 + t * 1.35);
        fly.z = 0.45 + 0.4 * clamp(sin(q.x * 4.0 + q.y * 3.0 - t * 3.0), 0.0, 1.0);
    } else {                                                                // all over the screen, blinking
        fly.x = mod(r1 * 1.1 + 0.05 * sin(t * 0.5 + f) + 0.04 * sin(t * 0.9 + f * 2.0) + 1.0, 1.1) - 0.05;
        fly.y = mod(r2 * 1.1 + 0.06 * cos(t * 0.45 + f * 1.7) + 1.0, 1.1) - 0.05;
        fly.z = 0.08 + 0.92 * pow(max(0.0, sin(t * (1.0 + r1) + f)), 4.0);
    }
    float o = ease(loose * 1.5 - 0.5 * hash(f, 3.0));
    vec2 p = floor(mix(home(i), fly.xy * grid, o));
    light = mix(0.9, fly.z, o);
    float size = ceil(cell / float(SIDE));
    gl_Position = qt_Matrix * vec4(p + size * vec2(corner >= 2 ? 1.0 : 0.0, corner == 1 || corner == 2 ? step(0.5, qt_MultiTexCoord0.y) : 0.0), 0.0, 1.0);
}
