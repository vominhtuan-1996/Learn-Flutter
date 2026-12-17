#version 460 core
#include <flutter/runtime_effect.glsl>

precision highp float;

uniform vec2 uSize;
uniform vec2 uCenter;
uniform float uProgress;
uniform sampler2D uScreen;

out vec4 fragColor;

const float PI = 3.14159265;

// The sheet rolls up along this direction, from the bottom right corner.
const vec2 ROLL = vec2(0.8, 0.6);

bool isOnSheet(vec2 p) {
  return p.x >= 0.0 && p.y >= 0.0 && p.x <= uSize.x && p.y <= uSize.y;
}

vec4 backOf(vec2 p, float light) {
  vec3 print = texture(uScreen, p / uSize).rgb;
  return vec4(mix(print, vec3(0.97, 0.95, 0.91), 0.82) * light, 1.0);
}

void main() {
  vec2 position = FlutterFragCoord().xy;
  float radius = 0.11 * uSize.x;
  float along = dot(position, ROLL);
  float fold = mix(dot(uSize, ROLL), -radius - 1.0, uProgress);
  float past = along - fold;

  if (past > radius) {
    // Lifted off already: only the roll's shadow falls on the new page.
    float shadow = 0.4 * exp(-(past - radius) / 34.0) * sin(PI * uProgress);
    fragColor = vec4(0.0, 0.0, 0.0, shadow);
    return;
  }

  if (past > 0.0) {
    float theta = asin(past / radius);
    vec2 upper = position + ROLL * (radius * (PI - theta) - past);
    if (isOnSheet(upper)) {
      fragColor = backOf(upper, 0.62 + 0.38 * cos(theta));
      return;
    }
    vec2 lower = position + ROLL * (radius * theta - past);
    if (isOnSheet(lower)) {
      vec4 color = texture(uScreen, lower / uSize);
      fragColor = vec4(color.rgb * (0.55 + 0.45 * cos(theta)), color.a);
      return;
    }
    fragColor = vec4(0.0);
    return;
  }

  // The flap that has already turned over lies on top of the sheet.
  vec2 flap = position + ROLL * (PI * radius - 2.0 * past);
  if (isOnSheet(flap)) {
    fragColor = backOf(flap, 1.0 - 0.1 * exp(past / 40.0));
    return;
  }
  vec4 color = texture(uScreen, position / uSize);
  // Contact shadow just outside the flap's edge.
  float gap = max(max(flap.x - uSize.x, flap.y - uSize.y), 0.0);
  float contact = 0.35 * exp(-gap / 22.0) * smoothstep(0.0, 0.06, uProgress);
  fragColor = vec4(color.rgb * (1.0 - contact), color.a);
}
