#version 440
// Window glow, drawn by KWin above every window. The screen is a grid of dot cells. Around the focused window a narrow band hugs
// its edge: solid at the edge, dithering out a few dots further, its thickness rippling along the edge; each cell is lit where the glow beats its place in a 4x4
// Bayer pattern, so the band reads as dither. When focus moves, a swarm of dots (drawn by main.qml) flies it over.
// `origin` is where this layer's top-left sits on screen.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix; float qt_Opacity;
    vec2 size;
    vec4 rectA;     // leaving
    vec4 rectB;     // arriving (the one it sits on when settled)
    vec4 color;
    float time;
    float flyP;     // 0 .. 1
    float cell;     // dot pitch, px
    float gap;      // px between the window and the glow
    float ripple;   // the ripple's own clock: slow once settled
    vec2 origin;    // this piece's top-left on screen
    vec4 c0; vec4 c1; vec4 c2; vec4 c3; vec4 c4; vec4 c5; vec4 c6; vec4 c7;   // panels, popups and notifications: the glow stays under them
    float dissolve;  // 0..1: the band breaking up dot by dot (when a drag starts)
    float ring;      // the Focus Timer's round, 0..1 (-1: none): the band fills clockwise from the top-left; the rest stays sparse
    float beat;      // 0..1: a beat in the music just hit (Pulse to music); the band swells out and brightens, then settles
};
const float PI = 3.14159265;

float hash(float n) { return fract(sin(n * 91.7 + 3.1) * 24634.6345); }
float vnoise(float x) { float i = floor(x), f = fract(x); f = f * f * (3.0 - 2.0 * f); return mix(hash(i), hash(i + 1.0), f); }
float bayer(vec2 g) {                       // 4x4 ordered dither, 0..1
    vec2 a = mod(g, 4.0);
    int i = int(a.x) + int(a.y) * 4;
    const float m[16] = float[16](0., 8., 2., 10., 12., 4., 14., 6., 3., 11., 1., 9., 15., 7., 13., 5.);
    return (m[i] + 0.5) / 16.0;
}
float sdBox(vec2 p, vec4 r) { vec2 e = abs(p - r.xy - r.zw * 0.5) - r.zw * 0.5; return length(max(e, 0.0)) + min(max(e.x, e.y), 0.0); }
// fraction (0..1, clockwise from the top-left) along a rectangle's edge of the point nearest to p
float along(vec2 p, vec4 r) {
    vec2 q = p - r.xy; float w = r.z, h = r.w, P = 2.0 * (w + h);
    vec2 c = clamp(q, vec2(0.0), vec2(w, h));
    if (q.x > 0.0 && q.x < w && q.y > 0.0 && q.y < h) {
        float m = min(min(q.y, w - q.x), min(h - q.y, q.x));
        if (m == q.y) c.y = 0.0; else if (m == w - q.x) c.x = w; else if (m == h - q.y) c.y = h; else c.x = 0.0;
    }
    float s;
    if (c.y <= 0.0 && c.x < w) s = c.x;
    else if (c.x >= w && c.y < h) s = w + c.y;
    else if (c.y >= h && c.x > 0.0) s = 2.0 * w + h - c.x;
    else s = 2.0 * w + 2.0 * h - c.y;
    return s / P;
}
bool under(vec2 p, vec4 r) { return r.z > 0.0 && p.x >= r.x && p.y >= r.y && p.x < r.x + r.z && p.y < r.y + r.w; }
// the glow around one window: solid at the edge, dithering out within a few dots; its thickness ripples along the edge
float band(vec2 p, vec4 r, out float s) {
    float d = sdBox(p, r);
    s = along(p, r);
    if (d <= 0.0) return 0.0;
    float P = 2.0 * (r.z + r.w), x = s * P;
    float w = (4.0 + 9.0 * vnoise(x / 46.0 - ripple * 1.7) * (0.6 + 0.4 * vnoise(x / 130.0 + ripple * 0.45))) * (1.0 + 0.8 * beat);
    float u = (d - gap) / w;
    return d < gap ? 0.0 : clamp(1.15 - u * u, 0.0, 1.0);
}

void main() {
    vec2 p = qt_TexCoord0 * size + origin;
    if (under(p, c0) || under(p, c1) || under(p, c2) || under(p, c3) || under(p, c4) || under(p, c5) || under(p, c6) || under(p, c7)) { fragColor = vec4(0.0); return; }
    vec2 g = floor(p / cell);
    vec2 c = (g + 0.5) * cell;                 // this dot's centre
    float reach = gap + 16.0 + 14.0 * beat;
    float dB = sdBox(c, rectB), dA = flyP < 1.0 ? sdBox(c, rectA) : 1e5;
    if (dB > reach && dA > reach) { fragColor = vec4(0.0); return; }

    // Moving: the bees (drawn separately) carry the glow over. The old band breaks up dot by dot as they lift off, and
    // the new one builds up as they land.
    float sB, sA, tone = band(c, rectB, sB);
    if (flyP < 1.0) {
        float leave = 1.0 - smoothstep(0.0, 0.4, flyP), land = smoothstep(0.55, 1.0, flyP);
        tone = max(band(c, rectA, sA) * leave, tone * land);
    }
    if (ring >= 0.0 && flyP >= 1.0) tone *= sB <= ring ? 1.0 : 0.12;
    tone = min(1.0, tone * (1.0 + 0.6 * beat)) * (1.0 - dissolve);
    float lit = step(bayer(g), tone);
    float dotA = smoothstep(cell * 0.42, cell * 0.30, length(p - c));
    float a = lit * dotA * qt_Opacity;
    fragColor = vec4(color.rgb * a, a);
}
