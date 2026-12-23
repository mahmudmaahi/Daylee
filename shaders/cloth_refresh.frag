#version 460 core
#include <flutter/runtime_effect.glsl>

// Cloth "pinch & gather" pull-to-refresh.
// The page snapshot (uTex) is gathered TOWARD a grab point near the top, as if
// a finger pinches the screen like a handkerchief and lifts it into a peak,
// with fabric folds radiating down from the pinch. Content is pulled inward
// (a pinch), the opposite of a fish-eye bulge, so it reads as gathered cloth.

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
  float base = clamp(pull, 0.0, 1.0);

  // The finger grabs just under the status bar and draws down a little as you
  // pull, so the pinch travels with the gesture.
  vec2 grab = vec2(clamp(uCenterX, 0.0, 1.0), 0.11 + 0.06 * base);

  // The gathered region and its strength grow with the pull.
  float radius = mix(0.0, 0.46, base) + over * 0.10;
  float amount = mix(0.0, 0.58, base) + over * 0.08;   // pinch depth

  // Aspect-corrected space so the gather stays round.
  vec2 asp = vec2(uSize.x / uSize.y, 1.0);
  vec2 g = grab * asp;
  vec2 d = uv * asp - g;
  float dist = length(d);
  float angle = atan(d.y, d.x);

  vec2 warped = uv;
  float shade = 0.0;   // <0 crease shadow, >0 highlight

  if (radius > 0.0001 && dist < radius) {
    float p = dist / radius;                       // 0 at grab .. 1 at edge
    float fall = 1.0 - smoothstep(0.0, 1.0, p);    // 1 at apex .. 0 at edge
    vec2 dir = d / max(dist, 0.0001);

    // Pinch: sample from further out near the apex so content is drawn toward
    // the grab point and compressed into a gathered cone.
    float k = amount;                              // 0..~0.72
    float newDist = pow(p, 1.0 - k) * radius;
    warped = (g + dir * newDist) / asp;

    // Lift the apex: content just below the grab rises toward the peak.
    warped.y += fall * amount * 0.06;

    // Fabric folds radiating from the pinch (shading only). More folds, and
    // they bite harder, as the cloth gathers tighter.
    float folds = sin(angle * 9.0 + 1.5);
    shade += folds * fall * fall * (0.08 + 0.10 * base);

    // Bright lifted peak with a soft shadow ring just around it.
    shade += (smoothstep(0.55, 0.0, p) - 0.30) * (0.14 + 0.08 * base);
  }

  // The whole sheet is tugged down a touch as you pull.
  warped.y -= pull * 0.02;

  vec4 col = texture(uTex, clamp(warped, 0.0, 1.0));
  col.rgb *= (1.0 + shade);

  // While refreshing, a gentle shimmer sweeps down the gathered folds.
  if (uLoading > 0.5) {
    float sweep = sin((uv.y * 10.0) - uTime * 3.0) * 0.05;
    float m = 1.0 - smoothstep(0.0, 0.5, dist);
    col.rgb *= (1.0 + sweep * m);
  }

  fragColor = col;
}
