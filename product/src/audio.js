// ---------------------------------------------------------------------------
// The soundtrack.
//
// Music is OFF by default and M turns it on.
//
// A browser game that starts playing at someone unexpected is a browser game they
// close. Participants may be on a call, in a shared room, or wearing headphones at
// 1 a.m. - so the track waits to be asked for.
//
// It also does not preload: 7.5 MB, and someone opening the pilot link on a home
// connection should see the game before they download a song. Pressing M fetches it
// and starts the loop.
//
// Both state changes are logged, because whether a participant wanted the music is
// a finding.
// ---------------------------------------------------------------------------

const TRACK = 'assets/retro-dreamscape.mp3'
const TARGET_VOLUME = 0.34
const FADE_MS = 2200

export function createSoundtrack(log) {
  const audio = new Audio()
  audio.src = TRACK
  audio.loop = true
  audio.preload = 'none'
  audio.volume = 0

  let started = false
  let muted = true
  let fadeTimer = null
  let lastError = null

  function fadeTo(target, done) {
    clearInterval(fadeTimer)
    const from = audio.volume
    const t0 = performance.now()
    fadeTimer = setInterval(() => {
      const k = Math.min((performance.now() - t0) / FADE_MS, 1)
      audio.volume = Math.max(0, Math.min(1, from + (target - from) * k))
      if (k >= 1) {
        clearInterval(fadeTimer)
        if (done) done()
      }
    }, 40)
  }

  async function begin() {
    if (started || muted) return
    try {
      await audio.play()
      started = true
      fadeTo(TARGET_VOLUME)
      if (log) log.log('audio_start')
    } catch (err) {
      // autoplay policy refused the gesture. Leave the volume down: fading in
      // regardless would report a track as playing while it is silent.
      started = false
      audio.volume = 0
      lastError = (err && err.name ? err.name + ': ' : '') + (err && err.message ? err.message : String(err))
    }
  }

  // A gesture is still required by the browser before audio may play, so keep a
  // one-shot listener that only ever re-arms the mute toggle, never starts sound.
  const onGesture = () => {
    window.removeEventListener('pointerdown', onGesture)
    window.removeEventListener('keydown', onGesture)
  }
  window.addEventListener('pointerdown', onGesture)
  window.addEventListener('keydown', onGesture)

  function toggleMute() {
    muted = !muted
    if (muted) {
      fadeTo(0)
    } else {
      started = false
      begin()
    }
    if (log) log.log('audio_mute', { muted })
    return muted
  }

  return {
    toggleMute,
    get isMuted() {
      return muted
    },
    get hasStarted() {
      return started
    },
    state() {
      return {
        started,
        muted,
        volume: +audio.volume.toFixed(2),
        track: TRACK,
        loop: audio.loop,
        readyState: audio.readyState,
        error: lastError,
      }
    },
  }
}
