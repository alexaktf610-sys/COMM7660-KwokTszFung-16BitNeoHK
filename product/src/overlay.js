// ---------------------------------------------------------------------------
// The memory overlay.
//
// Opens when the protagonist takes the locket, reveals the PM's lines one at a
// time on the simulation clock (so tests can step it), then hands control back.
// ---------------------------------------------------------------------------

const CSS = `
#memory {
  position: fixed; inset: 0; display: flex; align-items: center; justify-content: center;
  background: radial-gradient(ellipse at 50% 40%, rgba(14,11,8,.955), rgba(4,3,2,.99));
  opacity: 0; pointer-events: none; transition: opacity .6s ease;
  font-family: ui-serif, Georgia, 'Times New Roman', serif;
  color: #e8ddc8;
}
#memory.open { opacity: 1; }
#memory .frame {
  width: min(500px, 84vw); height: fit-content; max-height: 90vh; padding: 20px 30px 16px;
  border: 1px solid rgba(232,221,200,.22);
  background: rgba(12,11,8,.93);
  box-shadow: 0 30px 80px rgba(0,0,0,.7); flex: 0 0 auto;
  text-align: center;
}
#memory h2 {
  margin: 0 0 6px; font-size: 11px; font-weight: 400; letter-spacing: .18em;
  text-transform: uppercase; color: #c9b48a;
}
#memory .locket {
  width: 58px; height: 58px; image-rendering: pixelated;
  filter: drop-shadow(0 0 26px rgba(255,214,150,.28));
  margin: 0 auto 8px; display: block;
}
#memory .photo {
  margin: 0 0 14px; font-size: 9.5px; font-style: italic; line-height: 1.45;
  color: #a99c84;
}
#memory .lines { min-height: 78px; max-height: 33vh; overflow-y: auto; display: flex; flex-direction: column; justify-content: flex-end; gap: 3px; scrollbar-width: thin; }
#memory .line {
  font-size: 11.5px; line-height: 1.42; opacity: 0; transform: translateY(4px);
  transition: opacity .7s ease, transform .7s ease;
}
#memory .line.shown { opacity: 1; transform: none; }
#memory .closing {
  margin: 8px 0 0; font-size: 11px; line-height: 1.45; color: #e6d2a8;
  opacity: 0; transition: opacity 1s ease; font-style: italic;
}
#memory .closing.shown { opacity: 1; }
#memory .signature {
  margin: 8px 0 0; font-size: 8px; letter-spacing: .16em; text-transform: uppercase;
  color: #6f6555;
}
#memory .hint {
  margin: 8px 0 0; font-size: 9.5px; letter-spacing: .14em; color: #7e735f;
  opacity: 1;
}
`

export function createOverlay(memory, pacing, locketSrc) {
  const style = document.createElement('style')
  style.textContent = CSS
  document.head.appendChild(style)

  const root = document.createElement('div')
  root.id = 'memory'
  root.innerHTML = `
    <div class="frame">
      <h2></h2>
      <img class="locket" alt="" src="${locketSrc}">
      <p class="photo"></p>
      <div class="lines"></div>
      <p class="closing"></p>
      <p class="signature"></p>
      <p class="hint">E — put it away</p>
    </div>`
  document.body.appendChild(root)

  const el = {
    title: root.querySelector('h2'),
    photo: root.querySelector('.photo'),
    lines: root.querySelector('.lines'),
    closing: root.querySelector('.closing'),
    signature: root.querySelector('.signature'),
    hint: root.querySelector('.hint'),
  }

  el.title.textContent = memory.title
  el.photo.textContent = memory.photo
  el.closing.textContent = memory.closing
  el.signature.textContent = memory.signature

  const lineEls = memory.lines.map((text) => {
    const p = document.createElement('p')
    p.className = 'line'
    p.textContent = text
    el.lines.appendChild(p)
    return p
  })

  const o = {
    onLine: null,
    isOpen: false,
    t: 0,
    revealed: 0,
    closingShown: false,

    open() {
      if (this.isOpen) return false
      this.isOpen = true
      this.t = 0
      this.revealed = 0
      this.closingShown = false
      lineEls.forEach((p) => p.classList.remove('shown'))
      el.closing.classList.remove('shown')
      root.classList.add('open')
      return true
    },

    close() {
      if (!this.isOpen) return false
      this.isOpen = false
      root.classList.remove('open')
      return true
    },

    update(dt) {
      if (!this.isOpen) return
      this.t += dt

      const per = pacing.secondsPerLine
      const due = Math.min(Math.floor(this.t / per), lineEls.length)
      while (this.revealed < due) {
        lineEls[this.revealed].classList.add('shown')
        this.revealed++
        if (this.onLine) this.onLine(this.revealed)
      }

      if (!this.closingShown && this.revealed >= lineEls.length && this.t >= lineEls.length * per + 0.5) {
        el.closing.classList.add('shown')
        this.closingShown = true
      }

    },

    /** true once every line and the closing are on screen */
    get complete() {
      return this.closingShown
    },

    state() {
      return { open: this.isOpen, t: +this.t.toFixed(2), revealed: this.revealed, closing: this.closingShown }
    },
  }

  return o
}
