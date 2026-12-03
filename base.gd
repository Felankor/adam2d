class_name Base
extends Node2D

signal destroyed
signal damaged(amount: float)
signal critical(amount: float)
signal blocked
signal shield_broken
signal card_proc(id: String)        # a rule card just did something (Immortal Keep, Shatter): the game shows a note
signal poisoned
signal burning(dps: float)
signal status(text: String, kind: String)

const TIER_NAMES := ["Hoverin Village", "High Town", "Flyin City", "Fortress of the Wind", "Capital", "Battlestation", "Juggernaut", "Dreadnaught", "Galactus", "Eye of End"]
# The castle grows with its level, nothing is bought: the 1st level-up gives +3 max health, the 2nd +6, the 3rd +9
# and so on (multiples of HP_STEP), every level adds +0.3 armor, and every 10 levels the castle takes the look of the
# next stage (TIER_NAMES). Health: 32 at level 1, 167 at level 10, 602 at level 20, about 3700 at level 50.
const BASE_HP := 32.0
const HP_STEP := 3.0
const ARMOR_PER_LEVEL := 0.3
const LEVELS_PER_TIER := 10
const TIER_COLORS := [
	Color(0.55, 0.40, 0.25),
	Color(0.65, 0.50, 0.30),
	Color(0.60, 0.60, 0.65),
	Color(0.45, 0.50, 0.60),
	Color(0.85, 0.70, 0.25),
	Color(0.45, 0.50, 0.60),
	Color(0.50, 0.35, 0.35),
	Color(0.35, 0.48, 0.50),
	Color(0.45, 0.20, 0.60),
	Color(0.55, 0.58, 0.62),
]
const MAX_AUTO := 12
# Auto-weapon slots on the island: each castle tier has a fixed number of them.
const AUTO_SLOTS := [2, 3, 4, 6, 8, 9, 10, 11, 12, 12]
# Gunner platforms hover around the castle (one per auto-weapon). Each picks its target in its own way;
# most of them simply shoot whatever is nearest to THEM.
const PLATFORM_MODES := ["near", "near", "threat", "near", "weak", "near", "strong", "near", "far", "near", "random", "near"]
const MODE_COLORS := {"near": Color(1.0, 0.95, 0.7), "threat": Color(1.0, 0.3, 0.25), "weak": Color(0.4, 1.0, 0.45),
	"strong": Color(1.0, 0.6, 0.2), "far": Color(0.4, 0.7, 1.0), "random": Color(0.8, 0.5, 1.0)}
const PLATFORM_TURN := 11.0            # radians per second the turret can turn
const ISLAND_F := [0.68, 0.76, 0.85, 0.93, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0]
const RANGE_STEP := 40.0
const MAX_RANGE := 1000.0
const BARRIER_DURATION := 3.0
const BARRIER_COOLDOWN := 10.0
const SHIELD_BASE := 0.25          # Energy Shield capacity: 25% of max health, +1% per Energy Shield point
const SHIELD_DELAY := 4.0          # seconds without damage before it recharges
const SHIELD_RECHARGE := 0.2       # then it refills 20% of its capacity per second
const BOOST_DURATION := 8.0        # Overcharge skill: +30% weapon damage for 5 s
const BOOST_COOLDOWN := 15.0
const BOOST_MULT := 1.3
const REPAIR_COOLDOWN := 1.0       # Repair skill: costs gold, heals 50% of max health
const REPAIR_HEAL := 0.5
const DASH_COOLDOWN := 6.0         # Scout skill: a burst of speed, no damage taken while it lasts
const DASH_TIME := 0.24
const DASH_SPEED := 1500.0
const PUSH_COOLDOWN := 12.0        # Bulwark skill: a shockwave that throws mobs back
const PUSH_RADIUS := 430.0
const PUSH_FORCE := 800.0

var tier: int = 0
var max_hp: float = 20.0
var hp: float = 20.0
var hp_bonus: int = 0
var xp_level: int = 1               # castle level (XP): every new level gives one buff to choose
var can_fire: bool = true            # false in the safe hub
var xp: int = 0                     # XP towards the next level
var free_points: int = 0            # old unspent stat points (only used while loading an old save)
var picks: int = 0                  # level-up buff choices waiting (one per level)
var cls: String = "standard"        # castle class (see CastleClass)
var ctype: String = ""              # castle type chosen at the start of a new game (see CastleType); "" = old save / hub
var _tower_cd: float = 0.0
var _tower_flash: float = 0.0
var _bolts: Array = []              # lightning on screen: [from (world), to (world), time left]
var _tw_ramp: float = 0.0           # Charge-Up: extra tower fire rate right now
const CHARGE_MAX := 100.0
var charge: float = 0.0             # Electrocharge (Shield Castle): filled by tower bolts, shield hits and Super Shock; spent by Storm Field, drained by Overload Pulse
var ss_cd: float = 0.0              # Super Shock cooldown left
var storm_cd: float = 0.0           # Storm Field (aimed skill) cooldown left
var storm_cd_max: float = 12.0
var _rep_t: float = 6.0            # Repair Drone timer
var swarm_time: float = 0.0         # Swarm Strike (ultimate): seconds left
var _dr_ang: Array[float] = []
var _dr_aim: Array[float] = []
var _dr_cd: Array[float] = []
var _dr_n: Array[int] = []
var _dr_flash: Array[float] = []
# Drone Castle hangar: every HANGAR_CYCLE s the first drone lands on the pad on the island and patches the castle
# while it sits there (HANGAR_HEAL of max health over HANGAR_DOCK s), then rejoins the flock.
const HANGAR_CYCLE := 12.0
const HANGAR_DOCK := 2.4
const HANGAR_HEAL := 0.02
const HANGAR_SQ := 0.82                 # the ground is drawn squashed like the tilted camera
var _hg_t: float = 5.0                  # time to the next visit
var _hg_dock: float = 0.0               # time the drone still has to sit on the pad
var _hg_k: float = 0.0                  # 0 in the flock .. 1 on the pad (the flight to and from it)
var _hg_spark: float = 0.0
var dash_time: float = 0.0
var _dash_dir: Vector2 = Vector2.RIGHT
var push_fx: float = 0.0            # 1 -> 0 while the Mob Push ring expands
var stat_pts: Dictionary = {}       # points spent per stat id; each point = +1% over the default
var cards: Dictionary = {}          # level-up cards held: card id -> stacks (see Cards)
var relics: Array = []              # relic ids held (dropped by Rogue Castles, see Relics)
var card_log: Array = []            # every pick in order: [card id, castle level, rarity]
var heat: float = 0.0               # Hot Barrels: 0..1
var streak_n: int = 0              # Kill Streak: kills in the current streak
var streak_t: float = 0.0
var pop: int = 0                    # refugees living in the castle (Refugee Fortress build)
var warden_time: float = 0.0
var fort_time: float = 0.0        # Fortress Mode (ultimate): seconds left
var _react_n: int = 0
var _react_t: float = 0.0
var _still_t: float = 0.0
var phantom_time: float = 0.0     # Phantom Storm (ultimate): seconds left
var _ph_acc: float = 0.0
var _slip_t: float = 0.0
var rain_time: float = 0.0         # Rain of Fire (ultimate): seconds left
var _rain_acc: float = 0.0
var _rain_n: int = 0
var aegis_time: float = 0.0         # Sanctuary (ultimate): seconds of invulnerability left
var _thorn_cd: float = 0.0

var max_energy: float = 100.0
var energy: float = 100.0
var energy_regen: float = 20.0

# 0 Machinegun, 1 Cannon, 2 Rocket Launcher, 3 Laser Gun (see Weapons)
var weapon_tier: int = 0
var damage_mult: float = 1.0

const AUTO_INTERVAL_MIN := 0.9       # each auto-weapon fires at most about once per 0.9 s
const AUTO_RATE_CAP := 2.0
var auto_cannons: int = 0          # number of auto-weapons (built by Gunner allies)
var auto_interval: float = 1.5
var auto_range: float = 450.0
var laser: bool = false            # laser SIGHT (aim line), not the Laser Gun

# Balance test switches: with MANA_ON false every shot is free (limited only by fire rate); with HELPERS_ON false refugees do not appear and cannot be hired.
const MANA_ON := false
const HELPERS_ON := false

var gunners: int = 0
var scientists: int = 0
var engineers: int = 0
var mechanics: int = 0
var mana_helpers: int = 0          # refugees that became Mana Keepers (+1% max mana each)

# Active skills: 4 slots, triggered with the skill keybinds (V, B, N, M by default).
var skill_slots: Array[String] = ["", "overcharge", "repair", ""]     # slot 1 (Barrier) is removed for now
var skill_cd: Array[float] = [0.0, 0.0, 0.0, 0.0]
var skill_cd_max: Array[float] = [BARRIER_COOLDOWN, BOOST_COOLDOWN, REPAIR_COOLDOWN, 1.0]
var barrier_time: float = 0.0       # the Barrier skill is switched off for now (kept so it can come back)
var shield: float = -1.0            # Energy Shield; -1 = fill up on the first frame
var _shield_idle: float = 0.0
var _sh_hit: float = 0.0           # 1 -> 0 after the shield absorbs a hit (ripple + flash)
var _sh_hit_ang: float = 0.0
var _sh_break: float = 0.0         # 1 -> 0 after the shield breaks (shatter ring)
var boost_time: float = 0.0
var move_speed: float = 280.0
var move_mult: float = 1.0          # Thrusters perk: +5% per reward pick
var attack_speed: float = 1.0       # Attack speed perk: +5% per pick (manual and auto weapons)
var poison_time: float = 0.0        # seconds of poison left
var poison_dps: float = 0.0
var _poison_acc: float = 0.0
var burn_time: float = 0.0          # seconds of burning left (Hell Lord fire and arrows)
var burn_dps: float = 0.0
var _burn_acc: float = 0.0
var stun_time: float = 0.0          # stunned: cannot move or shoot
var freeze_time: float = 0.0        # frozen solid: cannot move
var shock_time: float = 0.0         # shocked: takes 25% more damage
var _st_max: Dictionary = {}        # the longest each status has run (the HUD icons use it for their bars)
var slow_time: float = 0.0          # seconds the castle is slowed (Mud Colossus mud)
var slow_factor: float = 1.0
var _vel: Vector2 = Vector2.ZERO

var aim_angle: float = 0.0
var _fire_cd: float = 0.0
var _plat_ang: Array[float] = []        # where each platform hovers (degrees, eased)
var _plat_aim: Array[float] = []        # the direction each turret points
var _plat_cd: Array[float] = []
var _plat_flash: Array[float] = []
var _plat_recoil: Array[float] = []
var _plat_in: Array[float] = []         # 0..1 appear animation
var _plat_target: Array = []
var _plat_look: Array[float] = []       # time until the platform looks for a new target
var _heal_acc: float = 0.0
var _anim: float = 0.0
var _hurt: float = 0.0
var _muzzle: float = 0.0
const HOLD_CHARGE_MAX := 1.5        # hold the right mouse button this long for a full charge
const CHARGE_MIN := 0.3             # released earlier than this: nothing is fired
var charge_t: float = 0.0
var _gat_spin: float = 0.0          # Gatling barrel turn (cycles)
var _gat_rate: float = 0.0
var _pix: PixelCastle = null
const MAX_SHOTS := 400
var _zap_cd: float = 0.0
var _lvlfx: float = 0.0             # level-up effect timer
const LEVELUP_FX := 1.4

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST      # the baked turret is pixel art
	if PixelCastle.ENABLED:
		z_index = 1                 # the pixel castle (z -1) lands on the normal layer; barrel and barrier draw above it
		_pix = PixelCastle.new()
		add_child(_pix)

# ---------- castle type: start loadout, gun or tower, drones ----------

func start_as(id: String) -> void:
	if not CastleType.valid(id):
		return
	ctype = id
	var d := CastleType.info(id)
	auto_cannons = int(d["turrets"])
	var starter := str(d["starter"])
	var sd := Cards.info(starter)
	var pts := 0
	if str(sd["kind"]) == "stat":
		pts = int((Buffs.PTS[str(sd["stat"])] as Array)[1])
	grant_card(starter, pts, 1)
	shield = -1.0

func has_gun() -> bool:
	return CastleType.has_gun(ctype)

func has_tower() -> bool:
	return CastleType.has_tower(ctype)

func drone_count() -> int:
	return stacks("dronebay") if ctype == "drone" else 0

func tower_targets() -> int:
	return 1 + Cards.COIL_N * stacks("coil")

# How far the Energy Tower strikes: 560, plus the steps of the range line (Extended / Long / Far Coil).
func tower_range() -> float:
	var k := 1.0
	for id in Cards.REACH_STEPS.keys():
		k += float(Cards.REACH_STEPS[id]) * float(stacks(str(id)))
	return Cards.TOWER_RANGE * k

func body_radius() -> float:
	return (42.0 + tier * 5.0) * CastleArt.SCALE

# What mobs and their shots have to reach to hurt the castle: 30% wider than the island looks, so a mob that stops at the edge of the castle already counts.
const HURT_K := 1.3
func hurt_radius() -> float:
	return hit_radius() * HURT_K

# Radius of the whole floating base (the size of every effect around the castle).
func hit_radius() -> float:
	if tier < CastleArt.TIERS:
		return 94.0 * float(ISLAND_F[tier]) * body_radius() / 48.0 * 0.92
	return body_radius()

# The castle stage (look, size, turret slots) for a level: stage 1 up to level 9, the next one every 10 levels.
static func tier_of_level(lv: int) -> int:
	return clampi(floori(float(lv) / float(LEVELS_PER_TIER)), 0, TIER_NAMES.size() - 1)

# Base max health for the current level, before cards, relics and the class.
func level_hp() -> float:
	var n := float(maxi(xp_level - 1, 0))                      # level-ups taken so far
	return BASE_HP + HP_STEP * n * (n + 1.0) * 0.5            # +3, then +6, then +9 ...

# The look follows the level.
func sync_tier() -> void:
	var t := tier_of_level(xp_level)
	if t != tier:
		tier = t
		queue_redraw()

# XP needed to go from this level to the next one.
static func xp_needed(lv: int) -> int:
	return 60 + 30 * lv + 4 * lv * lv

