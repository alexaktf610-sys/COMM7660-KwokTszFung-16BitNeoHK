// ---------------------------------------------------------------------------
// The bag screen.
//
// Two panes: a grid of what she is carrying on the left, the selected item's
// picture and description on the right. One screen, one decision — no modal
// inside a modal.
//
//   I / Esc   open and close
//   click     select a slot; the right pane follows
// ---------------------------------------------------------------------------

const SLOTS = 12

const CSS = `
#bagscreen {
  position: fixed; inset: 0; display: flex; align-items: center; justify-content: center;
  background: rgba(7,6,5,.975);
  opacity: 0; pointer-events: none; transition: opacity .28s ease;
  font-family: ui-monospace, SFMono-Regular, Menlo, monospace; color: #e6d7b6;
}
#bagscreen.open { opacity: 1; pointer-events: auto; }

#bagscreen .card {
  width: min(860px, 93vw); max-height: 92vh;
  background: linear-gradient(180deg, rgba(40,29,21,.995), rgba(23,16,11,.995));
  border: 1px solid #7a5f33;
  box-shadow: 0 30px 90px rgba(0,0,0,.82), inset 0 0 0 1px rgba(201,164,98,.14);
  display: grid; grid-template-columns: 1fr 316px; grid-template-rows: auto 1fr auto;
  gap: 0 20px; padding: 16px 20px 12px;
}

#bagscreen header {
  grid-column: 1 / -1; display: flex; align-items: center; gap: 11px;
  padding-bottom: 8px; margin-bottom: 12px;
  border-bottom: 1px solid rgba(201,164,98,.26);
}
#bagscreen .bagmark {
  width: 34px; height: 34px; image-rendering: pixelated; display: block;
  align-self: center; margin-right: -2px;
}
#bagscreen h2 {
  margin: 0; font-family: Georgia, 'Times New Roman', serif; font-size: 26px; font-weight: 400;
  color: #e8c87a; letter-spacing: .02em;
}
#bagscreen .count { margin-left: auto; font-size: 11px; letter-spacing: .1em; color: #9a8055; }

#bagscreen .grid {
  display: grid; grid-template-columns: repeat(4, 60px); grid-auto-rows: 60px; gap: 7px;
  align-content: start;
}
#bagscreen .slot {
  position: relative; border: 1px solid #57401f; background: rgba(56,40,26,.5);
  display: grid; place-items: center;
  transition: border-color .16s ease, background .16s ease;
}
#bagscreen .slot.filled { cursor: pointer; }
#bagscreen .slot.filled:hover { border-color: #b8934f; background: rgba(82,59,34,.78); }
#bagscreen .slot.selected {
  border-color: #e8c87a; background: rgba(99,71,38,.9);
  box-shadow: 0 0 0 1px #e8c87a, inset 0 0 16px rgba(232,200,122,.2);
}
#bagscreen .slot img { width: 42px; height: 42px; image-rendering: pixelated; display: block; }
#bagscreen .slot .qty {
  position: absolute; right: 3px; bottom: 0; font-size: 9px; color: #f0dfb4;
  text-shadow: 0 1px 2px #000;
}
#bagscreen .empty-note {
  grid-column: 1 / -1; font-size: 11.5px; color: #8d7852; padding: 12px 2px;
}

#bagscreen .detail {
  border-left: 1px solid rgba(201,164,98,.2); padding-left: 18px;
  display: flex; flex-direction: column; min-height: 0;
}
#bagscreen .detail .art {
  display: grid; place-items: center; height: 186px; margin-bottom: 10px;
  background: radial-gradient(ellipse at 50% 45%, rgba(122,90,49,.32), transparent 70%);
}
#bagscreen .detail .art img {
  max-height: 178px; max-width: 100%; width: auto; display: block;
  filter: drop-shadow(0 6px 22px rgba(0,0,0,.62));
}
#bagscreen .detail h3 {
  margin: 0 0 4px; font-family: Georgia, serif; font-size: 18px; font-weight: 400;
  color: #f0d79a;
}
#bagscreen .detail .tag {
  font-size: 8.5px; letter-spacing: .18em; text-transform: uppercase;
  color: #b8934f; margin-bottom: 9px;
}
#bagscreen .detail .desc {
  font-family: Georgia, serif; font-size: 12.5px; line-height: 1.55; color: #cbb896;
  overflow-y: auto; scrollbar-width: thin;
}
#bagscreen .detail .nothing {
  margin: auto 0; font-size: 11.5px; color: #7e6a48; line-height: 1.65;
}

#bagscreen footer {
  grid-column: 1 / -1; margin-top: 12px; padding-top: 8px;
  border-top: 1px solid rgba(201,164,98,.2);
  font-size: 9px; letter-spacing: .13em; color: #8a7451;
  display: flex; gap: 18px;
}
#bagscreen footer .key { color: #c9a462; }
`

