#version 460 core
#include <flutter/runtime_effect.glsl>

precision highp float;

uniform vec2 uSize;
uniform vec2 uCenter;
uniform float uProgress;
uniform sampler2D uScreen;

out vec4 fragColor;

const float PI = 3.14159265;
const int SAMPLES = 20;

float hash(float n) {
  return fract(sin(n * 91.345) * 47453.5453);
}

// Thin beams around the center, each rushing outwards at its own pace.
float stars(float angle, float radius, float beams, float time) {
  float slot = (angle / (2.0 * PI) + 0.5) * beams;
  float id = floor(slot);
  float across = abs(fract(slot) - 0.5) * 2.0;
  float seed = hash(id + beams);
  float travel = fract(seed * 7.0 + radius * 0.7 - time * (1.2 + 2.0 * seed));
  float trail = pow(1.0 - travel, 5.0);
  return step(0.45, seed) * trail * smoothstep(0.75, 0.0, across) * smoothstep(0.02, 0.35, radius);
}

void main() {
  vec2 position = FlutterFragCoord().xy;
  vec2 delta = position - uCenter;
  float radius = length(delta) / length(uSize);
  float angle = atan(delta.y, delta.x);
  float t = uProgress;

  // Motion blur: average the screen along the line of flight.
  float stretch = smoothstep(0.0, 0.5, t);
  stretch *= stretch * 0.9;
  vec4 screen = vec4(0.0);
  for (int i = 0; i < SAMPLES; i++) {
    float zoom = 1.0 - stretch * float(i) / float(SAMPLES - 1);
    screen += texture(uScreen, clamp((uCenter + delta * zoom) / uSize, vec2(0.0), vec2(1.0)));
  }
  screen /= float(SAMPLES);

  float beam = stars(angle, radius, 90.0, t * 2.2) + stars(angle, radius, 170.0, t * 2.8);
  vec3 tint = mix(vec3(0.45, 0.65, 1.0), vec3(1.0), clamp(beam, 0.0, 1.0));
  vec3 space = vec3(0.01, 0.015, 0.06) + vec3(0.1, 0.16, 0.5) * exp(-radius * 5.0) + tint * beam;

  vec3 color = mix(screen.rgb, space, smoothstep(0.22, 0.48, t));
  color += vec3(0.75, 0.87, 1.0) * smoothstep(0.6, 0.76, t) * exp(-radius * 2.0);

  // Arrival: the tunnel opens from the center outwards.
  float tunnel = smoothstep(0.66, 1.0, t) * 1.5;
  float cover = t < 0.66 ? 1.0 : smoothstep(tunnel - 0.35, tunnel, radius + 0.12);
  cover *= 1.0 - smoothstep(0.9, 1.0, t);
  fragColor = vec4(clamp(color, 0.0, 1.0), 1.0) * cover;
}