# Adds XP; returns how many levels were gained.
func add_xp(amount: int) -> int:
	xp += amount
	var gained := 0
	while xp >= xp_needed(xp_level):
		xp -= xp_needed(xp_level)
		xp_level += 1
		picks += 1
		gained += 1
	if gained > 0:
		var old_max := max_hp
		sync_tier()
		max_hp = hp_total()
		hp = minf(hp + maxf(max_hp - old_max, 0.0), max_hp)       # the extra health a level gives arrives filled
	return gained

# Attack speed with the relics.
# Attack speed never goes above 200% (ATK_CAP): neither stat cards, relics, constructions nor heat can push it further.
const ATK_CAP := 2.0

func atk_base() -> float:
	return attack_speed * Relics.mult(relics, "atk") * cm("atk")

func atk_capped() -> bool:
	return atk_base() >= ATK_CAP - 0.001

func atk_total() -> float:
	return minf(atk_base() * (1.0 + Cards.HEAT_PCT * float(stacks("hotbarrels")) * heat), ATK_CAP)

# Constructions (see constructs.gd) bought in the Dockyard: their modifiers are added up once, here.
var constructs: Array = []
var construct_fx: float = 0.0               # 1 -> 0 right after buying one: a short glow on the new part
var _cm: Dictionary = {}

func cm(stat: String) -> float:
	return float(_cm.get(stat, 1.0))

func cm_armor() -> float:
	return float(_cm.get("armor_add", 0.0))

func add_construct(id: String) -> void:
	if Constructs.valid(id) and not constructs.has(id):
		constructs.append(id)
		rebuild_cm()

func rebuild_cm() -> void:
	_cm = Constructs.totals(constructs)
	max_hp = hp_total()
	hp = minf(hp, max_hp)

# Max health including the Max health stat points (+1% per point).
func hp_total() -> float:
	return (level_hp() + float(hp_bonus)) * pow(1.01, float(int(stat_pts.get("health", 0)))) * CastleClass.hp(cls) * Relics.mult(relics, "hp") * cm("hp")

# Spends one stat point (each point = +1% over the default value).
func spend_point(id: String) -> bool:
	if free_points <= 0:
		return false
	if id == "autorate" and auto_rate_maxed():
		return false
	match id:
		"damage":
			damage_mult *= 1.01          # every point is +1% of the CURRENT value (compounding)
		"attack":
			attack_speed *= 1.01
		"regen":
			energy_regen *= 1.01         # default 20 per second
		"energy":
			max_energy *= 1.01           # default 100
		"health":
			var old := max_hp
			stat_pts["health"] = int(stat_pts.get("health", 0)) + 1
			max_hp = hp_total()
			hp += max_hp - old
			free_points -= 1
			return true
		"speed":
			move_mult *= 1.01
		"autorate", "armor":
			pass
		"eshield":
			var old_cap := shield_cap()
			stat_pts["eshield"] = int(stat_pts.get("eshield", 0)) + 1
			shield += shield_cap() - old_cap
			free_points -= 1
			return true
		_:
			return false
	stat_pts[id] = int(stat_pts.get(id, 0)) + 1
	free_points -= 1
	return true

# Energy Shield capacity. Compounds like every other stat: +1% per point.
func shield_cap() -> float:
	if not shield_on():
		return 0.0
	return max_hp * SHIELD_BASE * pow(1.01, float(int(stat_pts.get("eshield", 0)))) * (1.0 + Cards.SHELL_PCT * float(stacks("shell"))) * Relics.mult(relics, "shield") * cm("shield")

func shield_delay() -> float:
	return maxf(SHIELD_DELAY - Cards.WIND_DELAY * float(stacks("wind")), Cards.WIND_MIN) if stacks("wind") > 0 else SHIELD_DELAY

func shield_rate() -> float:
	return SHIELD_RECHARGE * (1.0 + Cards.WIND_RATE * float(stacks("wind"))) * Relics.mult(relics, "recharge") * cm("recharge")

func stacks(id: String) -> int:
	return int(cards.get(id, 0))

# How many cards of each tag the castle holds: {tag: count}.
func tag_counts() -> Dictionary:
	return Cards.tag_counts(cards)

# A new wave starts (room for once-per-wave card effects).
func new_wave() -> void:
	pass

# A level-up card: stat cards add stat points, rule cards just count (their effects read `cards`).
func grant_card(id: String, pts: int, rar: int) -> void:
	if not Cards.valid(id):
		return
	var old_cap := shield_cap()
	var d := Cards.info(id)
	if str(d["kind"]) == "stat":
		grant_buff(str(d["stat"]), pts)
	cards[id] = int(cards.get(id, 0)) + 1
	if id == "gates":
		add_refugees(Cards.GATES_N)
	if (Cards.DATA[id] as Dictionary).has("ult"):
		skill_slots[3] = id                            # the ultimate has its own (4th) slot
		skill_cd_max[3] = Cards.ult_cd(id)
		skill_cd[3] = 0.0
	card_log.append([id, xp_level, rar])
	if card_log.size() > 400:
		card_log.pop_front()
	if shield >= 0.0 and shield_cap() > old_cap:
		shield += shield_cap() - old_cap              # a bigger shield comes in full
	queue_redraw()

# Takes one pick of a card back (the Dockyard sells cards): stat points leave again, rule cards count down.
# `rar` is the rarity the card was picked at. Returns false when the castle does not hold it.
func revoke_card(id: String, rar: int) -> bool:
	if not Cards.valid(id) or int(cards.get(id, 0)) <= 0:
		return false
	var d := Cards.info(id)
	if str(d["kind"]) == "stat":
		var stat := str(d["stat"])
		var pts := int((Buffs.PTS[stat] as Array)[clampi(rar, 0, (Buffs.PTS[stat] as Array).size() - 1)])
		for i in pts:
			if int(stat_pts.get(stat, 0)) <= 0:
				break
			stat_pts[stat] = int(stat_pts[stat]) - 1
			match stat:
				"damage":
					damage_mult /= 1.01
				"attack":
					attack_speed /= 1.01
				"regen":
					energy_regen /= 1.01
				"energy":
					max_energy /= 1.01
					energy = minf(energy, max_energy)
				"speed":
					move_mult /= 1.01
	cards[id] = int(cards[id]) - 1
	if int(cards[id]) <= 0:
		cards.erase(id)
		if (Cards.DATA[id] as Dictionary).has("ult") and skill_slots[3] == id:
			skill_slots[3] = ""
			skill_cd[3] = 0.0
			skill_cd_max[3] = 1.0
	if id == "gates":
		pop = maxi(pop - Cards.GATES_N, 0)
	for i in range(card_log.size() - 1, -1, -1):
		var e: Array = card_log[i]
		if str(e[0]) == id and int(e[2]) == rar:
			card_log.remove_at(i)
			break
	max_hp = hp_total()
	hp = minf(hp, max_hp)
	if shield > shield_cap():
		shield = shield_cap()
	queue_redraw()
	return true

# The Energy Shield is a build now: it exists once you hold at least one Shield point (a level-up card).
func shield_on() -> bool:
	return int(stat_pts.get("eshield", 0)) > 0

# A level-up buff: `pts` stat points on one stat (each point is +1% over the current value), without spending free points.
func grant_buff(id: String, pts: int) -> void:
	var keep := free_points
	free_points = pts
	for i in pts:
		if not spend_point(id):
			break
	free_points = keep
	queue_redraw()

# Changes the castle class: health, armor, speed and the class skill (slot 1) follow.
func set_class(id: String) -> void:
	if not CastleClass.valid(id) or id == cls:
		return
	var frac := hp / maxf(max_hp, 1.0)
	cls = id
	max_hp = hp_total()
	hp = clampf(frac * max_hp, 1.0, max_hp)
	shield = -1.0
	dash_time = 0.0
	_apply_class_skill()
	queue_redraw()

func _apply_class_skill() -> void:
	var sk := CastleClass.skill(cls)
	skill_slots[0] = sk
	skill_cd[0] = 0.0
	skill_cd_max[0] = DASH_COOLDOWN if sk == "dash" else (PUSH_COOLDOWN if sk == "push" else 1.0)

# Takes back EVERY spent stat point (for wrong clicks) and returns how many were refunded.
func reset_stat_points() -> int:
	var total := 0
	for id in stat_pts.keys():
		total += int(stat_pts[id])
	var ncards := card_log.size()
	if total <= 0 and ncards <= 0:
		return 0
	damage_mult /= pow(1.01, float(int(stat_pts.get("damage", 0))))
	attack_speed /= pow(1.01, float(int(stat_pts.get("attack", 0))))
	energy_regen /= pow(1.01, float(int(stat_pts.get("regen", 0))))
	max_energy /= pow(1.01, float(int(stat_pts.get("energy", 0))))
	move_mult /= pow(1.01, float(int(stat_pts.get("speed", 0))))
	energy = minf(energy, max_energy)
	stat_pts.clear()
	pop = maxi(pop - Cards.GATES_N * stacks("gates"), 0)       # the refugees from Open Gates leave with their cards
	cards.clear()
	card_log.clear()
	aegis_time = 0.0
	rain_time = 0.0
	phantom_time = 0.0
	fort_time = 0.0
	warden_time = 0.0
	_react_n = 0
	heat = 0.0
	streak_n = 0
	skill_slots[3] = ""
	skill_cd[3] = 0.0
	skill_cd_max[3] = 1.0
	max_hp = hp_total()
	hp = minf(hp, max_hp)
	var back := ncards if ncards > 0 else ceili(float(total) / 5.0)
	picks += back                                    # every card picked comes back as a pick
	queue_redraw()
	return back

# True once the Auto fire rate stat has reached its cap (no more points can go into it).
func auto_rate_maxed() -> bool:
	return pow(1.01, float(int(stat_pts.get("autorate", 0)))) >= AUTO_RATE_CAP - 0.0001

func auto_rate_factor() -> float:
	return minf(pow(1.01, float(int(stat_pts.get("autorate", 0)))), AUTO_RATE_CAP)      # capped so auto fire cannot snowball

# Golden rings, sparkles and a glow around the castle when the player gains a level.
func play_level_up() -> void:
	_lvlfx = LEVELUP_FX

# While the Barrier is up, any ordinary mob that touches it is destroyed (bosses and Rogue
# Castles are too big and are only blocked). It counts as a kill, so it gives gold and XP.
func _barrier_zap(delta: float) -> void:
	_zap_cd = maxf(_zap_cd - delta, 0.0)
	var reach_r := hit_radius() * 1.3
	var killed := 0
	for e in Field.near(position, reach_r):
		if e.is_ally or e.dead or e.kind == "boss" or e.kind == "minicastle":
			continue
		if position.distance_to(e.position) <= reach_r + e.radius * 0.4:
			e.barrier_kill()
			killed += 1
	if killed > 0 and _zap_cd <= 0.0:
		_zap_cd = 0.08
		Sfx.play("kill", -6.0)

func heal(amount: float) -> void:
	hp = minf(hp + amount, max_hp)

# Castle armor: 0.3 per level plus 0.5 per Armor stat point.
func armor_points() -> float:
	var a := ARMOR_PER_LEVEL * float(maxi(xp_level - 1, 0)) + 0.5 * float(int(stat_pts.get("armor", 0))) + CastleClass.armor(cls) + Relics.armor_bonus(relics) + cm_armor()
	if stacks("laststand") > 0 and hp < max_hp * Cards.LAST_STAND_HP:
		a += Cards.LAST_STAND_ARMOR * float(stacks("laststand"))
	if stacks("overflow") > 0 and shield >= shield_cap() * Cards.OVERFLOW_FILL and shield_cap() > 0.0:
		a += Cards.OVERFLOW_ARMOR * float(stacks("overflow"))
	a += float(mini(_react_n, Cards.REACT_MAX * stacks("reactive"))) * (1.0 if stacks("reactive") > 0 else 0.0)
	a += Cards.BULWARK_ARMOR * float(stacks("bulwark"))
	if fort_time > 0.0:
		a += Cards.FORT_ARMOR
	if charge >= CHARGE_MAX * 0.5:
		a += 4.0 * float(stacks("grounded"))
	return maxf(a, 0.0)

# pen = armor penetration of the attacker. Poison ignores armor.
func take_damage(amount: float, pen: float = 0.0) -> void:
	if hp <= 0.0 or dash_time > 0.0 or aegis_time > 0.0:
		return
	if (stacks("afterimage") > 0 or stacks("quicksilver") > 0) and is_moving() and randf() < minf(Cards.AFTER_PCT * float(stacks("afterimage")) + Cards.QS_DODGE * float(stacks("quicksilver")), Cards.AFTER_MAX):
		card_proc.emit("dodge")
		return
	if shock_time > 0.0:
		amount *= 1.25
	var dealt := amount
	var absorbed := 0.0
	if not Weapons.is_true(pen):
		# armor first, then the Energy Shield; Void Gun hits (true damage) skip both
		dealt = amount * Weapons.armor_mult(armor_points(), pen) * Relics.taken(relics, shield > 0.0) * cm("taken") * (Cards.PHANTOM_TAKEN if phantom_time > 0.0 else 1.0) * (Cards.FORT_TAKEN if fort_time > 0.0 else 1.0) * (pow(Cards.STILL_TAKEN, float(stacks("fortify"))) if _still_t >= Cards.STILL_TIME else 1.0)
		if stacks("reactive") > 0:
			_react_n = mini(_react_n + 1, Cards.REACT_MAX * stacks("reactive"))
			_react_t = Cards.REACT_TIME
		_thorns(dealt)
		_shield_idle = 0.0
		if shield > 0.0:
			absorbed = minf(shield, dealt)
			shield -= absorbed
			dealt -= absorbed
			add_charge(3.0)
			_sh_hit = 1.0
			_sh_hit_ang = randf() * TAU
			if shield <= 0.0:
				shield = 0.0
				_sh_break = 1.0
				_shatter()
				shield_broken.emit()
	if dealt <= 0.0:
		if absorbed > 0.0:
			blocked.emit()
		return
	var was_crit := max_hp > 0.0 and dealt >= 0.25 * max_hp      # a single hit over 25% of max health
	hp = maxf(hp - dealt, 0.0)
	_hurt = 0.25
	damaged.emit(dealt)
	if was_crit and pop > 0:
		pop = maxi(pop - Cards.POP_LOSS_CRIT, 0)
		card_proc.emit("pop_lost")
	if was_crit:
		critical.emit(dealt)
	if hp <= 0.0:
		set_process(false)
		destroyed.emit()

