import * as THREE from 'three'
import { createCanvas } from '@napi-rs/canvas'
import { writeFileSync, openSync, writeSync, closeSync } from 'node:fs'
import { buildBase, yardHeightAt } from 'hakurei/base'
import { createMaterials } from 'hakurei/materials'
import { createTextureLibrary } from 'hakurei/textures'
import { buildShrine } from 'hakurei/shrine'
import { buildProps } from 'hakurei/props'
import { buildNature } from 'hakurei/nature'
globalThis.document = { createElement: () => createCanvas(1, 1) } as any
const shared = { uTime: { value: 0 } },
  mats = createMaterials(shared, createTextureLibrary()),
  base = buildBase(mats)
const roots = [
  base,
  buildShrine(mats),
  buildProps(mats, shared),
  buildNature(mats, shared, (x, z) => yardHeightAt(x, z, base.layout)),
]
const images = [],
  stream = openSync('garden.raw', 'w'),
  white = createCanvas(1, 1)
white.getContext('2d').fillStyle = '#fff'
white.getContext('2d').fillRect(0, 0, 1, 1)
const p = new THREE.Vector3(),
  uv = new THREE.Vector2(),
  col = new THREE.Color(),
  norm = p.clone(),
  matrix = new THREE.Matrix4()
for (const { group } of roots) {
  group.updateMatrixWorld(true)
  let n = 0
  group.traverse((o: any) => {
    if (
      !o.isMesh ||
      !o.visible ||
      o.material.opacity < 0.6 ||
      o.material === mats.petal
    )
      return
    const g = o.geometry,
      a = g.attributes,
      ix = g.index,
      len = ix ? ix.count : a.position.count
    const buffer = new Float32Array(len * 12)
    for (let i = 0; i < (o.isInstancedMesh ? o.count : 1); i++) {
      if (o.isInstancedMesh) {
        o.getMatrixAt(i, matrix)
        matrix.premultiply(o.matrixWorld)
      } else matrix.copy(o.matrixWorld)
      const nm = new THREE.Matrix3().getNormalMatrix(matrix)
      const tint = new THREE.Color(1, 1, 1)
      if (o.instanceColor) o.getColorAt(i, tint)
      for (let k = 0; k < len; k++) {
        const j = ix ? ix.getX(k) : k
        const mat = Array.isArray(o.material)
          ? o.material[
              g.groups.find((gr) => gr.start <= k && gr.start + gr.count > k)
                .materialIndex
            ]
          : o.material
        p.fromBufferAttribute(a.position, j).applyMatrix4(matrix)
        norm.fromBufferAttribute(a.normal, j).applyNormalMatrix(nm)
        col.copy(mat.color || new THREE.Color(1, 1, 1)).multiply(tint)
        if (a.color && mat.vertexColors)
          col.multiply(new THREE.Color().fromBufferAttribute(a.color, j))
        const map = mat.map,
          img = map?.image || white
        if (!images.includes(img)) images.push(img)
        if (map && a.uv)
          uv.fromBufferAttribute(a.uv, j).multiply(map.repeat).add(map.offset)
        else uv.set(0, 0)
        buffer.set(
          [
            p.x,
            p.y,
            p.z,
            norm.x,
            norm.y,
            norm.z,
            col.r,
            col.g,
            col.b,
            uv.x,
            uv.y,
            images.indexOf(img),
          ],
          k * 12,
        )
      }
      n += len / 3
      writeSync(stream, buffer)
    }
  })
  console.log(group.name, n)
}
closeSync(stream)
images.forEach((im, i) => {
  const canvas = createCanvas(256, 256)
  canvas.getContext('2d').drawImage(im, 0, 0, 256, 256)
  writeFileSync('tex' + i + '.png', canvas.toBuffer('image/png'))
})
console.log('textures', images.length)
