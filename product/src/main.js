import * as THREE from 'three'
import { buildWorld, BARRIER_Z, RELIC_POS, Z_DOOR, Z_SOUTH } from './world.js'
import { createPlayer } from './player.js'
import { createOverlay } from './overlay.js'
import { createInventory } from './inventory.js'
import { createEventLog } from './events.js'
import { createGuidance } from './guidance.js'
import { createBagScreen } from './bagscreen.js'
import { createSoundtrack } from './audio.js'
import { RELIC_MEMORY, MEMORY_PACING } from './data/relic-memory.js'

// ---------------------------------------------------------------------------
// 16-Bit Neo HK - Phase 2 prototype.
// A behind-the-back 3D alley with billboarded pixel art. AC1: the scene boots
// straight into play - no logo, no menu, no intro.
// ---------------------------------------------------------------------------

const scene = new THREE.Scene()
scene.fog = new THREE.Fog(0x3a3229, 16, 70) // dust and dark, not haze
scene.background = new THREE.Color(0x2a241d)

const camera = new THREE.PerspectiveCamera(55, innerWidth / innerHeight, 0.1, 300)

const renderer = new THREE.WebGLRenderer({ antialias: false })
// Cap at 2: a 1x backing store on a Retina display is upscaled by the browser
// with smoothing, which blurs the pixel art. The chunk comes from the sprite,
// not from a blurred canvas.
renderer.setPixelRatio(Math.min(devicePixelRatio, 2))
renderer.setSize(innerWidth, innerHeight)
renderer.shadowMap.enabled = true
renderer.shadowMap.type = THREE.PCFSoftShadowMap
renderer.toneMapping = THREE.ACESFilmicToneMapping
renderer.toneMappingExposure = 1.05
document.body.appendChild(renderer.domElement)

// --- textures ---------------------------------------------------------------
const loader = new THREE.TextureLoader()

function pixelTexture(file, rx = 1, ry = 1) {
  const t = loader.load(`assets/${file}`)
  t.magFilter = THREE.NearestFilter
  t.minFilter = THREE.NearestFilter
  t.wrapS = t.wrapT = THREE.RepeatWrapping
  t.repeat.set(rx, ry)
  t.colorSpace = THREE.SRGBColorSpace
  return t
}

function plainTexture(file) {
  const t = loader.load(`assets/${file}`)
  t.magFilter = THREE.NearestFilter
  t.minFilter = THREE.LinearMipmapLinearFilter
  t.colorSpace = THREE.SRGBColorSpace
  return t
}

// --- lighting: an hour before dusk ------------------------------------------
scene.add(new THREE.HemisphereLight(0x9aacbd, 0x4a4136, 0.92))
scene.add(new THREE.AmbientLight(0x6a625a, 0.46))

const sun = new THREE.DirectionalLight(0xffd0a0, 0.85)
sun.position.set(-20, 22, 8) // low, from the far end where the sky opens
sun.castShadow = true
sun.shadow.mapSize.set(1024, 1024)
sun.shadow.camera.left = -26
sun.shadow.camera.right = 26
sun.shadow.camera.top = 26
sun.shadow.camera.bottom = -46
sun.shadow.bias = -0.0008
scene.add(sun)

// --- world and player -------------------------------------------------------
const world = buildWorld(scene, loader, pixelTexture, plainTexture)
const player = createPlayer(scene, pixelTexture)
const overlay = createOverlay(RELIC_MEMORY, MEMORY_PACING, 'assets/locket_open.png')
const inventory = createInventory()
const log = createEventLog()
const guidance = createGuidance()
const bagScreen = createBagScreen(() => inventory.list(), (id) => log.log('bag_inspect', { item: id }))
const soundtrack = createSoundtrack(log)
guidance.showControls(22)
guidance.setObjective('search')
overlay.onLine = (n) => log.log('memory_line', { line: n })

let relicTaken = false
const LOCKET = {
  id: 'locket',
  name: 'Jade locket',
  key: true,
  icon: 'assets/locket_open.png',
  art: 'assets/locket_open.png',
  description:
    'Worn gold, black at the edges where the plating has gone. The clasp still holds.\n\n' +
    'Inside, a print of three figures — a man and a woman standing close, both holding a child. ' +
    'It has faded at the creases, and one corner carries a white line where it has been folded ' +
    'and unfolded too many times.\n\n' +
    'On the back, scratched into the gold: 給豆豆.',
}
let doorOpen = false
let ended = false
let message = ''
let messageUntil = 0
const PICKUP_RANGE = 4.5
let memorySeen = false