# Thorns: mobs close to the castle take a share of the damage it takes.
func _thorns(d: float) -> void:
	var n := stacks("thorns") + (Cards.FORT_THORNS if fort_time > 0.0 else 0)
	if n <= 0 or _thorn_cd > 0.0 or d <= 0.0 or not is_inside_tree():
		return
	_thorn_cd = Cards.THORNS_CD
	var reach := Cards.THORNS_RADIUS + hit_radius()
	var dmg := d * Cards.THORNS_PCT * float(n) * Relics.mult(relics, "thorns") * cm("thorns")
	for node in get_tree().get_nodes_in_group("enemies"):
		var e := node as Enemy
		if e == null or not is_instance_valid(e) or e.is_ally or e.dead:
			continue
		if e.position.distance_to(position) <= reach + e.radius:
			e.take_damage(dmg, 0.0)
			if not e.dead:
				var tf := stacks("fort_fire")
				if tf > 0:
					e.ignite(dmg * 0.4 * float(tf), 3.0)

# Sanctuary ends: the shield is full again and blasts the mobs around the castle.
func _aegis_end() -> void:
	shield = shield_cap()
	_sh_hit = 1.0
	push_fx = 1.0
	if is_inside_tree():
		var dmg := shield_cap() * Cards.AEGIS_MULT
		var reach := Cards.AEGIS_RADIUS + hit_radius()
		for node in get_tree().get_nodes_in_group("enemies"):
			var e := node as Enemy
			if e == null or not is_instance_valid(e) or e.is_ally or e.dead:
				continue
			var off := e.position - position
			var dist := off.length()
			if dist > reach + e.radius:
				continue
			e.take_damage(dmg, 0.0)
			if not (e is Boss) and e.kind != "apoctank":
				e._hit_reaction(off.normalized() if dist > 1.0 else Vector2.RIGHT, Cards.AEGIS_PUSH * (0.3 if e is MiniBoss else 1.0))
	card_proc.emit("aegis_end")

# Shatter: a broken shield explodes, hurting and throwing back the mobs around the castle.
func _shatter() -> void:
	var n := stacks("shatter")
	if n <= 0 or not is_inside_tree():
		return
	var dmg := shield_cap() * Cards.SHATTER_MULT * float(n)
	var reach := Cards.SHATTER_RADIUS + hit_radius()
	for node in get_tree().get_nodes_in_group("enemies"):
		var e := node as Enemy
		if e == null or not is_instance_valid(e) or e.is_ally or e.dead:
			continue
		var off := e.position - position
		var dist := off.length()
		if dist > reach + e.radius:
			continue
		e.take_damage(dmg, 0.0)
		if not (e is Boss) and e.kind != "apoctank":
			e._hit_reaction(off.normalized() if dist > 1.0 else Vector2.RIGHT, Cards.SHATTER_PUSH * (0.3 if e is MiniBoss else 1.0))
	push_fx = 1.0
	card_proc.emit("shatter")

# Poison (Petek Bomb clouds and bee stings): HP loss every second. It ignores armor and the Energy Shield.
func apply_poison(dps: float, seconds: float) -> void:
	if barrier_time > 0.0 or hp <= 0.0:
		blocked.emit()
		return
	var wk := _ward("antidote")
	poison_dps = maxf(poison_dps, dps * wk)
	poison_time = maxf(poison_time, seconds * wk)
	poisoned.emit()

# Burning (Hell Lord flames and Hell Arrows): HP loss every second for a few seconds. Ignores armor and the Energy Shield.
func apply_burn(dps: float, seconds: float) -> void:
	if barrier_time > 0.0 or hp <= 0.0:
		return
	var fresh := burn_time <= 0.0
	var bk := _ward("antidote")
	dps *= bk
	seconds *= bk
	burn_dps = maxf(burn_dps, dps)
	burn_time = maxf(burn_time, seconds)
	if fresh:
		burning.emit(burn_dps)

# Slow (mud, ...): the castle moves slower for a while. Not applied while the Barrier is up.
func apply_slow(factor: float, seconds: float) -> void:
	if barrier_time > 0.0 or hp <= 0.0:
		return
	var fresh := slow_time <= 0.0
	var sk := _ward("treads")
	seconds *= sk
	factor = lerpf(1.0, factor, sk)
	slow_factor = minf(slow_factor if slow_time > 0.0 else 1.0, factor)
	slow_time = maxf(slow_time, seconds)
	if fresh:
		status.emit("Slowed!  Movement -%d%% for %d s" % [int((1.0 - factor) * 100.0), int(ceil(seconds))], "slow")

# Stun, freeze and shock (for the elemental mobs and bosses). Not applied while the Aegis or the Barrier is up.
# Resistance cards (Insulated Hull, Antidote Vents, Mud Treads): each copy takes 35% off, never below 30% left.
func _ward(id: String) -> float:
	return maxf(1.0 - 0.2 * float(stacks(id)), 0.6)

func apply_stun(seconds: float) -> void:
	if barrier_time > 0.0 or aegis_time > 0.0 or hp <= 0.0:
		return
	seconds *= _ward("insulate")
	stun_time = maxf(stun_time, seconds)
	status.emit("Stunned!  You cannot move or shoot for %d s" % int(ceil(seconds)), "slow")

func apply_freeze(seconds: float) -> void:
	if barrier_time > 0.0 or aegis_time > 0.0 or hp <= 0.0:
		return
	seconds *= _ward("insulate")
	freeze_time = maxf(freeze_time, seconds)
	status.emit("Frozen!  You cannot move for %d s" % int(ceil(seconds)), "slow")

func apply_shock(seconds: float) -> void:
	if barrier_time > 0.0 or aegis_time > 0.0 or hp <= 0.0:
		return
	seconds *= _ward("insulate")
	shock_time = maxf(shock_time, seconds)
	status.emit("Shocked!  +25%% damage taken for %d s" % int(ceil(seconds)), "slow")

# A push from outside (a black hole pulls the castle in).
func shove(v: Vector2) -> void:
	position += v

# Turrets in use: the ones Gunners built plus the ones refugees man (Barracks), up to the castle's slots.
func turret_count() -> int:
	var extra := 0
	var b := stacks("barracks")
	if b > 0:
		extra = pop / maxi(Cards.BARRACKS_BASE - b, 1)
	return mini(auto_cannons + extra, max_auto())

func add_refugees(n: int) -> void:
	pop = clampi(pop + n, 0, 999)

# Warden Swarm: refugees run out of the castle (half of them, at least 4, at most 14).
func _send_wardens() -> void:
	if not is_inside_tree():
		return
	var n := clampi(pop / 2, 4, 14)
	var sps := atk_total() / float(Weapons.INTERVAL[weapon_tier])
	var dps := float(Weapons.DAMAGE[weapon_tier]) * dmg_factor() * sps
	for i in n:
		var w := Warden.new()
		w.position = position + Vector2.RIGHT.rotated(TAU * float(i) / float(n)) * 60.0
		w.damage = dps * Cards.WARDEN_DPS * Warden.HIT_EVERY
		w.pen = _pen_of(weapon_tier)
		w.life = Cards.WARDEN_TIME
		w.home = self
		get_parent().add_child(w)

func max_auto() -> int:
	return AUTO_SLOTS[clampi(tier, 0, AUTO_SLOTS.size() - 1)]

# Where platform i hovers, relative to the castle (an ellipse around the island, in the same 55 degree view as the castle).
func platform_pos(i: int, r: float) -> Vector2:
	var a := deg_to_rad(_plat_ang[i])
	var s := r / 48.0
	var rx := r + 66.0
	if tier < CastleArt.TIERS:
		rx = 94.0 * float(ISLAND_F[tier]) * s * 0.84 + 62.0
	return Vector2(cos(a) * rx, 11.0 * s + sin(a) * rx * 0.72)

func _ensure_platforms() -> void:
	var n := PLATFORM_MODES.size()
	while _plat_ang.size() < n:
		_plat_ang.append(90.0)
		_plat_aim.append(0.0)
		_plat_cd.append(randf() * 1.0)
		_plat_flash.append(0.0)
		_plat_recoil.append(0.0)
		_plat_in.append(0.0)
		_plat_target.append(null)
		_plat_look.append(randf() * 0.3)

# Evenly spread, symmetric around the castle (2 = left and right, 4 = diagonals, ...).
func _platform_goal(i: int) -> float:
	var n := maxi(turret_count(), 1)
	return 90.0 + 180.0 / float(n) + 360.0 * float(i) / float(n)

func _platform_bob(i: int) -> float:
	return sin(_anim * 1.7 + float(i) * 1.3) * 4.0

func _platform_world(i: int) -> Vector2:
	return position + platform_pos(i, body_radius()) + Vector2(0.0, _platform_bob(i) - 5.0)

# Chooses a target for platform i. Only mobs inside the weapon range of the PLATFORM count.
func _pick_target(i: int, from: Vector2) -> Enemy:
	var mode: String = PLATFORM_MODES[i]
	var cands: Array[Enemy] = []
	for e in Field.enemies():
		if not e.dead and from.distance_to(e.global_position) <= auto_range:
			cands.append(e)
	if cands.is_empty():
		return null
	if mode == "random":
		return cands[randi() % cands.size()]
	var best: Enemy = null
	var best_v := INF
	for e in cands:
		var v := 0.0
		match mode:
			"threat":
				v = position.distance_to(e.global_position)        # closest to the castle
			"weak":
				v = e.hp                                            # lowest health: finishes them off
			"strong":
				v = -e.max_hp                                       # the toughest one
			"far":
				v = -from.distance_to(e.global_position)
			_:
				v = from.distance_to(e.global_position)             # nearest to this platform
		if v < best_v:
			best_v = v
			best = e
	return best

func _update_platforms(delta: float) -> void:
	_ensure_platforms()
	var wt: int = mini(weapon_tier, Weapons.AUTO_MAX_TIER)
	var interval := auto_interval / minf(attack_speed * cm("atk"), ATK_CAP) / auto_rate_factor()
	var adm: float = Weapons.AUTO_DAMAGE[wt] * dmg_factor()
	for i in PLATFORM_MODES.size():
		if i >= turret_count():
			_plat_in[i] = 0.0
			_plat_target[i] = null
			continue
		_plat_in[i] = minf(_plat_in[i] + delta * 2.5, 1.0)
		_plat_ang[i] = rad_to_deg(lerp_angle(deg_to_rad(_plat_ang[i]), deg_to_rad(_platform_goal(i)), 1.0 - exp(-4.0 * delta)))
		_plat_flash[i] = maxf(_plat_flash[i] - delta, 0.0)
		_plat_recoil[i] = maxf(_plat_recoil[i] - delta * 9.0, 0.0)
		_plat_cd[i] -= delta
		var from := _platform_world(i)
		_plat_look[i] -= delta
		var tgt: Enemy = _plat_target[i] if is_instance_valid(_plat_target[i]) else null
		if tgt != null and (tgt.dead or from.distance_to(tgt.global_position) > auto_range * 1.1):
			tgt = null
			_plat_look[i] = 0.0
		if _plat_look[i] <= 0.0:
			var pick := _pick_target(i, from)
			# keep the current target unless there is none: the turret must not twitch between mobs
			if tgt == null or pick == null or PLATFORM_MODES[i] in ["weak", "strong", "threat"]:
				tgt = pick
			_plat_target[i] = tgt
			_plat_look[i] = randf_range(0.6, 1.0)
		# turn the turret: towards the target, or back out to the side when idle
		var want: float = deg_to_rad(_plat_ang[i])
		if tgt != null:
			want = (tgt.global_position - from).angle()
		_plat_aim[i] = _turn_to(_plat_aim[i], want, PLATFORM_TURN * delta)
		if tgt != null and _plat_cd[i] <= 0.0 and absf(angle_difference(_plat_aim[i], want)) < 0.18:
			_plat_cd[i] = interval * randf_range(0.95, 1.05)
			var spread := 0.03 if wt == 0 else (0.02 if wt == 1 else 0.035)
			var ang: float = _plat_aim[i] + randf_range(-spread, spread)
			_fire(ang, adm, true, position + _platform_muzzle(i, wt))
			_plat_flash[i] = 0.07
			_plat_recoil[i] = 1.0

# Energy Tower: no gun, instead lightning strikes the nearest mobs in range.
func _tower_tick(delta: float) -> void:
	_tower_cd -= delta
	if _tower_cd > 0.0:
		return
	var best: Array = []
	for e in Field.near(position, tower_range()):
		if e.dead or e.is_ally:
			continue
		var d := position.distance_to(e.position)
		if d <= tower_range() + e.radius * 0.5:
			best.append([d, e])
	if best.is_empty():
		_tower_cd = 0.1
		_tw_ramp = maxf(_tw_ramp - 0.15, 0.0)             # Charge-Up cools down while nothing is in range
		return
	# A boss in range is always the first target (the tower cannot be aimed, and its helpers would otherwise stand
	# closer for ever); everything else is shot nearest first.
	best.sort_custom(func(a: Array, b: Array) -> bool:
		var a_boss: bool = (a[1] as Enemy).kind == "boss"
		var b_boss: bool = (b[1] as Enemy).kind == "boss"
		if a_boss != b_boss:
			return a_boss
		return float(a[0]) < float(b[0]))
	var chg := stacks("chargeup")
	if chg > 0:
		_tw_ramp = minf(_tw_ramp + 0.03, 0.3 * float(chg))
	var speed := atk_total() * (1.0 + 0.08 * float(stacks("capacitor")) + _tw_ramp)
	_tower_cd = Cards.TOWER_INTERVAL / speed
	var cn := stacks("conduit")
	var dmg := Cards.TOWER_DMG * dmg_factor() * (1.0 + Cards.CONDUIT_PCT * float(cn))
	var pen := Cards.CONDUIT_PEN * float(cn)
	var top := position + _tower_top()
	var ta := {}                                       # Plasma Coil: the only element the tower carries (fire)
	if stacks("tw_fire") > 0:
		ta["ap_fire"] = stacks("tw_fire")
	var tmul := Ammo.dmg_mult(ta)
	# Every bolt strikes a mob. With fewer mobs than bolts the spare bolts go to the same mobs (a boss, then the
	# nearest, first), so a lone mob takes the damage of all the bolts together instead of wasting them.
	for i in tower_targets():
		var e: Enemy = null
		for k in best.size():
			var cand: Enemy = (best[(i + k) % best.size()] as Array)[1]
			if not cand.dead:
				e = cand
				break
		if e == null:
			break                                              # everything in range is dead already
		var spot := e.position
		if i >= best.size():
			spot += Vector2(randf_range(-9.0, 9.0), randf_range(-9.0, 9.0))     # spare bolts fan out so each arc stays visible
		_bolts.append([top, spot, 0.16])
		e.elec_t = 0.4
		e.take_damage(dmg * tmul * Ammo.rmul(e, ta), pen)
		if not ta.is_empty():
			Ammo.status(e, dmg, ta)
		Scenery.blast(e.position, 55.0, dmg * 0.6)         # the arc also splinters trees and sets off barrels next to its target
	add_charge(1.5 * float(mini(tower_targets(), best.size())))
	_tower_flash = 1.0
	Sfx.play(Weapons.SOUNDS[0], -8.0)

