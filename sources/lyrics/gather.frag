#version 440
// Draws the lyrics board up out of the wallpaper's horizon (the Black hole → Disc pattern): every dot of the board is a
// particle that rises out of the horizon line on the left and travels with the disc's flow (its gas streams right),
// climbing steeply at first, then levelling off and curving into place, in waves, slowing as it settles; hot orange in
// flight, cooling to the words' own colour as it lands. Scattering, the dots carry on the same way: drifting right,
// then curving down and dropping back into the horizon, squashing flat against it as they fade into the disc. Each wave,
// and each row of dots, takes its own path, so they come as a stream rather than a block. Drawn backwards from each
// screen pixel: for each wave and nearby row, undo its path to find which dot of the board could be here, then draw
// that dot where its path puts it.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix; float qt_Opacity;
    vec2 size;          // this effect's size (the whole desktop), px
    vec4 board;         // where the board's picture sits in it: x, y, width, height, px
    float sink;         // 0: board in place .. 1: all gone
    float cw;           // dot spacing, px
    vec4 glow;          // colour of a dot in flight
    float spin;         // 1 while gathering (coming from the left), -1 while scattering (leaving to the right), eased
    float horizon;      // the horizon's y, px
};
layout(binding = 1) uniform sampler2D source;

const float WAVES = 6.0;
float hash(vec2 c) { return fract(sin(dot(c, vec2(12.9898, 78.233))) * 43758.5453); }

void main() {
    vec2 P = qt_TexCoord0 * size;
    vec4 acc = vec4(0.0);
    for (float g = 0.0; g < WAVES; g += 1.0) {
        float f = clamp((sink - g / WAVES * 0.5) / 0.5, 0.0, 1.0);
        if (f <= 0.0 && g > 0.0) continue;                           // at rest: one wave is enough to draw it
        f = f * sqrt(f);                                             // slowing as it arrives
        // how far down to the horizon (0 home .. ~1 on it): late in the path, so it curves rather than slides
        float e = min(0.985, pow(f, 0.8) * (0.94 + 0.01 * g));
        float squash = max(1.0 - e, 0.25);                           // dots flatten as they meet the horizon
        float hy = (P.y - horizon * e) / (1.0 - e);                  // the home height of whatever is here
        float r0 = floor((hy - board.y) / cw);
        float reach = ceil(0.7 / squash);
        for (float dr = -3.0; dr <= 3.0; dr += 1.0) {
            if (abs(dr) > reach) continue;
            float row = r0 + dr;
            float along = -spin * size.x * (0.1 + 0.025 * g) * (1.0 + 0.6 * hash(vec2(row, g))) * f;
            float c0 = floor((P.x - along - board.x) / cw);
            for (float dc = -1.0; dc <= 1.0; dc += 1.0) {
                vec2 c = vec2(c0 + dc, row);
                if (floor(hash(c) * WAVES) != g) continue;           // that dot belongs to another wave
                vec2 hc = board.xy + (c + 0.5) * cw;
                vec2 u = (hc - board.xy) / board.zw;
                if (u.x < 0.0 || u.y < 0.0 || u.x > 1.0 || u.y > 1.0) continue;
                vec4 col = texture(source, u);
                if (col.a < 0.03) continue;
                vec2 pc = vec2(hc.x + along, hc.y + (horizon - hc.y) * e);   // where this dot is now
                vec2 d = (P - pc) / vec2(1.0, squash);
                float k = smoothstep(cw * 0.65, cw * 0.2, length(d));
                col = vec4(mix(col.rgb, glow.rgb * max(col.a, 0.6), min(1.0, f * 3.0) * 0.85), max(col.a, 0.6 * min(1.0, f * 4.0)));
                acc += col * k * smoothstep(0.985, 0.8, e) * (1.0 - 0.4 * f);
            }
        }
    }
    // close to the end, blend into the board itself, so it lands without a jump
    vec2 u = (P - board.xy) / board.zw;
    vec4 real = (u.x < 0.0 || u.y < 0.0 || u.x > 1.0 || u.y > 1.0) ? vec4(0.0) : texture(source, u);
    float m = smoothstep(0.0, 0.12, sink);
    // and a gentle fade over the whole way: the further from the board, the fainter
    float fade = 1.0 - smoothstep(0.05, 1.0, sink);
    fragColor = mix(real, min(acc, vec4(1.0)), m) * fade * qt_Opacity;
}
