#version 460 core
#include <flutter/runtime_effect.glsl>

precision highp float;

uniform vec2 uSize;
uniform vec2 uCenter;
uniform float uProgress;
uniform sampler2D uScreen;

out vec4 fragColor;

float hash(vec2 p) {
  p = fract(p * vec2(123.34, 456.21));
  p += dot(p, p + 45.32);
  return fract(p.x * p.y);
}

float noise(vec2 p) {
  vec2 cell = floor(p);
  vec2 f = fract(p);
  f = f * f * (3.0 - 2.0 * f);
  return mix(
    mix(hash(cell), hash(cell + vec2(1.0, 0.0)), f.x),
    mix(hash(cell + vec2(0.0, 1.0)), hash(cell + vec2(1.0, 1.0)), f.x),
    f.y);
}

float fbm(vec2 p) {
  return 0.5 * noise(p) + 0.25 * noise(p * 2.1) + 0.125 * noise(p * 4.3) + 0.0625 * noise(p * 8.7);
}

void main() {
  vec2 position = FlutterFragCoord().xy;
  float reach = length(max(uCenter, uSize - uCenter));

  // How late this pixel burns: far from the spark is later, noise makes the edge ragged.
  float resistance = length(position - uCenter) / reach + 0.45 * fbm(position / 46.0);
  float front = mix(-0.2, 1.5, uProgress);
  float left = resistance - front;

  if (left < 0.0) {
    fragColor = vec4(0.0);
    return;
  }

  vec4 paper = texture(uScreen, position / uSize);
  float scorch = smoothstep(0.16, 0.03, left);
  vec3 color = mix(paper.rgb, paper.rgb * vec3(0.16, 0.08, 0.04), scorch);

  float flicker = 0.75 + 0.25 * noise(position / 9.0 + uProgress * 60.0);
  float ember = smoothstep(0.045, 0.0, left) * flicker;
  color = mix(color, vec3(1.0, 0.42, 0.06), ember);
  color = mix(color, vec3(1.0, 0.93, 0.6), smoothstep(0.014, 0.0, left) * flicker);

  fragColor = vec4(color, 1.0) * paper.a;
}
