#version 460 core
#include <flutter/runtime_effect.glsl>

precision highp float;

uniform vec2 uSize;
uniform vec2 uCenter;
uniform float uProgress;
uniform sampler2D uScreen;

out vec4 fragColor;

const float PI = 3.14159265;

void main() {
  vec2 position = FlutterFragCoord().xy;
  vec2 delta = position - uCenter;
  float radius = length(delta);
  float reach = length(uSize);
  float t = uProgress;

  // Each pixel reads from further out, so the picture appears to fall inwards.
  float pull = 5.0 * t * t * exp(-radius / (0.45 * reach));
  float source = radius * (1.0 + pull) + 1.6 * reach * t * t * t * t;
  float angle = atan(delta.y, delta.x) + 7.0 * t * exp(-radius / (0.3 * reach));
  vec2 uv = (uCenter + source * vec2(cos(angle), sin(angle))) / uSize;

  // Outside the old screen there is nothing left: show the new page.
  bool isInside = uv.x >= 0.0 && uv.x <= 1.0 && uv.y >= 0.0 && uv.y <= 1.0;
  vec4 color = isInside ? texture(uScreen, uv) : vec4(0.0);

  float horizon = 0.1 * reach * sin(PI * t);
  float shade = smoothstep(horizon * 1.2, horizon * 0.9, radius) * step(0.001, t);
  color = mix(color, vec4(0.0, 0.0, 0.0, 1.0), shade);

  // Accretion disk, brighter on one side as if it were spinning.
  float ring = exp(-pow((radius - horizon) / (0.009 * reach), 2.0)) * sin(PI * t);
  ring *= 0.6 + 0.4 * sin(angle * 2.0 + 8.0 * t);
  color.rgb += vec3(1.0, 0.55, 0.15) * ring;
  color.a = clamp(max(color.a, ring), 0.0, 1.0);

  fragColor = vec4(min(color.rgb, vec3(color.a)), color.a);
}
