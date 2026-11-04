// ---------------------------------------------------------------------------
// The bag panel.
//
// `I` opens it, `I` or Escape closes it. Movement pauses while it is open, the
// same as the memory. Each item can be looked at closely — for the locket that
// means the photograph, so the player can return to it without replaying the
// whole scene.
// ---------------------------------------------------------------------------

const CSS = `
#bagpanel {
  position: fixed; inset: 0; display: flex; align-items: center; justify-content: center;
  background: rgba(8,6,5,.86);
  opacity: 0; pointer-events: none; transition: opacity .3s ease;
  font-family: ui-monospace, SFMono-Regular, Menlo, monospace; color: #e2d5bb;
}
#bagpanel.open { opacity: 1; pointer-events: auto; }
#bagpanel .card {
  width: min(470px, 84vw); padding: 20px 22px 16px;
  background: rgba(14,12,9,.97); border: 1px solid rgba(220,205,175,.22);
  box-shadow: 0 24px 70px rgba(0,0,0,.75);
}
#bagpanel h2 {
  margin: 0 0 14px; font-size: 10px; letter-spacing: .22em; text-transform: uppercase;
  color: #8b7f66; font-weight: 400;
}
#bagpanel .rows { display: flex; flex-direction: column; gap: 8px; }
#bagpanel .row {
  display: flex; align-items: center; gap: 12px; padding: 9px 10px;
  border: 1px solid rgba(220,205,175,.14); background: rgba(255,255,255,.025);
  cursor: pointer; transition: background .18s ease, border-color .18s ease;
}
#bagpanel .row:hover, #bagpanel .row:focus-visible {
  background: rgba(255,255,255,.06); border-color: rgba(220,205,175,.4); outline: none;
}
#bagpanel .row img { width: 34px; height: 34px; image-rendering: pixelated; display: block; }
#bagpanel .row .name { font-size: 12px; letter-spacing: .04em; }
#bagpanel .row .hint { margin-left: auto; font-size: 9px; color: #7e735f; letter-spacing: .1em; }
#bagpanel .empty { font-size: 11.5px; color: #7e735f; padding: 6px 0 4px; }
#bagpanel .foot { margin-top: 14px; font-size: 9px; color: #6f6555; letter-spacing: .1em; }

#lookcloser {
  position: fixed; inset: 0; display: flex; align-items: center; justify-content: center;
  background: rgba(4,3,2,.985); opacity: 0; pointer-events: none;
  transition: opacity .35s ease; z-index: 5;
}
#lookcloser.open { opacity: 1; pointer-events: auto; }
#lookcloser img { height: 74vh; max-height: 620px; width: auto; display: block;
                  filter: drop-shadow(0 0 40px rgba(255,214,150,.16)); }
#lookcloser .cap {
  position: absolute; bottom: 7vh; left: 0; right: 0; text-align: center;
  font-family: Georgia, serif; font-size: 12px; font-style: italic; color: #9d9077;
}
#lookcloser .close {
  position: absolute; top: 18px; right: 22px; font-family: ui-monospace, monospace;
  font-size: 9.5px; letter-spacing: .14em; color: #7e735f;
}
`

export function createBagPanel(itemsProvider, openLocketSrc, onLook) {
  const style = document.createElement('style')
  style.textContent = CSS
  document.head.appendChild(style)

  const root = document.createElement('div')
  root.id = 'bagpanel'
  root.innerHTML = `<div class="card">
    <h2>Bag</h2>
    <div class="rows"></div>
    <div class="foot">I — close</div>
  </div>`
  document.body.appendChild(root)
  const rows = root.querySelector('.rows')

  const closer = document.createElement('div')
  closer.id = 'lookcloser'
  closer.innerHTML = `<img alt="" src="${openLocketSrc}">
    <div class="cap"></div>
    <div class="close">I or Esc — back</div>`
  document.body.appendChild(closer)
  const closerCap = closer.querySelector('.cap')

  let isOpen = false
  let inspect = null

  function render() {
    rows.innerHTML = ''
    const items = itemsProvider()
    if (!items.length) {
      const p = document.createElement('div')
      p.className = 'empty'
      p.textContent = 'Nothing yet.'
      rows.appendChild(p)
      return
    }
    for (const item of items) {
      const row = document.createElement('div')
      row.className = 'row'
      row.tabIndex = 0
      row.setAttribute('role', 'button')
      const img = document.createElement('img')
      img.src = item.icon
      img.alt = ''
      const name = document.createElement('span')
      name.className = 'name'
      name.textContent = item.name
      const hint = document.createElement('span')
      hint.className = 'hint'
      hint.textContent = item.key ? 'QUEST · LOOK' : 'LOOK'
      row.append(img, name, hint)
      const act = () => {
        inspect = item.id
        closerCap.textContent = item.closerCaption || ''
        closer.classList.add('open')
        if (onLook) onLook(item.id)
      }
      row.addEventListener('click', act)
      row.addEventListener('keydown', (e) => {
        if (e.key === 'Enter' || e.key === ' ') { e.preventDefault(); act() }
      })
      rows.appendChild(row)
    }
  }

  return {
    get isOpen() {
      return isOpen
    },

    open() {
      if (isOpen) return false
      render()
      isOpen = true
      root.classList.add('open')
      const first = rows.querySelector('.row')
      if (first) first.focus()
      return true
    },

    close() {
      if (!isOpen) return false
      isOpen = false
      root.classList.remove('open')
      return true
    },

    toggle() {
      return isOpen ? this.close() : this.open()
    },

    /** the enlarged view of one item; returns true if it closed something */
    closeLook() {
      if (!inspect) return false
      inspect = null
      closer.classList.remove('open')
      return true
    },

    get isLooking() {
      return inspect !== null
    },

    /** true if anything of the bag's UI is showing */
    get isShowing() {
      return isOpen || inspect !== null
    },

    state() {
      return { open: isOpen, looking: inspect, items: itemsProvider().map((i) => i.id) }
    },
  }
}
