#version 440
// Dotted music visualiser: 31 bars on the LED board grid, two dots wide (four with dense dots)
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 grid;      // dots across and down
    vec2 res;       // pixels
    float pitch;
    float style;    // 0 bars, 1 mirror, 2 peaks, 3 wave, 4 sparkle
    float time;
    float unlit;    // 1: draw the unlit dots too
    vec4 ink;
    vec4 accent;
    vec4 gridInk;
    vec4 lv0; vec4 lv1; vec4 lv2; vec4 lv3; vec4 lv4; vec4 lv5; vec4 lv6; vec4 lv7;
    vec4 pk0; vec4 pk1; vec4 pk2; vec4 pk3; vec4 pk4; vec4 pk5; vec4 pk6; vec4 pk7;
};
float hash(vec3 p) { p = fract(p * vec3(0.1031, 0.1030, 0.0973)); p += dot(p, p.yxz + 33.33); return fract((p.x + p.y) * p.z); }
void main() {
    vec2 px = qt_TexCoord0 * res;
    vec2 cell = floor(px / pitch);
    float k = floor(grid.y / 31.0 + 0.5);       // 1, or 2 with dense dots: margins, accents and lines stay as thick
    float inner = grid.y - 2.0 * k;
    float bw = floor((grid.x - 2.0 * k) / 31.0);    // dots per bar
    if (cell.x < k || cell.y < k || cell.x > grid.x - 1.0 - k || cell.y > grid.y - 1.0 - k) { fragColor = vec4(0.0); return; }
    vec4 L[8] = vec4[8](lv0, lv1, lv2, lv3, lv4, lv5, lv6, lv7);
    vec4 K[8] = vec4[8](pk0, pk1, pk2, pk3, pk4, pk5, pk6, pk7);
    int b = int(min(30.0, floor((cell.x - k) / bw)));
    float lev = L[b / 4][b % 4] * inner, peak = K[b / 4][b % 4] * inner;
    float r = grid.y - k - cell.y;             // 1 at the bottom row
    float mid = (grid.y - 1.0) * 0.5, s = 0.0;  // 0 off, 1 lit, 2 accent, 3 faint
    int st = int(style + 0.5);
    if (st == 0) { if (r <= lev) s = r > lev - k ? 2.0 : 1.0; }
    else if (st == 1) { float d = abs(cell.y - mid); if (d <= lev * 0.5) s = d > lev * 0.5 - k ? 2.0 : 1.0; }
    else if (st == 2) { if (r <= lev) s = 1.0; if (abs(r - max(k, floor(peak + 0.5))) < 0.5 * k) s = 2.0; }
    else if (st == 3) {
        float x = k > 1.0 ? (cell.x - k) / bw : float(b);     // dense dots: a smooth line rather than steps
        float y = mid + sin(x * 0.42 - time * 3.0) * (2.0 * k + lev * 0.42), y2 = mid + sin(x * 0.42 - time * 3.0 + 0.5) * (2.0 * k + lev * 0.42);
        if (abs(cell.y - floor(y + 0.5)) < 0.5 * k) s = 2.0; else if (abs(cell.y - floor(y2 + 0.5)) < 0.5 * k) s = 3.0;
    }
    else { float h = hash(vec3(cell, floor(time * 9.0))); if (h < lev / inner * 0.55) s = hash(vec3(cell.yx, floor(time * 9.0) + 7.0)) < 0.2 ? 2.0 : 1.0; }
    vec2 q = fract(px / pitch) - 0.5;
    float d = length(q), rad = s > 0.0 ? 0.42 : 0.38;
    float a = clamp((rad - d) * pitch + 0.5, 0.0, 1.0);
    vec4 c = s == 2.0 ? accent : s == 1.0 ? ink : s == 3.0 ? vec4(ink.rgb, 1.0) * 0.5 : gridInk * unlit;       // Qt's colours come with their opacity already multiplied in
    fragColor = c * a * qt_Opacity;
}