func has_charge_cards() -> bool:
	return has_tower() and (stacks("stormfield") + stacks("overload") + stacks("surgecells") + stacks("grounded") + stacks("supershock")) > 0

# Fill the Electrocharge bar (Surge Cells make it faster). A full bar with Overload Pulse discharges at once.
func add_charge(a: float) -> void:
	if not has_tower():
		return
	charge = minf(charge + a * (1.0 + 0.10 * float(stacks("surgecells"))), CHARGE_MAX)
	if charge >= CHARGE_MAX and stacks("overload") > 0:
		_overload()

func _overload() -> void:
	charge = 0.0
	var cn := stacks("conduit")
	var dmg := Cards.TOWER_DMG * dmg_factor() * (1.0 + Cards.CONDUIT_PCT * float(cn)) * 5.0
	var pen := Cards.CONDUIT_PEN * float(cn)
	var top := position + _tower_top()
	var shown := 0
	for e in Field.near(position, tower_range()):
		if e.dead or e.is_ally or e.kind == "pillar":
			continue
		if position.distance_to(e.position) > tower_range() + e.radius * 0.5:
			continue
		if shown < 14:
			_bolts.append([top, e.position, 0.3])
			shown += 1
		e.elec_t = 0.4
		e.take_damage(dmg, pen)
		if not e.dead:
			e.shock(0.6)
	Scenery.blast(position, tower_range(), dmg * 0.5)      # the discharge shakes everything in range, not only the mobs
	_tower_flash = 1.0
	Sfx.play("shield_hit", -2.0)
	status.emit(Loc.t("Overload!"), "star")

# Super Shock (Shield Castle card): a shooter that lands a heavy hit on the castle is struck back by a bolt of
# twice the tower's normal damage and shocked (stunned, +25% damage taken). Cooldown 8 s, 5 s with a second copy.
func super_shock(shooter: Enemy, hit: float) -> void:
	var n := stacks("supershock")
	if n <= 0 or ss_cd > 0.0 or hp <= 0.0 or hit < max_hp * 0.02:
		return
	if shooter == null or not is_instance_valid(shooter) or shooter.dead or shooter.is_ally:
		return
	ss_cd = 8.0 if n < 2 else 5.0
	add_charge(10.0)
	var cn := stacks("conduit")
	var dmg := Cards.TOWER_DMG * dmg_factor() * (1.0 + Cards.CONDUIT_PCT * float(cn)) * 2.0
	var top := position + _tower_top()
	_bolts.append([top, shooter.position, 0.35])
	_tower_flash = 1.0
	shooter.take_damage(dmg, Cards.CONDUIT_PEN * float(cn))
	shooter.shock(2.0)
	Scenery.blast(shooter.position, 70.0, dmg * 0.6)
	Sfx.play("shield_hit", -2.0)
	status.emit(Loc.t("Super Shock!"), "star")

# Storm Field: size and cooldown with the upgrade cards.
func storm_radius() -> float:
	return 230.0 * (1.0 + 0.15 * float(stacks("stormwide")))

func storm_cooldown() -> float:
	return 12.0 * (1.0 - 0.1 * float(stacks("stormfast")))

func _tower_top() -> Vector2:
	var r := hit_radius()
	return Vector2(0.0, sin(_anim * 1.5) * (3.0 + body_radius() * 0.05) - r * 0.03 - 60.0 * _weapon_k())

# Drones: a flock hovering round the castle, each one shoots the nearest mob.
func _dr_pos(i: int) -> Vector2:
	var n := maxi(drone_count(), 1)
	var a := _anim * 0.8 + TAU * float(i) / float(n)
	var rx := hit_radius() * 1.15 + 40.0
	var flock := Vector2(cos(a) * rx, -hit_radius() * 0.35 + sin(a) * rx * 0.5 + sin(_anim * 2.1 + float(i)) * 5.0)
	if i == 0 and _hg_k > 0.0:
		return flock.lerp(_hangar_pos() + Vector2(0.0, -14.0 + sin(_anim * 3.0) * 1.5), smoothstep(0.0, 1.0, _hg_k))
	return flock

# The landing pad: on the front of the island's top.
func _hangar_pos() -> Vector2:
	return Vector2(0.0, hit_radius() * 0.40)

func _hangar_tick(delta: float) -> void:
	if ctype != "drone":
		return
	_hg_k = move_toward(_hg_k, 1.0 if _hg_dock > 0.0 else 0.0, delta * 1.6)
	if _hg_dock > 0.0:
		if _hg_k >= 1.0:
			_hg_dock -= delta
			if hp > 0.0 and hp < max_hp:
				heal(max_hp * HANGAR_HEAL / HANGAR_DOCK * delta)
			_hg_spark -= delta
			if _hg_spark <= 0.0 and get_parent() != null:
				_hg_spark = 0.35
				Fx.spawn(get_parent(), "spark", position + _hangar_pos() + Vector2(randf_range(-26.0, 26.0), -10.0), Color(0.4, 1.0, 0.5), "", 1.0, 0.4)
		if _hg_dock <= 0.0:
			_hg_dock = 0.0
			_hg_t = HANGAR_CYCLE
	else:
		_hg_t -= delta
		if _hg_t <= 0.0 and hp > 0.0 and hp < max_hp:
			_hg_dock = HANGAR_DOCK + 0.8                      # the flight in counts a little
		elif _hg_t <= 0.0:
			_hg_t = 1.0                                          # nothing to repair: look again in a second

func _drones_tick(delta: float) -> void:
	_hangar_tick(delta)
	var n := drone_count()
	while _dr_ang.size() < n:
		_dr_ang.append(0.0)
		_dr_aim.append(0.0)
		_dr_cd.append(randf() * 0.4)
		_dr_n.append(0)
		_dr_flash.append(0.0)
	var rd := stacks("repairdrone")
	if rd > 0:
		_rep_t -= delta
		if _rep_t <= 0.0:
			_rep_t = 6.0
			heal(max_hp * 0.015 * float(rd))
			Fx.spawn(get_parent(), "spark", position + _dr_pos(0), Color(0.4, 1.0, 0.5), "", 1.2, 0.4)
	var rate := atk_total() * (1.0 + Cards.ROTOR_PCT * float(stacks("rotors")))
	var dmul := 1.0
	if swarm_time > 0.0:
		rate *= Cards.SWARM_RATE
		dmul = Cards.SWARM_DMG
	var interval := Cards.DRONE_INTERVAL / rate
	var cand: Array = []
	for e in Field.near(position, Cards.DRONE_RANGE):
		if not e.dead and not e.is_ally and position.distance_to(e.position) <= Cards.DRONE_RANGE + e.radius * 0.5:
			cand.append(e)
	for i in n:
		_dr_flash[i] = maxf(_dr_flash[i] - delta, 0.0)
		_dr_cd[i] -= delta
		var from := position + _dr_pos(i)
		var tgt: Enemy = null
		var bd := INF
		for e in cand:
			if e.dead:
				continue
			var d := from.distance_squared_to(e.position)
			if d < bd:
				bd = d
				tgt = e
		if tgt == null:
			continue
		_dr_aim[i] = lerp_angle(_dr_aim[i], (tgt.position - from).angle(), 1.0 - exp(-14.0 * delta))
		if _dr_cd[i] > 0.0:
			continue
		_dr_cd[i] = interval * randf_range(0.95, 1.05)
		_dr_flash[i] = 0.07
		_dr_n[i] += 1
		_drone_shot(i, from, tgt, dmul)

func _drone_shot(i: int, from: Vector2, tgt: Enemy, dmul: float) -> void:
	var dmg := Cards.DRONE_DMG * dmg_factor() * dmul
	var every := maxi(Cards.MISSILE_EVERY - stacks("missiles") + 1, 2)
	var rocket := stacks("missiles") > 0 and _dr_n[i] % every == 0
	var ang := (tgt.position - from).angle() + randf_range(-0.03, 0.03)
	if Field.shots().size() < MAX_SHOTS:
		var p := Projectile.new()
		p.position = from
		if rocket:
			p.kind = "rocket"
			p.velocity = Vector2.RIGHT.rotated(ang) * 700.0
			p.life = 2.0
			p.splash = Cards.MISSILE_SPLASH
			p.damage = dmg * Cards.MISSILE_MULT
		else:
			p.kind = "bullet"
			p.velocity = Vector2.RIGHT.rotated(ang) * 1700.0
			p.life = 1.2
			p.damage = dmg
			p.pierce = stacks("lance")
		p.pen = _pen_of(0)
		var dam := Ammo.of(self)
		if not dam.is_empty():
			p.ammo = dam
			p.damage *= Ammo.dmg_mult(dam)
			p.pierce += int(dam.get("ap_pierce", 0))
		get_parent().add_child(p)
	Sfx.play(Weapons.SOUNDS[0], -12.0)
	var sd := stacks("stormdrone")
	if sd > 0 and randf() < 0.15 * float(sd):
		Fx.spawn(get_parent(), "spark", tgt.position, Color(1.0, 0.95, 0.45), "", 1.5, 0.3)
		Ammo.arcs(get_parent(), tgt.position, [tgt], dmg * 2.0, _pen_of(0), {"ap_static": 2})
	var al := stacks("arclink")
	if al > 0 and _bolts.size() < 24:
		var hit := 0
		for e in Field.near(tgt.position, Cards.ARC_RANGE):
			if e == tgt or e.dead or e.is_ally:
				continue
			if tgt.position.distance_to(e.position) <= Cards.ARC_RANGE:
				e.elec_t = 0.4
				e.take_damage(dmg * Cards.ARC_PCT * float(al), 0.0)
				_bolts.append([tgt.position, e.position, 0.12])
				hit += 1
				if hit >= Cards.ARC_N:
					break

func _turn_to(cur: float, want: float, step: float) -> float:
	var d := angle_difference(cur, want)
	if absf(d) <= step:
		return want
	return cur + signf(d) * step

# Each auto-cannon upgrade also extends the range of all auto-cannons.
func add_auto_cannon() -> bool:
	if auto_cannons >= max_auto():
		return false
	auto_cannons += 1
	auto_range = minf(auto_range + RANGE_STEP, MAX_RANGE)
	return true

func upgrade_auto_rate() -> void:
	auto_interval = maxf(auto_interval * 0.85, AUTO_INTERVAL_MIN)
	auto_range = minf(auto_range + RANGE_STEP, MAX_RANGE)

# Evolving through a card: jump to a weapon of the tree (not just tier + 1).
func evolve_to(tier: int) -> void:
	weapon_tier = clampi(tier, 0, Weapons.MAX_TIER)
	refunded_damage_pts = 0
	if weapon_tier == 5:
		for cid: String in Ammo.NON_VOID:
			cards.erase(cid)                  # Fire, Ice and Lightning make way for the Void Gun's Radiation
	queue_redraw()

func upgrade_weapon() -> bool:
	if weapon_tier >= Weapons.MAX_TIER:
		return false
	weapon_tier += 1
	refunded_damage_pts = 0          # buffs stay when the weapon is upgraded
	queue_redraw()
	return true

var refunded_damage_pts: int = 0     # points handed back by the last weapon upgrade (main shows a toast)

# A new weapon has a different base damage, so the Weapon damage points are given back to be re-spent.
func refund_damage_points() -> int:
	var pts := int(stat_pts.get("damage", 0))
	if pts <= 0:
		return 0
	damage_mult /= pow(1.01, float(pts))
	stat_pts["damage"] = 0
	free_points += pts
	return pts

# Gold price of one Repair use (grows with the castle stage).
# It grows with your level and with how much health the repair would actually give back.
func repair_cost() -> int:
	var restore := minf(max_hp * REPAIR_HEAL, maxf(max_hp - hp, 0.0))
	return 15 + tier * 5 + xp_level * 3 + int(restore * 0.15)

# ---- Hiring refugees with gold: the price rises with every one hired of the same kind. ----
const HIRE_BASE := 600
const HIRE_PER_LEVEL := 40
const HIRE_GROWTH := 1.12
var hired: Dictionary = {}          # kind -> how many you have hired so far

func hire_price(kind: String) -> int:
	return int(round(float(HIRE_BASE + HIRE_PER_LEVEL * xp_level) * pow(HIRE_GROWTH, int(hired.get(kind, 0)))))

func can_hire(kind: String) -> bool:
	if not HELPERS_ON:
		return false
	if kind == "gunner":
		return auto_cannons < max_auto() or auto_interval > AUTO_INTERVAL_MIN + 0.001
	return true

