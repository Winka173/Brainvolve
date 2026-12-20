#version 460 core
#include <flutter/runtime_effect.glsl>

// A soft aurora band that drifts across a card. Premultiplied output.
uniform vec2 uSize;
uniform float uTime;
uniform vec4 uColor;

out vec4 fragColor;

void main() {
  vec2 uv = FlutterFragCoord().xy / uSize;
  float t = uTime;
  float wave = sin(uv.x * 6.0 + t * 2.0 + sin(uv.y * 3.0 + t)) * 0.5 + 0.5;
  float ripple = sin(uv.y * 5.0 - t * 1.5 + uv.x * 2.0) * 0.5 + 0.5;
  float centre = 0.3 + 0.15 * sin(uv.x * 4.0 + t * 1.7);
  float band = smoothstep(0.32, 0.0, abs(uv.y - centre));
  float a = (0.22 * wave * ripple + 0.5 * band) * (1.0 - uv.y * 0.55);
  a = clamp(a, 0.0, 1.0) * uColor.a;
  fragColor = vec4(uColor.rgb * a, a);
}
