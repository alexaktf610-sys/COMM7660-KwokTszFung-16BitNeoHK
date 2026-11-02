// Tile indices into product/public/assets/urban.png (Kenney RPG Urban Pack, 27 cols, packed).
// Indices chosen by measuring per-tile colour variance, not by eye:
//   441 = flattest dark tile, mean 91,97,119   -> asphalt
//   109 = flattest warm tile, mean 195,184,157 -> paving
//    45 = red brick facade, 125 = brown brick, 169 = street lamp
// Recorded in media/asset-inventory.md.

export const TILE = 16

// A long north-south corridor rather than a room: the camera trails the player so the
// street recedes ahead of them, which is the 2D reading of a behind-the-back view.
export const COLS = 40
export const ROWS = 60

export const T = {
  STREET: 441, // asphalt at night
  PAVE: 109, // kerbside paving
  BRICK: 45, // red brick facade
  BRICK2: 125, // brown brick - the doorway recess
  LAMP: 169, // street lamp prop
}

export const PLAYER_START = { x: 19, y: 52 }
export const RELIC_TILE = { x: 26, y: 12 }

// The doorway at the north end: the landmark the street leads toward.
export const DOOR = { x: 18, y: 1, w: 4, h: 2 }

export function buildMap() {
  const ground = []
  const solid = new Set()
  const vaultable = new Set()
  const props = []
  const windows = []

  const key = (x, y) => `${x},${y}`

  const LEFT_BUILDING = 11 // cols 0..11 are facade
  const RIGHT_BUILDING = 28 // cols 28..39 are facade
  const PAVE = [12, 13, 26, 27]

  for (let y = 0; y < ROWS; y++) {
    const row = []
    for (let x = 0; x < COLS; x++) {
      let tile = T.STREET

      const inLeftBuilding = x <= LEFT_BUILDING
      const inRightBuilding = x >= RIGHT_BUILDING
      const isWall = y === 0 || y === ROWS - 1

      if (inLeftBuilding || inRightBuilding || isWall) {
        tile = T.BRICK
        solid.add(key(x, y))
      } else if (PAVE.includes(x)) {
        tile = T.PAVE
      }

      row.push(tile)
    }
    ground.push(row)
  }

  // The broken wall across the street. Blocks walking and can be vaulted, but the
  // pavements either side still let a player walk around it - it is a shortcut, not a gate.
  for (let x = 14; x <= 25; x++) {
    ground[46][x] = T.BRICK
    vaultable.add(key(x, 46))
    solid.add(key(x, 46))
  }

  // Lit windows, placed on the street-facing face of each block (col 11 and col 28) -
  // anywhere deeper is inside the wall and never visible.
  for (let y = 3; y < ROWS - 3; y += 4) {
    windows.push({ x: 11, y })
    windows.push({ x: 28, y: y + 2 })
  }

  // Lamp posts down both pavements, decorative only.
  for (let y = 8; y < ROWS - 4; y += 11) {
    props.push({ tile: T.LAMP, x: 8, y })
    props.push({ tile: T.LAMP, x: 31, y: y + 5 })
  }

  // Recess the doorway so the north wall reads as an opening, not a flat edge.
  for (let dx = 0; dx < DOOR.w; dx++) {
    ground[DOOR.y][DOOR.x + dx] = T.BRICK2
  }

  return { ground, solid, vaultable, props, windows }
}