func use_skill(slot: int) -> bool:
	if slot < 0 or slot >= skill_slots.size():
		return false
	var id := skill_slots[slot]
	if id == "" or skill_cd[slot] > 0.0:
		return false
	match id:
		"barrier":
			barrier_time = BARRIER_DURATION
			skill_cd[slot] = BARRIER_COOLDOWN
			skill_cd_max[slot] = BARRIER_COOLDOWN
			return true
		"overcharge":
			boost_time = BOOST_DURATION
			skill_cd[slot] = BOOST_COOLDOWN
			skill_cd_max[slot] = BOOST_COOLDOWN
			return true
		"aegis":
			if stacks("aegis") <= 0:
				return false
			aegis_time = Cards.AEGIS_TIME
			skill_cd[slot] = Cards.AEGIS_CD
			skill_cd_max[slot] = Cards.AEGIS_CD
			card_proc.emit("aegis_start")
			return true
		"warden":
			if stacks("warden") <= 0:
				return false
			warden_time = Cards.WARDEN_TIME
			skill_cd[slot] = Cards.WARDEN_CD
			skill_cd_max[slot] = Cards.WARDEN_CD
			_send_wardens()
			card_proc.emit("warden_start")
			return true
		"fortress":
			if stacks("fortress") <= 0:
				return false
			fort_time = Cards.FORT_TIME
			skill_cd[slot] = Cards.FORT_CD
			skill_cd_max[slot] = Cards.FORT_CD
			card_proc.emit("fort_start")
			return true
		"phantom":
			if stacks("phantom") <= 0:
				return false
			phantom_time = Cards.PHANTOM_TIME
			_ph_acc = 0.0
			skill_cd[slot] = Cards.PHANTOM_CD
			skill_cd_max[slot] = Cards.PHANTOM_CD
			card_proc.emit("phantom_start")
			return true
		"droneswarm":
			if stacks("droneswarm") <= 0:
				return false
			swarm_time = Cards.SWARM_TIME
			skill_cd[slot] = Cards.SWARM_CD
			skill_cd_max[slot] = Cards.SWARM_CD
			card_proc.emit("swarm_start")
			return true
		"rainfire":
			if stacks("rainfire") <= 0:
				return false
			rain_time = Cards.RAIN_TIME
			_rain_acc = 0.0
			skill_cd[slot] = Cards.RAIN_CD
			skill_cd_max[slot] = Cards.RAIN_CD
			card_proc.emit("rain_start")
			return true
		"dash":
			var dd := Vector2(Input.get_action_strength("move_right") - Input.get_action_strength("move_left"), Input.get_action_strength("move_down") - Input.get_action_strength("move_up"))
			if dd == Vector2.ZERO:
				dd = _vel
			if dd == Vector2.ZERO:
				dd = Vector2.RIGHT.rotated(aim_angle)
			_dash_dir = dd.normalized()
			dash_time = DASH_TIME
			skill_cd[slot] = DASH_COOLDOWN
			skill_cd_max[slot] = DASH_COOLDOWN
			return true
	return false

# Total damage multiplier (upgrades, allies and the Overcharge skill).
func dmg_factor() -> float:
	var surge := 1.0
	if stacks("surge") > 0 and shield_cap() > 0.0:
		surge += Cards.SURGE_PCT * float(stacks("surge")) * clampf(shield / shield_cap(), 0.0, 1.0)
	var rally := 1.0 + float(stacks("rally")) * minf(Cards.RALLY_PER * float(pop), Cards.RALLY_MAX)
	var fist := 1.0 + Cards.FIST_PCT * float(stacks("ironfist")) * armor_points() / 4.0
	var moving := 1.0 + Cards.MOVING_PCT * float(stacks("movingtarget")) * (1.0 if is_moving() else 0.0)
	var streak := 1.0 + Cards.STREAK_PCT * float(stacks("killstreak")) * float(streak_n)
	return damage_mult * surge * streak * moving * fist * rally * Relics.mult(relics, "dmg") * cm("dmg") * (BOOST_MULT if boost_time > 0.0 else 1.0)

func to_dict() -> Dictionary:
	return {
		"tier": tier,
		"hp": hp,
		"hp_bonus": hp_bonus,
		"picks": picks,
		"cls": cls,
		"ctype": ctype,
		"xp_level": xp_level,
		"xp": xp,
		"stat_pts": stat_pts.duplicate(),
		"cards": cards.duplicate(),
		"card_log": card_log.duplicate(true),
		"relics": relics.duplicate(),
		"constructs": constructs.duplicate(),
		"pop": pop,
		"max_energy": max_energy,
		"energy_regen": energy_regen,
		"damage_mult": damage_mult,
		"move_mult": move_mult,
		"attack_speed": attack_speed,
		"weapon_tier": weapon_tier,
		"auto_cannons": auto_cannons,
		"auto_interval": auto_interval,
		"auto_range": auto_range,
		"laser": laser,
		"gunners": gunners,
		"scientists": scientists,
		"engineers": engineers,
		"mechanics": mechanics,
		"mana_helpers": mana_helpers,
		"hired": hired.duplicate(),
		"skills": skill_slots.duplicate(),
	}

# A number from a save file: NaN, infinity and silly values fall back to a safe range.
static func _num(v: Variant, def: float, lo: float, hi: float) -> float:
	var x := float(v)
	if is_nan(x) or is_inf(x):
		return def
	return clampf(x, lo, hi)

func from_dict(d: Dictionary) -> void:
	hp_bonus = int(d.get("hp_bonus", 0))
	free_points = maxi(int(d.get("free_points", 0)), 0)
	picks = maxi(int(d.get("picks", 0)), 0)
	ctype = str(d.get("ctype", ""))
	if ctype != "" and not CastleType.valid(ctype):
		ctype = ""
	cls = str(d.get("cls", "standard"))
	if not CastleClass.valid(cls):
		cls = "standard"
	xp_level = maxi(int(d.get("xp_level", 1)), 1)
	tier = tier_of_level(xp_level)                            # saves keep no stage of their own: it is a function of the level
	xp = maxi(int(d.get("xp", 0)), 0)
	stat_pts = {}
	var saved_pts := d.get("stat_pts", {}) as Dictionary
	for k in saved_pts:
		stat_pts[str(k)] = maxi(int(saved_pts[k]), 0)
	cards = {}
	var saved_cards := d.get("cards", {}) as Dictionary
	for k in saved_cards:
		var ck := "aegis" if str(k) == "keep" else str(k)         # Immortal Keep (v0.247) became Sanctuary
		if Cards.valid(ck):
			cards[ck] = clampi(int(saved_cards[k]), 0, 99)
	card_log = []
	var saved_log := d.get("card_log", []) as Array
	for e in saved_log:
		if e is Array and (e as Array).size() >= 3:
			var lk := "aegis" if str(e[0]) == "keep" else str(e[0])
			if Cards.valid(lk):
				card_log.append([lk, int(e[1]), int(e[2])])
	pop = clampi(int(d.get("pop", 0)), 0, 999)
	constructs = []
	for cid in (d.get("constructs", []) as Array):
		if Constructs.valid(str(cid)) and not constructs.has(str(cid)):
			constructs.append(str(cid))
	_cm = Constructs.totals(constructs)
	relics = []
	for rid in (d.get("relics", []) as Array):
		if Relics.valid(str(rid)) and not relics.has(str(rid)):
			relics.append(str(rid))
	if cards.is_empty():
		for cid in ["damage", "attack", "autorate", "health", "armor", "speed", "eshield"]:    # saves from before cards: count the stat points as cards
			var sp := int(stat_pts.get(str(Cards.info(cid)["stat"]), 0))
			if sp > 0:
				cards[cid] = maxi(1, int(round(float(sp) / 8.0)))
	max_hp = hp_total()
	hp = minf(float(d.get("hp", max_hp)), max_hp)
	max_energy = _num(d.get("max_energy", 100.0), 100.0, 10.0, 1.0e9)
	energy = max_energy
	energy_regen = _num(d.get("energy_regen", 20.0), 20.0, 0.0, 1.0e9)
	damage_mult = _num(d.get("damage_mult", 1.0), 1.0, 0.1, 1.0e9)
	move_mult = _num(d.get("move_mult", 1.0), 1.0, 0.1, 1.0e6)
	attack_speed = _num(d.get("attack_speed", 1.0), 1.0, 0.1, 1.0e9)
	weapon_tier = clampi(int(d.get("weapon_tier", 0)), 0, Weapons.MAX_TIER)
	auto_cannons = int(d.get("auto_cannons", 0))
	auto_interval = _num(d.get("auto_interval", 1.5), 1.5, AUTO_INTERVAL_MIN, 100.0)
	auto_range = float(d.get("auto_range", 450.0))
	laser = bool(d.get("laser", false))
	gunners = int(d.get("gunners", 0))
	scientists = int(d.get("scientists", d.get("smiths", 0)))
	engineers = int(d.get("engineers", 0))
	mechanics = int(d.get("mechanics", d.get("medics", 0)))
	mana_helpers = maxi(int(d.get("mana_helpers", 0)), 0)
	hired = (d.get("hired", {}) as Dictionary).duplicate() if d.get("hired", {}) is Dictionary else {}
	if not shield_on() and stat_pts.has("eshield"):
		free_points += int(stat_pts["eshield"])           # points spent on the Energy Shield come back when it is not your class skill
		stat_pts.erase("eshield")
	if free_points > 0:
		picks += ceili(float(free_points) / 5.0)         # old saves: unspent points become level-up choices
		free_points = 0
	var saved: Array = d.get("skills", [])
	for i in skill_slots.size():
		if i < saved.size() and str(saved[i]) != "" and str(saved[i]) != "barrier":
			skill_slots[i] = str(saved[i])
	var ult := Cards.ult_of(cards)
	if ult != "":
		skill_slots[3] = ult
		skill_cd_max[3] = Cards.ult_cd(ult)
	elif skill_slots[3] == "aegis" or skill_slots[3] == "rainfire" or skill_slots[3] == "phantom" or skill_slots[3] == "fortress" or skill_slots[3] == "warden" or skill_slots[3] == "droneswarm":
		skill_slots[3] = ""
	_apply_class_skill()
	queue_redraw()

func _process(delta: float) -> void:
	var _pt := Time.get_ticks_usec()
	_process_impl(delta)
	Prof.add("Base.process", Time.get_ticks_usec() - _pt)

func _process_impl(delta: float) -> void:
	_anim += delta
	construct_fx = maxf(construct_fx - delta * 1.2, 0.0)
	_hurt = maxf(_hurt - delta, 0.0)
	_sh_hit = maxf(_sh_hit - delta * 3.0, 0.0)
	_sh_break = maxf(_sh_break - delta * 1.6, 0.0)
	_muzzle = maxf(_muzzle - delta, 0.0)
	_gat_rate = lerpf(_gat_rate, 9.0 if _muzzle > 0.0 else 0.0, 1.0 - exp(-8.0 * delta))
	_gat_spin += (0.3 + _gat_rate) * delta
	_lvlfx = maxf(_lvlfx - delta, 0.0)
	push_fx = maxf(push_fx - delta * 2.2, 0.0)
	dash_time = maxf(dash_time - delta, 0.0)
	energy = minf(energy + energy_regen * delta, max_energy) if MANA_ON else max_energy
	_fire_cd -= delta
	var cap := shield_cap()
	if shield < 0.0 or shield > cap:
		shield = cap if shield < 0.0 else minf(shield, cap)
	_shield_idle += delta
	_thorn_cd = maxf(_thorn_cd - delta, 0.0)
	if aegis_time > 0.0:
		aegis_time = maxf(aegis_time - delta, 0.0)
		if aegis_time <= 0.0:
			_aegis_end()
	if rain_time > 0.0:
		_rain_tick(delta)
	if phantom_time > 0.0:
		_phantom_tick(delta)
	if fort_time > 0.0:
		fort_time = maxf(fort_time - delta, 0.0)
	if warden_time > 0.0:
		warden_time = maxf(warden_time - delta, 0.0)
	if stacks("hospital") > 0 and pop > 0 and hp < max_hp and hp > 0.0:
		heal(max_hp * minf(Cards.HOSPITAL_PER * float(pop), Cards.HOSPITAL_MAX) * float(stacks("hospital")) * delta)
	if _react_t > 0.0:
		_react_t -= delta
		if _react_t <= 0.0:
			_react_n = 0
	if stacks("fortify") > 0:
		if is_moving():
			_still_t = 0.0
		else:
			_still_t += delta
			if _still_t >= Cards.STILL_TIME and hp < max_hp and hp > 0.0:
				heal(max_hp * Cards.STILL_HEAL * float(stacks("fortify")) * delta)
	if stacks("slipstream") > 0:
		_slip_tick(delta)
	if streak_t > 0.0:
		streak_t -= delta
		if streak_t <= 0.0:
			streak_n = 0
	if stacks("hotbarrels") > 0:
		if can_fire and has_gun() and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) and charge_t <= 0.0:
			heat = minf(heat + delta / Cards.HEAT_RISE, 1.0)
		else:
			heat = maxf(heat - delta / Cards.HEAT_FALL, 0.0)
	if _shield_idle >= shield_delay() and shield < cap:
		shield = minf(shield + cap * shield_rate() * delta, cap)
	if poison_time > 0.0:
		poison_time = maxf(poison_time - delta, 0.0)
		_poison_acc += delta
		if _poison_acc >= 1.0:
			_poison_acc -= 1.0
			if barrier_time <= 0.0 and aegis_time <= 0.0:
				hp = maxf(hp - poison_dps, 0.0)
				_hurt = 0.15
				damaged.emit(poison_dps)
				if hp <= 0.0:
					set_process(false)
					destroyed.emit()
					return
		if poison_time <= 0.0:
			poison_dps = 0.0
			_poison_acc = 0.0
	if slow_time > 0.0:
		slow_time = maxf(slow_time - delta, 0.0)
		if slow_time <= 0.0:
			slow_factor = 1.0
	if burn_time > 0.0:
		burn_time = maxf(burn_time - delta, 0.0)
		_burn_acc += delta
		if _burn_acc >= 1.0:
			_burn_acc -= 1.0
			if barrier_time <= 0.0 and aegis_time <= 0.0:
				hp = maxf(hp - burn_dps, 0.0)
				_hurt = 0.15
				damaged.emit(burn_dps)
				if hp <= 0.0:
					set_process(false)
					destroyed.emit()
					return
		if burn_time <= 0.0:
			burn_dps = 0.0
			_burn_acc = 0.0
	aim_angle = (get_global_mouse_position() - global_position).angle()
	_move(delta)

	for i in skill_cd.size():
		var was := skill_cd[i]
		skill_cd[i] = maxf(skill_cd[i] - delta, 0.0)
		if was > 0.0 and skill_cd[i] <= 0.0 and skill_slots[i] != "" and skill_cd_max[i] >= 5.0:
			Sfx.play("skill_ready", -8.0)          # a small ping when a skill is ready again (not for the short repair cooldown)
	storm_cd = maxf(storm_cd - delta, 0.0)
	ss_cd = maxf(ss_cd - delta, 0.0)
	if boost_time > 0.0:
		boost_time = maxf(boost_time - delta, 0.0)
	stun_time = maxf(stun_time - delta, 0.0)
	freeze_time = maxf(freeze_time - delta, 0.0)
	shock_time = maxf(shock_time - delta, 0.0)
	if barrier_time > 0.0:
		_barrier_zap(delta)
		barrier_time -= delta
		if barrier_time <= 0.0:
			barrier_time = 0.0
			Sfx.play("barrier_end")

	# Charged shot: hold the right mouse button, release to fire everything the charge stored in one piercing shot.
	if can_fire and has_gun() and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT) and _fire_cd <= 0.0:
		if charge_t <= 0.0:
			Sfx.play("beam_charge", -10.0)
		charge_t = minf(charge_t + delta * atk_total(), HOLD_CHARGE_MAX)
	elif charge_t > 0.0:
		if charge_t >= CHARGE_MIN and can_fire and _fire_cd <= 0.0:
			_fire_charged(charge_t)
		charge_t = 0.0

	# Manual weapon: hold left mouse button, costs energy
	var cost: float = 0.0 if boost_time > 0.0 else Weapons.cost(weapon_tier)
	if can_fire and has_gun() and charge_t <= 0.0 and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) and _fire_cd <= 0.0 and energy >= cost:
		energy -= cost
		_fire_cd = Weapons.INTERVAL[weapon_tier] / atk_total()
		var dmg: float = Weapons.DAMAGE[weapon_tier]
		var angle := aim_angle
		if weapon_tier == 0:
			angle += randf_range(-0.045, 0.045)   # automatic rifle spread
		elif weapon_tier == 2:
			angle += randf_range(-0.03, 0.03)     # gatling spread
		_fire(angle, dmg * dmg_factor(), false)
		if weapon_tier != 4:                              # Twin Barrels: one more shot per copy, fanned out beside the first
			for bi2 in stacks("barrels"):
				var off := Cards.BARREL_SPREAD * float(bi2 / 2 + 1) * (1.0 if bi2 % 2 == 0 else -1.0)
				_fire(angle + off, dmg * dmg_factor() * Cards.BARREL_DMG, false)
		_muzzle = 0.07

	# Auto-weapons: share one timer, so shots are evenly spread out.
	# They use the manual weapon tier, up to the Gatling Gun.
	_update_platforms(delta)
	if can_fire:
		if has_tower():
			_tower_tick(delta)
		if drone_count() > 0:
			_drones_tick(delta)
	if swarm_time > 0.0:
		swarm_time = maxf(swarm_time - delta, 0.0)
	_tower_flash = maxf(_tower_flash - delta * 5.0, 0.0)
	var bi := _bolts.size() - 1
	while bi >= 0:
		(_bolts[bi] as Array)[2] = float((_bolts[bi] as Array)[2]) - delta
		if float((_bolts[bi] as Array)[2]) <= 0.0:
			_bolts.remove_at(bi)
		bi -= 1

	# Mechanics: slow repairs
	if mechanics > 0 and hp < max_hp:
		_heal_acc += mechanics * 0.5 * delta
		if _heal_acc >= 1.0:
			_heal_acc -= 1.0
			heal(1.0)

	if _pix != null:
		var pr := body_radius()
		_pix.update_look(tier, pr, clampf(_hurt / 0.25, 0.0, 1.0), _anim, sin(_anim * 1.5) * (3.0 + pr * 0.05), pr * 3.0)
	queue_redraw()

