#version 440
// Image as a dot matrix: one round dot per cell, size by brightness.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix; float qt_Opacity;
    float cells;      // dots across
    float color;      // 0 = monochrome, 1 = keep the image colour in the dots
};
layout(binding = 1) uniform sampler2D source;

void main() {
    vec2 uv = qt_TexCoord0;
    vec2 g = uv * cells;
    vec2 cell = floor(g) + 0.5;
    vec3 c = texture(source, cell / cells).rgb;
    float l = dot(c, vec3(0.299, 0.587, 0.114));
    l = smoothstep(0.04, 0.9, l);
    float r = 0.12 + 0.36 * l;                       // dot radius in cell units
    float d = length(g - cell);
    float px = fwidth(g.x);
    float a = 1.0 - smoothstep(r - px, r + px, d);
    vec3 col = mix(vec3(0.91), mix(vec3(0.91), c * 1.15, 0.85), color);
    vec3 bg = vec3(0.07);
    fragColor = vec4(mix(bg, col, a * (0.25 + 0.75 * l)), 1.0) * qt_Opacity;
}
