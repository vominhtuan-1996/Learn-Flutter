#version 460 core
#include <flutter/runtime_effect.glsl>

precision highp float;

uniform vec2 uSize;
uniform vec2 uCenter;
uniform float uProgress;
uniform sampler2D uScreen;

out vec4 fragColor;

const float RIM = 70.0;

vec4 screenAt(vec2 position) {
  return texture(uScreen, clamp(position / uSize, vec2(0.0), vec2(1.0)));
}

void main() {
  vec2 position = FlutterFragCoord().xy;
  vec2 delta = position - uCenter;
  float radius = length(delta);
  vec2 direction = delta / max(radius, 0.001);

  float front = uProgress * (length(max(uCenter, uSize - uCenter)) + RIM);
  float ahead = radius - front;
  float strength = smoothstep(0.0, 0.08, uProgress);

  if (ahead < -RIM) {
    fragColor = vec4(0.0);
    return;
  }

  // Waves run ahead of the front and die out with distance.
  float envelope = exp(-abs(ahead) / 90.0) * strength;
  float height = sin(ahead * 0.085) * envelope;
  vec2 offset = -direction * height * 26.0;

  // Water splits light: each channel bends by a slightly different amount.
  vec4 color = vec4(
    screenAt(position + offset * 1.25).r,
    screenAt(position + offset).g,
    screenAt(position + offset * 0.75).b,
    1.0);

  float slope = cos(ahead * 0.085) * envelope;
  float light = dot(direction, normalize(vec2(-0.6, -0.8)));
  color.rgb += vec3(0.85, 0.95, 1.0) * max(0.0, slope * light) * 0.45;
  color.rgb -= vec3(0.10) * max(0.0, -slope * light);

  // The wet rim thins out into the new page.
  float cover = mix(1.0, smoothstep(-RIM, 0.0, ahead), strength);
  fragColor = vec4(clamp(color.rgb, 0.0, 1.0), 1.0) * cover;
}