# The castle can be flown around the map with the move keys (WASD by default).
func _move(delta: float) -> void:
	if stun_time > 0.0 or freeze_time > 0.0:
		_vel = Vector2.ZERO
		return
	if dash_time > 0.0:
		_vel = _dash_dir * DASH_SPEED
		position += _vel * delta
		return
	var dir := Vector2(
		Input.get_action_strength("move_right") - Input.get_action_strength("move_left"),
		Input.get_action_strength("move_down") - Input.get_action_strength("move_up"))
	if dir.length() > 1.0:
		dir = dir.normalized()
	_vel = _vel.lerp(dir * move_speed * move_mult * Relics.mult(relics, "spd") * cm("spd") * (Cards.PHANTOM_SPEED if phantom_time > 0.0 else 1.0) * (Cards.FORT_SLOW if fort_time > 0.0 else 1.0) * CastleClass.speed(cls) * (1.0 + Cards.QS_SPEED * float(stacks("quicksilver"))) * (slow_factor if slow_time > 0.0 else 1.0), 1.0 - exp(-7.0 * delta))
	if _vel.length() < 1.0 and dir == Vector2.ZERO:
		_vel = Vector2.ZERO
		return
	position += _vel * delta      # the camera follows, so the castle stays centered and the world scrolls

func _fire(angle: float, dmg: float, is_auto: bool, from: Vector2 = Vector2.INF, big: float = 1.0, pierce: int = 0) -> void:
	if stun_time > 0.0:
		return
	var dir := Vector2.RIGHT.rotated(angle)
	var wt: int = mini(weapon_tier, Weapons.AUTO_MAX_TIER) if is_auto else weapon_tier
	var muzzle := position + _barrel_muzzle(wt, angle)
	if from != Vector2.INF:
		muzzle = from
	var sound: String = Weapons.SOUNDS[wt]
	Sfx.play(sound, -6.0 if is_auto else 0.0)
	if wt == 4:
		_fire_beam(muzzle, dir, dmg, big)
		return
	if Field.shots().size() >= MAX_SHOTS:       # safety cap: never flood the scene with projectiles
		return
	var p := Projectile.new()
	p.position = muzzle
	match wt:
		0:
			p.kind = "bullet"
			p.velocity = dir * 1500.0
			p.life = 1.4
		1:
			p.kind = "bullet"
			p.velocity = dir * 1750.0
			p.life = 1.25
		2:
			p.kind = "bullet"                # Gatling Gun: the fastest bullets of all
			p.velocity = dir * 2300.0
			p.life = 1.0
		3:
			p.kind = "rocket"
			p.velocity = dir * 640.0
			p.life = 2.5
			p.splash = 110.0
			if not is_auto:                            # the rocket flies to the point under the mouse and bursts exactly there
				p.target = muzzle + (get_global_mouse_position() - muzzle).limit_length(1500.0)
				if p.target.distance_to(muzzle) > 1.0:
					p.velocity = (p.target - muzzle).normalized() * 640.0      # straight at the mark (the barrel is not on the line to the mouse)
		5:
			p.kind = "void"
			p.velocity = dir * 1520.0      # 2x faster than before
			p.life = 1.2                   # same range as before (about 1820)
			p.splash = Weapons.VOID_SPLASH
		_:
			p.kind = "shell"
			p.velocity = dir * 850.0
			p.life = 2.0
	var am := Ammo.of(self)
	if not am.is_empty():
		p.ammo = am
		dmg *= Ammo.dmg_mult(am)
		pierce += int(am.get("ap_pierce", 0))
	p.wt = wt
	p.damage = dmg
	p.pen = _pen_of(wt)
	p.big = big
	p.pierce = pierce
	if wt == 3:                                       # Rocket Launcher cards
		p.splash *= 1.0 + Cards.ROCKET_AREA_STEP * float(stacks("rocket_area"))
		p.damage *= 1.0 + Cards.ROCKET_DMG_STEP * float(stacks("rocket_dmg"))
		p.rk_burn = stacks("rocket_burn")
		p.rk_napalm = stacks("rocket_napalm")
	elif wt == 5:                                     # Void Gun cards: one blast, then wider, then shrapnel, more shrapnel, wells
		p.splash *= 1.0 + Cards.VOID_AREA_STEP * float(stacks("void_area"))
		if stacks("void_split") > 0:
			p.vsplit = Cards.VOID_PIECES + Cards.VOID_PIECES_STEP * stacks("void_count")
		else:
			p.damage *= Cards.VOID_SOLO
		p.vwell = stacks("void_well")
	if big > 1.0:
		p.splash *= 1.0 + 0.5 * (big - 1.0)
	get_parent().add_child(p)

# The stored shot: as much damage as the weapon would have dealt while you charged (a bit more), in one bigger shot
# that passes through several mobs. Fire-rate (cards, relics) charges it faster.
func _fire_charged(t: float) -> void:
	var f := t / HOLD_CHARGE_MAX
	var sps := atk_total() / float(Weapons.INTERVAL[weapon_tier])
	var mult := clampf(sps * (t / atk_total()) * 1.35, 2.0, 40.0)
	var dmg := float(Weapons.DAMAGE[weapon_tier]) * dmg_factor() * mult
	_fire_cd = 0.5
	_muzzle = 0.12
	_fire(aim_angle, dmg, false, Vector2.INF, 1.0 + 1.2 * f, 1 + int(f * 5.0))
	_add_charge_fx()

func _add_charge_fx() -> void:
	push_fx = maxf(push_fx, 0.6)

# Armor penetration of a weapon with Armor Breaker (true-damage weapons stay as they are).
func _pen_of(wt: int) -> float:
	var pen := float(Weapons.PEN[wt])
	if Weapons.is_true(pen):
		return pen
	return pen + Cards.BREAK_PEN * float(stacks("armorbreaker"))

func is_moving() -> bool:
	return _vel.length() > 60.0

# Slipstream: every quarter second, mobs near a moving castle are slowed.
func _slip_tick(delta: float) -> void:
	_slip_t -= delta
	if _slip_t > 0.0 or not is_moving() or not is_inside_tree():
		return
	_slip_t = 0.25
	var reach := Cards.SLIP_RADIUS + Cards.SLIP_STEP * float(stacks("slipstream") - 1) + hit_radius()
	for node in get_tree().get_nodes_in_group("enemies"):
		var e := node as Enemy
		if e != null and not e.dead and e.kind != "boss" and e.position.distance_to(position) <= reach + e.radius:
			e._slow_time = maxf(e._slow_time, 0.4)

# Phantom Storm: the storm around the castle pulses.
func _phantom_tick(delta: float) -> void:
	phantom_time = maxf(phantom_time - delta, 0.0)
	_ph_acc += delta * Cards.PHANTOM_RATE
	if _ph_acc < 1.0 or not is_inside_tree():
		return
	var sps := atk_total() / float(Weapons.INTERVAL[weapon_tier])
	var dmg := float(Weapons.DAMAGE[weapon_tier]) * dmg_factor() * sps * Cards.PHANTOM_MULT
	var par := get_parent()
	while _ph_acc >= 1.0:
		_ph_acc -= 1.0
		for k in 2:
			Fx.spawn(par, "spark", position + Vector2.RIGHT.rotated(randf() * TAU) * randf_range(60.0, Cards.PHANTOM_RADIUS), Color(0.6, 0.9, 1.0), "", 1.3, 0.3)
		for e in Field.near(position, Cards.PHANTOM_RADIUS):
			if e.dead or e.is_ally:
				continue
			if position.distance_to(e.position) - e.radius <= Cards.PHANTOM_RADIUS:
				e.take_damage(dmg, _pen_of(weapon_tier))

# A kill (called by the game): Kill Streak.
func note_kill() -> void:
	if stacks("killstreak") > 0:
		streak_n = mini(streak_n + 1, Cards.STREAK_MAX)
		streak_t = Cards.STREAK_TIME

# Rain of Fire: one shell lands, mostly on a mob near the castle.
func _rain_impact(targets: Array) -> void:
	var pos := position + Vector2.RIGHT.rotated(randf() * TAU) * randf_range(120.0, 800.0)
	if not targets.is_empty() and randf() < 0.7:
		pos = (targets[randi() % targets.size()] as Node2D).position
	# the shell has to fall first: the blast and the damage come when it touches the ground (_rain_land)
	var sh := RainShell.new()
	sh.target = pos
	sh.from_off = Vector2(randf_range(-260.0, 260.0), -randf_range(850.0, 1100.0))
	sh.dur = randf_range(0.55, 0.75)
	sh.on_land = _rain_land.bind(pos)
	get_parent().add_child(sh)

func _rain_land(pos: Vector2) -> void:
	var sps := atk_total() / float(Weapons.INTERVAL[weapon_tier])
	var dmg := float(Weapons.DAMAGE[weapon_tier]) * dmg_factor() * sps * Cards.RAIN_MULT
	var par := get_parent()
	Fx.spawn(par, "explosion", pos, Color(1.0, 0.65, 0.25), "", 0.9, 0.5)
	Fx.spawn(par, "scorch", pos, Color.WHITE, "", 1.0, 3.0)
	_rain_n += 1
	if _rain_n % 3 == 0:
		Sfx.play("rocket_boom", -9.0)
	for e in Field.near(pos, Cards.RAIN_RADIUS):
		if e.dead or e.is_ally:
			continue
		var gap := pos.distance_to(e.position) - e.radius
		if gap <= Cards.RAIN_RADIUS:
			e.take_damage(dmg * (1.0 - 0.5 * clampf(gap / Cards.RAIN_RADIUS, 0.0, 1.0)), _pen_of(weapon_tier))

func _rain_tick(delta: float) -> void:
	rain_time = maxf(rain_time - delta, 0.0)
	_rain_acc += delta * Cards.RAIN_RATE
	if _rain_acc < 1.0 or not is_inside_tree():
		return
	var targets: Array = []
	for node in get_tree().get_nodes_in_group("enemies"):
		var e := node as Enemy
		if e != null and not e.dead and e.position.distance_to(position) <= Cards.RAIN_RANGE:
			targets.append(e)
	while _rain_acc >= 1.0:
		_rain_acc -= 1.0
		_rain_impact(targets)