export function createBagScreen(itemsProvider, onSelect) {
  const style = document.createElement('style')
  style.textContent = CSS
  document.head.appendChild(style)

  const root = document.createElement('div')
  root.id = 'bagscreen'
  root.innerHTML = `
    <div class="card">
      <header>
        <img class="bagmark" alt="" src="assets/bag.png">
        <h2>Bag</h2>
        <span class="count"></span>
      </header>
      <div class="grid"></div>
      <div class="detail">
        <div class="art"><img alt="" hidden></div>
        <h3></h3>
        <div class="tag"></div>
        <div class="desc"></div>
        <div class="nothing">Nothing here yet.<br>Whatever you find out there, it comes back in this bag.</div>
      </div>
      <footer>
        <span><span class="key">I</span> or <span class="key">Esc</span> — close</span>
        <span><span class="key">click</span> — select</span>
      </footer>
    </div>`
  document.body.appendChild(root)

  const grid = root.querySelector('.grid')
  const count = root.querySelector('.count')
  const art = root.querySelector('.art img')
  const h3 = root.querySelector('.detail h3')
  const tag = root.querySelector('.detail .tag')
  const desc = root.querySelector('.detail .desc')
  const nothing = root.querySelector('.detail .nothing')

  let isOpen = false
  let selected = null

  function showDetail(item) {
    const has = Boolean(item)
    art.hidden = !has
    h3.style.display = has ? '' : 'none'
    tag.style.display = has ? '' : 'none'
    desc.style.display = has ? '' : 'none'
    nothing.style.display = has ? 'none' : ''
    if (!has) return
    art.src = item.art || item.icon
    h3.textContent = item.name
    tag.textContent = item.key ? 'Quest item' : 'Item'
    desc.textContent = item.description || ''
  }

  function markSelected() {
    for (const slot of grid.querySelectorAll('.slot')) {
      slot.classList.toggle('selected', slot.dataset.id === selected)
    }
  }

  function render() {
    const items = itemsProvider()
    grid.innerHTML = ''
    count.textContent = `Capacity ${items.length}/${SLOTS}`

    for (let i = 0; i < SLOTS; i++) {
      const slot = document.createElement('div')
      slot.className = 'slot'
      const item = items[i]
      if (item) {
        slot.classList.add('filled')
        slot.dataset.id = item.id
        slot.title = item.name
        const img = document.createElement('img')
        img.src = item.icon
        img.alt = ''
        slot.appendChild(img)
        if (item.qty > 1) {
          const q = document.createElement('span')
          q.className = 'qty'
          q.textContent = `x${item.qty}`
          slot.appendChild(q)
        }
        slot.addEventListener('click', () => {
          selected = item.id
          markSelected()
          showDetail(item)
          if (onSelect) onSelect(item.id)
        })
      }
      grid.appendChild(slot)
    }

    if (!items.length) {
      const note = document.createElement('div')
      note.className = 'empty-note'
      note.textContent = 'Empty.'
      grid.appendChild(note)
    }

    // hold the selection if the item is still there, else fall to the first
    const stillThere = items.find((i) => i.id === selected)
    const pick = stillThere || items[0] || null
    selected = pick ? pick.id : null
    markSelected()
    showDetail(pick)
  }

  return {
    get isOpen() {
      return isOpen
    },
    get isShowing() {
      return isOpen
    },
    get isLooking() {
      return false
    },

    open() {
      if (isOpen) return false
      render()
      isOpen = true
      root.classList.add('open')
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

    refresh() {
      if (isOpen) render()
    },

    /** no separate close-up any more; kept so older callers do not throw */
    closeLook() {
      return false
    },

    state() {
      return {
        open: isOpen,
        selected,
        items: itemsProvider().map((i) => i.id),
        capacity: SLOTS,
      }
    },
  }
}
