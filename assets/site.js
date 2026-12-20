const root = document.documentElement.dataset.root
const dialog = document.querySelector('dialog')
const search = dialog.querySelector('input')
const results = dialog.querySelector('.results')
let index

function closeResources(event) {
  const panel = document.querySelector('.resources details[open]')
  if (!panel) return
  const activatedLink = event.type === 'click' && event.target.closest('a')
  if (!panel.contains(event.target) || activatedLink) panel.open = false
}

document.addEventListener('click', closeResources)
document.addEventListener('focusin', closeResources)

for (const link of document.querySelectorAll('.member > h3 > a[href^="#"]')) {
  link.addEventListener('click', (event) => {
    if (event.defaultPrevented || event.button !== 0) return
    if (event.metaKey || event.ctrlKey || event.shiftKey || event.altKey) return

    event.preventDefault()
    if (location.hash !== link.hash) history.pushState(null, '', link.hash)
  })
}

const sidebar = document.querySelector('aside details')
if (sidebar) {
  const narrow = matchMedia('(max-width: 840px)')
  const current = sidebar.querySelector('[aria-current]')
  function positionSidebar() {
    sidebar.open = !narrow.matches
    if (current && sidebar.open) {
      sidebar.parentElement.scrollTop = Math.max(0, current.offsetTop - 140)
    }
  }
  narrow.addEventListener('change', positionSidebar)
  positionSidebar()
}

for (const button of document.querySelectorAll('.copy')) {
  const label = button.querySelector('span')
  const original = label.textContent
  let timer
  label.setAttribute('aria-live', 'polite')
  button.addEventListener('click', async () => {
    const text = button.dataset.copy ?? button.closest('.snippet').querySelector('code').textContent
    try {
      await navigator.clipboard.writeText(text)
      label.textContent = 'Copied'
    } catch {
      window.prompt('Select and copy', text)
    }
    clearTimeout(timer)
    timer = setTimeout(() => {
      label.textContent = original
    }, 1800)
  })
}

function matches(query) {
  if (!query) return index.slice(0, 6)
  const words = query.split(/\s+/)
  const ranked = []
  for (const entry of index) {
    const [title, group, , body] = entry
    const name = title.toLowerCase()
    const content = (name + ' ' + group + ' ' + body).toLowerCase()
    if (!words.every((word) => content.includes(word))) continue
    const rank =
      name === query
        ? 0
        : name.startsWith(query)
          ? 1
          : name.includes(query)
            ? 2
            : group === 'Guides'
              ? 3
              : 4
    ranked.push({ entry, rank })
  }
  return ranked
    .sort((a, b) => a.rank - b.rank)
    .slice(0, 30)
    .map((result) => result.entry)
}

function renderResults() {
  if (!index) return
  const entries = matches(search.value.trim().toLowerCase())
  results.replaceChildren()
  for (const [title, group, path] of entries) {
    const link = document.createElement('a')
    link.href = root + path
    link.textContent = title
    const label = document.createElement('small')
    label.textContent = group
    link.append(label)
    link.addEventListener('click', () => dialog.close())
    results.append(link)
  }
  if (!entries.length) results.textContent = 'No results. Try a type name or a shorter phrase.'
  results.scrollTop = 0
}

async function openSearch() {
  dialog.showModal()
  search.select()
  if (!index) {
    results.textContent = 'Loading documentation…'
    try {
      const response = await fetch(root + 'search.json')
      if (!response.ok) throw new Error()
      index = await response.json()
    } catch {
      results.textContent = 'Search is unavailable. Try again or browse the API reference.'
      return
    }
  }
  renderResults()
}

document.querySelector('#search').addEventListener('click', openSearch)
document.querySelector('#browse-search')?.addEventListener('click', openSearch)
search.addEventListener('input', renderResults)
document.addEventListener('keydown', (event) => {
  if ((event.metaKey || event.ctrlKey) && event.key.toLowerCase() === 'k') {
    event.preventDefault()
    openSearch()
  }
  if (event.key === 'Escape' && !dialog.open) {
    const panel = document.querySelector('.resources details[open]')
    if (panel) {
      panel.open = false
      panel.querySelector('summary').focus()
    }
  }
})
dialog.addEventListener('keydown', (event) => {
  const links = [...results.querySelectorAll('a')]
  if (event.key === 'Enter' && event.target === search) {
    event.preventDefault()
    links[0]?.click()
  }
  if (event.key === 'ArrowDown' || event.key === 'ArrowUp') {
    event.preventDefault()
    const step = event.key === 'ArrowDown' ? 1 : -1
    const next = links.indexOf(event.target) + step
    const target = next < 0 ? search : (links[next] ?? search)
    target.focus()
  }
})

function plotPulse(lab, score) {
  const valence = Math.fround(score)
  const distance = Math.abs(Math.fround(valence - 0.5))
  const silent = distance < Math.fround(0.15)
  const intensity = silent ? 0 : 0.2 + 1.2 * distance
  const sharpness = valence < 0.5 ? 0.3 : 0.7
  const points = []
  for (let x = 0; x <= 600; x++) {
    const t = (x - 300) / 80
    const y = 80 - 90 * intensity * Math.cos(t * (6 + sharpness * 9)) * Math.exp(-t * t)
    points.push(x + ',' + y.toFixed(2))
  }
  lab.querySelector('polyline').setAttribute('points', points.join(' '))
  const settings = silent ? 'No pulse' : 'Intensity ' + intensity.toFixed(2) + ' · Sharpness ' + sharpness.toFixed(1)
  lab.querySelector('output').textContent = 'Score ' + valence.toFixed(2) + ' · ' + settings
}

const score = document.querySelector('#score')
if (score) {
  function previewScore() {
    document.querySelector('#value').textContent = score.valueAsNumber.toFixed(2)
    plotPulse(score.closest('.lab'), score.valueAsNumber)
  }
  score.addEventListener('input', previewScore)
  previewScore()
}

const notes = document.querySelector('.notes')
if (notes) {
  const choices = notes.querySelectorAll('button')
  function selectNote(choice) {
    for (const button of choices) {
      const note = document.getElementById(button.getAttribute('aria-controls'))
      button.setAttribute('aria-pressed', button === choice)
      note.hidden = button !== choice
      if (!note.hidden) plotPulse(notes, Number(note.dataset.score))
    }
  }
  for (const button of choices) button.addEventListener('click', () => selectNote(button))
  selectNote(choices[0])
}
