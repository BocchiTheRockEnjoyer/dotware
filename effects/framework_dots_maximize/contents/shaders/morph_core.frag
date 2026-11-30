#version 140
uniform sampler2D sampler;
uniform int textureWidth;
uniform int textureHeight;
uniform float morph;        // 0 to 1 over the animation: dots grow in, then the window comes back
uniform vec4 accent;
in vec2 texcoord0;
out vec4 fragColor;

float hash(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }

void main()
{
    vec2 size = vec2(float(textureWidth), float(textureHeight));
    float pitch = 16.0;
    vec2 px = texcoord0 * size;
    vec2 cell = floor(px / pitch);
    // strongest in the middle; each dot a little out of step, so it shimmers rather than blinks
    float k = sin(3.14159 * clamp(morph * 1.15 - 0.15 * hash(cell), 0.0, 1.0));
    float radius = mix(0.74, 0.34, k);                                   // 0.71 covers the corners of a cell
    float dist = length(fract(px / pitch) - 0.5);
    float mask = k <= 0.01 ? 1.0 : 1.0 - smoothstep(radius - 0.06, radius + 0.03, dist);
    vec4 c = texture(sampler, texcoord0);
    c.rgb = mix(c.rgb, accent.rgb * c.a, 0.35 * k * k * step(0.85, c.a));   // the window itself, not its shadow
    fragColor = c * mask;
}
