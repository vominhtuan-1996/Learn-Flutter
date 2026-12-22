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
  vec2 p = uv() * 1.15;
  float a = uT * TAU;
  float r = length(p);
  // Gập mặt phẳng thành 6 cánh đối xứng.
  float ang = atan(p.y, p.x) + a / 6.0;
  float sector = TAU / 6.0;
  ang = abs(mod(ang, sector) - sector * 0.5);
  vec2 q = vec2(cos(ang), sin(ang)) * r;
  vec2 c = vec2(0.62, 0.33) + 0.06 * vec2(cos(a), sin(2.0 * a));
  float acc = 0.0;
  vec2 z = q * 1.6;
  for (int i = 0; i < 9; i++) {
    z = abs(z) / max(dot(z, z), 0.08) - c; // fractal "Kali"
    acc += exp(-length(z) * 1.8);
  }
  float mask = smoothstep(0.5, 0.42, r);
  vec3 col = palette(acc * 0.18 + r + uT) * (0.25 + acc * 0.35);
  fragColor = premul(col * mask, mask * clamp(acc * 0.6, 0.0, 1.0));
}
