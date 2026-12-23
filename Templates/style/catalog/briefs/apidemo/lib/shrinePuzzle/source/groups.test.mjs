import assert from 'node:assert/strict'
import { test } from 'node:test'
import { project, center, connections, blend, merge } from './groups.mjs'

// Independent of Three.js. Compare all geometry at multiple elevations, not
// just one coincident point, because a wrong group rotation can hide at a seam.
const tiles = [
  [-6, -6],
  [-1.5, -6],
  [1.5, -6],
  [6, -6],
  [-6, 0],
  [0, 0],
  [6, 0],
  [-6, 6],
  [0, 6],
  [6, 6],
].map(([x, z], id) => ({ center: { x, y: id % 3, z } }))
const singletons = () =>
  tiles.map(({ center: pivot }, id) => ({
    ids: [id],
    pivot,
    x: id * 35,
    y: -id * 17,
    pitch: 0.32 + id * 0.08,
    yaw: id * 1.13 - 5,
  }))
const expected = [
  '01',
  '12',
  '23',
  '45',
  '56',
  '78',
  '89',
  '04',
  '05',
  '15',
  '25',
  '35',
  '36',
  '47',
  '48',
  '58',
  '68',
  '69',
]
function sameProjection(g, h) {
  for (const p of [
    { x: 0, y: 0, z: 0 },
    { x: 0, y: 5, z: 2 },
    { x: 8, y: -2, z: 9 },
  ]) {
    const a = project(g, p),
      b = project(h, p)
    assert.ok(Math.hypot(a.x - b.x, a.y - b.y) < 1e-8)
  }
}
test('only neighbors can join, in either direction, including short row overlaps', () => {
  for (let i = 0; i < 10; i++)
    for (let j = 0; j < 10; j++) {
      if (i === j) continue
      const all = singletons(),
        g = all[i],
        t = all[j]
      Object.assign(g, project(t, g.pivot))
      const option = connections(all, g, tiles).find((m) => m.target === t)
      const key = [i, j].sort().join('')
      assert.equal(!!option, expected.includes(key), key)
      if (!option) continue
      assert.ok(option.distance < 1e-8)
      sameProjection(blend(g, t, option.edge, 1), t)
      sameProjection(merge(g, t, tiles), t)
    }
})
test('arbitrary moved and rotated subassemblies stay rigid for all 9 joins', () => {
  let seed = 0x5174
  const random = () => (seed = (seed * 16807) % 2147483647) / 2147483647
  for (let run = 0; run < 200; run++) {
    let all = singletons()
    for (let n = 0; n < 9; n++) {
      const g = all[Math.floor(random() * all.length)]
      const choices = connections(all, g, tiles)
      const { edge, target: t } = choices[Math.floor(random() * choices.length)]
      const combined = merge(g, t, tiles)
      sameProjection(combined, t)
      sameProjection(blend(g, t, edge, 0), g)
      sameProjection(blend(g, t, edge, 1), combined)
      assert.deepEqual(combined.pivot, center(combined.ids, tiles))
      combined.x += random() * 30
      combined.y -= random() * 30
      combined.pitch = random() + 0.3
      combined.yaw += random() * 20
      all = all.filter((item) => item !== t && item !== g)
      all.push(combined)
      assert.deepEqual(
        all.flatMap((item) => item.ids).sort(),
        tiles.map((_, i) => i),
      )
    }
    assert.equal(all.length, 1)
  }
})
