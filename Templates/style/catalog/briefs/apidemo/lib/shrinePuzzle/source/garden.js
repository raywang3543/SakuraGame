import * as T from 'three'
import { GLTFLoader } from 'three/addons/loaders/GLTFLoader.js'
import { MeshoptDecoder } from 'meshoptimizer/decoder'

export async function garden(renderer) {
  const raw = atob(document.querySelector('#model').textContent.trim())
  const data = new Uint8Array(raw.length)
  for (let j = 0; j < data.length; j++) data[j] = raw.charCodeAt(j)
  const { scene } = await new GLTFLoader()
    .setMeshoptDecoder(MeshoptDecoder)
    .parseAsync(data.buffer, '')
  const sun = new T.OrthographicCamera(-15, 15, 15, -15, 0.1, 68)
  sun.position.set(-14, 24, 12)
  sun.lookAt(0, 0, 0)
  sun.updateMatrixWorld()
  const depth = new T.WebGLRenderTarget(2048, 2048, {
    depthTexture: new T.DepthTexture(2048, 2048),
  })
  scene.traverse((o) => {
    if (o.isMesh) {
      o.material.transparent = false
      o.material.alphaTest = 0.44
      o.material.depthWrite = true
      o.material.map.updateMatrix()
      o.material.map.anisotropy = 4
    }
  })
  scene.overrideMaterial = new T.MeshDepthMaterial({ side: T.DoubleSide })
  renderer.setRenderTarget(depth)
  renderer.render(scene, sun)
  renderer.setRenderTarget(null)
  scene.overrideMaterial = null
  const pulse = { value: -30 },
    from = { value: new T.Vector3() },
    fade = { value: 0 }
  const tiles = Array.from({ length: 10 }, (_, i) => {
    const obj = scene.getObjectByName('Tile' + i)
    const center = new T.Box3().setFromObject(obj).getCenter(new T.Vector3())
    const hover = { value: 0 },
      strength = { value: 0 }
    obj.traverse((mesh) => {
      if (!mesh.isMesh) return
      const tex = mesh.material.map
      mesh.material = new T.ShaderMaterial({
        uniforms: {
          albedo: { value: tex },
          uvM: { value: tex.matrix },
          shadowTex: { value: depth.depthTexture },
          lightM: {
            value: new T.Matrix4().multiplyMatrices(
              sun.projectionMatrix,
              sun.matrixWorldInverse,
            ),
          },
          pulse,
          from,
          fade: strength,
          hover,
        },
        vertexColors: true,
        side: T.DoubleSide,
        vertexShader: `
     uniform mat3 uvM;
     varying vec2 vUv;
     varying vec3 P,N,C;
     void main(){
      P=position;N=normal;C=color.rgb;vUv=(uvM*vec3(uv,1.)).xy;
      gl_Position=projectionMatrix*modelViewMatrix*vec4(P,1.);
     }`,
        fragmentShader: `
     uniform sampler2D albedo,shadowTex;
     uniform vec3 from;
     uniform float pulse,fade,hover;
     uniform mat4 lightM;
     varying vec2 vUv;
     varying vec3 P,N,C;
     void main(){
      vec4 tex=texture2D(albedo,vUv);
      if(tex.a<.4)discard;
      vec3 n=normalize(N+vec3(.000001));
      vec3 q=(lightM*vec4(P+n*.025,1.)).xyz*.5+.5;
      float sun=0.;
      for(int x=-1;x<=1;x++)for(int y=-1;y<=1;y++)
       sun+=step(q.z-.00065,texture2D(shadowTex,q.xy+vec2(x,y)*.00065).r)/9.;
      float f=max(0.,dot(n,normalize(vec3(-14.,24.,12.))));
      vec3 lit=vec3(.51,.54,.64)+max(0.,n.y)*.24+sun*(.18+.66*f)*vec3(1.15,.99,.76);
      vec3 c=C*tex.rgb*lit;
      c+=vec3(.014,.008,.007)+max(n.z,0.)*vec3(.037,.018,.01);
      c=mix(vec3(dot(c,vec3(.24,.62,.14))),c,1.13);
      float d=abs(length(P-from)-pulse);
      c+=vec3(1.,.72,.31)*(fade*(1.15*exp(-5.*d*d)+.31*exp(-.36*d*d))+.12*hover);
      gl_FragColor=vec4(max(c,vec3(.004)),1.);
      #include <colorspace_fragment>
     }`,
      })
    })
    return { obj, center, hover, strength, i }
  })
  const preview = new T.Group(),
    ghosts = []
  for (const tile of tiles) {
    const phantom = tile.obj.clone()
    const mat = new T.MeshBasicMaterial({
      color: 0xffe6a8,
      transparent: true,
      opacity: 0.21,
      depthWrite: true,
      side: T.DoubleSide,
    })
    mat.forceSinglePass = true
    phantom.traverse((o) => {
      if (o.isMesh) o.material = mat
    })
    ghosts.push(phantom)
    preview.add(phantom)
  }
  return { scene, tiles, preview, ghosts, from, pulse, fade }
}

export function paintSky(ctx, w, h) {
  let seed = 471
  const rand = () => (seed = (seed * 16807) % 2147483647) / 2147483647
  ctx.clearRect(0, 0, w, h)
  // A hazy ridge, a distant sun and contours of a quiet pond.
  const r = Math.min(w, h) * 0.075,
    x = w * 0.71,
    y = h * 0.22
  let gl = ctx.createRadialGradient(x, y, 0, x, y, r * 3)
  gl.addColorStop(0, '#ffdfa053')
  gl.addColorStop(1, '#ffefad00')
  ctx.fillStyle = gl
  ctx.fillRect(0, 0, w, h)
  ctx.beginPath()
  ctx.arc(x, y, r, 0, 7)
  ctx.fillStyle = '#ffe5af78'
  ctx.fill()
  for (let i = 0; i < 4; i++) {
    ctx.beginPath()
    ctx.moveTo(0, h)
    let line = 0
    for (let j = 0; j <= w + 6; j += 5) {
      line = line * 0.9 + rand() * 5 - 2.5
      const t = j / w
      ctx.lineTo(
        j,
        h *
          (0.31 +
            i * 0.068 +
            0.102 * Math.sin(t * 4 + 5) +
            0.04 * Math.sin(t * 16 + i * 4) +
            0.018 * Math.sin(t * 42 + i) +
            0.05 * Math.cos(t * 7 + 5 * i)) +
          line,
      )
    }
    ctx.lineTo(w, h)
    ctx.fillStyle = ['#bed7bd17', '#78aaa23a', '#23575f42', '#0f434d47'][i]
    ctx.fill()
  }
  const fog = ctx.createLinearGradient(0, h * 0.23, 0, h * 0.72)
  fog.addColorStop(0, '#abcdba00')
  fog.addColorStop(0.52, '#92c8ba24')
  fog.addColorStop(1, '#153f4800')
  ctx.fillStyle = fog
  ctx.fillRect(0, 0, w, h)
  for (let i = 0; i < 430; i++) {
    const xx = rand() * w,
      yy = (0.61 + rand() * 0.39) * h
    ctx.fillStyle = 'rgba(216,237,210,' + rand() * 0.075 + ')'
    ctx.fillRect(xx, yy, rand() * w * 0.052, 0.3 + rand())
  }
  for (let i = 0; i < 32000; i++) {
    ctx.fillStyle = rand() > 0.5 ? '#ebfcd411' : '#002e3815'
    ctx.fillRect(rand() * w, rand() * h, 1, 1)
  }
}
