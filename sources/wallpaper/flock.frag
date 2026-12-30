#version 440
// One of the clock's flying dots (flock.vert), as over.frag's pixels: light in blue, and the picture's own dot left out
layout(location = 0) flat in float light;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 grid;
    vec4 digits;
    vec2 at;
    float cell;
    float columns;
    float loose;
    float kind;
    float t;
};
void main() { float a = min(1.0, light * 1.6); fragColor = vec4(0.0, 0.0, light * a, a) * qt_Opacity; }
