import * as T from 'three'
import { music } from './music.js'
import { garden, paintSky } from './garden.js'
const $ = (id) => document.getElementById(id)
const V = T.Vector3,
  clamp = T.MathUtils.clamp,
  lerp = T.MathUtils.lerp
const canvas = $('view'),
  fx = $('fx').getContext('2d'),
  sky = $('sky').getContext('2d')
const r = new T.WebGLRenderer({
  canvas,
  antialias: true,
  alpha: true,
  powerPreference: 'high-performance',
})
const cam = new T.OrthographicCamera(-1, 1, 1, -1, 0.01, 12000)
cam.position.z = 6000
const ray = new T.Raycaster()
const motes = Array.from({ length: 49 }, () => [
  Math.random(),
  Math.random(),
  Math.random() * 7,
  Math.random(),
])
import { backdropEffects } from './background.js'
import { project, center, blend, merge, connections } from './groups.mjs'
const particles = backdropEffects(sky, fx)
const backdrop = document.createElement('canvas')
const clock = () => performance.now() / 1000
const normalPitch = 0.59
const full = () => ({
  ids: [0, 1, 2, 3, 4, 5, 6, 7, 8, 9],
  pivot: new V(0, 1.65, 0),
  yaw: -0.47,
  pitch: 0.53,
  x: 0,
  y: 0,
})
let ref = full(),
  showing = false,
  turn = false,
  playing = false
let groups = [],
  history = [],
  selected = null,
  hover = null,
  drag = null,
  busy = null,
  flash = null,
  scatter = null
let w,
  h,
  compact,
  assembly,
  now = 0,
  toastUntil = 0
let view = { x: 0, y: 0, s: 1 },
  destination = null,
  refZoom = 1
