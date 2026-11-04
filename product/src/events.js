// ---------------------------------------------------------------------------
// The pilot event log.
//
// Everything stays in this browser: an array in memory, mirrored to
// localStorage so a crash or a refresh does not lose the session. Nothing is
// sent anywhere, so the consent form's promise holds without amendment.
//
//     ?p=P3        labels the session, so recordings and logs match
//     Ctrl+E       downloads the session as JSON
//
// Time is milliseconds since the page loaded, not wall clock — it is the offset
// you need when you are matching an event to a moment on a screen recording.
// ---------------------------------------------------------------------------

const KEY = 'neo16.events'
const MAX = 4000

export function createEventLog() {
  const params = new URLSearchParams(location.search)
  const sessionId = (params.get('p') || 'unlabelled').toUpperCase()

  const startWall = new Date()
  const t0 = performance.now()
  let events = []

  // a refresh mid-session keeps what came before
  try {
    const saved = JSON.parse(localStorage.getItem(KEY) || 'null')
    if (saved && saved.sessionId === sessionId) events = saved.events || []
  } catch {
    events = []
  }

  function persist() {
    try {
      localStorage.setItem(KEY, JSON.stringify({ sessionId, startWall, events }))
    } catch {
      /* private browsing: stay in memory */
    }
  }

  function log(name, props) {
    if (events.length >= MAX) return
    const e = { t: Math.round(performance.now() - t0), name }
    if (props) Object.assign(e, props)
    events.push(e)
    persist()
    return e
  }

  function payload() {
    return {
      sessionId,
      startedAt: startWall.toISOString(),
      exportedAt: new Date().toISOString(),
      userAgent: navigator.userAgent,
      viewport: { w: innerWidth, h: innerHeight, dpr: devicePixelRatio },
      eventCount: events.length,
      events,
    }
  }

  function download() {
    const blob = new Blob([JSON.stringify(payload(), null, 2)], { type: 'application/json' })
    const a = document.createElement('a')
    a.href = URL.createObjectURL(blob)
    a.download = `neo16-events-${sessionId}.json`
    document.body.appendChild(a)
    a.click()
    a.remove()
    setTimeout(() => URL.revokeObjectURL(a.href), 1000)
    log('export')
    return true
  }

  function clear() {
    events = []
    try {
      localStorage.removeItem(KEY)
    } catch {
      /* nothing to clear */
    }
    return true
  }

  return {
    sessionId,
    log,
    download,
    clear,
    payload,
    list: () => events.slice(),
    get count() {
      return events.length
    },
  }
}
