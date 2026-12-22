#include <flutter/runtime_effect.glsl>

// World coordinates keep ripples and paper fibres attached when the view pans.
uniform vec2 uSize;
uniform float uTime;
uniform vec4 uMask; // world origin and inverse size of the projected masks
uniform sampler2D uSoil;
uniform sampler2D uShadow;
uniform sampler2D uAO;
out vec4 fragColor;

void main() {
  vec2 world = FlutterFragCoord().xy;
  vec2 p = world + uSize * 0.5;
  vec2 uv = p / uSize;
  vec3 base = texture(uSoil, uv).rgb;
  // Detect water before shading so reflections stay on the original pigment.
  float water = smoothstep(0.008, 0.087, base.g - base.r);
  vec3 reflection = vec3(0.0);
  if (water > 0.001) {
    float slow = sin(p.x * 0.045 + p.y * 0.103 + uTime * 1.35);
    float turn = sin(p.x * 0.023 - p.y * 0.107 - uTime * 1.12);
    float wave = p.y * 0.68 + p.x * 0.033 + 1.75 * slow + 2.1 * turn;
    float chop = sin(p.x * 0.141 - p.y * 0.28 + uTime * 1.08);
    vec2 drift = vec2(1.45 * turn + 0.48 * chop, slow + sin(wave) * 0.49);
    vec3 refracted = texture(uSoil, uv + drift * water / uSize).rgb;
    float crest = sin(wave - uTime * 2.52 + chop * 0.4);
    float light = smoothstep(0.94, 1.0, crest)
      * smoothstep(1.38, 2.0, chop + sin(p.y * 0.034 + p.x * 0.054 + uTime));
    base = mix(base, refracted, water * 0.88);
    reflection = water * vec3(0.97, 0.95, 0.78) * (light * 0.48 + 0.012 * crest);
  }
  vec2 maskUV = (world - uMask.xy) * uMask.zw;
  float inside = step(0.0, min(maskUV.x, maskUV.y)) * step(max(maskUV.x, maskUV.y), 1.0);
  float shadow = texture(uShadow, maskUV).a * inside;
  vec3 ink = vec3(0.078, 0.123, 0.174);
  vec3 cool = base * vec3(0.26, 0.32, 0.44) + ink * 0.47;
  vec3 colour = mix(base, cool, clamp(shadow * 1.16, 0.0, 1.0));
  // Occlude ambient colour only. Moving light, sun and water glints are
  // added later and the contact shading does not drift with the water.
  colour *= 1.0 - texture(uAO, maskUV).a * inside;
  // Keep the original water mask and grade only the shaded pigment.
  float gray = dot(colour, vec3(0.2126, 0.7152, 0.0722));
  float saturation = mix(0.40, 0.66, water);
  colour = mix(vec3(gray), colour, saturation);
  colour = mix(colour, vec3(0.94, 0.921, 0.896), 0.10);
  fragColor = vec4(colour + reflection, 1.0);
}