function restart() {
  log.log('restart', { at: +t.toFixed(1) })
  doorTriedShut = false
  player.reset()
  relicTaken = false
  world.relic.visible = true
  world.relicLight.intensity = 6.5
  inventory.clear()
  overlay.close()
  bagScreen.closeLook()
  bagScreen.close()
  if (!world.colliders.includes(world.doorCollider)) world.colliders.push(world.doorCollider)
  world.doorHinge.rotation.y = 0
  doorOpen = false
  ended = false
  guidance.setObjective(memorySeen ? 'leave' : 'search')
  if (!memorySeen) guidance.showControls(12)
  message = 'R — restart'
  messageUntil = 0

  // the second run should not replay twenty-four seconds of text
  camera.position.set(player.x * 0.55, 3.7, player.z + 8.8)

  if (memorySeen) {
    inventory.add(LOCKET)
    relicTaken = true
    world.relic.visible = false
    world.relicLight.intensity = 0
    openDoor()
  }
  return true
}

function closeMemory() {
  if (!overlay.close()) return false
  log.log('memory_closed', { at: +overlay.t.toFixed(1), revealed: overlay.revealed })
  // opening the door belongs to the act of dismissing the memory, not to the key
  // that happens to dismiss it - anything else can close the memory too
  openDoor()
  return true
}

function openDoor() {
  if (doorOpen) return false
  // the bag is the authority: no locket, no way through
  if (!inventory.has(LOCKET.id)) return false
  doorOpen = true
  // the shut door was the only thing stopping her; remove it from the collider list
  world.colliders = world.colliders.filter((c) => c !== world.doorCollider)
  message = 'The door gives.'
  messageUntil = t + 2.6
  guidance.setObjective('leave')
  log.log('door_opened', { bag: inventory.state() })
  return true
}

const nearRelic = () =>
  !relicTaken &&
  Math.hypot(player.x - world.relic.position.x, player.z - world.relic.position.z) <= PICKUP_RANGE

// --- hud --------------------------------------------------------------------
const hud = document.createElement('div')
hud.style.cssText = `
  position:fixed; left:50%; bottom:8%; transform:translateX(-50%);
  font:12px/1.4 ui-monospace, Menlo, monospace; letter-spacing:.08em;
  color:#e8dfc8; background:rgba(0,0,0,.55); padding:5px 10px;
  border:1px solid rgba(232,223,200,.25); pointer-events:none; opacity:0;
  transition:opacity .15s;`
hud.textContent = 'SPACE — vault'
document.body.appendChild(hud)

// --- input ------------------------------------------------------------------
const keys = {}
addEventListener('keydown', (e) => {
  keys[e.code] = true
  if (e.code.startsWith('Arrow') || e.code === 'Space') e.preventDefault()
  // fire the vault on the event, not by polling in the frame loop: a short press
  // can fall entirely between two frames and be missed
  if (e.code === 'Space' && !e.repeat && !overlay.isOpen) {
    const ok = player.tryVault()
    log.log('vault_attempt', { ok: !!ok, z: +player.z.toFixed(2) })
  }

  if (e.code === 'KeyI' && !e.repeat && !overlay.isOpen) {
    if (bagScreen.isLooking) {
      bagScreen.closeLook()
    } else if (bagScreen.isOpen) {
      bagScreen.close()
    } else {
      bagScreen.open()
      log.log('bag_open')
    }
    return
  }

  if (e.code === 'Escape' && !e.repeat) {
    if (bagScreen.isLooking) bagScreen.closeLook()
    else if (bagScreen.isOpen) bagScreen.close()
  }

  if (e.code === 'KeyF' && !e.repeat && !overlay.isOpen && nearRelic()) {
    if (inventory.add(LOCKET)) {
      relicTaken = true
      world.relic.visible = false
      world.relicLight.intensity = 0
      log.log('relic_taken', { x: +player.x.toFixed(2), z: +player.z.toFixed(2) })
      log.log('memory_open')
      memorySeen = true
      guidance.hideControls()
      guidance.setObjective('remember')
      overlay.open()
    }
  }

  if (e.code === 'KeyE' && (e.ctrlKey || e.metaKey)) {
    e.preventDefault()
    log.download()
    return
  }

  if (e.code === 'KeyM' && !e.repeat) soundtrack.toggleMute()

  if (e.code === 'KeyR' && !e.repeat) restart()

  if (e.code === 'KeyE' && !e.repeat) {
    if (overlay.isOpen) closeMemory()
  }
})
addEventListener('keyup', (e) => { keys[e.code] = false })

// --- camera -----------------------------------------------------------------
const camPos = new THREE.Vector3(0, 3.7, 10.8)
const camTarget = new THREE.Vector3(0, 1.15, -6)
camera.position.copy(camPos)

// --- loop -------------------------------------------------------------------
const clock = new THREE.Clock()
let t = 0

// --- simulation -------------------------------------------------------------
// Split out of the render loop so tests can advance the world deterministically:
// a backgrounded tab throttles requestAnimationFrame to a crawl, which makes any
// timing-based assertion meaningless.
let doorTriedShut = false
log.log('session_start', { sessionId: log.sessionId })

