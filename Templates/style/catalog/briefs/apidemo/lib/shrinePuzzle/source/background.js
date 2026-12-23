export function backdropEffects(sky, fx) {
  const marks = []
  const clamp = (v, min, max) => Math.min(max, Math.max(min, v))
  function sparkle(x, y, size, alpha = 1) {
    fx.save()
    fx.translate(x, y)
    fx.scale(size, size)
    fx.globalAlpha = clamp(alpha, 0, 1)
    fx.fillStyle = '#fff1bb'
    fx.beginPath()
    fx.moveTo(0, -1.3)
    fx.quadraticCurveTo(0.12, -0.13, 1, 0)
    fx.quadraticCurveTo(0.12, 0.14, 0, 1.3)
    fx.quadraticCurveTo(-0.13, 0.15, -1, 0)
    fx.quadraticCurveTo(-0.12, -0.14, 0, -1.3)
    fx.fill()
    fx.restore()
  }
  function burst(x, y, big, now, w, h) {
    for (let i = 0; i < (big ? 76 : 21); i++) {
      const a = Math.random() * Math.PI * 2,
        d =
          (0.48 + Math.random() * 0.79) * Math.min(w, h) * (big ? 0.48 : 0.157)
      marks.push([
        x,
        y,
        Math.cos(a) * d,
        Math.sin(a) * d,
        now,
        Math.random() * 6 + 3,
        Math.random() * 0.36 + (big ? 1 : 0.52),
      ])
    }
  }
  function shadow(x, y, s, strength) {
    sky.save()
    sky.translate(x, y)
    sky.scale(s, s * 0.29)
    const grad = sky.createRadialGradient(0, 0, 0, 0, 0, 1)
    grad.addColorStop(0, 'rgba(1,23,31,' + strength + ')')
    grad.addColorStop(1, '#05222b00')
    sky.fillStyle = grad
    sky.fillRect(-1, -1, 2, 2)
    sky.restore()
  }
  function paint(now) {
    for (let i = marks.length - 1; i >= 0; i--) {
      const [x, y, dx, dy, b, size, dur] = marks[i],
        t = (now - b) / dur
      if (t > 1) {
        marks.splice(i, 1)
        continue
      }
      const f = 1 - (1 - t) ** 3
      sparkle(
        x + dx * f,
        y + dy * f + 26 * t * t,
        size * Math.sin(Math.PI * t) ** 0.55,
        1 - t * t,
      )
    }
  }
  return {
    sparkle,
    burst,
    shadow,
    paint,
    clear() {
      marks.length = 0
    },
  }
}
