#version 440
// My video or picture in letters (Letters.qml, and Alive.qml when it moves): each letter is as dense and bright as the piece
// behind it, from a faint full stop to a glowing @. The shapes are in letters.png (letters.py), the colours are film.frag's.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 res;        // pixels
    vec2 cell;       // pixels per letter
    float gain;
    float own;       // 1: the video's own colours
    float lightness; // 1: light mode
    vec4 col;
    vec4 hot;
    vec4 bg;
    float contrast;
    float saturation;
    float warmth;
    float soft;      // the blur's sigma, of the height
    float turn;      // from here on for a picture that moves, as in alive.frag
    float waves;
    float swell;
    vec4 ringAge;
    vec4 ringPow;
};
layout(binding = 1) uniform sampler2D film;
layout(binding = 2) uniform sampler2D shapes;
const vec3 luma = vec3(0.2126, 0.7152, 0.0722);
// contrast (round mid grey), saturation, and warmth that leaves white's lightness as it is
vec3 adjust(vec3 c) {
    c = clamp((c * 1.0 - 0.5) * contrast + 0.5, 0.0, 1.0);
    c = mix(vec3(dot(c, luma)), c, saturation);
    vec3 m = vec3(1.0 + 0.2 * warmth, 1.0, 1.0 - 0.2 * warmth);
    return clamp(c * m / dot(m, luma), 0.0, 1.0);
}
// the letter's own piece, averaged; blurred, from the pieces round it too
vec3 piece(vec2 at) {
    if (soft <= 0.0) return textureLod(film, at, 2.0).rgb;
    float apart = soft * res.y * 1.4, lod = max(2.0, log2(apart * 4.0 / sqrt(cell.x * cell.y)));
    vec3 sum = vec3(0.0);
    for (float x = -1.0; x <= 1.0; x += 1.0)
        for (float y = -1.0; y <= 1.0; y += 1.0)
            sum += textureLod(film, at + vec2(x, y) * apart / res, lod).rgb * (2.0 - abs(x)) * (2.0 - abs(y));
    return sum / 16.0;
}
// how much denser or lighter a letter gets (-1 .. 1): alive.frag's waves and rings
float passing(vec2 at) {
    float sum = 0.6 * swell;
    if (waves > 0.0) {
        vec2 q = at / min(res.x, res.y);
        sum += waves * (0.33 * sin(21.0 * dot(q, vec2(0.89, 0.456)) + 1.3 * sin(7.0 * dot(q, vec2(-0.5, 0.866)) + 5.0 * turn) - 14.0 * turn)
                      + 0.17 * sin(30.0 * dot(q, vec2(-0.6, 0.8)) - 19.0 * turn));
    }
    float far = length(at - 0.5 * res) / (0.5 * length(res));
    for (int i = 0; i < 4; i++) {
        if (ringPow[i] <= 0.0 || ringAge[i] >= 1.0) continue;
        float age = ringAge[i], x = (far - 1.1 * age * (1.5 - 0.5 * age)) / 0.085;
        sum += ringPow[i] * (1.0 - age) * smoothstep(0.0, 0.08, age) * (exp(-x * x) - 0.6 * exp(-(x + 1.7) * (x + 1.7)));
    }
    return clamp(sum, -1.0, 1.0);
}
void main() {
    vec2 px = qt_TexCoord0 * res, at = (floor(px / cell) + 0.5) * cell;
    vec3 s = piece(min(at / res, vec2(1.0)));
    if (contrast != 1.0 || saturation != 1.0 || warmth != 0.0) s = adjust(s);
    float l = dot(s, luma);
    // letters have few steps, so each one also stands out from what's round it: dark pictures and light mode keep their shapes
    vec3 wide = textureLod(film, min(at / res, vec2(1.0)), 5.5).rgb;
    if (contrast != 1.0 || saturation != 1.0 || warmth != 0.0) wide = adjust(wide);
    float t = clamp(mix(l, 1.0 - l, lightness) + (l - dot(wide, luma)) * mix(1.1, -1.1, lightness), 0.0, 1.0);
    float v = 1.0 - exp(-pow(t, mix(1.5, 2.0, lightness)) * gain * 0.8);
    v = clamp(v * (1.0 + 0.6 * passing(at)), 0.0, 1.0);
    // which of " .:-=+*#%@": never the space, as an unlit dot shows faintly too
    float which = clamp(floor(pow(v, 0.8) * 10.0), 1.0, 9.0);
    vec2 in_ = fract(px / cell);
    // how far this pixel is from the letter's edge, in pixels: sharp at any size
    float d = (textureLod(shapes, vec2((which + in_.x) / 10.0, in_.y), 0.0).r - 0.5) * 24.0 * cell.x / 64.0;
    float a = clamp(d + 0.5, 0.0, 1.0);
    // the wallpaper's own steps: unlit, low, accent, hot (dots.frag)
    vec3 off = bg.rgb + vec3(mix(0.04, -0.06, lightness));
    vec3 low = mix(col.rgb * 0.38, mix(bg.rgb, col.rgb, 0.72), lightness);
    // a letter covers less than a dot does, so it's lit sooner
    float b = min(1.0, v * 1.5);
    vec3 k = b < 0.22 ? mix(off, low, b / 0.22) : b < 0.68 ? mix(low, col.rgb, (b - 0.22) / 0.46) : mix(col.rgb, hot.rgb, (b - 0.68) / 0.32);
    vec3 hue = s / max(max(s.r, max(s.g, s.b)), 0.06);
    vec3 mine = mix(mix(off, hue, 0.25 + 0.75 * b), mix(bg.rgb, s * 0.8, min(1.0, b * 1.6)), lightness);
    fragColor = vec4(mix(bg.rgb, mix(k, mine, own), a), 1.0) * qt_Opacity;
}
