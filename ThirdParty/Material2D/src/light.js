// Radius and lamp Z are percentages of the longer side of the image.
export const lightControls = {
  power: ['光照强度', 0, 3, 0.01, 1.35],
  height: ['光源高度', 1, 100, 1, 15],
  radius: ['光照半径', 5, 150, 1, 56],
  ambient: ['环境亮度', 0, 1, 0.01, 0.38],
  gloss: ['高光强度', 0, 3, 0.01, 1.15],
  shininess: ['高光锐度', 1, 150, 1, 36],
};
export const initialLight = {
  ...Object.fromEntries(Object.entries(lightControls).map(([k, v]) => [k, v.at(-1)])),
  color: '#ffda9c',
  x: 0.425,
  y: 0.39,
};

const vertex = `#version 300 es
out vec2 uv;
void main(){
  vec2 p = vec2((gl_VertexID << 1) & 2, gl_VertexID & 2);
  uv = vec2(p.x, 1.0 - p.y);
  gl_Position = vec4(p * 2.0 - 1.0, 0.0, 1.0);
}`;
const fragment = `#version 300 es
precision highp float;
uniform sampler2D albedo, packedMap;
uniform vec2 aspect, position;
uniform vec3 tint;
uniform float height, radius, ambient, power, gloss, shininess;
in vec2 uv;
out vec4 pixel;
void main(){
  vec4 base = texture(albedo, uv);
  vec3 m = texture(packedMap, uv).rgb;
  vec2 xy = m.xy * 2.0 - 1.0;
  vec3 n = normalize(vec3(xy, sqrt(max(0.0,1.0-dot(xy,xy)))));
  vec2 delta = (position - uv) * aspect;
  vec3 l = normalize(vec3(delta, height));
  vec3 h = normalize(l + vec3(0.0, 0.0, 1.0));
  float lambert = max(0.0, dot(n, l));
  float falloff = power * (1.0 - smoothstep(0.1, 1.0, length(delta) / radius));
  float spec = m.b * gloss * lambert * pow(clamp(dot(n,h),0.0,1.0), shininess);
  vec3 indirect = base.rgb * ambient * vec3(.85,.93,1.0);
  vec3 direct = base.rgb * tint * (.16 + .64 * lambert);
  vec3 lit = indirect + falloff * (direct + mix(tint, vec3(1), .65) * spec);
  pixel = vec4(lit, base.a);
}`;

function gpu(gl) {
  const program = gl.createProgram();
  for (const [kind, code] of [
    [gl.VERTEX_SHADER, vertex],
    [gl.FRAGMENT_SHADER, fragment],
  ]) {
    const shader = gl.createShader(kind);
    gl.shaderSource(shader, code);
    gl.compileShader(shader);
    if (!gl.getShaderParameter(shader, gl.COMPILE_STATUS)) throw Error(gl.getShaderInfoLog(shader));
    gl.attachShader(program, shader);
    gl.deleteShader(shader);
  }
  gl.linkProgram(program);
  if (!gl.getProgramParameter(program, gl.LINK_STATUS)) throw Error(gl.getProgramInfoLog(program));
  gl.useProgram(program);
  const uniforms = {};
  for (const name of ['albedo', 'packedMap', 'aspect', 'position', 'tint', ...Object.keys(lightControls)]) {
    uniforms[name] = gl.getUniformLocation(program, name);
  }
  gl.uniform1i(uniforms.packedMap, 1);
  const textures = [gl.createTexture(), gl.createTexture()];
  return {
    label: 'WebGL 2',
    upload(index, { data, width, height }) {
      gl.viewport(0, 0, width, height);
      gl.activeTexture(gl.TEXTURE0 + index);
      gl.bindTexture(gl.TEXTURE_2D, textures[index]);
      for (const axis of [gl.TEXTURE_WRAP_S, gl.TEXTURE_WRAP_T]) {
        gl.texParameteri(gl.TEXTURE_2D, axis, gl.CLAMP_TO_EDGE);
      }
      gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_MIN_FILTER, gl.LINEAR);
      gl.texImage2D(gl.TEXTURE_2D, 0, gl.RGBA, width, height, 0, gl.RGBA, gl.UNSIGNED_BYTE, data);
      const dim = Math.max(width, height);
      gl.uniform2f(uniforms.aspect, width / dim, height / dim);
    },
    draw(p, rgb) {
      gl.uniform2f(uniforms.position, p.x, p.y);
      gl.uniform3fv(uniforms.tint, rgb);
      for (const k of Object.keys(lightControls)) {
        gl.uniform1f(uniforms[k], k === 'height' || k === 'radius' ? p[k] / 100 : p[k]);
      }
      gl.drawArrays(gl.TRIANGLES, 0, 3);
    },
  };
}

// Shared with the MCP light preview. Inputs are RGBA and engine2d packed XY + gloss.
export function shade(output, diff, map, p, rgb = lightRGB(p.color)) {
      const { data, width: w, height: h } = output;
      const unit = Math.max(w, h) / 100,
        z = p.height * unit;
      const ambient = [0.85 * p.ambient, 0.93 * p.ambient, p.ambient];
      for (let y = 0, j = 0; y < h; y++) {
        const dy = p.y * h - y - 0.5;
        for (let x = 0; x < w; x++, j += 4) {
          const dx = p.x * w - x - 0.5;
          const d2 = dx * dx + dy * dy;
          const t = Math.max(0, Math.min(1, (1 - Math.sqrt(d2) / (p.radius * unit)) / 0.9));
          const f = p.power * t * t * (3 - 2 * t);
          const nx = map[j] / 127.5 - 1,
            ny = map[j + 1] / 127.5 - 1;
          const nz = Math.sqrt(Math.max(0, 1 - nx * nx - ny * ny));
          const l = Math.sqrt(d2 + z * z);
          const dot = (nx * dx + ny * dy + nz * z) / l;
          const lambert = Math.max(0, dot);
          const halfDot = Math.max(0, Math.min(1, (dot + nz) / Math.sqrt(2 + (2 * z) / l)));
          const spec = map[j + 2] * p.gloss * lambert * halfDot ** p.shininess;
          for (let c = 0; c < 3; c++) {
            data[j + c] =
              diff[j + c] * (ambient[c] + f * rgb[c] * (0.16 + 0.64 * lambert)) +
              f * spec * (0.65 + 0.35 * rgb[c]);
          }
          data[j + 3] = diff[j + 3];
        }
      }
}

function lightRGB(color) {
  return color.slice(1).match(/../g).map(s => parseInt(s, 16) / 255);
}

// Keep light dragging usable in browsers with hardware acceleration disabled.
function cpu(canvas) {
  const ctx = canvas.getContext('2d');
  const textures = [];
  let output;
  return {
    label: 'Canvas 2D',
    upload(index, image) {
      textures[index] = image.data;
      if (index === 0) output = ctx.createImageData(image.width, image.height);
    },
    draw(p, rgb) {
      const [diff, map] = textures;
      shade(output, diff, map, p, rgb);
      ctx.putImageData(output, 0, 0);
    },
  };
}

export function renderer(canvas) {
  const gl = canvas.getContext('webgl2', { premultipliedAlpha: false, antialias: false });
  const backend = gl ? gpu(gl) : cpu(canvas);
  return {
    label: backend.label,
    upload: backend.upload,
    draw(p) {
      backend.draw(p, lightRGB(p.color));
    },
  };
}
