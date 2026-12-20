#version 440
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix; float qt_Opacity;
    float time; vec2 res; vec2 mouse; float night; float variant; float scene;
};
// Live wallpaper scenes.
// Uniforms: time (s), res (px), mouse (-1..1, smoothed), night (0..1), variant (1 = laptop, mirrored), scene (0/1/2)
const vec3 RED = vec3(0.843, 0.098, 0.129);
const float PI = 3.14159265;

float hash(vec2 p) { vec3 p3 = fract(vec3(p.xyx) * 0.1031); p3 += dot(p3, p3.yzx + 33.33); return fract((p3.x + p3.y) * p3.z); }
float vnoise(vec2 p) {
    vec2 i = floor(p), f = fract(p); vec2 u = f * f * (3.0 - 2.0 * f);
    return mix(mix(hash(i), hash(i + vec2(1, 0)), u.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), u.x), u.y);
}
float fbm(vec2 p) {
    float v = 0.0, a = 0.5;
    for (int i = 0; i < 4; i++) { v += a * vnoise(p); p = p * 2.03 + vec2(17.1, 9.2); a *= 0.5; }
    return v;
}
float disc(float d, float r) { return 1.0 - smoothstep(r - 0.75, r + 0.75, d); }

// ---- 0: dot matrix over slowly flowing "liquid", red warmth drifting through it
vec3 sceneField(vec2 px, float W, float H, float s) {
    float g = 16.0 * s;
    vec2 id = floor(px / g), c = (id + 0.5) * g;
    vec2 uv = c / H + mouse * 0.012;
    float t = time * 0.022;
    vec2 w = vec2(fbm(uv * 1.5 + vec2(t, -t * 0.7)), fbm(uv * 1.5 + vec2(5.2 - t * 0.6, 1.3 + t)));
    float f = smoothstep(0.32, 0.78, fbm(uv * 2.1 + w * 1.9 + vec2(t * 0.4, 0.0)));
    vec2 q = (c - vec2(W, H) * 0.5) / H;
    float vig = clamp(1.0 - 0.9 * dot(q, q), 0.0, 1.0);
    // red warmth wanders on a very slow lissajous
    vec2 sp = vec2(W * (0.5 + 0.28 * sin(time * 0.013 + 0.5)), H * (0.45 + 0.2 * sin(time * 0.019 + 2.0)));
    float heat = exp(-pow(distance(c, sp) / (150.0 * s), 2.0)) * (0.45 + 0.55 * f);
    float r = g * (0.07 + 0.29 * f + 0.10 * heat);
    float a = disc(distance(px, c), r);
    float b = mix(0.10, 0.82, f * f) * mix(0.35, 1.0, vig);
    vec3 dotCol = mix(vec3(b), RED * (0.6 + 0.45 * f), smoothstep(0.25, 0.75, heat));
    return mix(vec3(0.03), dotCol, a);
}

