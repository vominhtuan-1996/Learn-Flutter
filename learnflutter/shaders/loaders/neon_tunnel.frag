#version 460 core
#include <flutter/runtime_effect.glsl>

precision highp float;

uniform vec2 uSize;
uniform float uT;      // 0..1, lặp: khung 1 trùng khung 0
uniform float uValue;  // tiến độ 0..1

out vec4 fragColor;

const float PI = 3.14159265;
const float TAU = 6.2831853;

// Bảng màu cosine (Inigo Quilez): cam -> hồng -> tím -> xanh.
vec3 palette(float t) {
  return 0.5 + 0.5 * cos(TAU * (vec3(1.0, 1.0, 1.0) * t + vec3(0.0, 0.33, 0.67)));
}

mat2 rot(float a) {
  float c = cos(a), s = sin(a);
  return mat2(c, -s, s, c);
}

// Toạ độ chuẩn hoá: tâm khung = 0, cạnh ngắn = 1, y hướng lên.
vec2 uv() {
  vec2 p = (FlutterFragCoord().xy - 0.5 * uSize) / min(uSize.x, uSize.y);
  return vec2(p.x, -p.y);
}

float hash(vec2 p) {
  return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
  vec2 i = floor(p), f = fract(p);
  vec2 u = f * f * (3.0 - 2.0 * f);
  return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x), u.y);
}

float fbm(vec2 p) {
  float v = 0.0, a = 0.5;
  for (int i = 0; i < 5; i++) {
    v += a * noise(p);
    p = p * 2.03 + vec2(1.7, 9.2);
    a *= 0.5;
  }
  return v;
}

// Màu đã nhân alpha (Flutter yêu cầu premultiplied).
vec4 premul(vec3 c, float a) {
  a = clamp(a, 0.0, 1.0);
  return vec4(c * a, a);
}

void main() {
  vec2 p = uv();
  float r = length(p) + 1e-4;
  float ang = atan(p.y, p.x);
  float depth = 0.32 / r + uT * 4.0; // 4 vòng nguyên mỗi chu kỳ
  float twist = ang / TAU + depth * 0.15;
  float rings = smoothstep(0.08, 0.0, abs(fract(depth) - 0.5) - 0.42);
  float spokes = smoothstep(0.06, 0.0, abs(fract(twist * 8.0) - 0.5) - 0.44);
  float grid = max(rings, spokes * 0.7);
  float fade = smoothstep(0.02, 0.12, r) * smoothstep(0.5, 0.35, r);
  vec3 col = palette(fract(depth * 0.25) + ang / TAU) * grid * 1.6;
  col += palette(0.7) * exp(-r * 18.0) * 1.5; // ánh sáng cuối đường hầm
  float a = max(grid * fade, exp(-r * 18.0));
  fragColor = premul(col, a);
}
