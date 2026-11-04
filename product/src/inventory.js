// ---------------------------------------------------------------------------
// The bag's contents.
//
// No UI here — the bag screen owns that. This is only the store, so the door can
// ask it whether she is carrying the locket rather than reading a flag somewhere
// in the scene. Two sources of truth is how a gate and a HUD end up disagreeing.
// ---------------------------------------------------------------------------

export function createInventory() {
  const items = new Map()

  return {
    /**
     * Put an item in the bag. Returns false if it is already there, so the
     * caller can tell a first pickup from a walk-past.
     */
    add(item) {
      if (items.has(item.id)) return false
      items.set(item.id, { qty: 1, ...item })
      return true
    },

    has(id) {
      return items.has(id)
    },

    get(id) {
      return items.get(id) || null
    },

    list() {
      return [...items.values()]
    },

    clear() {
      items.clear()
    },

    state() {
      return [...items.keys()]
    },
  }
}
