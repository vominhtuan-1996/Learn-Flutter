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
  // Thời gian chạy trên một vòng tròn trong không gian nhiễu => lặp liền mạch.
  vec2 loopOff = vec2(cos(a), sin(a)) * 0.8;
  vec2 q = vec2(fbm(p * 3.0 + loopOff), fbm(p * 3.0 + vec2(5.2, 1.3) - loopOff));
  float f = fbm(p * 3.0 + 2.5 * q + loopOff * 0.5);
  float inside = smoothstep(0.4, 0.38, r);
  vec3 plasma = palette(f * 1.2 + 0.2 * length(q) + 0.6) * (0.4 + 1.2 * f * f);
  // Mặt cầu: tối dần về mép, sáng ở rìa (fresnel), thêm điểm loá.
  float z = sqrt(max(0.0, 0.16 - r * r)) / 0.4;
  vec3 col = plasma * (0.35 + 0.65 * z) + palette(0.9) * pow(1.0 - z, 4.0) * 0.8 * inside;
  col += vec3(1.0) * pow(max(0.0, 1.0 - length(p - vec2(-0.13, 0.15)) / 0.12), 3.0) * 0.6 * inside;
  float halo = exp(-max(r - 0.4, 0.0) * 14.0) * (1.0 - inside) * (0.6 + 0.4 * sin(a * 2.0));
  vec3 haloCol = palette(0.8) * halo;
  fragColor = premul(col * inside + haloCol, inside + halo * 0.8);
}
