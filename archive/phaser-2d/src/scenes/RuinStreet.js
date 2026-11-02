import Phaser from 'phaser'
import { TILE, COLS, ROWS, T, buildMap, PLAYER_START, RELIC_TILE, DOOR } from '../data/map.js'

const SPEED = 92
const FACING_FRAME = { left: 0, down: 1, up: 2, right: 3 }
const STEP = { left: [-1, 0], right: [1, 0], up: [0, -1], down: [0, 1] }

export default class RuinStreet extends Phaser.Scene {
  constructor() {
    super('RuinStreet')
  }

  preload() {
    this.load.image('urban', 'assets/urban.png')
    this.load.spritesheet('player', 'assets/player.png', { frameWidth: TILE, frameHeight: TILE })
    this.load.image('relic', 'assets/relic.png')
  }

  create() {
    const { ground, solid, vaultable, props, windows } = buildMap()
    this.solid = solid
    this.vaultable = vaultable
    this.facing = 'down'
    this.vaulting = false

    // --- tilemap -------------------------------------------------------
    const map = this.make.tilemap({ tileWidth: TILE, tileHeight: TILE, width: COLS, height: ROWS })
    const tileset = map.addTilesetImage('urban', 'urban', TILE, TILE, 0, 0, 0)
    const layer = map.createBlankLayer('ground', tileset)

    for (let y = 0; y < ROWS; y++) {
      for (let x = 0; x < COLS; x++) {
        layer.putTileAt(ground[y][x], x, y)
      }
    }
    layer.setCollision([T.BRICK, T.BRICK2])

    // --- props (decorative) --------------------------------------------
    const propLayer = map.createBlankLayer('props', tileset)
    for (const p of props) propLayer.putTileAt(p.tile, p.x, p.y)

    // night wash: tint the tiles only, so the character and the relic stay bright
    layer.setTint(0x5a6480)
    propLayer.setTint(0x7e88a4)

    // Building massing: the brick tile is a corrugated stripe that never reads as a
    // facade, so the two blocks are covered with dark massing and given lit windows on
    // the street-facing face. Collision is unchanged - it still comes from the tiles.
    const wallW = 12 * TILE
    this.add.rectangle(wallW / 2, (ROWS * TILE) / 2, wallW, ROWS * TILE, 0x0b0e16, 0.92).setDepth(4)
    this.add
      .rectangle(COLS * TILE - wallW / 2, (ROWS * TILE) / 2, wallW, ROWS * TILE, 0x0b0e16, 0.92)
      .setDepth(4)

    windows.forEach((w, i) => {
      const lit = this.add
        .rectangle(w.x * TILE + TILE / 2, w.y * TILE + TILE / 2, 5, 8, 0xffcf7a, i % 3 === 0 ? 0.5 : 0.24)
        .setDepth(5)
      if (i % 5 === 0) {
        this.tweens.add({
          targets: lit,
          alpha: { from: lit.alpha, to: 0.05 },
          duration: 2200 + (i % 7) * 300,
          yoyo: true,
          repeat: -1,
          ease: 'Sine.easeInOut',
        })
      }
    })

    // --- player --------------------------------------------------------
    for (const dir of Object.keys(FACING_FRAME)) {
      this.anims.create({
        key: `walk-${dir}`,
        frames: [0, 1, 2].map((row) => ({ key: 'player', frame: row * 4 + FACING_FRAME[dir] })),
        frameRate: 8,
        repeat: -1,
      })
    }

    const px = PLAYER_START.x * TILE + TILE / 2
    const py = PLAYER_START.y * TILE + TILE / 2

    this.player = this.physics.add.sprite(px, py, 'player', FACING_FRAME.down)
    this.player.setSize(10, 12)
    this.player.setOffset(3, 4)
    this.player.setDepth(10)
    this.player.setCollideWorldBounds(true)

    this.physics.world.setBounds(0, 0, COLS * TILE, ROWS * TILE)
    this.physics.add.collider(this.player, layer)

    // --- relic ---------------------------------------------------------
    // The locket (design note, 30 Oct): a rectangle-shaped pendant on a chain holding a
    // faded photograph of a man, a woman and a child. The child's face is meant to read
    // as the protagonist's dead mother - they share a circular birthmark beside the left
    // eye. At 16 px the photograph is three tones and no faces; the reading lands in the
    // memory overlay (task 12), which shows the locket large.
    const rx = RELIC_TILE.x * TILE + TILE / 2
    const ry = RELIC_TILE.y * TILE + TILE / 2
    this.relic = this.add.sprite(rx, ry, 'relic').setDepth(9)

    // a soft warm halo so the relic reads as findable from across the street
    this.relicGlow = this.add
      .circle(rx, ry, 10, 0xffd98a, 0.22)
      .setDepth(8)
      .setBlendMode(Phaser.BlendModes.ADD)

    this.tweens.add({
      targets: this.relicGlow,
      alpha: { from: 0.34, to: 0.1 },
      scale: { from: 1.15, to: 0.85 },
      duration: 1100,
      yoyo: true,
      repeat: -1,
      ease: 'Sine.easeInOut',
    })

    this.tweens.add({
      targets: this.relic,
      scale: { from: 1, to: 1.3 },
      alpha: { from: 1, to: 0.72 },
      duration: 900,
      yoyo: true,
      repeat: -1,
      ease: 'Sine.easeInOut',
    })

    // --- doorway: the landmark at the north end ------------------------
    const doorW = DOOR.w * TILE
    const doorH = DOOR.h * TILE
    const doorX = DOOR.x * TILE + doorW / 2
    const doorY = DOOR.y * TILE + doorH / 2

    this.add.rectangle(doorX, doorY, doorW - 4, doorH - 4, 0x140f08).setDepth(6)
    const doorGlow = this.add
      .rectangle(doorX, doorY + doorH / 2 - 3, doorW - 8, 4, 0xffc46a, 0.85)
      .setDepth(7)
    this.tweens.add({
      targets: doorGlow,
      alpha: { from: 0.85, to: 0.4 },
      duration: 1600,
      yoyo: true,
      repeat: -1,
      ease: 'Sine.easeInOut',
    })

    // --- camera: trails the player, looking up the street --------------
    // The player sits below centre with the street receding ahead of them - the 2D
    // reading of a behind-the-back third-person view.
    const cam = this.cameras.main
    cam.setBounds(0, 0, COLS * TILE, ROWS * TILE)
    cam.setZoom(2)
    cam.startFollow(this.player, true, 0.12, 0.12)
    cam.setFollowOffset(0, 88)
    cam.setDeadzone(20, 16)
    cam.setRoundPixels(true)

    // --- input ---------------------------------------------------------
    this.cursors = this.input.keyboard.createCursorKeys()
    this.keys = this.input.keyboard.addKeys('W,A,S,D,SPACE')

    this.hint = this.add
      .text(cam.width / 2, cam.height - 26, 'SPACE  vault', {
        fontFamily: 'monospace',
        fontSize: '12px',
        color: '#e8dfc8',
        backgroundColor: '#000000aa',
        padding: { x: 6, y: 3 },
      })
      .setScrollFactor(0)
      .setOrigin(0.5)
      .setDepth(30)
      .setVisible(false)

    // --- test hook -----------------------------------------------------
    window.__neo = {
      ready: true,
      teleport: (x, y) => {
        const wx = x * TILE + TILE / 2
        const wy = y * TILE + TILE / 2
        this.player.body.reset(wx, wy)
        // snap the trailing camera so a teleported player is on screen immediately
        this.cameras.main.centerOn(wx, wy + 44)
      },
      state: () => ({
        x: this.player.x,
        y: this.player.y,
        facing: this.facing,
        vaulting: this.vaulting,
        relic: { x: this.relic.x, y: this.relic.y },
        adjacentToVault: this.vaultTileAhead() !== null,
        tiles: { cols: COLS, rows: ROWS },
      }),
    }
  }

