import * as THREE from 'three'

// ---------------------------------------------------------------------------
// The alley: a passage between two public-housing blocks, an hour before dusk.
// Weathered teal concrete, rust streaks, vertical signage, laundry overhead,
// vines coming down the walls, and a bright opening at the far end.
// ---------------------------------------------------------------------------

export const STREET_HALF = 5.5
export const Z_SOUTH = 2
export const Z_DOOR = -33
export const BARRIER_Z = -14
export const CABINET_POS = { x: 3.9, y: 0.28, z: -24 }
export const RELIC_POS = { x: 3.92, z: -24.42 }

const WALL_X = 13.5
const WALL_W = 12
const WALL_H = 11

const C = {
  teal: 0x5c8a80,
  tealDark: 0x3d6a62,
  tealDeep: 0x22403c,
  concrete: 0x8f8471,
  concreteDark: 0x736a5c,
  rust: 0x8a4a2c,
  frame: 0x5f5648,
  dark: 0x1b2226,
}

export function buildWorld(scene, loader, pixelTexture, plainTexture) {
  const world = {
    colliders: [],
    barrier: null,
    relic: null,
    doorLight: null,
    relicLight: null,
  }

  const box = (minX, maxX, minZ, maxZ) => ({ minX, maxX, minZ, maxZ })
  const Z_FAR = Z_DOOR - 1
  const Z_NEAR = Z_SOUTH + 11.5 // corridor must extend past the trailing camera (player.z + 8.8)

  const tealMat = new THREE.MeshStandardMaterial({ color: C.teal, roughness: 0.92 })
  const tealDarkMat = new THREE.MeshStandardMaterial({ color: C.tealDark, roughness: 0.95 })
  const concreteMat = new THREE.MeshStandardMaterial({ color: C.concrete, roughness: 0.95 })
  const concreteDarkMat = new THREE.MeshStandardMaterial({ color: C.concreteDark, roughness: 1 })
  const frameMat = new THREE.MeshStandardMaterial({ color: C.frame, roughness: 0.9 })
  const darkMat = new THREE.MeshStandardMaterial({ color: C.dark, roughness: 0.6 })
  const rustMat = new THREE.MeshStandardMaterial({ color: C.rust, roughness: 1 })

  // --- sky -----------------------------------------------------------------
  const sky = new THREE.Mesh(
    new THREE.SphereGeometry(150, 32, 20),
    new THREE.MeshBasicMaterial({ map: plainTexture('sky.png'), side: THREE.BackSide, fog: false })
  )
  sky.rotation.y = -Math.PI * 0.28
  scene.add(sky)

  // --- ground --------------------------------------------------------------
  const ground = new THREE.Mesh(
    new THREE.PlaneGeometry(30, 76),
    new THREE.MeshStandardMaterial({ map: pixelTexture('paving.png', 30, 76), roughness: 1.0, color: 0x6f685e })
  )
  ground.rotation.x = -Math.PI / 2
  ground.position.z = -16
  ground.receiveShadow = true
  scene.add(ground)

  // weeds collecting against the kerbs
  const weedMat = new THREE.MeshStandardMaterial({ color: 0x5d6b34, roughness: 1 })
  for (let i = 0; i < 60; i++) {
    const side = i % 2 ? 1 : -1
    const w = 0.3 + Math.random() * 0.9
    const tuft = new THREE.Mesh(new THREE.BoxGeometry(w, 0.12 + Math.random() * 0.2, w), weedMat)
    tuft.position.set(side * (STREET_HALF - 0.2 - Math.random() * 0.5), 0.08, -34 + Math.random() * 46)
    tuft.rotation.y = Math.random() * Math.PI
    scene.add(tuft)
  }

  // old spills and staining across the road
  const stainVeil = new THREE.Mesh(
    new THREE.PlaneGeometry(30, 76),
    new THREE.MeshBasicMaterial({
      map: pixelTexture('stain.png', 6, 15),
      transparent: true,
      opacity: 0.92,
      depthWrite: false,
    })
  )
  stainVeil.rotation.x = -Math.PI / 2
  stainVeil.position.set(0, 0.008, -16)
  scene.add(stainVeil)

  // --- the two blocks ------------------------------------------------------
  for (const s of [-1, 1]) {
    const faceX = s * STREET_HALF

    const wall = new THREE.Mesh(new THREE.BoxGeometry(WALL_W, WALL_H, 72), tealMat)
    wall.position.set(s * (STREET_HALF + WALL_W / 2), WALL_H / 2, -16)
    wall.castShadow = true
    wall.receiveShadow = true
    scene.add(wall)
    world.colliders.push(s < 0 ? box(-40, faceX, -60, 20) : box(faceX, 40, -60, 20))

    // darker wash over the lower storeys
    const base = new THREE.Mesh(new THREE.BoxGeometry(0.6, 3.4, 72), tealDarkMat)
    base.position.set(faceX - s * 0.3, 1.7, -16)
    base.receiveShadow = true
    scene.add(base)

    // floor slabs and railings, floor by floor
    for (let y = 3.4; y < WALL_H - 1; y += 3.1) {
      const slab = new THREE.Mesh(new THREE.BoxGeometry(0.85, 0.22, 72), frameMat)
      slab.position.set(faceX - s * 0.42, y, -16)
      slab.castShadow = true
      slab.receiveShadow = true
      scene.add(slab)

      const rail = new THREE.Mesh(new THREE.BoxGeometry(0.08, 0.75, 72), new THREE.MeshStandardMaterial({ color: 0x3c4a44, roughness: 0.9 }))
      rail.position.set(faceX - s * 0.85, y + 0.48, -16)
      scene.add(rail)
    }

    // window bays: barred, boarded, sealed or blocked. Nothing here is open -
    // every opening in the block has been shut against whatever is outside.
    const winFiles = [
      'win_barred.png', 'win_barred.png', 'win_boarded.png',
      'win_sealed.png', 'win_junk.png', 'win_lit.png',
    ]
    const winMats = winFiles.map((f) => new THREE.MeshBasicMaterial({ map: plainTexture(f), color: 0x9c9c9c }))

    for (let z = Z_SOUTH; z > Z_DOOR - 1; z -= 2.4) {
      for (let y = 4.0; y < WALL_H - 1.2; y += 3.1) {
        const h = Math.abs(Math.round(z * 7) + Math.round(y * 13) + (s > 0 ? 3 : 0))
        const pane = new THREE.Mesh(new THREE.PlaneGeometry(1.5, 2.0), winMats[h % winFiles.length])
        pane.position.set(faceX - s * 0.06, y + 0.75, z)
        pane.rotation.y = s > 0 ? -Math.PI / 2 : Math.PI / 2
        scene.add(pane)
      }
    }

    // rust bleeding down the render
    for (let i = 0; i < 16; i++) {
      const zz = -33 + Math.random() * 40
      const h = 1.2 + Math.random() * 3.4
      const streak = new THREE.Mesh(
        new THREE.PlaneGeometry(0.16 + Math.random() * 0.3, h),
        new THREE.MeshBasicMaterial({ color: C.rust, transparent: true, opacity: 0.16 + Math.random() * 0.16 })
      )
      streak.position.set(faceX - s * 0.05, 3.2 + h / 2, zz)
      streak.rotation.y = s > 0 ? -Math.PI / 2 : Math.PI / 2
      scene.add(streak)
    }

    // parapet and rooftop clutter
    const parapet = new THREE.Mesh(new THREE.BoxGeometry(1.1, 0.9, 72), concreteMat)
    parapet.position.set(faceX - s * 0.55, WALL_H - 0.45, -16)
    parapet.castShadow = true
    scene.add(parapet)

    for (let i = 0; i < 5; i++) {
      const tank = new THREE.Mesh(
        new THREE.CylinderGeometry(0.55, 0.55, 1.1, 10),
        new THREE.MeshStandardMaterial({ color: 0x8f9aa2, roughness: 0.8 })
      )
      tank.position.set(s * (WALL_X - 2 - Math.random() * 3), WALL_H + 0.55, -30 + i * 6 + Math.random() * 3)
      tank.castShadow = true
      scene.add(tank)
    }



    // grime veil over the whole facade - soot, weeping streaks
    const veil = new THREE.Mesh(
      new THREE.PlaneGeometry(72, WALL_H),
      new THREE.MeshBasicMaterial({
        map: pixelTexture('grime.png', 14, 2),
        transparent: true,
        opacity: 0.28,
        depthWrite: false,
      })
    )
    veil.position.set(faceX - s * 0.045, WALL_H / 2, -16)
    veil.rotation.y = s > 0 ? -Math.PI / 2 : Math.PI / 2
    scene.add(veil)


    // ground-floor shops: recessed, shuttered, some left half open
    const shutMats = [
      new THREE.MeshStandardMaterial({ map: plainTexture('shutter.png'), roughness: 0.9, metalness: 0.2 }),
      new THREE.MeshStandardMaterial({ map: plainTexture('shutter_open.png'), transparent: true, alphaTest: 0.4, roughness: 0.9, metalness: 0.2 }),
    ]
    const shopDark = new THREE.MeshStandardMaterial({ color: 0x0e0f10, roughness: 1 })
    const shopFrame = new THREE.MeshStandardMaterial({ color: 0x3a352d, roughness: 0.95 })

    const shopZ = [-3, -8.5, -14, -19.5, -25, -30.5]
    shopZ.forEach((zz, i) => {
      const openShutter = (i + (s > 0 ? 1 : 0)) % 3 === 1

      // the void behind the opening
      const void_ = new THREE.Mesh(new THREE.PlaneGeometry(2.5, 2.7), shopDark)
      void_.position.set(faceX - s * 0.64, 1.45, zz)
      void_.rotation.y = s > 0 ? -Math.PI / 2 : Math.PI / 2
      scene.add(void_)

      // shutter
      const sh = new THREE.Mesh(new THREE.PlaneGeometry(2.45, 2.6), shutMats[openShutter ? 1 : 0])
      sh.position.set(faceX - s * 0.69, 1.42, zz)
      sh.rotation.y = s > 0 ? -Math.PI / 2 : Math.PI / 2
      scene.add(sh)

      // frame
      for (const dz of [-1.35, 1.35]) {
        const jamb = new THREE.Mesh(new THREE.BoxGeometry(0.18, 3.0, 0.22), shopFrame)
        jamb.position.set(faceX - s * 0.74, 1.5, zz + dz)
        jamb.castShadow = true
        scene.add(jamb)
      }
      const head = new THREE.Mesh(new THREE.BoxGeometry(0.3, 0.42, 2.9), shopFrame)
      head.position.set(faceX - s * 0.78, 3.05, zz)
      head.castShadow = true
      scene.add(head)

      if (openShutter) {
        const spill = new THREE.PointLight(0xffc07a, 3.2, 7, 2)
        spill.position.set(faceX - s * 1.35, 1.4, zz)
        scene.add(spill)
      }

      // a worn step
      const step = new THREE.Mesh(
        new THREE.BoxGeometry(0.5, 0.14, 2.7),
        new THREE.MeshStandardMaterial({ color: 0x4e4a42, roughness: 1 })
      )
      step.position.set(faceX - s * 0.95, 0.07, zz)
      step.receiveShadow = true
      scene.add(step)
    })

    // drainpipes running the height of the block
    const pipeMat = new THREE.MeshStandardMaterial({ color: 0x4a4a44, roughness: 0.75, metalness: 0.3 })
    for (let i = 0; i < 5; i++) {
      const zz = -2 - i * 7.4
      const pipe = new THREE.Mesh(new THREE.CylinderGeometry(0.11, 0.11, WALL_H - 0.6, 8), pipeMat)
      pipe.position.set(faceX - s * 0.78, (WALL_H - 0.6) / 2, zz)
      pipe.castShadow = true
      scene.add(pipe)

      for (const by of [1.6, 4.4, 7.2]) {
        const bracket = new THREE.Mesh(new THREE.BoxGeometry(0.3, 0.1, 0.1), pipeMat)
        bracket.position.set(faceX - s * 0.62, by, zz)
        scene.add(bracket)
      }
    }

    // moss at the base, thickest where the wall meets the road
    for (let i = 0; i < 6; i++) {
      const zz = -1 - i * 6.2
      const patch = new THREE.Mesh(
        new THREE.PlaneGeometry(5.4, 1.5),
        new THREE.MeshStandardMaterial({
          map: plainTexture('moss.png'),
          transparent: true,
          alphaTest: 0.2,
          roughness: 1,
          side: THREE.DoubleSide,
        })
      )
      patch.position.set(faceX - s * 0.66, 0.72, zz)
      patch.rotation.y = s > 0 ? -Math.PI / 2 : Math.PI / 2
      scene.add(patch)
    }

    // vertical signage
    const signFiles = ['sign_estate.png', 'sign_warning.png', 'sign_shop.png']
    ;[-4, -12.5, -21].forEach((zz, i) => {
      const sign = new THREE.Mesh(
        new THREE.PlaneGeometry(1.15, 3.3),
        new THREE.MeshStandardMaterial({
          map: plainTexture(signFiles[i]),
          transparent: true,
          roughness: 0.9,
          side: THREE.DoubleSide,
        })
      )
      sign.position.set(faceX - s * 1.45, 6.4 + (i % 2) * 1.0, zz)
      sign.rotation.y = s > 0 ? -Math.PI / 2 : Math.PI / 2
      sign.castShadow = true
      scene.add(sign)
    })

    // vines coming down
    for (let i = 0; i < 7; i++) {
      const h = 4 + Math.random() * 4
      const vine = new THREE.Mesh(
        new THREE.PlaneGeometry(1.3, h),
        new THREE.MeshStandardMaterial({
          map: plainTexture('vine.png'),
          transparent: true,
          alphaTest: 0.35,
          side: THREE.DoubleSide,
          roughness: 1,
        })
      )
      vine.position.set(faceX - s * 1.4, WALL_H - h / 2 - Math.random() * 1.0, -32 + i * 5.4 + Math.random() * 2)
      vine.rotation.y = s > 0 ? -Math.PI / 2 : Math.PI / 2
      scene.add(vine)
    }
  }

  // --- ends of the alley ---------------------------------------------------
  const endMat = new THREE.MeshStandardMaterial({ color: C.tealDeep, roughness: 0.95 })

  const north = new THREE.Mesh(new THREE.BoxGeometry(16, WALL_H, 1), endMat)
  north.position.set(0, WALL_H / 2, Z_FAR - 0.5)
  north.castShadow = true
  scene.add(north)
  world.doorCollider = box(-3.7, 3.7, Z_DOOR - 0.4, Z_DOOR + 0.5) // the whole opening
  world.colliders.push(world.doorCollider)

  const south = new THREE.Mesh(new THREE.BoxGeometry(16, WALL_H, 1), endMat)
  south.position.set(0, WALL_H / 2, Z_NEAR + 0.5)
  south.castShadow = true
  scene.add(south)
  world.colliders.push(box(-8, 8, Z_NEAR, Z_NEAR + 1))

  // --- laundry strung across the alley -------------------------------------
  for (const z of [-6, -19, -27]) {
    const line = new THREE.Mesh(
      new THREE.CylinderGeometry(0.02, 0.02, STREET_HALF * 2 - 1, 4),
      new THREE.MeshStandardMaterial({ color: 0x9a8f7a, roughness: 1 })
    )
    line.rotation.z = Math.PI / 2
    line.position.set(0, 5.4 + Math.random() * 0.8, z)
    scene.add(line)

    const cloth = new THREE.Mesh(
      new THREE.PlaneGeometry(6.4, 1.5),
      new THREE.MeshStandardMaterial({
        map: plainTexture('laundry.png'),
        transparent: true,
        alphaTest: 0.3,
        side: THREE.DoubleSide,
        roughness: 1,
      })
    )
    cloth.position.set(0, 4.6 + Math.random() * 0.8, z)
    scene.add(cloth)
  }


  // --- the broken ceiling ----------------------------------------------
  // The alley is roofed over. Light reaches the street only through the breaks,
  // and those shafts are the scene's only real illumination. The slab sits at 8.2
  // so the breaks stay inside the camera's cone from the player's eye line.
  const CEIL_Y = 8.2
  const HOLE_Z = [-4, -11, -19, -24]
  const HOLE_HALF = 1.9

  const ceilingMat = new THREE.MeshStandardMaterial({ color: 0x2a2c28, roughness: 1 })
  const beamMat = new THREE.MeshStandardMaterial({ color: 0x231f1b, roughness: 1 })

  const COLS_N = 6
  const panelW = (STREET_HALF * 2) / COLS_N
  const panelD = 2.2

  for (let cz = 13; cz > Z_DOOR; cz -= panelD) {
    for (let ci = 0; ci < COLS_N; ci++) {
      const px = -STREET_HALF + panelW * (ci + 0.5)
      const overHole = Math.abs(px) < panelW * 1.15 &&
        HOLE_Z.some((hz) => Math.abs(cz - hz) < HOLE_HALF + 0.6)
      if (overHole) continue

      const panel = new THREE.Mesh(new THREE.BoxGeometry(panelW - 0.04, 0.35, panelD - 0.04), ceilingMat)
      panel.position.set(px, CEIL_Y, cz)
      panel.castShadow = true
      panel.receiveShadow = true
      scene.add(panel)
    }

    if (Math.round(cz) % 4 === 0) {
      const beam = new THREE.Mesh(new THREE.BoxGeometry(STREET_HALF * 2, 0.32, 0.3), beamMat)
      beam.position.set(0, CEIL_Y - 0.33, cz)
      beam.castShadow = true
      scene.add(beam)
    }
  }

  world.shafts = []
  let shooters = 0

  for (const hz of HOLE_Z) {
    for (let i = 0; i < 5; i++) {
      const bar = new THREE.Mesh(
        new THREE.CylinderGeometry(0.025, 0.025, 0.7 + Math.random() * 0.9, 4),
        new THREE.MeshStandardMaterial({ color: 0x4a3526, roughness: 1 })
      )
      bar.position.set(-1.9 + i * 0.95, CEIL_Y - 0.7, hz + (Math.random() - 0.5) * 3.2)
      bar.rotation.z = (Math.random() - 0.5) * 0.5
      scene.add(bar)
    }

    const shaft = new THREE.Mesh(
      new THREE.CylinderGeometry(1.35, 2.6, CEIL_Y, 14, 1, true),
      new THREE.MeshBasicMaterial({
        color: 0xffdca8,
        transparent: true,
        opacity: 0.042,
        side: THREE.DoubleSide,
        blending: THREE.AdditiveBlending,
        depthWrite: false,
        fog: false,
      })
    )
    shaft.position.set(0, CEIL_Y / 2, hz)
    scene.add(shaft)
    world.shafts.push(shaft)

    const pool = new THREE.Mesh(
      new THREE.CircleGeometry(3.0, 24),
      new THREE.MeshBasicMaterial({
        map: plainTexture('pool.png'),
        transparent: true,
        opacity: 0.28,
        depthWrite: false,
        fog: false,
      })
    )
    pool.rotation.x = -Math.PI / 2
    pool.position.set(0, 0.015, hz)
    scene.add(pool)

    const spot = new THREE.SpotLight(0xffd7a4, 34, 20, 0.72, 0.8, 1.5)
    spot.position.set(0, CEIL_Y - 0.2, hz)
    spot.target.position.set(0, 0, hz)
    spot.castShadow = shooters < 2
    shooters++
    if (spot.castShadow) spot.shadow.mapSize.set(512, 512)
    scene.add(spot)
    scene.add(spot.target)
  }

  // --- the broken wall across the street -----------------------------------
  const barrier = new THREE.Mesh(new THREE.BoxGeometry(STREET_HALF * 2, 0.95, 0.55), concreteDarkMat)
  barrier.position.set(0, 0.475, BARRIER_Z)
  barrier.castShadow = true
  barrier.receiveShadow = true
  scene.add(barrier)
  world.barrier = barrier
  world.barrierBox = box(-STREET_HALF, STREET_HALF, BARRIER_Z - 0.3, BARRIER_Z + 0.3)

  for (let i = 0; i < 16; i++) {
    const r = 0.16 + ((i * 7) % 5) / 22
    const chunk = new THREE.Mesh(new THREE.BoxGeometry(r, r, r), concreteDarkMat)
    chunk.position.set(-6.6 + i * 0.88, r / 2, BARRIER_Z + (((i * 13) % 7) - 3) / 12)
    chunk.rotation.y = i * 0.7
    chunk.castShadow = true
    scene.add(chunk)
  }

  // --- old sodium lamps on brackets ----------------------------------------
  for (const z of [-2, -10, -18, -26]) {
    for (const s of [-1, 1]) {
      const x = s * (STREET_HALF - 0.25)
      const zz = z + (s > 0 ? 2 : 0)

      const bracket = new THREE.Mesh(new THREE.CylinderGeometry(0.04, 0.04, 0.9, 5), rustMat)
      bracket.rotation.z = Math.PI / 2
      bracket.position.set(x + s * 0.45, 4.4, zz)
      scene.add(bracket)

      const head = new THREE.Mesh(
        new THREE.ConeGeometry(0.24, 0.3, 8),
        new THREE.MeshStandardMaterial({ color: 0x4b4a44, roughness: 0.9 })
      )
      head.position.set(x, 4.35, zz)
      head.rotation.x = Math.PI
      scene.add(head)

      // fittings only - the alley's light comes from the ceiling breaks
    }
  }

  // --- the far opening -----------------------------------------------------
  // A plain warm rectangle: the street beyond, overexposed. Deliberately simple -
  // the barred-and-boarded treatment belongs on the windows, not on this.
  // the light beyond the door, only visible once the leaf swings
  const opening = new THREE.Mesh(
    new THREE.PlaneGeometry(3.0, 4.4),
    new THREE.MeshBasicMaterial({ color: 0xc9a878, fog: false, toneMapped: false })
  )
  opening.position.set(0, 2.2, Z_DOOR + 0.02)
  scene.add(opening)

  // the door itself: a steel leaf on a hinge at the left jamb. Closed until the
  // memory has been seen; then it swings inward and the alley opens out.
  const hinge = new THREE.Group()
  hinge.position.set(-1.5, 0, Z_DOOR + 0.26)
  const leaf = new THREE.Mesh(
    new THREE.BoxGeometry(3.0, 4.4, 0.14),
    new THREE.MeshStandardMaterial({ color: 0x4a4840, roughness: 0.72, metalness: 0.35 })
  )
  leaf.position.set(1.5, 2.2, 0)
  leaf.castShadow = true
  hinge.add(leaf)

  // seam and handle so it reads as a door, not a wall
  const seam = new THREE.Mesh(
    new THREE.BoxGeometry(0.06, 4.2, 0.16),
    new THREE.MeshStandardMaterial({ color: 0x2a2823, roughness: 0.9 })
  )
  seam.position.set(2.96, 2.2, 0)
  hinge.add(seam)

  const handle = new THREE.Mesh(
    new THREE.CylinderGeometry(0.06, 0.06, 0.36, 8),
    new THREE.MeshStandardMaterial({ color: 0x8a7c58, roughness: 0.5, metalness: 0.7 })
  )
  handle.rotation.z = Math.PI / 2
  handle.position.set(2.62, 2.05, 0.12)
  hinge.add(handle)

  scene.add(hinge)
  world.doorHinge = hinge

  const doorLight = new THREE.PointLight(0xffd79a, 30, 22, 2)
  doorLight.position.set(0, 2.0, Z_DOOR + 1.2)
  scene.add(doorLight)
  world.doorLight = doorLight

  // --- the cabinet, on its back -------------------------------------------
  // A two-door wardrobe that came down and broke open. The locket is inside it,
  // on a shelf that snapped loose and is lying across the opening.
  const cab = new THREE.Group()
  const woodMat = new THREE.MeshStandardMaterial({ color: 0x6b5236, roughness: 1 })
  const woodDark = new THREE.MeshStandardMaterial({ color: 0x463524, roughness: 1 })

  const part = (w, h, d, x, y, z, mat = woodMat) => {
    const m = new THREE.Mesh(new THREE.BoxGeometry(w, h, d), mat)
    m.position.set(x, y, z)
    m.castShadow = true
    m.receiveShadow = true
    cab.add(m)
    return m
  }

  // carcass, built upright then laid on its back
  part(1.1, 1.9, 0.06, 0, 0, -0.245, woodDark) // back panel
  part(0.06, 1.9, 0.55, -0.52, 0, 0) // left side
  part(0.06, 1.9, 0.55, 0.52, 0.06, 0) // right side, knocked askew
  part(1.1, 0.06, 0.55, 0, 0.92, 0) // top
  part(1.1, 0.06, 0.55, 0, -0.92, 0) // base

  // shelves - vertical once the cabinet is on its back
  part(1.02, 0.05, 0.5, 0, -0.3, 0.02, woodDark)
  part(1.02, 0.05, 0.5, 0, 0.34, 0.02, woodDark)

  // one door, hanging from a single hinge
  const door = part(1.04, 0.05, 0.5, 0.66, -0.15, 0.42, woodMat)
  door.rotation.set(0.1, 0.35, -0.9)

  cab.rotation.x = Math.PI / 2
  cab.rotation.z = 0.24 // tipped, so the opening faces up and out
  cab.scale.setScalar(1.3)
  cab.position.set(CABINET_POS.x, CABINET_POS.y + 0.12, CABINET_POS.z)
  scene.add(cab)

  world.colliders.push(box(CABINET_POS.x - 0.62, CABINET_POS.x + 0.62, CABINET_POS.z - 1.0, CABINET_POS.z + 1.0))

  // the shelf that snapped and is lying across the opening
  const loose = new THREE.Mesh(new THREE.BoxGeometry(1.02, 0.05, 0.48), woodDark)
  loose.position.set(CABINET_POS.x + 0.02, 0.98, CABINET_POS.z - 0.5)
  loose.rotation.set(0.06, 0.12, -0.04)
  loose.castShadow = true
  scene.add(loose)

  // --- the relic, sitting on that shelf ------------------------------------
  // The locket: rectangle pendant on a chain, faded photograph inside. Drawn
  // small here; the memory overlay shows it large enough to read the faces.
  // A sprite always faces the camera, so it cannot spin. A double-sided plane can,
  // and edge-on it all but disappears - which is what a flat locket does.
  const relic = new THREE.Mesh(
    new THREE.PlaneGeometry(0.5, 0.62),
    new THREE.MeshStandardMaterial({
      map: plainTexture('locket_closed.png'),
      transparent: true,
      alphaTest: 0.3,
      side: THREE.DoubleSide,
      roughness: 0.35,
      metalness: 0.55,
      emissive: 0x2a1e08,
      emissiveIntensity: 0.6,
    })
  )
  relic.position.set(RELIC_POS.x, 1.09, RELIC_POS.z)
  relic.castShadow = true
  scene.add(relic)
  world.relic = relic
  world.relicBaseY = 1.09

  const relicLight = new THREE.PointLight(0xffd98a, 4.5, 6, 2)
  relicLight.position.set(RELIC_POS.x, 1.2, RELIC_POS.z)
  scene.add(relicLight)
  world.relicLight = relicLight

    return world
}
