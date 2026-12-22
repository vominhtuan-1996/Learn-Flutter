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

float map(vec3 p) {
  float a = uT * TAU;
  p.yz = rot(a) * p.yz;
  p.xz = rot(2.0 * a) * p.xz;
  float ang = atan(p.z, p.x);
  vec2 q = vec2(length(p.xz) - 0.62, p.y);
  // Gợn quanh vòng xuyến, chạy 4 vòng mỗi chu kỳ.
  return length(q) - 0.2 - 0.035 * sin(7.0 * ang + 4.0 * a);
}

vec3 normalAt(vec3 p) {
  vec2 e = vec2(0.001, 0.0);
  return normalize(vec3(map(p + e.xyy) - map(p - e.xyy), map(p + e.yxy) - map(p - e.yxy), map(p + e.yyx) - map(p - e.yyx)));
}

void main() {
  vec2 p = uv();
  vec3 ro = vec3(0.0, 0.0, -2.6), rd = normalize(vec3(p, 1.4));
  float t = 0.0, glow = 0.0;
  bool hit = false;
  for (int i = 0; i < 72; i++) {
    float d = map(ro + rd * t);
    glow += 0.012 / (0.02 + d * d * 40.0);
    if (d < 0.001) { hit = true; break; }
    t += d * 0.9;
    if (t > 6.0) break;
  }
  vec3 glowCol = palette(0.75 + 0.1 * sin(uT * TAU)) * glow * 0.06;
  if (!hit) {
    fragColor = premul(glowCol, length(glowCol));
    return;
  }
  vec3 pos = ro + rd * t, n = normalAt(pos);
  vec3 l = normalize(vec3(-0.5, 0.8, -0.6));
  float diff = max(dot(n, l), 0.0);
  float spec = pow(max(dot(reflect(-l, n), -rd), 0.0), 48.0);
  float fres = pow(1.0 - max(dot(n, -rd), 0.0), 3.0);
  vec3 base = palette(0.55 + 0.25 * n.y + 0.15 * sin(uT * TAU));
  vec3 col = base * (0.25 + 0.85 * diff) + vec3(1.0) * spec + palette(0.1) * fres * 0.9;
  fragColor = premul(col + glowCol, 1.0);
}
