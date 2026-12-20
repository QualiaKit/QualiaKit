const receiver = document.querySelector('.receiver')
const photos = document.querySelectorAll('.seascape img')
const scenes = [
  { title: 'Little Tern', suspense: 0.74, excerpt: 'The ink on the page is still wet.' },
  { title: 'A second light', suspense: 0.82, excerpt: 'A trawler blinks back at you.' },
  { title: 'The night watch', suspense: 0.35, excerpt: 'Kill the light at midnight.' }
]
const heartbeatThreshold = 0.6

const wave = receiver.querySelector('.wave')
const bars = Array.from({ length: 96 }, (_, index) => {
  const bar = document.createElementNS('http://www.w3.org/2000/svg', 'line')
  const x = index * 5 + 2.5
  bar.setAttribute('x1', x)
  bar.setAttribute('x2', x)
  bar.setAttribute('y1', 1)
  bar.setAttribute('y2', 93)
  wave.append(bar)
  return bar
})

let currentScene = 0

function showScene(index) {
  currentScene = (index + scenes.length) % scenes.length
  const scene = scenes[currentScene]
  photos.forEach((photo, position) => photo.classList.toggle('selected', position === currentScene))
  receiver.querySelector('#excerpt').textContent = '“' + scene.excerpt + '”'
  receiver.querySelector('#scene').textContent = scene.title
  const cue = scene.suspense >= heartbeatThreshold ? 'Heartbeat' : 'Quiet'
  receiver.querySelector('#suspense').textContent = 'Suspense ' + scene.suspense.toFixed(2) + ' · ' + cue
  bars.forEach((bar, i) => {
    const position = i / (bars.length - 1)
    const envelope = Math.sin(position * Math.PI)
    const amplitude = Math.abs(Math.sin(position * 11) * Math.cos(position * 97))
    const height = 0.024 + envelope * amplitude * (0.4 + 0.6 * scene.suspense)
    bar.style.transform = 'scaleY(' + height + ')'
  })
}

receiver.querySelector('#previous').addEventListener('click', () => showScene(currentScene - 1))
receiver.querySelector('#next').addEventListener('click', () => showScene(currentScene + 1))
showScene(0)
receiver.hidden = false
