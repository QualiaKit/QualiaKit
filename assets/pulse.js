const canvas = document.querySelector('.art canvas')
const context = canvas.getContext('2d')
const motion = document.querySelector('#motion')
const reducedMotion = matchMedia('(prefers-reduced-motion: reduce)')
let playing = !reducedMotion.matches
let visible = false
let frame = 0
let time = 0
let lastFrame = 0

function draw() {
  const scale = canvas.width / 760
  context.setTransform(scale, 0, 0, scale, canvas.width / 2, canvas.height / 2)
  context.clearRect(-380, -320, 760, 640)
  context.rotate(-0.31)
  const ink = context.createLinearGradient(-230, -185, 210, 230)
  ink.addColorStop(0, '#12a8ff')
  ink.addColorStop(0.31, '#1555ff')
  ink.addColorStop(0.63, '#182bdd')
  ink.addColorStop(1, '#5e29ed')
  context.lineWidth = 1.15
  context.strokeStyle = ink
  context.globalAlpha = 0.86
  const turn = Math.PI * 2
  for (let strand = 0; strand < 115; strand++) {
    const f = strand / 114
    const phase = (f - 0.5) * 2.45
    context.beginPath()
    for (let point = 0; point <= 360; point++) {
      const t = (point * turn) / 360
      const angle = 2 * t + phase + time
      const radius = 196 + 85 * Math.cos(angle) + 18 * Math.sin(3 * t - phase)
      const x = 1.15 * radius * Math.cos(t)
      const y = 0.77 * radius * Math.sin(t) + 91 * Math.sin(angle)
      context.lineTo(x, y)
    }
    context.closePath()
    context.stroke()
  }
  context.rotate(0.31)
}

function animate(now) {
  if (now - lastFrame >= 1000 / 30) {
    time += Math.min(60, now - lastFrame) * 0.00032
    lastFrame = now
    draw()
  }
  frame = requestAnimationFrame(animate)
}

function updateMotion() {
  cancelAnimationFrame(frame)
  motion.classList.toggle('paused', !playing)
  motion.setAttribute('aria-label', playing ? 'Pause animation' : 'Play animation')
  if (playing && visible) frame = requestAnimationFrame(animate)
}

new ResizeObserver(() => {
  const width = Math.round(canvas.clientWidth * Math.min(devicePixelRatio, 2))
  canvas.width = width
  canvas.height = Math.round((width * 640) / 760)
  draw()
}).observe(canvas)

new IntersectionObserver(([entry]) => {
  visible = entry.isIntersecting
  updateMotion()
}).observe(canvas)

reducedMotion.addEventListener('change', () => {
  playing = !reducedMotion.matches
  updateMotion()
})
motion.addEventListener('click', () => {
  playing = !playing
  updateMotion()
})
motion.hidden = false
