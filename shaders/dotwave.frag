#version 440
// Workspace-switch transition: a diagonal wave of dots sweeps across the screen.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float progress;  // 0..1
    vec2 res;
    float dir;       // +1 left->right, -1 right->left
};
void main() {
    vec2 px = qt_TexCoord0 * res;
    float cell = 18.0;
    vec2 c = (floor(px / cell) + 0.5) * cell;
    float d = distance(px, c);
    // position along the sweep (0..1), slightly diagonal
    float u = (dir > 0.0 ? c.x : res.x - c.x) / res.x * 0.85 + c.y / res.y * 0.15;
    float front = progress * 1.4 - 0.2;
    float band = 1.0 - smoothstep(0.0, 0.16, abs(u - front));
    float r = 2.6 * band;
    float a = (1.0 - smoothstep(r - 0.8, r + 0.4, d)) * band;
    vec3 col = abs(u - front) < 0.03 ? vec3(0.843, 0.098, 0.129) : vec3(0.92);
    fragColor = vec4(col * a, a) * qt_Opacity * 0.9;
}
