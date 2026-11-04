# Vision — 16-Bit Neo HK

The whole intended game, written down so the shipped slice can be judged against it rather than
mistaken for it.

**`v0.1` is three of these sixteen beats.** That is a scope decision, costed below, not an oversight.

---

## The arc

### Act I — The block

**1. Waking.** She wakes on a rooftop beside a fireplace. Broken furniture, metal planks, the sky
over a drowned city. No explanation of how she got there.

**2. The second floor.** A floor to explore at her own pace. Lootable: wood planks, wood sticks, metal
scraps, batteries, rope — anything that would survive a collapse and be worth carrying.

**3. Three wood sticks.** Not currency, not crafting materials. A quest item. Three of them, and the
game does not say why until she needs them.

**4. The ground floor.** Down again, to the cabinet. The locket. The photograph. The birthmark that
matches her mother's. *(This is what ships.)*

### Act II — The garden

**5. Out.** The block opens onto a garden of ruin — a broken fountain, bricks and stones, a bicycle,
a bin, traffic cones, street lamps, scraps everywhere. Some of it can be carried. Some of it can be
sold.

**6. The supply store.** Open. Lit. A shopkeeper who says very little. Scraps and metal become money;
money becomes a map and a torch. Two purchases, two consequences: the map tells her where to go, the
torch lets her get there.

**7. The map.** Opened, read, closed. A marker past the waterfall. The first time the game tells her
something instead of showing her.

**8. The wooden bridge.** Broken in the middle. She jumps. It breaks again near the far end. She
jumps again. The only place the game asks for timing rather than nerve.

### Act III — The cave

**9. The opening.** A gap between rocks, barely shoulder-width. She crouches and goes through.

**10. The fireplace.** Three wood sticks, spent. A fire, a place to rest, and a save point — the only
moment in the game where the scavenging has a purpose she can see.

**11. Rain.** She wakes to it. The fire is out. Shelter, indoors, now.

**12. The descent.** Down a muddy mountain in the wet, to a traffic road, to the base of a high-rise.

### Act IV — The flat

**13. The climb.** A lobby, stairs, ten floors. *(Black screen, narration.)*

**14. The flat.** Door open. Inside, a family photograph on the wall — the same family from the locket.
*"Who is that? Why does she look like my mother?"*

**15. Sleep.** The old sofa. The first rest that isn't a save point.

**16. The dream.** Her mother. Her, as a child. *"You will unlock our secret one day."*
*(Black screen, narration.)*

**End — to be continued.**

---

## What exists today

| Beat | State |
|---|---|
| 4 — the ground floor, the cabinet, the locket, the memory | **built** |
| the alley itself — the space beats 1–4 happen in | **built** |
| the gate: the memory opens the door | **built** — a beat that isn't in the list above, because the vision has her simply walk out |

**Three of sixteen.** Everything else is design.

---

## What the rest would cost

| Beat | New systems | Rough effort |
|---|---|---|
| 1 Rooftop | a second vertical space, a spawn outside the alley | 1 day |
| 2 Second floor | six item types, varied pickup geometry | 2 days |
| 3 Three wood sticks | counter quest, consumable items, a quest UI | 1 day |
| 5 Garden of ruin | a whole exterior area: fountain, props, collision | 3 days |
| 6 Supply store | **economy** — currency, pricing, buy/sell UI, NPC dialogue | 3 days |
| 7 Map | map UI, quest markers, a second screen | 1 day |
| 8 Bridge | **jump physics** with a fall and a respawn — the vault is a scripted arc, not a jump | 2 days |
| 9 Rock opening | crouch, a collider that only admits a crouched body | 1 day |
| 10 Fireplace | **crafting**, consumption, a save/restore system | 2 days |
| 11 Rain | weather state, a scripted extinguish | 1 day |
| 12 Descent | sloped terrain, a third area | 2 days |
| 13 High-rise, 10 floors | a fourth interior, a transition-and-narration system | 2 days |
| 14 The flat | interior, the photograph as a discovery | 2 days |
| 15 Sleep | a rest state | 0.5 day |
| 16 Dream | a cutscene system | 1 day |

**≈ 24 working days**, plus tests for each system. Four to six weeks for one person.

**Play time if built:** 15–25 minutes. The target was 5–10.

---

## The 5–10 minute cut

Four beats carry the arc. Two of them reuse what exists.

```
2nd floor   scavenge, find the three sticks           ~2 min
ground      the cabinet, the locket, the memory       ~2 min   ← built
garden      the store, the map, a reason to go on     ~2 min
flat        the photograph, the question              ~2 min
                                                     ─────
                                                      ~8 min
```

That is the shape `v0.2` should move towards if the pilot says the game is too short. Not sixteen
beats — four.

---

## Design notes

Three things in the vision that would need solving before they were built, recorded here so the
report can point at them.

### The shop has no consequence

Scraps become money, money becomes a map and a torch. But the vision never says what the torch
reveals. A shop where the purchase doesn't change what the character can do is a menu with a story
attached. **Give the torch one job** — it is what lets her see into the cave, and the cave is where
the fire is.

### Two black-screen narrations

The climb to the tenth floor, and the dream.

Narration over black is what games do when the budget has run out, and it reads that way. The dream
especially: *"you will unlock our secret one day"* is the line the entire story hangs on, and putting
it on a black screen spends it for nothing. Show her mother's hands. Show an object changing hands.
Show a room that no longer exists. Anything but text.

### The bridge needs platforming

The vault in `v0.1` is a half-second scripted arc with a fixed landing point. A gap you can fall into
needs real jump physics, a fail state, and a respawn — and a test for each. That is a day before any
of the art.

---

## What this means for Phase 2

The brief asks for a functioning prototype and one meaningful revision. It does not ask for the whole
game, and a submission that attempts sixteen beats and ships four of them half-working is worse than
one that ships three beats that work.

**So:** `v0.1` is the block, the locket and the gate. `v0.2` takes **one** further beat, chosen from
what the pilot actually shows — not from what the vision contains.

The report should say this plainly:

> A 5–10 minute slice of a larger design. The full arc — rooftop, garden, bridge, cave, the flat — was
> scoped, costed at roughly 24 working days, and deliberately not attempted inside a fifteen-day
> window. What shipped is the four beats that carry the story.

That is a stronger position than it sounds. Scope that was chosen is worth more than scope that ran
out.

---

*Source: the PM's own outline, written 4 November 2026. Beats preserved in the PM's order and
detail; costing and design notes added.*
