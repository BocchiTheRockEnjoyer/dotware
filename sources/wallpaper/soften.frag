#version 440
// One direction of a gaussian blur, on a small copy of the picture (ui/Colour.qml). Two texels a fetch, 13 in all.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 way;       // one texel along it
    float sigma;    // texels, 2 at most
};
layout(binding = 1) uniform sampler2D source;
void main() {
    float k = -0.5 / max(sigma * sigma, 0.01), all = 1.0;
    vec4 sum = texture(source, qt_TexCoord0);
    for (float i = 1.0; i < 6.0; i += 2.0) {
        float a = exp(k * i * i), b = exp(k * (i + 1.0) * (i + 1.0)), w = a + b;
        vec2 at = way * (i + b / max(w, 1e-6));
        sum += (texture(source, qt_TexCoord0 - at) + texture(source, qt_TexCoord0 + at)) * w;
        all += 2.0 * w;
    }
    fragColor = sum / all * qt_Opacity;
}
