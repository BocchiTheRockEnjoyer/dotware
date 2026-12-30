#version 440
// Dot Search's background: a faint grid of dots, a ring that runs out from the caret with each letter, and as it opens one soft ripple
// from the outline of the line you type on (in step with the wallpaper's own, sources/wallpaper/ring.frag, which shows blurred behind it).
// Compile: qsb --qt6 -o ../../plasmoids/local.dotlauncher/contents/shaders/ripple.frag.qsb ripple.frag
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 size;
    vec2 at;        // the caret
    vec4 ages;      // seconds since each of the last four letters; below 0: none
    vec4 ink;
    vec4 accent;
    float cell;
    float since;    // seconds since that ripple set off; below 0: none
    vec4 box;       // where it sets off: left, top, width, height
};
float ring(float d, float age) {
    if (age < 0.0) return 0.0;
    float w = (d - age * 950.0) / (40.0 + age * 45.0);
    return exp(-w * w) * exp(-age * 2.6);
}
float opening(vec2 p) {
    if (since < 0.0) return 0.0;
    float k = max(size.x, size.y) / 224.0, r = box.w * 0.28;
    float d = length(max(abs(p - box.xy - box.zw * 0.5) - box.zw * 0.5 + r, 0.0)) - r;
    float b = (since * 58.0 * k - d) / ((4.0 + since * 3.5) * k);
    return d > 0.0 ? 1.2 * exp(-b * b) * exp(-since * 1.5) * min(1.0, since * 5.0) : 0.0;
}
void main() {
    vec2 p = qt_TexCoord0 * size, c = (floor(p / cell) + 0.5) * cell;
    float d = distance(c, at);
    float w = min(1.0, ring(d, ages.x) + ring(d, ages.y) + ring(d, ages.z) + ring(d, ages.w) + opening(c));
    float r = 1.1 + 0.9 * w, dot = 1.0 - smoothstep(r - 0.5, r + 0.5, distance(p, c));
    vec3 col = mix(ink.rgb, accent.rgb, smoothstep(0.0, 0.25, w));
    float a = dot * (0.06 + 0.34 * w) * qt_Opacity;
    fragColor = vec4(col * a, a);
}
