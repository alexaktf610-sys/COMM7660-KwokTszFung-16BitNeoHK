import * as THREE from 'three'
import { STREET_HALF, BARRIER_Z, Z_SOUTH } from './world.js'

const SPEED = 4.4
const RADIUS = 0.44
export const VAULT_TIME = 0.5
/** how far the player can be from the broken wall and still vault it */
const VAULT_REACH = 1.15
const VAULT_TRAVEL = 1.9

// verified by cropping the sheet at 10x: 0 left profile, 1 front, 2 back, 3 right profile
const COL = { left: 0, down: 1, up: 2, right: 3 }

function blocked(colliders, x, z) {
  for (const c of colliders) {
    if (x + RADIUS > c.minX && x - RADIUS < c.maxX && z + RADIUS > c.minZ && z - RADIUS < c.maxZ) {
      return true
    }
  }
  return false
}

export function createPlayer(scene, pixelTexture) {
  const tex = pixelTexture('player.png')
  tex.colorSpace = THREE.SRGBColorSpace
  // a 16px cell blown up to ~160px on screen: anything but nearest-neighbour
  // turns him into a smear. Set after creation and flagged, because a filter
  // changed on an already-uploaded texture is ignored.
  tex.magFilter = THREE.NearestFilter
  tex.minFilter = THREE.NearestFilter
  tex.generateMipmaps = false
  tex.needsUpdate = true
  tex.repeat.set(1 / 4, 1 / 3)
  tex.offset.set(COL.up / 4, 2 / 3) // starts with his back to the camera

  const sprite = new THREE.Sprite(
    // toneMapped stays on: with it off the sprite skipped the output colour-space
    // conversion and rendered ~2.5x too bright, washing the jacket and trousers.
    new THREE.SpriteMaterial({ map: tex, transparent: true, alphaTest: 0.5, color: 0x9a9a9a })
  )
  sprite.scale.set(1.6, 2.13, 1)  // 48x64 cell, aspect 0.75
  scene.add(sprite)

  // fake contact shadow
  const blob = new THREE.Mesh(
    new THREE.CircleGeometry(0.58, 16),
    new THREE.MeshBasicMaterial({ color: 0x000000, transparent: true, opacity: 0.45 })
  )
  blob.rotation.x = -Math.PI / 2
  scene.add(blob)

  const player = {
    x: 0,
    z: Z_SOUTH,
    facing: 'up',
    vaulting: false,
    bobT: 0,

    _vault: null,

    setFrame(name) {
      tex.offset.x = COL[name] / 4
    },

    /** true when the player is close enough to the broken wall to vault it */
    nearBarrier() {
      return !this.vaulting && Math.abs(this.z - BARRIER_Z) <= VAULT_REACH
    },

    tryVault() {
      if (!this.nearBarrier()) return false

      const south = this.z > BARRIER_Z
      const dir = this.facing === 'up' ? -1 : this.facing === 'down' ? 1 : 0
      if (!dir) return false
      if (south && dir === 1) return false // walking away from it
      if (!south && dir === -1) return false

      const from = this.z
      const to = BARRIER_Z + dir * VAULT_TRAVEL
      this._vault = { from, to, t: 0 }
      this.vaulting = true
      this.setFrame(south ? 'up' : 'down')
      return true
    },

    update(dt, keys, world) {
      this.bobT += dt

      // --- vault in progress: follow the arc, ignore collision --------------
      if (this._vault) {
        this._vault.t += dt / VAULT_TIME
        const t = Math.min(this._vault.t, 1)
        this.z = this._vault.from + (this._vault.to - this._vault.from) * t
        const lift = Math.sin(t * Math.PI) * 0.55
        if (t >= 1) {
          this._vault = null
          this.vaulting = false
        }
        sprite.position.set(this.x, 1.065 + lift, this.z)
        blob.position.set(this.x, 0.012, this.z)
        return
      }

      let dx = 0
      let dz = 0
      if (keys['ArrowLeft'] || keys['KeyA']) dx -= 1
      if (keys['ArrowRight'] || keys['KeyD']) dx += 1
      if (keys['ArrowUp'] || keys['KeyW']) dz -= 1
      if (keys['ArrowDown'] || keys['KeyS']) dz += 1

      if (dx || dz) {
        const len = Math.hypot(dx, dz)
        if (dx < 0) this.facing = 'left'
        else if (dx > 0) this.facing = 'right'
        else if (dz < 0) this.facing = 'up'
        else this.facing = 'down'
        this.setFrame(this.facing)

        const nx = this.x + (dx / len) * SPEED * dt
        const nz = this.z + (dz / len) * SPEED * dt

        // the broken wall is solid except while vaulting, so it joins the collider list
        const cols = world.colliders.concat([world.barrierBox])

        // resolve each axis separately so sliding along a wall works
        if (!blocked(cols, nx, this.z)) this.x = nx
        if (!blocked(cols, this.x, nz)) this.z = nz
      }

      // soft bob while walking, so a billboard does not look glued to the floor
      const moving = dx || dz
      const bob = moving ? Math.sin(this.bobT * 11) * 0.045 : 0

      sprite.position.set(this.x, 1.065 + bob, this.z)
      blob.position.set(this.x, 0.012, this.z)
    },
  }

  return player
}