# Laser Gun: an instant beam that pierces everything on its line.
func _fire_beam(origin: Vector2, dir: Vector2, dmg: float, big: float = 1.0) -> void:
	var length := 1700.0
	var hits: Array = []
	Enemy.hit_sound = "laser_hit"       # softer hit sound while the beam damages mobs
	var bam := Ammo.of(self)
	if not bam.is_empty():
		dmg *= Ammo.dmg_mult(bam)
	for e in Field.mobs():
		if e.dead:
			continue
		var rel := e.position - origin
		var along := rel.dot(dir)
		if along < -e.radius or along > length:
			continue
		if absf(rel.cross(dir)) <= e.radius + 4.0 * big:
			e.take_damage(dmg * Ammo.rmul(e, bam), _pen_of(4))
			hits.append([along, e])
			if not bam.is_empty():
				Ammo.status(e, dmg, bam)
	var prism := stacks("prism")
	if (not bam.is_empty() or prism > 0) and not hits.is_empty():
		hits.sort_custom(func(x: Array, y: Array) -> bool: return float(x[0]) < float(y[0]))
		var mobs: Array = []
		for h: Array in hits:
			mobs.append(h[1])
		if not bam.is_empty():
			Ammo.beam_extras(get_parent(), mobs, dmg, _pen_of(4), bam)
		if prism > 0:
			Ammo.prism_chain(get_parent(), mobs, dmg, _pen_of(4), prism, bam)
	Enemy.hit_sound = "hit"
	for b in Field.bolts():
		if b.is_queued_for_deletion():
			continue
		var rel_b := b.position - origin
		if rel_b.dot(dir) > 0.0 and absf(rel_b.cross(dir)) <= 18.0:
			Fx.spawn(get_parent(), "spark", b.position, Color(0.5, 1.0, 1.0), "", 1.1, 0.35)
			b.queue_free()
	var fx := BeamFx.new()
	fx.start = origin
	fx.finish = origin + dir * length
	if big > 1.0:                        # the charged beam: thicker and golden
		fx.thick = 1.0 + 0.9 * (big - 1.0)
		fx.golden = true
		fx.life = 0.22
		fx._max = 0.22
	get_parent().add_child(fx)

# Where the laser sight ends: at the first enemy or ally on the aim line.
func _laser_length() -> float:
	var dir := Vector2.RIGHT.rotated(aim_angle)
	var best := 1400.0
	for e in Field.mobs():
		if e.dead:
			continue
		var rel := e.global_position - global_position
		var along := rel.dot(dir)
		if along <= 0.0 or along > best:
			continue
		var off := absf(rel.cross(dir))
		if off <= e.radius:
			best = along - sqrt(maxf(e.radius * e.radius - off * off, 0.0))
	return best

func _draw() -> void:
	var _pt := Time.get_ticks_usec()
	_draw_impl()
	Prof.add("Base.draw", Time.get_ticks_usec() - _pt)

func _draw_impl() -> void:
	var rb := body_radius()
	var r := hit_radius()
	var tint := clampf(_hurt / 0.25, 0.0, 1.0)
	# gentle PlayStation-style hover: slow bob plus a tiny sway
	var bob := sin(_anim * 1.5) * (3.0 + rb * 0.05)
	var tilt := sin(_anim * 1.1 + 1.0) * 0.015
	var drop := rb * 3.0
	if _pix == null:
		# the shadow stays on the ground and shrinks as the castle rises
		draw_set_transform(Vector2(6.0, drop), 0.0, Vector2(1.0, 0.28))
		PixelFx.disc(self, Vector2.ZERO, rb * 1.2 * (1.0 - bob / (rb * 6.0)), Color(0, 0, 0, 0.22))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		draw_set_transform(Vector2(0.0, bob), tilt, Vector2.ONE)
		BaseArt.draw_all(self, tier, rb, _anim, tint)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	draw_set_transform(Vector2(0.0, bob), 0.0, Vector2.ONE)
	if push_fx > 0.0:
		var pk := 1.0 - push_fx
		PixelFx.ring(self, Vector2.ZERO, PUSH_RADIUS * pk + r, Color(0.7, 0.9, 1.0, 0.7 * push_fx), 8.0 * push_fx + 2.0)
		PixelFx.ring(self, Vector2.ZERO, (PUSH_RADIUS * pk + r) * 0.8, Color(1, 1, 1, 0.5 * push_fx), 3.0)
	if dash_time > 0.0:
		for k in 4:
			PixelFx.ring(self, -_dash_dir * float(k + 1) * 26.0, r * (1.0 - 0.12 * float(k)), Color(0.5, 0.9, 1.0, 0.35 - 0.07 * float(k)), 4.0)
	if turret_count() > 0:
		PixelFx.ring(self, Vector2.ZERO, auto_range, Color(1, 1, 1, 0.12), 2.0)
	_draw_platforms()
	_draw_constructs()
	_draw_refugees()
	var dir := Vector2.RIGHT.rotated(aim_angle)
	if ctype == "fortress":
		var fk := clampf(r / 120.0, 0.8, 1.5)
		for pi in 3:
			var pa := PI * (0.2 + 0.3 * float(pi)) + 0.0
			CastleParts.plate(self, Vector2(cos(pa) * r * 0.98, sin(pa) * r * 0.98 * 0.72 + 6.0), fk, 1.0 if cos(pa) >= 0.0 else -1.0, 1.0 if fort_time > 0.0 else 0.0)
	if ctype == "refugee":
		var tk := clampf(r / 120.0, 0.8, 1.5)
		var tcols := [Color(0.85, 0.6, 0.95), Color(0.6, 0.85, 0.95), Color(0.95, 0.75, 0.5)]
		for ti in 3:
			var ta := PI * (0.18 + 0.32 * float(ti))
			CastleParts.tent(self, Vector2(cos(ta) * r * 0.92, sin(ta) * r * 0.92 * 0.72 + 4.0), tk, tcols[ti], _anim)
	if ctype == "phantom" and _vel.length() > 60.0:
		var vd := _vel.normalized()
		for gi in 3:
			PixelFx.ring(self, -vd * float(gi + 1) * 30.0, r * (1.0 - 0.1 * float(gi)), Color(0.5, 1.0, 0.6, 0.3 - 0.08 * float(gi)), 4.0)
		for li in 4:
			var lo := vd.orthogonal() * (float(li) - 1.5) * r * 0.45
			PixelFx.line(self, lo - vd * r * 0.8, lo - vd * (r * 1.5 + 18.0 * float(li % 2)), Color(0.6, 1.0, 0.7, 0.5), 3.0)
	if has_tower():
		CastleParts.tower(self, Vector2(0.0, _tower_top().y + 60.0 * _weapon_k()), _weapon_k(), _anim, _tower_flash)
	if drone_count() > 0:
		_draw_drones()
	for bo: Array in _bolts:
		CastleParts.bolt(self, (bo[0] as Vector2) - position, (bo[1] as Vector2) - position, clampf(float(bo[2]) / 0.12, 0.0, 1.0), float(bo[2]) * 9.0 + (bo[1] as Vector2).x)
	if Settings.laser_sight and has_gun():
		var laser_start := dir * (r + 20.0)
		var laser_end := dir * _laser_length()
		PixelFx.line(self, laser_start, laser_end, Color(1.0, 0.1, 0.1, 0.18), 7.0)
		PixelFx.line(self, laser_start, laser_end, Color(1.0, 0.25, 0.25, 0.8), 1.8)
		PixelFx.disc(self, laser_end, 4.0, Color(1.0, 0.35, 0.35, 0.9))
	if has_gun():
		_draw_barrel(dir, r)
	draw_set_transform(Vector2(0.0, bob), 0.0, Vector2.ONE)
	_draw_energy_shield(r)
	CastleStatus.draw_fx(self, self, r, _anim)
	SkillFx.draw(self, self, r, _anim, bob)               # what the active skills look like (Aegis, Overcharge, Barrier ...)
	if _lvlfx > 0.0:
		var k := 1.0 - _lvlfx / LEVELUP_FX
		PixelFx.disc(self, Vector2.ZERO, r * 1.3, Color(1.0, 0.9, 0.4, 0.2 * (1.0 - k)))
		for ring in 2:
			var kk := clampf(k - 0.18 * float(ring), 0.0, 1.0)
			PixelFx.ring(self, Vector2.ZERO, r * (1.1 + 2.6 * kk), Color(1.0, 0.85, 0.3, 0.85 * (1.0 - kk)), 6.0 * (1.0 - kk) + 1.0)
		for i in 14:
			var a := TAU * float(i) / 14.0 + k * 1.6
			var d := r * (1.0 + 1.7 * k)
			PixelFx.disc(self, Vector2.RIGHT.rotated(a) * d - Vector2(0.0, k * 60.0), 4.0 * (1.0 - k) + 1.0, Color(1.0, 0.95, 0.55, 0.95 * (1.0 - k)))
	if burn_time > 0.0:
		# flames licking up off the castle
		PixelFx.disc(self, Vector2.ZERO, r * 1.1, Color(1.0, 0.35, 0.05, 0.14))
		for i in 9:
			var ph := fmod(_anim * 1.7 + float(i) * 0.23, 1.0)
			var fx := sin(float(i) * 2.7 + _anim * 3.0) * r * 0.85
			var col := Color(1.0, 0.85, 0.3, 0.85 * (1.0 - ph)).lerp(Color(0.9, 0.15, 0.05, 0.7 * (1.0 - ph)), ph)
			PixelFx.disc(self, Vector2(fx, r * 0.5 - ph * r * 1.7), 3.0 + 6.0 * (1.0 - ph), col)
	if poison_time > 0.0:
		# green poison bubbles rising off the castle
		PixelFx.disc(self, Vector2.ZERO, r * 1.1, Color(0.4, 0.9, 0.2, 0.12))
		for i in 6:
			var ph := fmod(_anim * 0.9 + float(i) * 0.37, 1.0)
			var bx := sin(float(i) * 2.1 + _anim) * r * 0.8
			PixelFx.disc(self, Vector2(bx, r * 0.4 - ph * r * 1.5), 3.0 + 3.0 * (1.0 - ph), Color(0.55, 1.0, 0.3, 0.7 * (1.0 - ph)))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	CastleStatus.draw_icons(self, self, r, _anim)

# The manual weapon changes its look with the weapon tier.
# ---------- Gunner platforms ----------

func _plat_palette() -> Dictionary:
	if tier <= 1:
		return {"body": Color(0.5, 0.34, 0.17), "dark": Color(0.27, 0.17, 0.08), "rim": Color(0.88, 0.68, 0.28), "glow": Color(1.0, 0.8, 0.4)}
	if tier <= 4:
		return {"body": Color(0.36, 0.42, 0.56), "dark": Color(0.16, 0.2, 0.3), "rim": Color(0.92, 0.74, 0.32), "glow": Color(0.5, 0.8, 1.0)}
	return {"body": Color(0.26, 0.28, 0.37), "dark": Color(0.1, 0.11, 0.17), "rim": Color(0.4, 0.9, 1.0), "glow": Color(0.4, 0.95, 1.0)}

# The refugees living on the island: small figures walking around the tower (at most 24 are drawn).
func _draw_refugees() -> void:
	var n := mini(pop, 24)
	if n <= 0:
		return
	var r := body_radius()
	for i in n:
		var a := float(i) * 2.399963 + _anim * (0.12 + 0.05 * float(i % 3)) * (1.0 if i % 2 == 0 else -1.0)
		var rr := r * (0.45 + 0.4 * float((i * 7) % 5) / 4.0)
		var p := Vector2(cos(a) * rr, sin(a) * rr * 0.5 + r * 0.22)
		var hop := absf(sin(_anim * 6.0 + float(i))) * 2.0
		var col := [Color(0.95, 0.85, 0.6), Color(0.6, 0.85, 0.6), Color(0.9, 0.6, 0.5), Color(0.7, 0.7, 0.95)][i % 4] as Color
		draw_rect(Rect2(p.x - 2.0, p.y - 7.0 - hop, 4.0, 6.0), col)
		draw_rect(Rect2(p.x - 1.5, p.y - 10.0 - hop, 3.0, 3.0), Color(0.95, 0.78, 0.6))

func _draw_drones() -> void:
	var n := drone_count()
	if n > 0 and ctype == "drone":
		_draw_hangar()
	if _dr_aim.size() < n:
		return
	var order: Array[int] = []
	for i in n:
		order.append(i)
	order.sort_custom(func(a: int, b: int) -> bool: return _dr_pos(a).y < _dr_pos(b).y)
	var k := clampf(hit_radius() / 120.0, 0.85, 1.4)
	for i in order:
		var shadow := 70.0
		if i == 0 and _hg_k > 0.0:
			shadow = lerpf(70.0, 16.0, smoothstep(0.0, 1.0, _hg_k))     # on the pad the drone's shadow is right under it
		CastleParts.drone(self, _dr_pos(i), k, _anim + float(i), _dr_aim[i], _dr_flash[i], shadow)

# The hangar pad, flat on the island (squashed like the tilted camera): a dark metal plate with a ring, an H and four
# lights that run green while the drone sits on it.
# What was bought in the Dockyard stays on the castle: each Construction / Upgrade is a small part (its own icon, outlined) bolted on
# around the middle of the island. A fresh one glows for a moment.
func _draw_constructs() -> void:
	var n := constructs.size()
	if n == 0:
		return
	var r := hit_radius()
	var s := clampf(r / 120.0, 0.8, 1.4)
	for i in n:
		var a := PI * 0.9 - TAU * float(i) / float(maxi(n, 6)) * 1.0 + 0.4
		var p := Vector2(cos(a) * r * 0.62, sin(a) * r * 0.62 * 0.62 + r * 0.14)
		var sz := 40.0 * s
		var glow := construct_fx if i == n - 1 else 0.0
		if glow > 0.0:
			PixelFx.disc(self, p, sz * (0.9 + 0.8 * (1.0 - glow)), Color(1.0, 0.9, 0.5, 0.5 * glow))
		Icons.draw(self, Constructs.icon_of(str(constructs[i])), p - Vector2(sz, sz) * 0.5, sz / 64.0, false)

