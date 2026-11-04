// ---------------------------------------------------------------------------
// The bag's contents, and the corner marker that says you are carrying something.
//
// The strip is a glance: backpack plus what is in it. The full screen is where you
// read descriptions. The door asks this store whether she has the locket, not a
// flag somewhere in the scene - two sources of truth is how a gate and a HUD end
// up disagreeing.
// ---------------------------------------------------------------------------

const CSS = `
#bag {
  position: fixed; left: 16px; bottom: 14px; display: flex; align-items: center; gap: 7px;
  padding: 6px 9px 6px 7px;
  background: rgba(8,7,6,.66); border: 1px solid rgba(220,205,175,.16);
  font-family: ui-monospace, SFMono-Regular, Menlo, monospace;
  color: #d8cbb0; font-size: 10px; letter-spacing: .08em;
  opacity: 0; transform: translateY(5px); transition: opacity .3s ease, transform .3s ease;
  pointer-events: none;
}
#bag.shown { opacity: 1; transform: none; }
#bag .strip { display: flex; gap: 5px; align-items: center; }
#bag .bagicon { width: 26px; height: 26px; image-rendering: pixelated; display: block; }
#bag .slot {
  width: 28px; height: 28px; display: grid; place-items: center;
  background: rgba(232,221,200,.06); border: 1px solid rgba(232,221,200,.18);
}
#bag .slot img { width: 24px; height: 24px; image-rendering: pixelated; display: block; }
#bag .slot.empty { opacity: .34; }
#bag .label { margin-left: 1px; opacity: .7; }
#bag.pop { animation: bagPop .42s ease; }
@keyframes bagPop {
  0% { transform: none; } 35% { transform: translateY(-3px) scale(1.035); } 100% { transform: none; }
}
`

export function createInventory() {
  const items = new Map()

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
  document.body.appendChild(root)
  const icon = root.querySelector('.bagicon')
  const strip = root.querySelector('.strip')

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
      items.set(item.id, { qty: 1, ...item })
      render()
      root.classList.remove('pop')
      void root.offsetWidth // restart the animation
      root.classList.add('pop')
      return true
    },

    has(id) {
      return items.has(id)
    },

    get(id) {
      return items.get(id) || null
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