function simulate(dt) {
  t += dt

  overlay.update(dt)
  guidance.tick()
  if (!overlay.isOpen && !bagScreen.isShowing && !ended) player.update(dt, keys, world)

  // camera trails behind and above, looking up the street past the character
  // the camera trails 8.8 units; at the south end that would put it outside the
  // level, looking through the back wall at a sprite the wall hides
  camPos.set(player.x * 0.55, 3.7, Math.min(player.z + 8.8, Z_SOUTH - 0.9))
  camTarget.set(player.x * 0.8, 1.45, player.z - 9.5)
  camera.position.lerp(camPos, 1 - Math.pow(0.0015, dt))
  camera.lookAt(camTarget)


  // the gate swings inward once the memory has been seen
  if (doorOpen && world.doorHinge.rotation.y > -1.45) {
    world.doorHinge.rotation.y = Math.max(-1.45, world.doorHinge.rotation.y - dt * 2.4)
  }

  // she walks out
  if (!ended && doorOpen && player.z < Z_DOOR - 1.4) {
    ended = true
    message = 'You step out into the light.  ·  end of the prototype'
    log.log('ended', { at: +t.toFixed(1), bag: inventory.state() })
    messageUntil = t + 9999
  }

  // the locket hovers and turns
  world.relic.rotation.y = t * 1.15
  world.relic.position.y = world.relicBaseY + Math.sin(t * 1.9) * 0.09
  world.relicLight.position.set(
    world.relic.position.x,
    world.relic.position.y + 0.12,
    world.relic.position.z
  )

  // relic and doorway pulse
  if (!relicTaken) world.relicLight.intensity = 6.5 + Math.sin(t * 2.4) * 2.2
  world.doorLight.intensity = 30 + Math.sin(t * 1.3) * 4

  if (bagScreen.isShowing) {
    hud.style.opacity = '0'
  } else if (t < messageUntil && message) {
    hud.textContent = message
    hud.style.opacity = '1'
  } else if (overlay.isOpen) {
    hud.style.opacity = '0'
  } else if (ended) {
    hud.style.opacity = '0'
  } else if (!doorOpen && player.z < -30.5) {
    if (!doorTriedShut) {
      doorTriedShut = true
      log.log('door_tried_shut', { x: +player.x.toFixed(2), z: +player.z.toFixed(2) })
    }
    // the door will not open without the locket; say so rather than letting a
    // player stand at a shut door with no idea what they missed
    hud.textContent = 'The door is shut. The locket in your bag must open it.'
    hud.style.opacity = '1'
  } else if (nearRelic()) {
    hud.textContent = 'F — take it'
    hud.style.opacity = '1'
  } else if (player.nearBarrier()) {
    hud.textContent = 'SPACE — vault'
    hud.style.opacity = '1'
  } else {
    hud.style.opacity = '0'
  }
}

const perf = { last: performance.now(), ms: 16.7, fps: 60 }
function frame() {
  const now = performance.now()
  perf.ms = perf.ms * 0.9 + (now - perf.last) * 0.1
  perf.fps = 1000 / perf.ms
  perf.last = now
  simulate(Math.min(clock.getDelta(), 0.05))
  renderer.render(scene, camera)
  requestAnimationFrame(frame)
}

addEventListener('resize', () => {
  camera.aspect = innerWidth / innerHeight
  camera.updateProjectionMatrix()
  renderer.setSize(innerWidth, innerHeight)
})

