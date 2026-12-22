#version 460 core
#include <flutter/runtime_effect.glsl>

// Cloth / fabric pull-to-refresh warp.
// The page snapshot (uTex) is pushed outward from a grab point near the top,
// as if a finger pulls the screen down like a sheet of fabric, with creases
// radiating from the grab point.

uniform vec2 uSize;      // widget size in pixels            (floats 0,1)
uniform float uPull;     // 0..~1.6 pull progress            (float 2)
uniform float uCenterX;  // 0..1 horizontal grab point       (float 3)
uniform float uTime;     // seconds, for the loading shimmer (float 4)
uniform float uLoading;  // 0 or 1                           (float 5)
uniform sampler2D uTex;  // snapshot of the page             (sampler 0)

out vec4 fragColor;

void main() {
  vec2 fragCoord = FlutterFragCoord().xy;
  vec2 uv = fragCoord / uSize;              // 0..1, origin top-left

  float pull = clamp(uPull, 0.0, 1.6);
  float over = max(pull - 1.0, 0.0);

  // Grab point just under the status bar.
  vec2 grab = vec2(clamp(uCenterX, 0.0, 1.0), 0.13);

  // The fold grows as you pull.
  float radius = mix(0.0, 0.58, clamp(pull, 0.0, 1.0)) + over * 0.14;
  float amount = mix(0.0, 0.34, clamp(pull, 0.0, 1.0)) + over * 0.12;

  // Work in an aspect-corrected space so the bulge stays round.
  vec2 asp = vec2(uSize.x / uSize.y, 1.0);
  vec2 g = grab * asp;
  vec2 d = uv * asp - g;
  float dist = length(d);
  float angle = atan(d.y, d.x);

  vec2 warped = uv;
  float shade = 0.0;   // <0 crease shadow, >0 highlight

  if (radius > 0.0001 && dist < radius) {
    float p = dist / radius;                      // 0 at grab .. 1 at edge
    float falloff = 1.0 - smoothstep(0.0, 1.0, p);
    vec2 dir = d / max(dist, 0.0001);

    // Smooth fish-eye bulge: remap the radius so the centre magnifies and the
    // edge stays put — fabric pushed toward you, no collapse at the centre.
    float k = amount * 1.7;
    float newDist = pow(p, 1.0 + k) * radius;
    warped = (g + dir * newDist) / asp;

    // Gentle radiating creases (shading only, a few soft folds).
    float wrinkles = sin(angle * 6.0 + 1.5) * falloff * falloff;
    shade += wrinkles * 0.10;
    // Soft peak highlight, darker rim around it.
    shade += (falloff - 0.4) * 0.16;
  }

  // The whole sheet is tugged down a touch as you pull.
  warped.y -= pull * 0.03;

  vec4 col = texture(uTex, clamp(warped, 0.0, 1.0));
  col.rgb *= (1.0 + shade);

  // While refreshing, a gentle shimmer sweeps across the fold.
  if (uLoading > 0.5) {
    float sweep = sin((uv.x - uTime * 0.7) * 11.0) * 0.05;
    float m = 1.0 - smoothstep(0.0, 0.55, dist);
    col.rgb *= (1.0 + sweep * m);
  }

  fragColor = col;
}
