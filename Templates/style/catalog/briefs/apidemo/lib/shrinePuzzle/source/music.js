// One clock for all five voices. Any change in orchestration keeps the bar position.
let ctx,
  master,
  room,
  noise,
  tick = 0,
  next,
  parts = [],
  rng = 8052
const rnd = () => (rng = (rng * 16807) % 2147483647) / 2147483647
const hz = (n) => 440 * 2 ** ((n - 69) / 12)
const roots = [50, 45, 47, 42, 43, 50, 40, 45]
const patterns = [
  [62, 69, 74, 78],
  [61, 64, 69, 76],
  [59, 66, 71, 74],
  [57, 61, 66, 73],
  [59, 62, 67, 74],
  [57, 62, 66, 69],
  [55, 59, 64, 71],
  [57, 64, 71, 73],
]
const melody = [
  [78, 81, 83, 81],
  [76, 74, 73, 0],
  [74, 78, 81, 83],
  [81, 78, 76, 0],
  [74, 71, 74, 76],
  [78, 81, 78, 74],
  [71, 74, 76, 78],
  [76, 73, 69, 0],
]
export const music = {
  muted: false,
  step: 1,
  get label() {
    return this.muted
      ? '已静音'
      : !ctx
        ? '开启声音'
        : ['风与琴', '木弦', '和声', '笛声', '合奏'][this.stage]
  },
  get stage() {
    return this.step === 10
      ? 4
      : this.step >= 8
        ? 3
        : this.step >= 5
          ? 2
          : this.step >= 3
            ? 1
            : 0
  },
  async start() {
    if (!ctx) {
      ctx = new AudioContext()
      master = ctx.createGain()
      master.gain.value = this.muted ? 0 : 0.76
      const limit = ctx.createDynamicsCompressor()
      limit.threshold.value = -12
      limit.ratio.value = 4
      master.connect(limit).connect(ctx.destination)
      const ir = ctx.createBuffer(2, ctx.sampleRate * 2.5, ctx.sampleRate)
      for (let ch = 0; ch < 2; ch++) {
        let d = ir.getChannelData(ch)
        for (let i = 0; i < d.length; i++)
          d[i] = (2 * rnd() - 1) * (1 - i / d.length) ** 3
      }
      room = ctx.createConvolver()
      room.buffer = ir
      const wet = ctx.createGain()
      wet.gain.value = 0.27
      room.connect(wet).connect(master)
      for (let i = 0; i <= 5; i++) {
        let g = ctx.createGain()
        g.connect(master)
        if (i !== 5) g.connect(room)
        parts.push(g)
      }
      noise = ctx.createBuffer(1, ctx.sampleRate * 4, ctx.sampleRate)
      const d = noise.getChannelData(0)
      for (let i = 0; i < d.length; i++) d[i] = rnd() * 2 - 1
      const wind = ctx.createBufferSource(),
        filter = ctx.createBiquadFilter(),
        gain = ctx.createGain()
      wind.buffer = noise
      wind.loop = true
      filter.type = 'bandpass'
      filter.frequency.value = 610
      filter.Q.value = 0.85
      gain.gain.value = 0.049
      wind.connect(filter).connect(gain).connect(master)
      wind.start()
      const lfo = ctx.createOscillator(),
        depth = ctx.createGain()
      depth.gain.value = 330
      lfo.frequency.value = 0.081
      lfo.connect(depth).connect(filter.frequency)
      lfo.start()
      next = ctx.currentTime + 0.035
      this.set(this.step)
      schedule()
      setInterval(schedule, 55)
    }
    if (ctx.state === 'suspended') await ctx.resume()
  },
  toggle() {
    this.muted = ctx ? !this.muted : false
    this.start()
    master.gain.setTargetAtTime(this.muted ? 0 : 0.76, ctx.currentTime, 0.024)
  },
  set(n) {
    this.step = n
    if (!ctx) return
    parts.forEach((bus, i) =>
      bus.gain.setTargetAtTime(
        i <= this.stage || i === 5 ? 1 : 0,
        ctx.currentTime,
        0.19,
      ),
    )
  },
  pick() {
    if (ctx) tone(390, ctx.currentTime, 0.055, 0.002, 0.11, 5, 260)
  },
  join(n) {
    this.set(n)
    if (!ctx) return
    const t = ctx.currentTime
    const click = ctx.createBufferSource(),
      bp = ctx.createBiquadFilter(),
      g = ctx.createGain()
    click.buffer = noise
    bp.type = 'bandpass'
    bp.frequency.value = 1750
    bp.Q.value = 1.4
    g.gain.setValueAtTime(0.52, t)
    g.gain.exponentialRampToValueAtTime(0.0001, t + 0.032)
    click.connect(bp).connect(g).connect(master)
    click.start(t, rnd())
    click.stop(t + 0.04)
    tone(790, t, 0.22, 0.001, 0.045, 5, 335)
    tone(260, t + 0.009, 0.31, 0.002, 0.099, 5, 127)
    const notes =
      n === 10
        ? [62, 66, 69, 74, 78, 81, 86]
        : [[0, 0, 74, 76, 78, 81, 83, 86, 88, 90][n]]
    notes.forEach((m, i) => pluck(m, t + 0.028 + i * 0.115, 0.117, 2.3, 5))
  },
}
function tone(f, t, amp, a, d, part, end = f) {
  const o = ctx.createOscillator(),
    g = ctx.createGain()
  o.frequency.setValueAtTime(f, t)
  if (end !== f) o.frequency.exponentialRampToValueAtTime(end, t + d * 0.68)
  g.gain.setValueAtTime(0.00001, t)
  g.gain.linearRampToValueAtTime(amp, t + a)
  g.gain.exponentialRampToValueAtTime(0.00001, t + a + d)
  o.connect(g).connect(parts[part])
  o.start(t)
  o.stop(t + a + d + 0.01)
}
function pluck(n, t, a, d, i) {
  const f = hz(n)
  ;[1, 0.38, 0.17, 0.07, 0.038].forEach((v, k) =>
    tone(f * (k + 1 + 0.0008 * k * k), t, a * v, 0.006, d / (1 + k * 0.41), i),
  )
}
function schedule() {
  if (ctx.state !== 'running') return
  if (next < ctx.currentTime) next = ctx.currentTime + 0.01
  while (next < ctx.currentTime + 0.16) {
    const t = next,
      b = Math.floor(tick / 8) % 8,
      k = tick % 8,
      p = patterns[b],
      m = melody[b][k >> 1]
    if (k === 0 || k === 3 || k === 6)
      pluck(p[k === 0 ? 1 : k === 3 ? 3 : 2], t, 0.106, 3.5, 0)
    if (k === 0 || k === 4) pluck(roots[b] + (k ? 7 : 0), t, 0.148, 3.25, 1)
    if (k % 2 === 1) pluck(p[(k - 1) / 2], t, 0.076, 1.55, 1)
    if (!k)
      for (const n of [roots[b], p[0], p[2]])
        for (const s of [0.997, 1.003]) tone(hz(n) * s, t, 0.042, 1.05, 5.3, 2)
    if (k % 2 === 0 && m) {
      tone(hz(m), t, 0.079, 0.122, 1.68, 3)
      tone(hz(m) * 2.001, t, 0.009, 0.13, 1.2, 3)
    }
    if (k === 1 || k === 5) pluck(p[k === 1 ? 2 : 3] + 12, t, 0.055, 2.9, 4)
    next += 30 / 76
    tick++
  }
}
