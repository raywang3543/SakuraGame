// Every GLB node uses the original shrine coordinates. A group therefore
// needs one pose, regardless of how many times its members were joined.
const cuts = [
  [-9.4, -3.17, 0.05, 3.17, 9.4],
  [-9.4, -3.25, 3.25, 9.4],
  [-9.4, -3.96, 3.96, 9.4],
]
const rows = [-9.4, -2.8, 3.25, 9.4]
export const seams = []
let first = 0
for (const [r, line] of cuts.entries()) {
  const count = line.length - 1
  for (let j = 0; j < count; j++) {
    const a = first + j
    if (j > 0)
      seams.push({ a: a - 1, b: a, x: line[j], z: (rows[r] + rows[r + 1]) / 2 })
    const next = cuts[r + 1]
    // Different row widths produce small but real shared edges at the T junctions.
    if (next)
      for (let k = 0; k < next.length - 1; k++) {
        const l = Math.max(line[j], next[k]),
          h = Math.min(line[j + 1], next[k + 1])
        if (h > l)
          seams.push({
            a,
            b: first + count + k,
            x: (l + h) / 2,
            z: rows[r + 1],
          })
      }
  }
  first += count
}
export const delta = (a, b) => Math.atan2(Math.sin(b - a), Math.cos(b - a))
export function project(g, p) {
  const x = p.x - g.pivot.x,
    y = (p.y ?? 0.6) - g.pivot.y,
    z = p.z - g.pivot.z
  const c = Math.cos(g.yaw),
    s = Math.sin(g.yaw)
  return {
    x: g.x + x * c + z * s,
    y: g.y - y * Math.cos(g.pitch) + (z * c - x * s) * Math.sin(g.pitch),
  }
}
export function center(ids, tiles) {
  const p = { x: 0, y: 0, z: 0 }
  for (const id of ids)
    for (const axis of ['x', 'y', 'z'])
      p[axis] += tiles[id].center[axis] / ids.length
  return p
}
export function blend(g, target, at, f) {
  const a = project(g, at),
    b = project(target, at)
  const turned = {
    ...g,
    yaw: g.yaw + delta(g.yaw, target.yaw) * f,
    pitch: g.pitch + (target.pitch - g.pitch) * f,
  }
  const p = project(turned, at)
  turned.x += a.x + (b.x - a.x) * f - p.x
  turned.y += a.y + (b.y - a.y) * f - p.y
  return turned
}
export function connections(groups, moving, tiles) {
  const options = []
  for (const edge of seams) {
    const a = moving.ids.includes(edge.a),
      b = moving.ids.includes(edge.b)
    if (a === b) continue
    const g = groups.find((o) => o.ids.includes(a ? edge.b : edge.a))
    const point = tiles[a ? edge.a : edge.b].center
    const gap = (p) => {
      const m = project(moving, p),
        t = project(g, p)
      return Math.hypot(m.x - t.x, m.y - t.y)
    }
    // Accept either a seam brought into contact or a piece placed over
    // its projected destination. The latter helps when yaw differs greatly.
    const rotation =
      Math.abs(delta(g.yaw, moving.yaw)) + Math.abs(g.pitch - moving.pitch)
    const distance = Math.min(gap(edge) + 0.48 * rotation, gap(point))
    options.push({ moving, target: g, edge, distance })
  }
  return options.sort((a, b) => a.distance - b.distance)
}
export function merge(moving, target, tiles) {
  const ids = [...target.ids, ...moving.ids]
  const pivot = center(ids, tiles)
  return { ...target, ids, pivot, ...project(target, pivot) }
}
