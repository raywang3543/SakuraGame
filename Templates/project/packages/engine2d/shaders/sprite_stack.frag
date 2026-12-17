#include <flutter/runtime_effect.glsl>
uniform vec2 uTexel;
uniform vec3 uLight;
uniform float uAmbient;
uniform float uPower;
uniform sampler2D uColor;
uniform sampler2D uNormal;
out vec4 fragColor;

void main() {
  // The local coordinate system is the full atlas, even for a subrect.
  vec2 uv = (floor(FlutterFragCoord().xy) + 0.5) * uTexel;
  vec4 texel = texture(uColor, uv);
  vec4 normal = texture(uNormal, uv);
  vec3 n = normal.rgb / max(normal.a, 0.0001) * 2.0 - 1.0;
  float light = uAmbient + uPower * max(dot(normalize(n), uLight), 0.0);
  fragColor = vec4(min(texel.rgb * light, vec3(texel.a)), texel.a);
}
