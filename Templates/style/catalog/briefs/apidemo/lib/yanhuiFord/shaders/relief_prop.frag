#include <flutter/runtime_effect.glsl>

uniform vec4 uWorld;  // projected centre and signed dimensions
uniform float uSlope;
uniform float uGround;
uniform sampler2D uInk;
uniform sampler2D uNormals;
out vec4 fragColor;

vec2 response(vec3 n, vec3 l, float gloss) {
  float diffuse = max(dot(n, l), 0.0);
  vec3 halfLight = normalize(l + vec3(0.0, 0.0, 1.0));
  float spec = pow(clamp(dot(n, halfLight), 0.0, 1.0), 18.0);
  return vec2(diffuse - l.z, gloss * spec * diffuse);
}

void main() {
  vec2 local = FlutterFragCoord().xy;
  vec2 uv = local + vec2(0.5);
  // Sample both textures before any divergent branch. Mipmap derivatives
  // otherwise cross discarded pixels at the edge of fine needles.
  vec4 ink = texture(uInk, uv);
  vec4 mat = texture(uNormals, uv);
  if (ink.a < 0.001 || max(abs(local.x), abs(local.y)) > 0.5) {
    fragColor = vec4(0.0);
  } else {
    vec3 packedMat = mat.rgb / max(mat.a, 0.001);
    float solid = smoothstep(0.02, 0.70, mat.a);
    vec2 xy = (packedMat.rg * 2.0 - 1.0) * solid;
    vec3 n = normalize(vec3(xy * vec2(uSlope, 1.0), sqrt(max(0.001, 1.0 - dot(xy, xy)))));
    float gloss = packedMat.b * solid;
    vec2 pos = uWorld.xy + local * uWorld.zw;
    vec3 sun = normalize(vec3(-1690.0, -1100.0, 1450.0) - vec3(pos, 0.0));
    vec2 day = response(n, sun, gloss);
    vec3 shine = vec3(1.0, 0.96, 0.86) * (0.27 * day.y);
    if (uGround > 0.5) {
      // Meadow pigment is baked into the ground. Add only its lighting delta.
      vec3 delta = (vec3(0.23 * day.x) + shine) * 0.90;
      float alpha = clamp(2.0 * max(max(abs(delta.r), abs(delta.g)), abs(delta.b)), 0.0, 1.0);
      fragColor = vec4(clamp(vec3(0.5 * alpha) + delta, vec3(0.0), vec3(alpha)), alpha) * mat.a;
    } else {
      vec3 tint = vec3(1.06, 1.01, 0.94);
      vec3 dye = ink.rgb * tint / max(ink.a, 0.001);
      float gray = dot(dye, vec3(0.2126, 0.7152, 0.0722));
      float chroma = max(dye.r, max(dye.g, dye.b)) - min(dye.r, min(dye.g, dye.b));
      float pigment = smoothstep(0.07, 0.23 + 0.0001 / max(ink.a, 0.001), chroma);
      vec3 base = mix(vec3(gray), dye, mix(0.73, 0.55, pigment));
      base = mix(base, vec3(0.805, 0.78, 0.735), 0.19);
      vec3 lit = (base * (1.0 + 0.46 * day.x) + shine) * 0.95;
      fragColor = vec4(clamp(lit, 0.0, 1.0) * ink.a, ink.a);
    }
  }
}