const count = () => (playing ? 10 - groups.length : 0)
const preview = () => !playing || showing
const screen = (p) => ({
  x: w / 2 + (p.x - view.x) * view.s,
  y: h / 2 + (p.y - view.y) * view.s,
})
const magnet = () => clamp(37 / view.s, 2.05, 3.15)
function update() {
  const won = playing && groups.length === 1
  $('start').hidden = playing
  $('tools').hidden = $('progress').hidden = $('restart').hidden = !playing
  $('undo').disabled = !history.length || !!busy || showing
  $('demo').disabled = !!busy || showing
  $('demo').lastChild.textContent = won ? '再拼一次' : '示范拼合'
  $('look').disabled = !!busy
  $('look').classList.toggle('on', showing)
  $('look').lastChild.textContent = showing ? '返回' : '原貌'
  $('turn').disabled = showing || !!busy
  $('turn').classList.toggle('on', turn)
  $('turn').setAttribute('aria-pressed', String(turn))
  $('turn').lastElementChild.textContent = turn ? '移动' : '旋转'
  $('count').textContent = playing ? count() : 0
  $('track').innerHTML = Array.from(
    { length: 9 },
    (_, i) => '<i class="' + (i < count() ? 'lit' : '') + '"></i>',
  ).join('')
  document.body.classList.toggle('play', playing)
  $('layer').textContent = music.label
  $('tip').textContent = preview()
    ? showing
      ? '拖动查看原貌 · 点击「返回」继续'
      : '拖动旋转视角 · 滚轮缩放'
    : turn
      ? '拖动旋转单片或整组 · 点「移动」切回'
      : won
        ? '十片已合 · 仍可移动、旋转或撤回'
        : compact
          ? '拖动拼合 · 点「旋转」后拖动转向'
          : '左拖移动 · 右拖旋转 · 滚轮缩放 · 拖空白平移'
}
function say(msg, duration = 1.5) {
  $('toast').textContent = msg
  toastUntil = clock() + duration
}
function sound() {
  music.start()
  $('layer').textContent = music.label
}
function frame(all, instant = false) {
  const points = all.flatMap((g) =>
    g.ids.map((id) => project(g, assembly.tiles[id].center)),
  )
  const xs = points.map((p) => p.x),
    ys = points.map((p) => p.y)
  const left = Math.min(...xs),
    right = Math.max(...xs),
    top = Math.min(...ys),
    bottom = Math.max(...ys)
  const usable = Math.max(h * 0.52, h - (compact ? 165 : 184))
  const s = Math.min(
    (0.95 * w) / (right - left + 11),
    usable / (bottom - top + 10),
    Math.min(w, h) / 15,
  )
  destination = {
    x: (left + right) / 2,
    y: (top + bottom) / 2 + (compact ? 12 / s : 0),
    s,
  }
  if (instant) {
    view = destination
    destination = null
  }
}
function resize() {
  w = innerWidth
  h = innerHeight
  compact = w < 1000 || h < 560
  const ratio = Math.min(devicePixelRatio, 2)
  r.setPixelRatio(ratio)
  r.setSize(w, h)
  for (const c of [fx, sky]) {
    c.canvas.width = w * ratio
    c.canvas.height = h * ratio
    c.setTransform(ratio, 0, 0, ratio, 0, 0)
  }
  paintSky(sky, w, h)
  backdrop.width = sky.canvas.width
  backdrop.height = sky.canvas.height
  backdrop.getContext('2d').drawImage(sky.canvas, 0, 0)
  cancel()
  if (groups.length) frame(groups, true)
}
function reset() {
  const wide = w / h > 1.13,
    veryWide = w / h > 1.95
  const rows = veryWide
    ? [5, 5]
    : wide
      ? [4, 3, 3]
      : w / h < 0.67
        ? [2, 2, 2, 2, 2]
        : [3, 2, 2, 3]
  const pieces = [...assembly.tiles]
  for (let i = 9; i > 0; i--) {
    const j = Math.floor(Math.random() * (i + 1))
    ;[pieces[i], pieces[j]] = [pieces[j], pieces[i]]
  }
  groups = []
  const dx = wide ? 14.1 : 11.9,
    dy = wide ? 11.75 : 11.6
  rows.forEach((n, j) => {
    for (let i = 0; i < n; i++) {
      const tile = pieces.pop()
      const x =
        (i - (n - 1) / 2) * dx +
        (j % 2 ? 1 : -1) * 0.84 +
        (Math.random() - 0.5) * 1.25
      const y = (j - (rows.length - 1) / 2) * dy + (Math.random() - 0.5) * 0.85
      groups.push({
        ids: [tile.i],
        pivot: tile.center,
        x,
        y,
        yaw: -0.38 + (Math.random() - 0.5) * 1.52,
        pitch: normalPitch,
      })
    }
  })
  playing = true
  turn = showing = false
  history = []
  hover = selected = busy = flash = drag = null
  frame(groups, true)
  scatter = { at: clock(), start: ref }
  particles.clear()
  music.set(1)
  music.pick()
  say('十块都能移动 · 任选两块相邻的开始', 2.4)
  update()
}
function promote(g) {
  groups.splice(groups.indexOf(g), 1)
  groups.push(g)
  selected = g
}
// A join interpolates one common transform, including when both ends are groups.
function snap(match, auto = false) {
  const { moving } = match
  const t = auto ? 0 : clamp(1 - match.distance / (1.38 * magnet()), 0, 1)
  const start = blend(
    moving,
    match.target,
    match.edge,
    0.94 * t * t * (3 - 2 * t),
  )
  busy = {
    ...match,
    start,
    before: drag?.start ?? { ...moving },
    at: clock(),
    duration: auto ? 0.86 : 0.18,
    auto,
  }
  promote(moving)
  drag = hover = null
  update()
}
function finish() {
  const { moving, target, before, edge } = busy
  const joined = merge(moving, target, assembly.tiles)
  history.push({ joined, moving, before, target })
  groups = groups.filter((g) => g !== target && g !== moving)
  groups.push(joined)
  selected = joined
  busy = null
  const big = groups.length === 1
  const oldStage = music.stage
  music.join(count() + 1)
  const origin = new V(edge.x, 1, edge.z)
  const point = screen(project(joined, origin))
  assembly.from.value.copy(origin)
  flash = { at: now, big, group: joined }
  particles.burst(point.x, point.y, big, now, w, h)
  if (big) {
    frame(groups)
    say('春日神社　·　完成', 3)
  } else {
    const off = joined.ids.some((i) => {
      const p = screen(project(joined, assembly.tiles[i].center))
      return (
        p.x < view.s * 3 ||
        p.x > w - view.s * 3 ||
        p.y < 95 + view.s * 2 ||
        p.y > h - 95 - view.s * 2
      )
    })
    if (off) frame(groups)
    say(
      joined.ids.length +
        ' 片合为一组' +
        (oldStage !== music.stage && !music.muted
          ? '　♫ ' + music.label + '加入'
          : ''),
      1.55,
    )
  }
  update()
}
function undo() {
  if (busy || drag || showing || !history.length) return
  // Restore the same object, since an earlier merge may still refer to it.
  const { joined, moving, before, target } = history.pop()
  Object.assign(moving, before)
  groups = groups.filter((g) => g !== joined)
  groups.push(target, moving)
  selected = moving
  hover = flash = null
  music.set(count() + 1)
  music.pick()
  particles.clear()
  frame(groups)
  say('已拆回上一次拼合前的两组')
  update()
}
function demo() {
  if (busy || drag || showing) return
  scatter = null
  sound()
  if (groups.length === 1) {
    reset()
    return
  }
  const target =
    selected ??
    groups.reduce((a, b) =>
      Math.hypot(a.x - view.x, a.y - view.y) <
      Math.hypot(b.x - view.x, b.y - view.y)
        ? a
        : b,
    )
  const match = connections(groups, target, assembly.tiles)[0]
  music.pick()
  snap({ ...match, moving: match.target, target }, true)
}
function pick(x, y) {
  ray.setFromCamera(new T.Vector2((2 * x) / w - 1, 1 - (2 * y) / h), cam)
  const hit = ray.intersectObjects(assembly.scene.children)[0]
  if (hit) {
    let obj = hit.object
    while (obj.parent !== assembly.scene) obj = obj.parent
    const id = assembly.tiles.find((t) => t.obj === obj).i
    return groups.find((g) => g.ids.includes(id))
  }
  return groups.findLast((g) =>
    g.ids.some((id) => {
      const p = screen(project(g, assembly.tiles[id].center))
      return Math.hypot(p.x - x, p.y - y) < Math.max(17, view.s * 2.3)
    }),
  )
}
function begin(ev) {
  if (busy || drag || ev.button > 2) return
  scatter = null
  hover = null
  const x = ev.clientX,
    y = ev.clientY
  const g = preview() ? ref : ev.button === 1 ? null : pick(x, y)
  const rotating = preview() || turn || ev.button === 2 || ev.shiftKey
  if (g && !preview()) {
    promote(g)
    sound()
    music.pick()
  }
  if (!preview()) destination = null
  canvas.setPointerCapture(ev.pointerId)
  drag = {
    id: ev.pointerId,
    x,
    y,
    g,
    rotating,
    start: { ...(g || view) },
    match: null,
  }
  canvas.style.cursor = 'grabbing'
}
function move(ev) {
  const { clientX: x, clientY: y } = ev
  if (!drag) {
    if (!preview() && !busy && ev.pointerType !== 'touch') hover = pick(x, y)
    canvas.style.cursor = hover || preview() ? 'grab' : 'move'
    return
  }
  if (drag.id !== ev.pointerId) return
  const { start, g, rotating } = drag,
    dx = x - drag.x,
    dy = y - drag.y
  if (!g) {
    view.x = start.x - dx / view.s
    view.y = start.y - dy / view.s
    return
  }
  if (rotating) {
    g.yaw = start.yaw + dx * 0.012
    g.pitch = clamp(start.pitch + dy * 0.008, 0.23, 1.4)
    return
  }
  g.x = start.x + dx / view.s
  g.y = start.y + dy / view.s
  const m = connections(groups, g, assembly.tiles)[0]
  const close = m && m.distance < magnet() * 1.85 && Math.hypot(dx, dy) > 5
  if (!close || m.target !== drag.match?.target || m.distance > magnet() * 0.62)
    drag.inside = null
  drag.match = close ? m : null
}
function end(ev) {
  if (drag?.id !== ev.pointerId) return
  move(ev)
  const m = drag.match
  if (m && m.distance <= magnet()) snap(m)
  else drag = null
  canvas.style.cursor = 'grab'
}
function cancel() {
  if (!drag) return
  Object.assign(drag.g || view, drag.start)
  hover = drag = null
}
function listen() {
  $('start').onclick = $('restart').onclick = () => {
    sound()
    ref = full()
    reset()
  }
  $('undo').onclick = undo
  $('demo').onclick = demo
  $('look').onclick = () => {
    if (drag || busy) return
    showing = !showing
    ref = full()
    refZoom = 1
    hover = flash = scatter = null
    particles.clear()
    say('')
    update()
  }
  $('turn').onclick = () => {
    if (!drag && !busy) {
      turn = !turn
      update()
    }
  }
  $('home').onclick = () => {
    if (drag || busy) return
    if (showing) {
      ref = full()
      refZoom = 1
    } else frame(groups)
  }
  $('sound').onclick = () => {
    music.toggle()
    update()
  }
  canvas.oncontextmenu = (e) => e.preventDefault()
  canvas.onpointerdown = begin
  canvas.onpointermove = move
  canvas.onpointerup = end
  canvas.onpointercancel = canvas.onlostpointercapture = (e) => {
    if (drag?.id === e.pointerId) cancel()
  }
  canvas.onpointerleave = () => {
    hover = null
  }
  canvas.onwheel = (e) => {
    e.preventDefault()
    if (drag || busy) return
    const factor = Math.exp(-0.0014 * e.deltaY)
    if (preview()) {
      refZoom = clamp(refZoom * factor, 0.64, 1.75)
      return
    }
    destination = null
    const s = clamp(view.s * factor, Math.min(w, h) / 135, Math.min(w, h) / 8)
    view.x += (e.clientX - w / 2) * (1 / view.s - 1 / s)
    view.y += (e.clientY - h / 2) * (1 / view.s - 1 / s)
    view.s = s
  }
  addEventListener('keydown', (e) => {
    if (e.key === 'Escape') {
      if (drag) cancel()
      else if (showing) $('look').click()
      return
    }
    if (!playing || showing || busy) return
    const g = drag?.g || selected
    if (g && ['q', 'e'].includes(e.key.toLowerCase())) {
      g.yaw += ((e.key.toLowerCase() === 'q' ? -1 : 1) * Math.PI) / 12
      if (drag) {
        drag.match = null
        drag.inside = null
      }
    }
  })
  addEventListener('blur', cancel)
  addEventListener('resize', resize)
}
// Local depth remains continuous inside each group. Separate layers keep
// independent pieces pickable even when their projections overlap.
function transform(obj, g, z) {
  obj.rotation.set(g.pitch, g.yaw, 0, 'XYZ')
  obj.position.copy(g.pivot).applyQuaternion(obj.quaternion).multiplyScalar(-1)
  obj.position.x += g.x
  obj.position.y -= g.y
  obj.position.z += z
}
function guide(match) {
  const { moving, target, edge, distance } = match
  const strength = clamp(1 - distance / (1.85 * magnet()), 0, 1)
  const point = screen(project(target, edge))
  const radius = clamp(view.s * 2.9, 22, 100)
  for (let i = 0; i < 10; i++) {
    const a = i * 2.4 + now * 0.3,
      dist = radius * (0.43 + 0.1 * (i % 6))
    particles.sparkle(
      point.x + dist * Math.cos(a),
      point.y + dist * 0.78 * Math.sin(a),
      (4 + 2 * Math.sin(i * 7 + now * 8)) * (0.48 + strength),
      Math.min(1, strength * 3),
    )
  }
  assembly.ghosts.forEach((o, i) => (o.visible = moving.ids.includes(i)))
  transform(assembly.preview, target, 0)
}
function render(ms) {
  const dt = clamp(ms / 1000 - now, 0, 0.1)
  now = ms / 1000
  if (now > toastUntil) $('toast').textContent = ''
  if (!playing && !drag) ref.yaw += dt * 0.048
  if (destination) {
    const f = 1 - Math.exp(-dt * 9)
    for (const k of ['x', 'y', 's']) view[k] = lerp(view[k], destination[k], f)
    if (
      Math.hypot(
        view.x - destination.x,
        view.y - destination.y,
        view.s - destination.s,
      ) < 0.01
    ) {
      view = destination
      destination = null
    }
  }
  const camera = preview()
    ? { x: 0, y: 0, s: Math.min((w * 0.84) / 25.7, (h * 0.69) / 18) * refZoom }
    : view
  Object.assign(cam, {
    left: camera.x - w / (2 * camera.s),
    right: camera.x + w / (2 * camera.s),
    top: -camera.y + h / (2 * camera.s),
    bottom: -camera.y - h / (2 * camera.s),
  })
  cam.updateProjectionMatrix()
  sky.clearRect(0, 0, w, h)
  sky.drawImage(backdrop, 0, 0, w, h)
  fx.clearRect(0, 0, w, h)
  for (const [a, b, d, u] of motes) {
    const x = (a * w + now * (3 + d)) % w,
      y = (b * h + now * (3 + u * 5) + 12 * Math.sin(d + now * 0.51)) % h
    sky.save()
    sky.translate(x, y)
    sky.rotate(d + now * u)
    sky.fillStyle = d < 3 ? '#ffc3b09a' : '#fff0ae83'
    sky.beginPath()
    sky.ellipse(0, 0, 1.4 + u * 3, 1.8, 0, 0, 7)
    sky.fill()
    sky.restore()
  }
  const { scene, tiles, preview: ghost, pulse } = assembly
  if (drag?.match && drag.match.distance < magnet() * 0.62) {
    drag.inside ??= now
    if (now - drag.inside > 0.24) snap(drag.match)
  }
  if (busy && now >= busy.at + busy.duration) finish()
  if (scatter && now >= scatter.at + 0.59) scatter = null
  const match = drag?.match
  const phase = flash ? (now - flash.at) / (flash.big ? 1.5 : 0.89) : 1
  if (phase >= 1) flash = null
  if (flash) pulse.value = phase * (flash.big ? 28 : 21)
  const current = preview() ? [ref] : groups
  for (const [index, g] of current.entries()) {
    let pose = g
    if (scatter) {
      const f = 1 - (1 - clamp((now - scatter.at) / 0.59, 0, 1)) ** 3
      const from = {
        ...g,
        ...project(scatter.start, g.pivot),
        yaw: scatter.start.yaw,
        pitch: scatter.start.pitch,
      }
      pose = blend(from, g, g.pivot, f)
    }
    if (match?.moving === g) {
      const t = clamp(1 - match.distance / (1.38 * magnet()), 0, 1)
      pose = blend(g, match.target, match.edge, 0.94 * t * t * (3 - 2 * t))
    }
    if (busy?.moving === g) {
      const f = clamp((now - busy.at) / busy.duration, 0, 1)
      pose = blend(busy.start, busy.target, busy.edge, f * f * (3 - 2 * f))
      if (busy.auto) pose.y -= 1.65 * Math.sin(f * Math.PI)
    }
    for (const i of g.ids) {
      const tile = tiles[i]
      transform(tile.obj, pose, index * 40)
      tile.strength.value =
        flash?.group === g ? clamp((1 - phase) * 2, 0, 1) : 0
      tile.hover.value =
        (drag?.g === g && !preview()) || hover === g
          ? 0.65
          : match?.target === g
            ? 0.9
            : 0
      const base = project(pose, { ...tile.center, y: -2.2 })
      particles.shadow(
        w / 2 + (base.x - camera.x) * camera.s,
        h / 2 + (base.y - camera.y) * camera.s,
        camera.s * 5.7,
        drag?.g === g ? 0.29 : 0.54,
      )
    }
  }
  if (match) {
    guide(match)
    r.autoClear = true
    r.render(ghost, cam)
    r.autoClear = false
    r.clearDepth()
  }
  r.render(scene, cam)
  r.autoClear = true
  particles.paint(now)
  requestAnimationFrame(render)
}
async function init() {
  resize()
  assembly = await garden(r)
  listen()
  update()
  requestAnimationFrame(render)
}
init().catch((e) => {
  console.error(e)
  $('tip').textContent = '模型未能加载，请用支持 WebGL 2 的浏览器打开。'
})
