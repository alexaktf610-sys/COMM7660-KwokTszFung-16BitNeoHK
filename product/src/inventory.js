// ---------------------------------------------------------------------------
// The bag.
//
// Items go in on pickup and stay in. The door asks the bag whether she is
// carrying the locket - not a flag somewhere in the scene - so the gate and the
// inventory can never disagree about whether she has it.
// ---------------------------------------------------------------------------

const CSS = `
#bag {
  position: fixed; left: 18px; bottom: 16px; display: flex; align-items: center; gap: 8px;
  padding: 7px 10px 7px 8px;
  background: rgba(8,7,6,.62); border: 1px solid rgba(220,205,175,.16);
  font-family: ui-monospace, SFMono-Regular, Menlo, monospace;
  color: #d8cbb0; font-size: 10.5px; letter-spacing: .08em;
  opacity: 0; transform: translateY(6px); transition: opacity .35s ease, transform .35s ease;
  pointer-events: none;
}
#bag.shown { opacity: 1; transform: none; }
#bag .strip { display: flex; gap: 5px; align-items: center; }
#bag .bagicon {
  width: 26px; height: 26px; image-rendering: pixelated; display: block;
  margin-right: 1px; opacity: .92;
}
#bag .slot {
  width: 30px; height: 30px; display: grid; place-items: center;
  background: rgba(232,221,200,.06); border: 1px solid rgba(232,221,200,.18);
  image-rendering: pixelated;
}
#bag .slot img { width: 26px; height: 26px; image-rendering: pixelated; display: block; }
#bag .slot.empty { opacity: .38; }
#bag .label { margin-left: 2px; opacity: .72; }
#bag.pop { animation: bagPop .45s ease; }
@keyframes bagPop {
  0% { transform: none; } 35% { transform: translateY(-3px) scale(1.035); } 100% { transform: none; }
}
`

export function createInventory(locketIcon) {
  const style = document.createElement('style')
  style.textContent = CSS
  document.head.appendChild(style)

  const root = document.createElement('div')
  root.id = 'bag'
  root.innerHTML = `
    <div class="strip">
      <img class="bagicon" alt="" src="assets/bag.png">
      <div class="slot empty"></div>
    </div>
    <span class="label">BAG</span>`
  const icon = root.querySelector('.bagicon')
  document.body.appendChild(root)

  const strip = root.querySelector('.strip')
  const items = new Map()

  function render() {
    strip.innerHTML = ''
    strip.appendChild(icon)
    if (items.size === 0) {
      const slot = document.createElement('div')
      slot.className = 'slot empty'
      strip.appendChild(slot)
    } else {
      for (const item of items.values()) {
        const slot = document.createElement('div')
        slot.className = 'slot'
        slot.title = item.name
        if (item.icon) {
          const img = document.createElement('img')
          img.src = item.icon
          img.alt = item.name
          slot.appendChild(img)
        } else {
          slot.textContent = item.name.slice(0, 2)
        }
        strip.appendChild(slot)
      }
    }
    root.classList.toggle('shown', items.size > 0)
  }

  render()

  return {
    /**
     * Put an item in the bag. Returns false if it is already there, so the
     * caller can tell a first pickup from a walk-past.
     */
    add(item) {
      if (items.has(item.id)) return false
      items.set(item.id, { icon: locketIcon, ...item })
      render()
      root.classList.remove('pop')
      void root.offsetWidth // restart the animation
      root.classList.add('pop')
      return true
    },

    has(id) {
      return items.has(id)
    },

    list() {
      return [...items.values()]
    },

    clear() {
      items.clear()
      render()
    },

    state() {
      return [...items.keys()]
    },
  }
}
