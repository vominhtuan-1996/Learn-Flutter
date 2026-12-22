#version 460 core
#include <flutter/runtime_effect.glsl>

precision highp float;

// Giọt lỏng ánh ngọc trai cho dialog loading: mềm, chậm, ăn theo màu theme.
uniform vec2 uSize;
uniform float uT;     // 0..1, lặp liền mạch
uniform vec3 uTint;   // màu chủ đạo (primary của theme), 0..1
uniform float uDark;  // 1 = nền tối

out vec4 fragColor;

const float TAU = 6.2831853;

float smin(float a, float b, float k) {
  float h = clamp(0.5 + 0.5 * (b - a) / k, 0.0, 1.0);
  return mix(b, a, h) - k * h * (1.0 - h);
}

float map(vec3 p) {
  float a = uT * TAU;
  // Lõi "thở" chậm, 3 giọt vệ tinh tách ra rồi nhập lại, mọi chu kỳ là số vòng nguyên.
  float d = length(p) - (0.30 + 0.02 * sin(2.0 * a));
  for (int i = 0; i < 3; i++) {
    float fi = float(i);
    float ang = a + fi * TAU / 3.0;
    float reach = 0.30 + 0.16 * (0.5 + 0.5 * sin(a * 2.0 + fi * 2.1));
    vec3 c = vec3(cos(ang) * reach, sin(ang) * reach * 0.8, 0.12 * sin(ang * 2.0));
    d = smin(d, length(p - c) - 0.13, 0.28);
  }
  // Mặt lăn tăn rất nhẹ cho cảm giác chất lỏng.
  return d + 0.006 * sin(9.0 * p.x + a * 2.0) * sin(9.0 * p.y - a);
}

vec3 normalAt(vec3 p) {
  vec2 e = vec2(0.0015, 0.0);
  return normalize(vec3(map(p + e.xyy) - map(p - e.xyy), map(p + e.yxy) - map(p - e.yxy), map(p + e.yyx) - map(p - e.yyx)));
}

// Màu ánh kim mỏng (như màng xà phòng) theo góc nhìn.
vec3 iridescent(float x) {
  return 0.5 + 0.5 * cos(TAU * (x + vec3(0.0, 0.33, 0.67)));
}

void main() {
  vec2 p = (FlutterFragCoord().xy - 0.5 * uSize) / min(uSize.x, uSize.y);
  p.y = -p.y;
  float px = 1.5 / min(uSize.x, uSize.y);

  // Bóng đổ mềm dưới giọt.
  float sh = length((p - vec2(0.0, -0.40)) * vec2(1.0, 4.5));
  float shadow = smoothstep(0.55, 0.0, sh) * mix(0.16, 0.35, uDark);

  vec3 ro = vec3(0.0, 0.0, -2.2), rd = normalize(vec3(p, 1.25));
  // Bỏ qua nhanh tia không chạm khối cầu bao (r = 0.85): phần lớn điểm ảnh của dialog.
  float b = dot(ro, rd), c = dot(ro, ro) - 0.72;
  float disc = b * b - c;
  if (disc < 0.0) {
    fragColor = vec4(0.0, 0.0, 0.0, shadow);
    return;
  }
  float t = -b - sqrt(disc), minD = 1e3;
  bool hit = false;
  for (int i = 0; i < 44; i++) {
    float d = map(ro + rd * t);
    minD = min(minD, d);
    if (d < 0.0012) { hit = true; break; }
    t += d;
    if (t > 3.2) break;
  }

  vec3 tint = uTint;
  if (!hit) {
    // Viền khử răng cưa: mép giọt mờ dần trong ~1.5 px.
    float edge = smoothstep(px, 0.0, minD);
    vec3 rim = mix(tint, vec3(1.0), 0.5);
    float aEdge = max(edge, shadow);
    fragColor = vec4(rim * edge, aEdge);
    return;
  }

  vec3 pos = ro + rd * t, n = normalAt(pos);
  float ndv = max(dot(n, -rd), 0.0);
  float fres = pow(1.0 - ndv, 3.0);
  vec3 l = normalize(vec3(-0.45, 0.75, -0.5));
  float diff = 0.55 + 0.45 * max(dot(n, l), 0.0);
  float spec = pow(max(dot(reflect(-l, n), -rd), 0.0), 28.0);
  // Phản chiếu môi trường dịu: trên sáng, dưới ngả màu tint.
  vec3 r = reflect(rd, n);
  vec3 envTop = mix(vec3(1.0), vec3(0.85, 0.88, 1.0), uDark);
  vec3 env = mix(tint * mix(0.45, 0.3, uDark), envTop, smoothstep(-0.4, 0.7, r.y));

  vec3 base = mix(tint, vec3(1.0), 0.28);
  vec3 col = base * diff * 0.75 + env * 0.35;
  col = mix(col, iridescent(0.55 + fres * 0.8 + uT) * 0.9 + base * 0.2, fres * 0.45);
  col += vec3(1.0) * spec * 0.55;
  fragColor = vec4(clamp(col, 0.0, 1.0), 1.0);
}
