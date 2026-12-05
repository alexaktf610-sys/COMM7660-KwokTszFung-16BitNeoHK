// ---------------------------------------------------------------------------
// Two pieces of guidance, kept deliberately small.
//
// The control hint teaches the keys and then gets out of the way. The objective
// says how far along you are - it never names the locket, because the memory is
// supposed to be a discovery, not a checklist item.
// ---------------------------------------------------------------------------

const CSS = `
#controls {
  position: fixed; right: 16px; bottom: 14px; text-align: right;
  font-family: ui-monospace, SFMono-Regular, Menlo, monospace;
  font-size: 10px; letter-spacing: .06em; color: #8d8168;
  opacity: 0; transition: opacity .8s ease; pointer-events: none; line-height: 1.75;
}
#controls.shown { opacity: 1; }
#controls kbd {
  display: inline-block; min-width: 15px; padding: 1px 4px; margin-right: 5px;
  border: 1px solid rgba(216,203,176,.34); border-radius: 2px;
  color: #d8cbb0; font: inherit; text-align: center;
}

#objective {
  position: fixed; left: 18px; top: 16px; max-width: 260px;
  font-family: ui-monospace, SFMono-Regular, Menlo, monospace;
  opacity: 0; transition: opacity .9s ease; pointer-events: none;
}
#objective.shown { opacity: 1; }
#objective .label {
  font-size: 8.5px; letter-spacing: .2em; text-transform: uppercase;
  color: #6f6555; margin-bottom: 3px;
}
#objective .text {
  font-size: 12px; letter-spacing: .04em; color: #e2d3b4;
  border-left: 2px solid rgba(201,180,138,.55); padding-left: 8px;
}
#objective.flash .text { animation: objFlash 1.1s ease; }
@keyframes objFlash {
  0% { color: #f2e2bb; border-left-color: rgba(242,226,187,.95); }
  100% { color: #e2d3b4; border-left-color: rgba(201,180,138,.55); }
}
`

export const OBJECTIVES = {
  search: 'Search the block',
  remember: 'Remember',
  leave: 'Leave',
}

export function createGuidance() {
  const style = document.createElement('style')
  style.textContent = CSS
  document.head.appendChild(style)

  // controls
  const controls = document.createElement('div')
  controls.id = 'controls'
  controls.innerHTML = `
    <div><kbd>W</kbd><kbd>A</kbd><kbd>S</kbd><kbd>D</kbd> move</div>
    <div><kbd>SPACE</kbd> jump over</div>
    <div><kbd>F</kbd> take</div>
    <div><kbd>E</kbd> dismiss</div>`
  document.body.appendChild(controls)

  // objective
  const objective = document.createElement('div')
  objective.id = 'objective'
  objective.innerHTML = `<div class="label">Objective</div><div class="text"></div>`
  document.body.appendChild(objective)
  const objectiveText = objective.querySelector('.text')

  let current = null
  let hideAt = 0

  return {
    /** Show the key list. It fades once the player has actually done something. */
    showControls(seconds = 22) {
      controls.classList.add('shown')
      hideAt = performance.now() + seconds * 1000
    },

    hideControls() {
      controls.classList.remove('shown')
      hideAt = 0
    },

    setObjective(key) {
      if (!(key in OBJECTIVES) || current === key) return false
      current = key
      objectiveText.textContent = OBJECTIVES[key]
      objective.classList.add('shown', 'flash')
      setTimeout(() => objective.classList.remove('flash'), 1200)
      return true
    },

    get objective() {
      return current
    },

    tick() {
      if (hideAt && performance.now() > hideAt) {
        controls.classList.remove('shown')
        hideAt = 0
      }
    },

    state() {
      return { objective: current, controlsVisible: controls.classList.contains('shown') }
    },
  }
}
