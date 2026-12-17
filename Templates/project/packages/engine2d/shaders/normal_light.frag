#include <flutter/runtime_effect.glsl>

uniform vec4 uSurface;  // origin.xy, inverse size.xy
uniform vec4 uMaterial; // XY scale, specular strength, shininess
uniform float uPacked;
uniform vec4 uLight;    // center.xy, height, inverse radius
uniform vec4 uColor;    // tint.rgb, power
uniform vec2 uFalloff;  // inner radius, smooth flag
uniform sampler2D uMap;
out vec4 fragColor;

void main() {
  vec2 p = FlutterFragCoord().xy;
  vec4 texel = texture(uMap, (p - uSurface.xy) * uSurface.zw);
  vec3 data = texel.rgb / max(texel.a, 0.0001);
  vec2 xy = data.rg * 2.0 - 1.0;
  float z = mix(data.b * 2.0 - 1.0, sqrt(max(0.0, 1.0 - dot(xy, xy))), uPacked);
  vec3 n = normalize(vec3(xy * uMaterial.xy, max(z, 0.001)));
  vec2 delta = uLight.xy - p;
  vec3 l = normalize(vec3(delta, uLight.z));
  float t = clamp((1.0 - length(delta) * uLight.w) / max(1.0 - uFalloff.x, 0.0001), 0.0, 1.0);
  float power = uColor.a * texel.a * mix(t, t * t * (3.0 - 2.0 * t), uFalloff.y);

  // The base light already illuminates a flat surface. Only add the change
  // in Lambert response, so a flat matte map leaves the scene unchanged.
  float lambert = max(dot(n, l), 0.0);
  float diffuse = lambert - l.z;
  vec3 h = normalize(l + vec3(0.0, 0.0, 1.0));
  float mask = mix(1.0, data.b, uPacked);
  float spec = uMaterial.z * mask * lambert *
      pow(clamp(dot(n, h), 0.0, 1.0), uMaterial.w);
  float glint = clamp(spec * power, 0.0, 1.0);
  float relief = min(abs(diffuse) * power, 1.0) * (1.0 - glint);
  vec3 highlight = mix(uColor.rgb, vec3(1.0), 0.65);
  vec3 bounce = mix(uColor.rgb, vec3(1.0), 0.24);
  fragColor = vec4(highlight * glint + bounce * step(0.0, diffuse) * relief,
                   glint + relief);
}
