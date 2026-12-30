#version 440
// From one wallpaper to the next (Turn.qml): the still of the old one breaks into dots and the new one, under it, shows
// through. The effects differ in when each dot goes, and Honeycomb also in its shape; all of them start with every cell
// covering its whole place and end with nothing.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 res;        // pixels
    float pitch;     // pixels per dot
    float t;         // 0: all of the old one, 1: none of it
    float kind;      // 0 dots, 1 wipe, 2 spiral, 3 honeycomb
};
layout(binding = 1) uniform sampler2D old;
void main() {
    vec2 px = qt_TexCoord0 * res;
    float size = kind > 2.5 ? pitch * 5.0 : pitch;                            // pixels per cell
    vec2 at = floor(px / size), cell = (at + 0.5) * size;
    if (kind > 2.5) {                                                         // two grids of brick shapes: the nearer middle is the hexagon's
        vec2 s = vec2(1.0, 1.7320508), q = px / size;
        vec2 a = floor(q / s) + 0.5, b = floor(q / s - 0.5) + 1.0, da = q - a * s, db = q - b * s;
        at = dot(da, da) < dot(db, db) ? a : b;
        cell = at * s * size;
    }
    vec2 off = cell - res * 0.5;
    float far = length(off) / length(res * 0.5);
    float chance = fract(sin(dot(at, vec2(12.9898, 78.233))) * 43758.5453);
    float p;                                                                  // this cell's own progress
    if (kind < 0.5) p = t * 1.7 - (0.55 * far + 0.15 * chance);               // from the middle outwards
    else if (kind < 1.5) {                                                    // along the longer side, leaning a little
        vec2 way = res.x >= res.y ? vec2(1.0, 0.25) : vec2(0.25, 1.0);
        p = (t * 1.32 - 0.94 * dot(cell / res, way) / 1.25 - 0.06 * chance) / 0.32;
    } else if (kind < 2.5) {                                                  // three arms that turn as they open
        float arm = fract(atan(off.y + 0.01, off.x + 0.01) * 0.4774648 - far * 1.5);
        arm = min(1.0, far * 5.0) * (arm < 0.15 ? 1.0 - arm / 0.15 : (arm - 0.15) / 0.85);       // soft on both sides, open in the middle
        p = (t * 1.3 - 0.45 * far - 0.5 * arm - 0.05 * chance) / 0.3;
    } else p = (t * 1.4 - 0.65 * far - 0.35 * chance) / 0.4;
    p = clamp(p, 0.0, 1.0);
    vec2 d = abs(px - cell) / size;
    float dd = length(d);                                                     // 0 in the middle, 0.71 in a square's corner
    if (kind > 2.5) dd = mix(max(d.x, dot(d, vec2(0.5, 0.8660254))), dd, p);  // a hexagon that ends as a dot
    float r = 0.75 * (1.0 - smoothstep(0.0, 1.0, p));                         // from covering its place to nothing
    float a = p <= 0.0 ? 1.0 : p >= 1.0 ? 0.0 : clamp((r - dd) * size + 0.5, 0.0, 1.0);
    fragColor = texture(old, qt_TexCoord0) * a * qt_Opacity;
}
