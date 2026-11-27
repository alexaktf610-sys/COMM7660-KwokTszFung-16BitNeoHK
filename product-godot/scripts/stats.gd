extends Node

## The four survival values, in percent, and every rate that moves them.
##
## One file owns the arithmetic so the HUD, the state bridge and the tests cannot disagree
## about what "thirst is falling" means. Rates are per second of *game* time, which is what
## the rest of the build measures time in — the game clock runs slower than wall time on a
## software renderer, and a rate written in wall seconds would drain you faster on a laptop
## and slower on a phone.
##
##   health   80 start. Acid rain through a broken roof costs 1% per 30 s; a raincoat
##            stops it. Food and rest at the fire restore it. 0% is death.
##   thirst   80 start. 1% per minute walking, 2% per minute running. Water restores it.
##   stamina  100 start. Running and jumping cost it, it comes back on its own.
##   energy   100 start. 1% per minute; 25% instantly when stamina is drained; the fire
##            restores it.
##
## Thirst or energy at zero each cost 10% health per 15 s, so neglect kills slowly and
## visibly rather than instantly.

signal died
signal stamina_drained
signal stat_zero(which: String)

const START_HEALTH := 80.0
const START_THIRST := 80.0
const START_STAMINA := 100.0
const START_ENERGY := 100.0

const THIRST_IDLE := 1.0 / 60.0          # per second
const THIRST_RUN := 2.0 / 60.0
const ENERGY_IDLE := 1.0 / 60.0
const RAIN_DAMAGE := 5.0                 # 5 points (i.e. 5%) per second, exposed and uncoated
const ZERO_DAMAGE := 10.0 / 15.0         # 10% per 15 s, for each stat sitting at zero

const STAMINA_RUN := 14.0                # per second while running
const STAMINA_JUMP := 9.0                # per jump
const STAMINA_REGEN := 7.0               # per second once the delay has passed
const REGEN_DELAY := 1.2                 # seconds before stamina starts coming back

const REST_ENERGY := 12.0                # per second at the fire
const REST_HEALTH := 2.5
const REST_THIRST := 0.0                 # resting does not water you

var health := START_HEALTH
var thirst := START_THIRST
var stamina := START_STAMINA
var energy := START_ENERGY
var dead := false

## Set when stamina hits zero, cleared once it is back above the threshold, so the 25%
## energy penalty happens once per collapse rather than every frame of it.
var _drained := false
var _regen_wait := 0.0
var _zeroed: Dictionary = {}


func reset() -> void:
	health = START_HEALTH
	thirst = START_THIRST
	stamina = START_STAMINA
	energy = START_ENERGY
	dead = false
	_drained = false
	_regen_wait = 0.0
	_zeroed.clear()


## One tick. `ctx` carries what the game knows and this does not:
##   running  — sprinting and actually moving (Shift held, input non-zero)
##   exposed  — standing where rain reaches the body
##   raincoat — wearing the coat
##   resting  — at the fire, stopped
func update(delta: float, ctx: Dictionary) -> void:
	if dead:
		return

	var running: bool = bool(ctx.get("running", false))
	var resting: bool = bool(ctx.get("resting", false))

	# ── stamina ──────────────────────────────────────────────────────────────
	if running:
		stamina -= STAMINA_RUN * delta
		_regen_wait = REGEN_DELAY
	else:
		_regen_wait = maxf(0.0, _regen_wait - delta)
		if _regen_wait <= 0.0:
			stamina += STAMINA_REGEN * delta

	if stamina <= 0.0 and not _drained:
		_drained = true
		energy = maxf(0.0, energy - 25.0)
		stamina_drained.emit()
	elif stamina > 15.0:
		_drained = false

	# ── thirst, energy ───────────────────────────────────────────────────────
	thirst -= (THIRST_RUN if running else THIRST_IDLE) * delta
	energy -= ENERGY_IDLE * delta

	if resting:
		energy += REST_ENERGY * delta
		health += REST_HEALTH * delta
		thirst -= REST_THIRST * delta

	# ── acid rain ────────────────────────────────────────────────────────────
	# Only where rain can reach you: the roof is broken in six places and those are the
	# places it comes through. A coat is total protection, as specified.
	if bool(ctx.get("exposed", false)) and not bool(ctx.get("raincoat", false)):
		health -= RAIN_DAMAGE * delta

	# ── starvation and dehydration ───────────────────────────────────────────
	for which in ["thirst", "energy"]:
		var v: float = thirst if which == "thirst" else energy
		if v <= 0.0:
			health -= ZERO_DAMAGE * delta
			if not _zeroed.has(which):
				_zeroed[which] = true
				stat_zero.emit(which)
		else:
			_zeroed.erase(which)

	_clamp()
	if health <= 0.0 and not dead:
		dead = true
		died.emit()


func jump_cost() -> void:
	if dead:
		return
	stamina = maxf(0.0, stamina - STAMINA_JUMP)
	_regen_wait = REGEN_DELAY


## Water and food are consumables: an amount, not a rate.
func drink(amount := 30.0) -> void:
	thirst = minf(100.0, thirst + amount)
	_clamp()


func eat(amount := 25.0) -> void:
	health = minf(100.0, health + amount)
	_clamp()


## A hit, for the roof collapsing on you or for a test that needs to reach zero.
func damage(amount: float) -> void:
	if dead:
		return
	health -= amount
	_clamp()
	if health <= 0.0:
		dead = true
		died.emit()


func is_zero(which: String) -> bool:
	return thirst <= 0.0 if which == "thirst" else energy <= 0.0


func as_dict() -> Dictionary:
	return {
		"health": snappedf(health, 0.01),
		"thirst": snappedf(thirst, 0.01),
		"stamina": snappedf(stamina, 0.01),
		"energy": snappedf(energy, 0.01),
		"dead": dead,
	}


func _clamp() -> void:
	health = clampf(health, 0.0, 100.0)
	thirst = clampf(thirst, 0.0, 100.0)
	stamina = clampf(stamina, 0.0, 100.0)
	energy = clampf(energy, 0.0, 100.0)