// ---- 1: glyph rings, dotted orbits with slow light comets, one red
vec3 sceneRings(vec2 px, float W, float H, float s) {
    vec2 ctr = vec2(W * 0.64, H * 0.5) + mouse * 14.0 * s;
    vec2 p = px - ctr;
    float rad = length(p);
    // faint background grid
    float g = 24.0 * s;
    vec2 gc = (floor(px / g) + 0.5) * g;
    vec3 col = vec3(0.03) + vec3(0.07) * disc(distance(px, gc), 1.1 * s) * smoothstep(60.0 * s, 260.0 * s, distance(gc, ctr));
    float sp = 34.0 * s;
    float k = floor(rad / sp + 0.5);
    if (k < 2.0 || k > 13.0) return col;
    float R = k * sp;
    float n = floor(2.0 * PI * R / (15.0 * s));
    float dir = mod(k, 2.0) < 1.0 ? 1.0 : -1.0;
    float rot = time * (0.003 + 0.004 * hash(vec2(k, 1.0))) * dir;
    float a01 = atan(p.y, p.x) / (2.0 * PI) + 0.5;
    float ai = floor((a01 + rot) * n + 0.5);
    float ac = (ai / n - rot - 0.5) * 2.0 * PI;
    vec2 dc = ctr + R * vec2(cos(ac), sin(ac));
    // arcs: parts of each ring are missing, like glyph segments
    float seg = vnoise(vec2(ai / n * 6.0, k * 3.7));
    float present = smoothstep(0.28, 0.4, seg);
    // comet head travelling along the ring
    float speed = (0.012 + 0.02 * hash(vec2(k, 7.0))) * dir;
    float head = fract(time * speed + hash(vec2(k, 3.0)));
    float behind = fract((head - ai / n) * dir);
    float tail = exp(-behind * 9.0);
    float red = k == 8.0 ? 1.0 : 0.0;
    float b = (0.10 + 0.78 * tail) * mix(0.25, 1.0, present);
    float r = s * (1.4 + 1.7 * tail * present);
    vec3 dcol = mix(vec3(b), RED * (0.35 + 0.9 * tail), red);
    return mix(col, dcol, disc(distance(px, dc), r));
}

// ---- 2: dotted terrain gliding towards the viewer, halftone red sun on the horizon
vec3 sceneTerrain(vec2 px, float W, float H, float s) {
    float yh = H * 0.42;
    vec3 col = vec3(0.03);
    // halftone sun
    vec2 sc = vec2(W * 0.5, yh + 20.0 * s) + vec2(mouse.x * -6.0, mouse.y * -3.0) * s;
    float g = 11.0 * s;
    vec2 cc = (floor((px - sc) / g) + 0.5) * g + sc;
    float sd = distance(cc, sc) / (170.0 * s);
    if (sd < 1.0 && cc.y < yh + 34.0 * s) {
        float fill = mix(0.48, 0.12, clamp((cc.y - (sc.y - 170.0 * s)) / (190.0 * s), 0.0, 1.0));
        fill *= smoothstep(1.0, 0.85, sd);
        col = mix(col, RED * 0.95, disc(distance(px, cc), g * fill));
    }
    float F = 34.0 * s, camH = 19.0, dz = 0.42;
    float T = time * 0.35;
    float camX = mouse.x * 1.5;
    for (int i = 0; i < 44; i++) {
        float k = float(i);
        float z = 1.0 + (k - fract(T)) * dz;
        if (z < 0.6) continue;
        float ybase = yh + camH * F / z;
        float amp = 7.0 * F / z;
        if (px.y > ybase + 6.0 * s || px.y < ybase - amp - 6.0 * s) continue;
        float wr = k + floor(T);
        float wx = floor((px.x - W * 0.5) * z / F + camX + 0.5);
        float h = fbm(vec2(wx * 0.07, wr * dz * 0.07));
        h = smoothstep(0.25, 0.85, h);
        vec2 dp = vec2(W * 0.5 + (wx - camX) * F / z, ybase - h * amp);
        float r = max(0.7, 2.6 * s / z);
        float fog = smoothstep(19.0, 6.0, z) * smoothstep(0.6, 1.2, z);
        float b = (0.18 + 0.7 * h) * fog;
        col = max(col, vec3(b) * disc(distance(px, dp), r));
    }
    return col;
}

vec3 renderScene(vec2 px) {
    if (variant > 0.5) px.x = res.x - 1.0 - px.x;
    float W = res.x, H = res.y, s = H / 1080.0;
    vec3 col = scene < 0.5 ? sceneField(px, W, H, s) : scene < 1.5 ? sceneRings(px, W, H, s) : sceneTerrain(px, W, H, s);
    // night: grey dims, red stays
    float lum = max(col.r, max(col.g, col.b)) - min(col.r, min(col.g, col.b));
    return col * mix(1.0, mix(0.55, 1.0, step(0.3, lum)), night);
}
void main() { fragColor = vec4(renderScene(floor(qt_TexCoord0 * res) + 0.5), 1.0) * qt_Opacity; }