func _draw_hangar() -> void:
	var c := _hangar_pos()
	var r := hit_radius() * 0.2
	var dock := smoothstep(0.0, 1.0, _hg_k)
	var out := Color(0.04, 0.05, 0.08)
	draw_set_transform(c, 0.0, Vector2(1.0, HANGAR_SQ))
	PixelFx.disc(self, Vector2.ZERO, r + 6.0, out)
	PixelFx.disc(self, Vector2.ZERO, r, Color(0.3, 0.34, 0.42))
	PixelFx.disc(self, Vector2(-r * 0.12, -r * 0.12), r * 0.8, Color(0.4, 0.45, 0.54))
	PixelFx.ring(self, Vector2.ZERO, r * 0.82, Color(0.95, 0.8, 0.25), 3.0)
	# the H
	var hc := Color(0.95, 0.9, 0.7)
	var u := maxf(roundf(r * 0.16 / 3.0), 1.0) * 3.0
	draw_rect(Rect2(Vector2(-u * 2.0, -u * 2.5), Vector2(u, u * 5.0)), hc)
	draw_rect(Rect2(Vector2(u, -u * 2.5), Vector2(u, u * 5.0)), hc)
	draw_rect(Rect2(Vector2(-u * 2.0, -u * 0.5), Vector2(u * 4.0, u)), hc)
	# four lights on the rim: dark while it waits, running green while the drone is on it
	for i in 4:
		var a := TAU * float(i) / 4.0 + PI * 0.25
		var lp := Vector2(cos(a), sin(a)) * (r * 0.95)
		var on := dock > 0.5 and fposmod(_anim * 3.0 - float(i) * 0.25, 1.0) < 0.5
		draw_rect(Rect2(lp - Vector2(3.0, 3.0), Vector2(6.0, 6.0)), Color(0.4, 1.0, 0.5) if on else Color(0.18, 0.28, 0.2))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func _draw_platforms() -> void:
	if turret_count() <= 0 or _plat_ang.is_empty():
		return
	var order: Array[int] = []
	for i in mini(turret_count(), PLATFORM_MODES.size()):
		order.append(i)
	var ys := {}
	for i in order:
		ys[i] = platform_pos(i, body_radius()).y
	order.sort_custom(func(a: int, b: int) -> bool: return float(ys[a]) < float(ys[b]))      # lower ones are in front
	var pal := _plat_palette()
	for i in order:
		_draw_platform(i, pal)

func _draw_platform(i: int, pal: Dictionary) -> void:
	var k := (0.9 + 0.06 * float(tier)) * ease(_plat_in[i], 0.4)
	if k <= 0.02:
		return
	var c := platform_pos(i, body_radius()) + Vector2(0.0, _platform_bob(i))
	var outline := Color(0.05, 0.04, 0.08)
	# shadow on the ground far below
	draw_set_transform(c + Vector2(8.0, 58.0 * k), 0.0, Vector2(1.0, 0.28))
	PixelFx.disc(self, Vector2.ZERO, 20.0 * k, Color(0, 0, 0, 0.2))
	# thruster glow under the plate
	var g: Color = pal["glow"]
	var flick := 0.6 + 0.4 * sin(_anim * 11.0 + float(i) * 2.0)
	draw_set_transform(c + Vector2(0.0, 12.0 * k), 0.0, Vector2(1.0, 0.5))
	PixelFx.disc(self, Vector2.ZERO, 11.0 * k, Color(g.r, g.g, g.b, 0.22 * flick))
	PixelFx.disc(self, Vector2.ZERO, 6.0 * k, Color(g.r, g.g, g.b, 0.5 * flick))
	# the plate (a squashed disc seen from the side)
	draw_set_transform(c + Vector2(0.0, 3.0 * k), 0.0, Vector2(1.0, 0.72))
	PixelFx.disc(self, Vector2(0.0, 3.0 * k), 19.0 * k, outline)
	PixelFx.disc(self, Vector2(0.0, 3.0 * k), 17.0 * k, (pal["dark"] as Color))
	PixelFx.disc(self, Vector2.ZERO, 19.0 * k, outline)
	PixelFx.disc(self, Vector2.ZERO, 17.0 * k, (pal["body"] as Color))
	PixelFx.ring(self, Vector2.ZERO, 16.0 * k, (pal["rim"] as Color), 2.0)
	PixelFx.disc(self, Vector2.ZERO, 11.0 * k, (pal["dark"] as Color))
	for r in 4:
		var a := TAU * float(r) / 4.0 + 0.78
		PixelFx.disc(self, Vector2.RIGHT.rotated(a) * 14.0 * k, 1.6, (pal["rim"] as Color))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# targeting-mode light on the rim
	var mc: Color = MODE_COLORS[PLATFORM_MODES[i]]
	PixelFx.disc(self, c + Vector2(0.0, 11.0 * k), 2.6, outline)
	PixelFx.disc(self, c + Vector2(0.0, 11.0 * k), 1.8, mc)
	# the turret: the same pixel-art model as the castle's gun, half the size
	var wt: int = mini(weapon_tier, Weapons.AUTO_MAX_TIER)
	var dir := Vector2.RIGHT.rotated(_plat_aim[i])
	var piv := c + Vector2(0.0, -2.0 * k)
	var tk := 0.48 * k
	var tip := WeaponArt.draw(self, wt, _plat_aim[i], piv, _plat_recoil[i] > 0.15, _anim * (6.0 if _plat_target[i] != null else 0.5), tk)
	if _plat_flash[i] > 0.0:
		var col: Color = Weapons.COLORS[wt]
		var f := _plat_flash[i] / 0.07
		PixelFx.disc(self, tip + dir * 5.0, 9.0 * f, Color(col.r, col.g, col.b, 0.9))
		PixelFx.disc(self, tip + dir * 5.0, 4.5 * f, Color(1, 1, 0.9, 0.95))

# The gun on the castle: a baked pixel-art turret, sized to the castle, standing on the castle's middle and hovering with it.
func _weapon_k() -> float:
	return clampf(hit_radius() / 135.0, 0.85, 1.7)

# Where shots leave the barrel (distance from the castle's centre).
func muzzle_dist(w: int) -> float:
	return WeaponArt.tip(w, _weapon_k())

func _barrel_piv() -> Vector2:
	var r := hit_radius()
	var bob := roundf(sin(_anim * 1.5) * (3.0 + body_radius() * 0.05) / PixelCastle.PIXEL) * PixelCastle.PIXEL if _pix != null else sin(_anim * 1.5) * (3.0 + body_radius() * 0.05)
	return Vector2(0.0, bob - r * 0.03)

# The real muzzle of the castle's gun, relative to the castle (the same point the sprite's barrel ends at).
func _barrel_muzzle(w: int, angle: float) -> Vector2:
	return WeaponArt.muzzle(w, angle, _barrel_piv(), _weapon_k())

func _platform_muzzle(i: int, w: int) -> Vector2:
	var k := (0.9 + 0.06 * float(tier)) * ease(_plat_in[i], 0.4)
	var c := platform_pos(i, body_radius()) + Vector2(0.0, _platform_bob(i))
	return WeaponArt.muzzle(w, _plat_aim[i], c + Vector2(0.0, -2.0 * k), 0.48 * k)

func _draw_barrel(dir: Vector2, r: float) -> void:
	var w := weapon_tier
	var k := _weapon_k()
	var bob := roundf(sin(_anim * 1.5) * (3.0 + body_radius() * 0.05) / PixelCastle.PIXEL) * PixelCastle.PIXEL if _pix != null else sin(_anim * 1.5) * (3.0 + body_radius() * 0.05)
	var piv := Vector2(0.0, bob - r * 0.03)
	var tip := WeaponArt.draw(self, w, aim_angle, piv, _muzzle > 0.0, _gat_spin, k)
	CastleStatus.draw_heat(self, self, piv, tip, k, _anim)
	if _muzzle > 0.0:
		var col: Color = Weapons.COLORS[w]
		var f := _muzzle / 0.07
		PixelFx.disc(self, tip + dir * 5.0 * k, 12.0 * f * k, Color(col.r, col.g, col.b, 0.85))
		PixelFx.disc(self, tip + dir * 5.0 * k, 6.0 * f * k, Color(1.0, 1.0, 0.9, 0.95))
	if charge_t > 0.0:
		var cf := charge_t / HOLD_CHARGE_MAX
		var cc: Color = Weapons.COLORS[w]
		var pul := 0.5 + 0.5 * sin(_anim * (10.0 + 14.0 * cf))
		PixelFx.disc(self, tip + dir * 6.0 * k, (6.0 + 22.0 * cf) * k, Color(cc.r, cc.g, cc.b, 0.3 + 0.35 * cf))
		PixelFx.disc(self, tip + dir * 6.0 * k, (3.0 + 10.0 * cf) * k, Color(1.0, 1.0, 0.9, 0.8))
		if cf >= 1.0:
			PixelFx.ring(self, tip + dir * 6.0 * k, 32.0 * k + 4.0 * pul, Color(1.0, 0.95, 0.6, 0.8), 3.0)


# ---------- Energy Shield: a glowing, slowly turning glass globe ----------
# Drawn as a sphere seen from slightly above: a rim that glows brighter at the edge (fresnel), a
# turning wireframe of meridians and latitudes (only the front half), a specular highlight, a
# ripple where it was hit, a flicker when it is nearly gone and a shatter ring when it breaks.

const SHIELD_TILT := 0.45

func _draw_energy_shield(r: float) -> void:
	var cap := shield_cap()
	var sf := clampf(shield / cap, 0.0, 1.0) if cap > 0.0 else 0.0
	var R := r * 1.5
	if _sh_break > 0.0:
		var k := 1.0 - _sh_break
		PixelFx.ring(self, Vector2.ZERO, R * (1.0 + 0.7 * k), Color(1.0, 0.6, 0.3, 0.8 * _sh_break), 5.0 * _sh_break + 1.0)
		PixelFx.ring(self, Vector2.ZERO, R * (1.0 + 0.35 * k), Color(1.0, 0.95, 0.7, 0.6 * _sh_break), 2.0)
		for i in 12:
			var a := TAU * float(i) / 12.0 + 0.3
			var d0 := R * (0.9 + 0.5 * k)
			PixelFx.line(self, Vector2.RIGHT.rotated(a) * d0, Vector2.RIGHT.rotated(a) * (d0 + R * 0.25 * _sh_break), Color(1.0, 0.8, 0.5, _sh_break), 2.5)
	if shield <= 0.5:
		return
	var low := sf < 0.25
	var base_col := Color(0.3, 0.8, 1.0).lerp(Color(1.0, 0.6, 0.25), 1.0 - clampf(sf * 4.0, 0.0, 1.0))
	var rim_col := base_col.lightened(0.45)
	var flick := 1.0
	if low:
		flick = 0.55 + 0.45 * sin(_anim * 22.0)
	var pulse := 0.5 + 0.5 * sin(_anim * 2.6)
	var glow := 0.35 + 0.65 * sf
	var hit := _sh_hit
	# body: glassy fill, denser towards the edge
	for i in 6:
		var f := float(i) / 5.0
		PixelFx.disc(self, Vector2.ZERO, R * (0.45 + 0.55 * f), Color(base_col.r, base_col.g, base_col.b, (0.015 + 0.03 * f * f) * glow * flick))
	PixelFx.disc(self, Vector2.ZERO, R, Color(base_col.r, base_col.g, base_col.b, (0.05 + 0.18 * hit) * flick))
	# turning wireframe (front half only, faded towards the sides)
	var rot := _anim * 0.5
	var wire_a := (0.28 + 0.2 * pulse + 0.4 * hit) * glow * flick
	for m in 8:
		var lon := rot + PI * float(m) / 8.0 * 2.0
		_shield_line(R, lon, -1.0, true, rim_col, wire_a)
	for lat_i in 5:
		var lat := (float(lat_i) - 2.0) * 0.5
		_shield_line(R, 0.0, lat, false, rim_col, wire_a * 0.8)
	# rim: soft outer halo, bright edge, thin inner edge
	PixelFx.ring(self, Vector2.ZERO, R * 1.04, Color(base_col.r, base_col.g, base_col.b, (0.12 + 0.12 * pulse + 0.3 * hit) * glow * flick), 7.0)
	PixelFx.ring(self, Vector2.ZERO, R, Color(rim_col.r, rim_col.g, rim_col.b, (0.55 + 0.35 * sf + 0.2 * hit) * flick), 2.5 + 1.5 * sf)
	PixelFx.ring(self, Vector2.ZERO, R * 0.93, Color(rim_col.r, rim_col.g, rim_col.b, 0.14 * flick), 1.5)
	# recharging: a bright spot travels around the rim
	if _shield_idle >= shield_delay() and sf < 0.999:
		var sa := _anim * 3.0
		PixelFx.arc(self, Vector2.ZERO, R, sa, sa + 0.7, Color(1.0, 1.0, 1.0, 0.8), 4.0)
	# specular highlights (top left)
	var hl := Vector2(-0.42, -0.5) * R
	PixelFx.disc(self, hl, R * 0.17, Color(1.0, 1.0, 1.0, 0.07 * flick))
	PixelFx.disc(self, hl, R * 0.10, Color(1.0, 1.0, 1.0, 0.10 * flick))
	PixelFx.arc(self, Vector2.ZERO, R * 0.86, PI * 1.12, PI * 1.38, Color(1.0, 1.0, 1.0, 0.45 * flick), 3.0)
	# ripple where the last hit landed
	if hit > 0.0:
		var hp_pos := Vector2.RIGHT.rotated(_sh_hit_ang) * R
		var k2 := 1.0 - hit
		PixelFx.disc(self, hp_pos, R * 0.22 * (0.5 + k2), Color(1.0, 1.0, 1.0, 0.45 * hit))
		PixelFx.ring(self, hp_pos, R * (0.12 + 0.55 * k2), Color(rim_col.r, rim_col.g, rim_col.b, 0.9 * hit), 3.0 * hit + 1.0)
		PixelFx.arc(self, Vector2.ZERO, R, _sh_hit_ang - 0.7, _sh_hit_ang + 0.7, Color(1.0, 1.0, 1.0, 0.9 * hit), 5.0)

# One line of the globe: a meridian (lon) or a latitude (lat), drawn only where it faces us.
func _shield_line(R: float, lon: float, lat: float, meridian: bool, col: Color, alpha: float) -> void:
	var pts := PackedVector2Array()
	var cols := PackedColorArray()
	var steps := 20 if meridian else 32
	var ct := cos(SHIELD_TILT)
	var st := sin(SHIELD_TILT)
	for i in steps + 1:
		var u := float(i) / float(steps)
		var phi := lat
		var lam := lon
		if meridian:
			phi = -PI * 0.5 + PI * u
		else:
			lam = TAU * u
		var x := cos(phi) * sin(lam)
		var y0 := sin(phi)
		var z0 := cos(phi) * cos(lam)
		var y := -(y0 * ct - z0 * st)       # tilt the globe towards the viewer
		var z := y0 * st + z0 * ct
		if z > 0.0:
			pts.append(Vector2(x, y) * R)
			cols.append(Color(col.r, col.g, col.b, alpha * (0.25 + 0.75 * z)))
		else:
			if pts.size() > 1:
				PixelFx.polyline_colors(self, pts, cols)
			pts = PackedVector2Array()
			cols = PackedColorArray()
	if pts.size() > 1:
		PixelFx.polyline_colors(self, pts, cols)
