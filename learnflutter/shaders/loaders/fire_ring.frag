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
  float a = uT * TAU;
  float r = length(p);
  // Góc 0 ở đỉnh, tăng theo chiều kim đồng hồ.
  float theta = fract(atan(p.x, p.y) / TAU + 1.0);
  float ring = 0.34;
  float filled = step(theta, uValue);
  vec2 flameUv = vec2(theta * 14.0, (r - ring) * 10.0) + vec2(cos(a), sin(a)) * 1.5;
  float n = fbm(flameUv - vec2(0.0, 2.0) * fbm(flameUv * 0.5 + vec2(sin(a), cos(a))));
  float width = 0.025 + 0.06 * n * filled;
  float d = abs(r - ring - 0.02 * filled * n);
  float flame = smoothstep(width, 0.0, d);
  float track = smoothstep(0.012, 0.0, abs(r - ring)) * 0.18;
  vec3 col = mix(vec3(1.0, 0.85, 0.3), palette(0.85 + 0.15 * theta), smoothstep(0.0, width, d)) * flame * 1.4;
  // Đầu ngọn lửa sáng rực.
  float headDist = length(p - ring * vec2(sin(uValue * TAU), cos(uValue * TAU)));
  float head = exp(-headDist * 28.0) * step(0.001, uValue) * step(uValue, 0.999);
  col += vec3(1.0, 0.9, 0.6) * head;
  fragColor = premul(col + vec3(track), max(flame * filled, track) + head);
}