// --- test hook --------------------------------------------------------------
window.__neo = {
  ready: true,
  vault: () => player.tryVault(),
  // Soft-lock audit: breadth-first over a grid of standable points, from the
  // spawn to just past the door. The broken wall is treated as passable where a
  // vault would reach it, because a vault is a legitimate way through.
  reachable: (step = 0.35) => {
    const R = 0.44
    const barrel = { minX: -5.6, maxX: 5.6, minZ: BARRIER_Z - 0.18, maxZ: BARRIER_Z + 0.18 }
    const hit = (x, z) => {
      for (const c of world.colliders) {
        if (x + R > c.minX && x - R < c.maxX && z + R > c.minZ && z - R < c.maxZ) return true
      }
      // the barrier stops her, except within vault reach of it
      if (Math.abs(z - BARRIER_Z) > 1.0) {
        if (x + R > barrel.minX && x - R < barrel.maxX && z + R > barrel.minZ && z - R < barrel.maxZ) return true
      }
      return false
    }
    const k = (x, z) => `${Math.round(x / step)}|${Math.round(z / step)}`
    const start = [0, Z_SOUTH - 0.6]
    const goal = [0, Z_DOOR - 0.9]
    if (hit(...start)) return { reached: false, reason: 'spawn blocked', cells: 0 }
    const seen = new Set([k(...start)])
    const queue = [start]
    let cells = 0
    while (queue.length && cells < 200000) {
      const [x, z] = queue.shift()
      cells++
      if (Math.hypot(x - goal[0], z - goal[1]) < 1.0) {
        return { reached: true, cells, visited: seen.size }
      }
      for (const [dx, dz] of [[step, 0], [-step, 0], [0, step], [0, -step]]) {
        const nx = x + dx, nz = z + dz
        // stay inside the alley: outside these bounds the BFS can walk around the walls
        if (nx < -7.3 || nx > 7.3 || nz < -33.9 || nz > 1.9) continue
        const key = k(nx, nz)
        if (seen.has(key)) continue
        seen.add(key)
        if (hit(nx, nz)) continue
        queue.push([nx, nz])
      }
    }
    return { reached: false, cells, visited: seen.size, reason: 'exhausted' }
  },
  debug: () => ({ keys: { ...keys }, open: overlay.isOpen, taken: relicTaken,
                  x: player.x, z: player.z, vaulting: player.vaulting,
                  hasVault: !!player._vault }),
  take: () => {
    if (!nearRelic()) return false
    if (!inventory.add(LOCKET)) return false
    relicTaken = true
    world.relic.visible = false
    world.relicLight.intensity = 0
    log.log('relic_taken', { x: +player.x.toFixed(2), z: +player.z.toFixed(2) })
    log.log('memory_open')
    memorySeen = true
    guidance.hideControls()
    guidance.setObjective('remember')
    return overlay.open()
  },
  bag: () => inventory.state(),
  guidance: () => guidance.state(),
  bagScreen: () => bagScreen.state(),
  openBag: () => { const r = bagScreen.open(); if (r) log.log('bag_open'); return r },
  closeBag: () => bagScreen.close(),
  mute: () => soundtrack.toggleMute(),
  playerDebug: () => ({
    x: +player.x.toFixed(2), z: +player.z.toFixed(2),
    sprite: {
      visible: player.sprite.visible,
      pos: player.sprite.position.toArray().map(n => +n.toFixed(2)),
      scale: player.sprite.scale.toArray().map(n => +n.toFixed(2)),
      inScene: !!player.sprite.parent,
      matVisible: player.sprite.material.visible,
      opacity: player.sprite.material.opacity,
      hasMap: !!player.sprite.material.map,
      mapImg: player.sprite.material.map && player.sprite.material.map.image ?
        { w: player.sprite.material.map.image.width, h: player.sprite.material.map.image.height } : null,
      offset: player.sprite.material.map ? player.sprite.material.map.offset.toArray() : null,
      repeat: player.sprite.material.map ? player.sprite.material.map.repeat.toArray() : null,
    },
  }),
  events: () => log.payload(),
  exportEvents: () => log.download(),
  eventCount: () => log.count,
  restart: () => restart(),
  perf: () => ({ fps: +perf.fps.toFixed(1), frameMs: +perf.ms.toFixed(2),
                 draws: renderer.info.render.calls, tris: renderer.info.render.triangles }),
  closeMemory: () => closeMemory(),
  keys: () => ({ ...keys }),
  /** advance the simulation deterministically, then draw one frame */
  step: (dt = 1 / 60, frames = 1) => {
    for (let i = 0; i < frames; i++) simulate(dt)
    renderer.render(scene, camera)
    return window.__neo.state()
  },
  /** hold a key for N simulated frames */
  hold: (code, dt = 1 / 60, frames = 1) => {
    keys[code] = true
    for (let i = 0; i < frames; i++) simulate(dt)
    keys[code] = false
    renderer.render(scene, camera)
    return window.__neo.state()
  },
  teleport: (x, z) => {
    player.x = x
    player.z = z
    camera.position.set(x * 0.55, 3.7, z + 8.8) // snap, so a teleport is visible at once
  },
  state: () => ({
    x: +player.x.toFixed(2),
    z: +player.z.toFixed(2),
    facing: player.facing,
    heading: player.heading,
    vaulting: player.vaulting,
    vaultT: player._vault ? +player._vault.t.toFixed(3) : null,
    vaultTo: player._vault ? +player._vault.to.toFixed(2) : null,
    nearBarrier: player.nearBarrier(),
    nearRelic: nearRelic(),
    relicTaken,
    bag: inventory.state(),
    doorOpen,
    doorAngle: +world.doorHinge.rotation.y.toFixed(2),
    ended,
    overlay: overlay.state(),
    guidance: guidance.state(),
    bagScreen: bagScreen.state(),
    audio: soundtrack.state(),
    barrierZ: BARRIER_Z,
    relic: RELIC_POS,
    camera: {
      x: +camera.position.x.toFixed(2),
      y: +camera.position.y.toFixed(2),
      z: +camera.position.z.toFixed(2),
    },
  }),
}

frame()