  /** returns "x,y" of a vaultable tile directly ahead, or null */
  vaultTileAhead() {
    const [dx, dy] = STEP[this.facing]
    const tx = Math.floor(this.player.x / TILE) + dx
    const ty = Math.floor(this.player.y / TILE) + dy
    return this.vaultable.has(`${tx},${ty}`) ? `${tx},${ty}` : null
  }

  tryVault() {
    const ahead = this.vaultTileAhead()
    if (!ahead) return false

    const [tx, ty] = ahead.split(',').map(Number)
    const [dx, dy] = STEP[this.facing]
    const lx = tx + dx
    const ly = ty + dy

    // never vault into a solid tile
    if (this.solid.has(`${lx},${ly}`)) return false

    this.vaulting = true
    this.player.body.enable = false
    this.player.anims.stop()
    this.player.setFrame(FACING_FRAME[this.facing])

    const destX = lx * TILE + TILE / 2
    const destY = ly * TILE + TILE / 2

    this.tweens.add({
      targets: this.player,
      x: destX,
      y: destY,
      duration: 260,
      ease: 'Sine.easeInOut',
      onComplete: () => {
        this.player.body.enable = true
        this.player.body.reset(destX, destY)
        this.vaulting = false
      },
    })
    return true
  }

  update() {
    if (!this.player) return
    this.hint.setVisible(!this.vaulting && this.vaultTileAhead() !== null)

    if (this.vaulting) return

    const left = this.cursors.left.isDown || this.keys.A.isDown
    const right = this.cursors.right.isDown || this.keys.D.isDown
    const up = this.cursors.up.isDown || this.keys.W.isDown
    const down = this.cursors.down.isDown || this.keys.S.isDown

    let vx = 0
    let vy = 0

    if (left) { vx = -1; this.facing = 'left' }
    else if (right) { vx = 1; this.facing = 'right' }

    if (up) { vy = -1; if (!vx) this.facing = 'up' }
    else if (down) { vy = 1; if (!vx) this.facing = 'down' }

    if (vx || vy) {
      const len = Math.hypot(vx, vy)
      this.player.setVelocity((vx / len) * SPEED, (vy / len) * SPEED)
      this.player.anims.play(`walk-${this.facing}`, true)
    } else {
      this.player.setVelocity(0, 0)
      this.player.anims.stop()
      this.player.setFrame(FACING_FRAME[this.facing])
    }

    if (Phaser.Input.Keyboard.JustDown(this.keys.SPACE) || Phaser.Input.Keyboard.JustDown(this.cursors.space)) {
      this.tryVault()
    }
  }
}
