class_name Cards
extends RefCounted

# The level-up cards. Every card has tags; the game counts the tags you hold, offers lean towards them, and
# stronger cards unlock when you hold enough of a tag (a "build"). Two kinds of card:
#   stat - a few stat points on one stat (the old level-up buffs; rarity is rolled)
#   rule - changes how the castle plays (fixed rarity), many of them need tags first
# All the numbers live here so the card text and the effects (in base.gd) always agree.

# --- rule card numbers ---
const SHELL_PCT := 0.10            # Bulwark Shell: shield capacity +25% per stack
const WIND_DELAY := 0.8            # Second Wind: the shield starts recharging this many seconds sooner per stack ...
const WIND_MIN := 1.2              # ... but never sooner than this
const WIND_RATE := 0.12            # ... and recharges 30% faster per stack
const THORNS_PCT := 0.15           # Thorns: mobs near you take 25% of the damage you take, per stack
const THORNS_RADIUS := 380.0
const THORNS_CD := 0.35
const LAST_STAND_HP := 0.3         # Last Stand: below 30% health ...
const LAST_STAND_ARMOR := 8.0      # ... +8 armor per stack
const SURGE_PCT := 0.08            # Shield Surge: weapon damage up to +15% per stack, scaled by how full the shield is
const OVERFLOW_ARMOR := 4.0        # Overflow: +4 armor per stack while the shield is at least 90% full
const OVERFLOW_FILL := 0.9
const SHATTER_RADIUS := 500.0      # Shatter: when the shield breaks, mobs this close take shield-capacity x 0.6 per stack and are thrown back
const SHATTER_MULT := 0.6
const SHATTER_PUSH := 700.0
# Sanctuary (ultimate): invulnerable for a few seconds, then the shield refills and blasts the mobs around
const AEGIS_TIME := 4.0
const AEGIS_CD := 45.0
const AEGIS_RADIUS := 650.0
const AEGIS_MULT := 1.5            # blast damage = shield capacity x 1.5
const AEGIS_PUSH := 900.0

# --- Gunnery build (Fire-rate) ---
const HEAT_PCT := 0.06             # Hot Barrels: attack speed up to +10% per stack after HEAT_RISE seconds of continuous fire
const HEAT_RISE := 3.0
const HEAT_FALL := 1.5             # seconds for the heat to drain when you stop
const BREAK_PEN := 8.0             # Armor Breaker: +8 armor penetration per stack
const STREAK_PCT := 0.04           # Kill Streak: +4% damage per kill in the streak, per stack
const STREAK_MAX := 10
const STREAK_TIME := 5.0           # the streak ends this long after the last kill
# Rain of Fire (ultimate): shells fall on the mobs around the castle
const RAIN_TIME := 5.0
const RAIN_CD := 45.0
const RAIN_RATE := 18.0            # impacts per second
const RAIN_RADIUS := 130.0
const RAIN_MULT := 1.2             # each impact = the castle's damage per second x 1.2
const RAIN_RANGE := 1200.0

# --- Skirmisher build (Speed) ---
const AFTER_PCT := 0.05            # Afterimage: chance to dodge a hit while moving, per stack (at most AFTER_MAX)
const AFTER_MAX := 0.3
const MOVING_PCT := 0.06           # Moving Target: +10% damage per stack while you are moving
const SLIP_RADIUS := 200.0         # Slipstream: mobs this close are slowed while you move (+100 per extra stack)
const SLIP_STEP := 100.0
# Phantom Storm (ultimate): fast, hard to hurt, and a storm around the castle
const PHANTOM_TIME := 5.0
const PHANTOM_CD := 40.0
const PHANTOM_SPEED := 1.6
const PHANTOM_TAKEN := 0.4         # damage taken x 0.4 while it lasts
const PHANTOM_RADIUS := 280.0
const PHANTOM_RATE := 4.0          # storm pulses per second
const PHANTOM_MULT := 0.5          # each pulse = damage per second x 0.5 (so the storm deals about 2x your damage per second to everything in it)

# --- Fortress build (Armor) ---
const REACT_MAX := 6               # Reactive Plating: +1 armor per hit taken (at most this many per stack) for REACT_TIME seconds
const REACT_TIME := 4.0
const STILL_TIME := 1.0            # Fortify: standing still this long ...
const STILL_TAKEN := 0.92          # ... takes 15% less damage per stack ...
const STILL_HEAL := 0.005          # ... and heals 0.5% of max health per second per stack
const FIST_PCT := 0.01             # Iron Fist: +1% damage per 4 armor, per stack
# Fortress Mode (ultimate): a rooted bastion
const FORT_TIME := 8.0
const FORT_CD := 50.0
const FORT_ARMOR := 25.0
const FORT_TAKEN := 0.7            # damage taken x 0.7
const FORT_THORNS := 3             # counts as this many extra Thorns stacks
const FORT_SLOW := 0.5             # move speed x 0.5

# --- Refugee Fortress build (Refugee) ---
const GATES_N := 3                 # Open Gates: refugees per card
const POP_LOSS_CRIT := 1           # a critical hit costs this many refugees
const BARRACKS_BASE := 6           # Barracks: one turret per (6 - stacks) refugees
const HOSPITAL_PER := 0.0012       # Field Hospital: heals this share of max health per second per refugee, per stack (at most HOSPITAL_MAX)
const HOSPITAL_MAX := 0.04
const RALLY_PER := 0.005           # Rally Cry: +0.5% damage per refugee, per stack (at most RALLY_MAX per stack)
const RALLY_MAX := 0.2
# Warden Swarm (ultimate): the refugees charge the mobs
const WARDEN_TIME := 10.0
const WARDEN_CD := 45.0
const WARDEN_DPS := 0.25           # each warden deals this share of the castle's damage per second

# --- Shield Castle: the Energy Tower (no gun) ---
const TOWER_RANGE := 560.0
const REACH_STEPS := {"reach1": 0.05, "reach2": 0.08, "reach3": 0.10}        # tower range per step of the range line (Extended / Long / Far Coil)
const TOWER_INTERVAL := 0.55       # seconds between bolts (attack speed makes it faster)
const TOWER_DMG := 16.0            # per bolt, before the damage multipliers
const COIL_N := 1                  # Tesla Coil: +1 bolt target per stack
const VOID_AREA_STEP := 0.12          # Event Horizon: +25% blast radius per copy
const VOID_PIECES := 3              # Fragmenting Core: the shot bursts into 3 pieces ...
const VOID_PIECES_STEP := 2         # ... and 2 more per Shard Swarm
const VOID_SOLO := 1.6              # without Fragmenting Core the single blast is this much stronger (it has no shrapnel yet)
const WELL_TIME := 4.0              # Gravity Well: seconds it lasts (+2 per extra copy)
const WELL_STEP := 2.0
const WELL_RADIUS := 270.0
const ROCKET_AREA_STEP := 0.1       # Wide Warhead: +20% blast radius per copy
const ROCKET_DMG_STEP := 0.10       # Heavy Payload: +25% damage per copy
const NAPALM_DPS := 0.1             # Napalm: the fire field burns for 10% of the rocket hit per second, per copy
const BARREL_DMG := 0.6             # Twin Barrels (Attack Castle core): every copy adds one more shot per volley, at 60% damage
const BARREL_SPREAD := 0.09         # radians between the barrels
const BULWARK_ARMOR := 6.0          # Bulwark (Fortress Castle core): +6 armor per copy
const QS_SPEED := 0.08              # Quicksilver (Phantom Castle core): +12% speed per copy ...
const QS_DODGE := 0.03              # ... and +5% chance to dodge a hit while moving
const CONDUIT_PCT := 0.1           # Conduit: bolts +20% damage per stack ...
const CONDUIT_PEN := 6.0           # ... and cancel 6 armor per stack

# --- Drone Castle: flying drones with their own guns ---
const DRONE_RANGE := 760.0
const DRONE_INTERVAL := 0.38
const DRONE_DMG := 7.0
const ROTOR_PCT := 0.10            # Rotor Tuning: drones fire 25% faster per stack
const MISSILE_EVERY := 5           # Missile Pods: every 5th shot is a rocket (4th, 3rd, 2nd with more stacks)
const MISSILE_MULT := 2.6
const MISSILE_SPLASH := 110.0
const ARC_N := 2                   # Arc Link: each shot arcs to 2 more mobs ...
const ARC_PCT := 0.4               # ... for 40% damage per stack
const ARC_RANGE := 280.0
# Swarm Strike (ultimate): the drones go wild
const SWARM_TIME := 8.0
const SWARM_CD := 45.0
const SWARM_RATE := 2.5
const SWARM_DMG := 1.25

const TAGS := ["Shield", "Armor", "Fire-rate", "Speed", "Refugee", "Drone", "Ammo"]
const TAG_COL := {"Shield": Color(0.4, 0.8, 1.0), "Armor": Color(0.95, 0.75, 0.35), "Fire-rate": Color(1.0, 0.55, 0.35), "Speed": Color(0.5, 1.0, 0.6), "Refugee": Color(0.85, 0.6, 0.95), "Drone": Color(0.6, 1.0, 0.7), "Ammo": Color(1.0, 0.8, 0.35)}

# kind, stat (stat cards), rar (rule cards: index into Buffs.RARITY), tags, max (0 = no limit), req {tag: count},
# w (rule cards: how often it is offered), icon, name, text
const DATA := {
	"damage": {"kind": "stat", "stat": "damage", "tags": [], "max": 0, "req": {}, "icon": "damage", "name": "Weapon damage", "text": "More damage on every shot."},
	"attack": {"kind": "stat", "stat": "attack", "tags": ["Fire-rate"], "max": 0, "req": {}, "icon": "atkspeed", "name": "Attack speed", "text": "Your weapon fires faster."},
	"autorate": {"kind": "stat", "stat": "autorate", "tags": ["Fire-rate"], "only": "drone", "max": 0, "req": {}, "icon": "autorate", "name": "Auto fire rate", "text": "Auto-weapons fire faster."},
	"health": {"kind": "stat", "stat": "health", "tags": ["Armor"], "max": 0, "req": {}, "icon": "b_health", "name": "Max health", "text": "A tougher castle."},
	"armor": {"kind": "stat", "stat": "armor", "tags": ["Armor"], "max": 0, "req": {}, "icon": "b_armor", "name": "Armor", "text": "Every hit hurts less."},
	"speed": {"kind": "stat", "stat": "speed", "tags": ["Speed"], "max": 0, "req": {}, "icon": "speed", "name": "Move speed", "text": "Fly faster."},
	"eshield": {"kind": "stat", "stat": "eshield", "tags": ["Shield"], "max": 0, "req": {}, "icon": "eshield", "name": "Energy Shield", "text": "A shield that soaks damage first and recharges when you are not hit."},
	# ---- Weapon evolutions: offered (always as one of the three) once the build has enough cards of its line ----
	"evo1": {"kind": "evo", "tier": 1, "tags": [], "max": 1, "req": {}, "icon": "mgun", "name": "Machinegun", "val": "EVOLVE", "text": "Hard-hitting bursts with some armor penetration."},
	"evo2": {"kind": "evo", "tier": 2, "tags": [], "max": 1, "req": {}, "icon": "gatling", "name": "Gatling Gun", "val": "EVOLVE", "text": "The fastest gun and the fastest bullets, with good armor penetration. The best weapon your Gunners can use."},
	"evo3": {"kind": "evo", "tier": 3, "tags": [], "max": 1, "req": {}, "icon": "rocket", "name": "Rocket Launcher", "val": "EVOLVE", "text": "Explodes: damages everything around the target."},
	"evo4": {"kind": "evo", "tier": 4, "tags": [], "max": 1, "req": {}, "icon": "laser", "name": "Laser Gun", "val": "EVOLVE", "text": "Instant beam that pierces every mob on its line."},
	"evo5": {"kind": "evo", "tier": 5, "tags": [], "max": 1, "req": {}, "icon": "void", "name": "Void Gun", "val": "EVOLVE", "text": "Dark orb with a huge blast. TRUE DAMAGE: ignores armor and shields."},
	# ---- Shield build ----
	"shell": {"kind": "rule", "rar": 1, "tags": ["Shield"], "max": 5, "req": {"Shield": 1}, "w": 2.4, "icon": "eshield", "name": "Bulwark Shell", "val": "Shield +10%", "text": "Shield capacity +10%."},
	"wind": {"kind": "rule", "rar": 1, "tags": ["Shield"], "max": 3, "req": {"Shield": 1}, "w": 2.2, "icon": "repair", "name": "Second Wind", "val": "Recharge +12%", "text": "The shield starts recharging 0.8 s sooner and refills 12% faster."},
	"thorns": {"kind": "rule", "rar": 1, "tags": ["Armor"], "max": 3, "req": {"Armor": 1}, "w": 2.0, "icon": "hit", "name": "Thorns", "val": "Reflect 15%", "text": "Mobs near the castle take 15% of the damage the castle takes."},
	"laststand": {"kind": "rule", "rar": 2, "tags": ["Armor"], "max": 2, "req": {"Armor": 2}, "w": 1.5, "icon": "b_health", "name": "Last Stand", "val": "+8 armor", "text": "Below 30% health you gain +8 armor."},
	"surge": {"kind": "rule", "rar": 2, "tags": ["Shield", "Fire-rate"], "max": 3, "req": {"Shield": 2}, "w": 1.5, "icon": "damage", "name": "Shield Surge", "val": "Damage +8%", "text": "Weapon damage rises with a full shield, up to +8%."},
	"overflow": {"kind": "rule", "rar": 2, "tags": ["Shield", "Armor"], "max": 2, "req": {"Shield": 2}, "w": 1.5, "icon": "b_armor", "name": "Overflow", "val": "+4 armor", "text": "While the shield is almost full you gain +4 armor."},
	"shatter": {"kind": "rule", "rar": 2, "tags": ["Shield"], "max": 3, "req": {"Shield": 3}, "w": 1.4, "icon": "star", "name": "Shatter", "val": "Blast on break", "text": "When the shield breaks it explodes: nearby mobs take damage and are thrown back."},
	"hotbarrels": {"kind": "rule", "rar": 2, "tags": ["Fire-rate"], "max": 3, "req": {"Fire-rate": 2}, "w": 1.5, "icon": "atkspeed", "name": "Hot Barrels", "val": "Heat up: +6%", "text": "The longer you keep firing, the faster you shoot: up to +6% attack speed after 3 s of fire. The heat drains when you stop."},
	"armorbreaker": {"kind": "rule", "rar": 2, "tags": ["Fire-rate"], "max": 3, "req": {"Fire-rate": 2}, "w": 1.5, "icon": "damage", "name": "Armor Breaker", "val": "Pen +8", "text": "Your shots cancel 8 more points of enemy armor."},
	"killstreak": {"kind": "rule", "rar": 2, "tags": ["Fire-rate"], "max": 2, "req": {"Fire-rate": 3}, "w": 1.4, "icon": "star", "name": "Kill Streak", "val": "+4% per kill", "text": "Every kill adds +4% damage for 5 s, up to 10 kills in a row."},
	"rainfire": {"kind": "rule", "rar": 3, "tags": ["Fire-rate"], "max": 1, "ult": true, "req": {"Fire-rate": 4}, "w": 1.2, "icon": "sk_rain", "name": "Rain of Fire", "val": "Ultimate", "text": "ULTIMATE: for 5 s shells rain on the mobs around you. Cooldown 45 s. Only one ultimate per castle."},
	"afterimage": {"kind": "rule", "rar": 2, "tags": ["Speed"], "max": 3, "req": {"Speed": 2}, "w": 1.5, "icon": "speed", "name": "Afterimage", "val": "Dodge 5%", "text": "While you are moving, 5% of the hits aimed at you miss (at most 30%)."},
	"movingtarget": {"kind": "rule", "rar": 2, "tags": ["Speed", "Fire-rate"], "max": 3, "req": {"Speed": 2}, "w": 1.5, "icon": "damage", "name": "Moving Target", "val": "Damage +6%", "text": "Weapon damage +6% while you are moving."},
	"slipstream": {"kind": "rule", "rar": 2, "tags": ["Speed"], "max": 2, "req": {"Speed": 3}, "w": 1.4, "icon": "star", "name": "Slipstream", "val": "Slow nearby", "text": "While you move, mobs close to the castle are slowed. More stacks, bigger area."},
	"phantom": {"kind": "rule", "rar": 3, "tags": ["Speed"], "max": 1, "ult": true, "req": {"Speed": 4}, "w": 1.2, "icon": "sk_phantom", "name": "Phantom Storm", "val": "Ultimate", "text": "ULTIMATE: for 5 s you are 60% faster and take 60% less damage, and a storm around the castle tears at every mob in it. Cooldown 40 s. Only one ultimate per castle."},
	"reactive": {"kind": "rule", "rar": 2, "tags": ["Armor"], "max": 3, "req": {"Armor": 2}, "w": 1.5, "icon": "b_armor", "name": "Reactive Plating", "val": "+1 armor per hit", "text": "Every hit you take adds +1 armor for 4 s (up to 6 per stack)."},
	"fortify": {"kind": "rule", "rar": 2, "tags": ["Armor"], "max": 2, "req": {"Armor": 3}, "w": 1.4, "icon": "b_health", "name": "Fortify", "val": "Hold: -8% damage", "text": "After standing still for 1 s you take 8% less damage and heal 0.5% of your health per second."},
	"ironfist": {"kind": "rule", "rar": 2, "tags": ["Armor", "Fire-rate"], "max": 3, "req": {"Armor": 2}, "w": 1.4, "icon": "damage", "name": "Iron Fist", "val": "Armor > damage", "text": "Weapon damage +1% for every 4 points of armor."},
	"fortress": {"kind": "rule", "rar": 3, "tags": ["Armor"], "max": 1, "ult": true, "req": {"Armor": 4}, "w": 1.2, "icon": "sk_fortress", "name": "Fortress Mode", "val": "Ultimate", "text": "ULTIMATE: for 8 s you gain +25 armor, take 30% less damage and reflect much more with Thorns, but fly at half speed. Cooldown 50 s. Only one ultimate per castle."},
	"gates": {"kind": "rule", "rar": 1, "tags": ["Refugee"], "max": 6, "req": {}, "w": 1.6, "icon": "ally", "core": true, "name": "Open Gates", "val": "+3 refugees", "text": "Three refugees move into the castle."},
	"barracks": {"kind": "rule", "rar": 2, "tags": ["Refugee"], "max": 3, "req": {"Refugee": 2}, "w": 1.5, "icon": "gunner", "name": "Barracks", "val": "5 refugees = 1 turret", "text": "Refugees man turrets: one per 5 refugees (4, then 3 with more copies), as far as your castle has room."},
	"hospital": {"kind": "rule", "rar": 2, "tags": ["Refugee"], "max": 3, "req": {"Refugee": 2}, "w": 1.5, "icon": "repair", "name": "Field Hospital", "val": "Refugees heal", "text": "Refugees repair the castle: the more of them, the faster (up to 4% of your health per second per copy)."},
	"rally": {"kind": "rule", "rar": 2, "tags": ["Refugee", "Fire-rate"], "max": 3, "req": {"Refugee": 2}, "w": 1.5, "icon": "damage", "name": "Rally Cry", "val": "+0.5% per refugee", "text": "Weapon damage +0.5% for every refugee (at most +20% per copy)."},
	"warden": {"kind": "rule", "rar": 3, "tags": ["Refugee"], "max": 1, "ult": true, "req": {"Refugee": 4}, "w": 1.2, "icon": "sk_warden", "name": "Warden Swarm", "val": "Ultimate", "text": "ULTIMATE: for 10 s your refugees pour out and charge the nearest mobs. Cooldown 45 s. Only one ultimate per castle."},
	# ---- Core cards of the Attack, Fortress and Phantom castles (see CastleType.core_of) ----
	"barrels": {"kind": "rule", "rar": 1, "tags": ["Fire-rate"], "only": "attack", "max": 3, "req": {"Fire-rate": 1}, "w": 2.4, "icon": "autorate", "core": true, "name": "Twin Barrels", "val": "+1 shot", "text": "The main gun fires one more shot with every volley, at 60% damage each."},
	"bulwark": {"kind": "rule", "rar": 1, "tags": ["Armor"], "only": "fortress", "max": 3, "req": {"Armor": 1}, "w": 2.4, "icon": "b_armor", "core": true, "name": "Bulwark", "val": "+6 armor", "text": "Thick plating bolted over the walls: +6 armor."},
	"quicksilver": {"kind": "rule", "rar": 1, "tags": ["Speed"], "only": "phantom", "max": 3, "req": {"Speed": 1}, "w": 2.4, "icon": "sk_phantom", "core": true, "name": "Quicksilver", "val": "+8% speed", "text": "Fly 8% faster, and 3% of the hits aimed at you miss while you are moving."},
	# ---- Shield Castle (Energy Tower) ----
	"coil": {"kind": "rule", "rar": 1, "tags": ["Shield"], "only": "shield", "max": 3, "req": {"Shield": 1}, "w": 2.4, "icon": "star", "core": true, "name": "Tesla Coil", "val": "+1 bolt", "text": "The Energy Tower strikes one more mob with every bolt."},
	"conduit": {"kind": "rule", "rar": 2, "tags": ["Shield"], "only": "shield", "max": 3, "req": {"Shield": 2}, "w": 1.8, "icon": "damage", "name": "Conduit", "val": "Bolts +10%", "text": "Tower bolts deal 10% more damage and cancel 6 points of armor."},
	# ---- Drone Castle ----
	"dronebay": {"kind": "rule", "rar": 1, "tags": ["Drone"], "only": "drone", "max": 5, "req": {}, "w": 2.6, "icon": "gunner", "name": "Drone Bay", "val": "+1 drone", "text": "One more drone joins the flock."},
	"rotors": {"kind": "rule", "rar": 1, "tags": ["Drone"], "only": "drone", "max": 4, "req": {"Drone": 1}, "w": 2.2, "icon": "atkspeed", "name": "Rotor Tuning", "val": "Fire +10%", "text": "Every drone fires 10% faster."},
	"lance": {"kind": "rule", "rar": 2, "tags": ["Drone"], "only": "drone", "max": 3, "req": {"Drone": 2}, "w": 1.6, "icon": "damage", "name": "Piercing Lances", "val": "Pierce +1", "text": "Drone shots pass through one more mob."},
	"missiles": {"kind": "rule", "rar": 2, "tags": ["Drone"], "only": "drone", "max": 3, "req": {"Drone": 2}, "w": 1.6, "icon": "star", "name": "Missile Pods", "val": "Rocket every 5th", "text": "Every 5th drone shot is a rocket with a blast (4th, 3rd, 2nd with more copies)."},
	"arclink": {"kind": "rule", "rar": 2, "tags": ["Drone"], "only": "drone", "max": 3, "req": {"Drone": 3}, "w": 1.4, "icon": "star", "name": "Arc Link", "val": "Arc to 2 mobs", "text": "Each drone hit arcs to 2 more mobs nearby for 40% damage."},
	"droneswarm": {"kind": "rule", "rar": 3, "tags": ["Drone"], "only": "drone", "max": 1, "ult": true, "req": {"Drone": 4}, "w": 1.2, "icon": "sk_swarm", "name": "Swarm Strike", "val": "Ultimate", "text": "ULTIMATE: for 8 s every drone fires 2.5x as fast and hits 25% harder. Cooldown 45 s. Only one ultimate per castle."},
	# ---- Special ammo (every castle that shoots; see Ammo). The two elements exclude each other, their upgrades need them. ----
	"ap_pierce": {"kind": "rule", "rar": 1, "tags": ["Ammo"], "ammo": true, "max": 3, "req": {}, "w": 2.2, "icon": "pierce", "name": "Piercing Rounds", "val": "Pierce +1", "text": "Your shots pass through one more mob."},
	"ap_split": {"kind": "rule", "rar": 2, "tags": ["Ammo"], "ammo": true, "max": 3, "req": {"Ammo": 1}, "w": 1.8, "icon": "split", "name": "Splinter Rounds", "val": "Splits in 3", "text": "A hit breaks into 3 splinters (4, then 5 with more copies) that ricochet to nearby mobs for 40% damage."},
	# ---- Weapon cards: they appear only while that weapon is in your hands ("wt" = the weapon tier: 3 Rocket Launcher, 5 Void Gun) ----
	# Void Gun: it starts as ONE big void blast, then grows part by part: a wider blast, shrapnel, more shrapnel, gravity wells.
	"void_area": {"kind": "rule", "rar": 1, "tags": ["Ammo"], "ammo": true, "wt": 5, "max": 3, "req": {}, "w": 2.8, "icon": "hit", "name": "Event Horizon", "val": "Blast +12%", "text": "VOID GUN ONLY: the void blast reaches 12% further."},
	"void_split": {"kind": "rule", "rar": 2, "tags": ["Ammo"], "ammo": true, "wt": 5, "needs": "void_area", "max": 1, "req": {}, "w": 2.4, "icon": "split", "name": "Fragmenting Core", "val": "Splits in 3", "text": "VOID GUN ONLY: the shot bursts into 3 pieces of shrapnel on impact. They fly out and each explodes a second later."},
	"void_count": {"kind": "rule", "rar": 2, "tags": ["Ammo"], "ammo": true, "wt": 5, "needs": "void_split", "max": 3, "req": {}, "w": 2.2, "icon": "pierce", "name": "Shard Swarm", "val": "+2 pieces", "text": "VOID GUN ONLY: the shot bursts into 2 more pieces of shrapnel."},
	"void_well": {"kind": "rule", "rar": 3, "tags": ["Ammo"], "ammo": true, "wt": 5, "needs": "void_count", "max": 2, "req": {}, "w": 1.8, "icon": "star", "name": "Gravity Well", "val": "Kills pull mobs in", "text": "VOID GUN ONLY: a mob killed by void damage leaves a gravity well for 4 s (+2 s per extra copy) that drags the mobs around it inward."},
	# Rocket Launcher: the rocket flies to the point under your mouse and bursts there; the cards widen the blast and set things on fire.
	"rocket_area": {"kind": "rule", "rar": 1, "tags": ["Ammo"], "ammo": true, "wt": 3, "max": 4, "req": {}, "w": 2.8, "icon": "hit", "name": "Wide Warhead", "val": "Blast +10%", "text": "ROCKET LAUNCHER ONLY: the rocket's blast reaches 10% further."},
	"rocket_dmg": {"kind": "rule", "rar": 1, "tags": ["Ammo"], "ammo": true, "wt": 3, "max": 3, "req": {}, "w": 2.2, "icon": "damage", "name": "Heavy Payload", "val": "Damage +10%", "text": "ROCKET LAUNCHER ONLY: the rocket hits 10% harder."},
	"rocket_burn": {"kind": "rule", "rar": 2, "tags": ["Ammo"], "ammo": true, "wt": 3, "needs": "rocket_area", "max": 3, "req": {}, "w": 2.0, "icon": "flame", "name": "Incendiary Warhead", "val": "Burns mobs", "text": "ROCKET LAUNCHER ONLY: every mob the blast hits burns (30% of the hit per second, 3 s; more with more copies)."},
	"rocket_napalm": {"kind": "rule", "rar": 3, "tags": ["Ammo"], "ammo": true, "wt": 3, "needs": "rocket_burn", "max": 3, "req": {}, "w": 1.6, "icon": "flame", "name": "Napalm", "val": "Leaves a fire field", "text": "ROCKET LAUNCHER ONLY: the blast leaves a field of fire on the ground that sets every mob crossing it alight. Bigger and longer with more copies."},
	"prism": {"kind": "rule", "rar": 3, "tags": ["Ammo"], "ammo": true, "laser": true, "max": 2, "req": {"Ammo": 1}, "w": 1.2, "icon": "laser", "name": "Prism Lens", "val": "Chains +4 mobs", "text": "LASER ONLY: the beam refracts at its last mob and chains from mob to mob, 4 jumps (6 with a second copy), 60% damage each."},
	"ap_blast": {"kind": "rule", "rar": 2, "tags": ["Ammo"], "ammo": true, "max": 3, "req": {"Ammo": 1}, "w": 1.8, "icon": "hit", "name": "Blast Rounds", "val": "Small blast", "text": "Shots explode on impact: mobs nearby take 50% damage. More copies, bigger blast."},
	"ap_fire": {"kind": "rule", "rar": 2, "tags": ["Ammo"], "ammo": true, "excl": "ap_frost", "max": 3, "req": {"Ammo": 1}, "w": 1.6, "icon": "flame", "name": "Incendiary Rounds", "val": "FIRE: burn + 10%", "text": "Fire: shots burn mobs (30% of the hit per second, 3 s) and deal 10% more. No Ice with it."},
	"ap_ember": {"kind": "rule", "rar": 3, "tags": ["Ammo"], "ammo": true, "max": 2, "req": {"Ammo": 3}, "needs": "ap_fire", "w": 1.3, "icon": "flame", "name": "Scorched Earth", "val": "Burning mobs leave fire", "text": "A mob that dies burning leaves a fire field for 4 s. Mobs crossing it catch fire."},
	"ap_frost": {"kind": "rule", "rar": 2, "tags": ["Ammo"], "ammo": true, "excl": "ap_fire", "max": 3, "req": {"Ammo": 1}, "w": 1.6, "icon": "frost", "name": "Frost Rounds", "val": "ICE: chill + 10%", "text": "Ice: hits chill mobs (-8% speed). After 5 chills they freeze for 2 s and take 25% more. No Fire with it."},
	"ap_shatter": {"kind": "rule", "rar": 3, "tags": ["Ammo"], "ammo": true, "max": 2, "req": {"Ammo": 3}, "needs": "ap_frost", "w": 1.3, "icon": "frost", "name": "Glass Shards", "val": "Frozen mobs burst", "text": "A mob that dies frozen bursts like glass: ice shards hit and chill everything around it."},
	"ap_poison": {"kind": "rule", "rar": 2, "tags": ["Ammo"], "ammo": true, "wt": 5, "max": 3, "req": {}, "w": 2.0, "icon": "radiation", "name": "Radiation Rounds", "val": "RADIATION: 25%/s", "text": "VOID GUN ONLY: Radiation: void hits irradiate mobs for 25% of the hit per second, 5 s (more per copy). Radiation ignores armor."},
	"ap_plague": {"kind": "rule", "rar": 3, "tags": ["Ammo"], "ammo": true, "wt": 5, "max": 2, "req": {}, "needs": "ap_poison", "w": 1.5, "icon": "radiation", "name": "Fallout", "val": "Radiation jumps on death", "text": "VOID GUN ONLY: A mob that dies irradiated passes the radiation to 4 mobs near it (6 with a second copy)."},
	"ap_static": {"kind": "rule", "rar": 2, "tags": ["Ammo"], "ammo": true, "max": 3, "req": {"Ammo": 1}, "w": 1.6, "icon": "star", "name": "Static Rounds", "val": "LIGHTNING: arcs", "text": "Lightning: every hit arcs to 2 more mobs nearby (3, 4 with more copies) for 35% damage. Arcs carry your other elements."},
	"insulate": {"kind": "rule", "rar": 1, "tags": [], "max": 2, "req": {}, "w": 1.0, "icon": "shield", "name": "Insulated Hull", "val": "Freeze/Stun/Shock -20%", "text": "Freeze, stun and shock hit the castle for 20% less time (a second copy: 40%)."},
	"antidote": {"kind": "rule", "rar": 1, "tags": [], "max": 2, "req": {}, "w": 1.0, "icon": "flame", "name": "Antidote Vents", "val": "Poison/Burn -20%", "text": "Poison and burning on the castle last 20% shorter and hurt 20% less (a second copy: 40%)."},
	"treads": {"kind": "rule", "rar": 1, "tags": [], "max": 2, "req": {}, "w": 1.0, "icon": "speed", "name": "Mud Treads", "val": "Slow -20%", "text": "Slowing effects on the castle last 20% shorter and slow you 20% less (a second copy: 40%)."},
	# ---- Shield Castle: the Energy Tower (fire is the only element it can carry; the rest is fire rate and the Storm Field skill) ----
	"supershock": {"kind": "rule", "rar": 3, "tags": ["Shield"], "only": "shield", "max": 2, "req": {"Shield": 3}, "w": 1.2, "icon": "star", "name": "Super Shock", "val": "Strike back: 2x bolt + shock", "text": "When a shooter lands a heavy hit on the castle (2%+ of max health), the tower strikes it with 2x a normal bolt and shocks it: stunned for 2 s (bosses 0.5 s) and +25% damage taken. Cooldown 8 s (5 s with a second copy)."},
	"surgecells": {"kind": "rule", "rar": 1, "tags": ["Shield"], "only": "shield", "max": 3, "req": {"Shield": 2}, "w": 1.6, "icon": "star", "name": "Surge Cells", "val": "Electrocharge +10% faster", "text": "The Electrocharge bar fills 10% faster per copy (tower bolts, shield hits and Super Shock all charge it)."},
	"overload": {"kind": "rule", "rar": 3, "tags": ["Shield"], "only": "shield", "max": 1, "req": {"Shield": 3}, "w": 1.1, "icon": "star", "name": "Overload Pulse", "val": "Full bar: shockwave", "text": "When the Electrocharge bar is full it discharges by itself: every mob in tower range takes 5x a tower bolt and is stunned for 0.6 s. The bar empties."},
	"grounded": {"kind": "rule", "rar": 2, "tags": ["Shield"], "only": "shield", "max": 2, "req": {"Shield": 2}, "w": 1.4, "icon": "walls", "name": "Grounded", "val": "Charged: +4 armor", "text": "While the Electrocharge bar is at least half full the castle has +4 armor (+8 with a second copy)."},
	"capacitor": {"kind": "rule", "rar": 1, "tags": ["Shield"], "only": "shield", "max": 4, "req": {"Shield": 1}, "w": 2.0, "icon": "damage", "name": "Capacitor Bank", "val": "Tower fire rate +8%", "text": "The Energy Tower fires 8% faster (up to +32% with four)."},
	"chargeup": {"kind": "rule", "rar": 2, "tags": ["Shield"], "only": "shield", "needs": "capacitor", "max": 2, "req": {"Shield": 2}, "w": 1.5, "icon": "star", "name": "Charge-Up", "val": "Ramps up to +30%", "text": "The longer the tower keeps firing, the faster it gets: +3% per volley, up to +30% (+60% with a second copy). It cools down when no mob is in range."},
	"stormfield": {"kind": "rule", "rar": 3, "tags": ["Shield"], "only": "shield", "max": 1, "req": {"Shield": 4}, "w": 1.2, "icon": "star", "name": "Storm Field", "val": "Aimed skill: key R", "text": "ACTIVE, skill key R (rebind in Settings): a circle follows your mouse, left click drops an electric field there for 5 s. Mobs inside take heavy lightning damage that ignores armor and are slowed by 40%. Right click cancels. Costs 40 Electrocharge, cooldown 12 s. Works together with the Aegis ultimate."},
	"stormwide": {"kind": "rule", "rar": 2, "tags": ["Shield"], "only": "shield", "needs": "stormfield", "max": 2, "req": {"Shield": 4}, "w": 1.4, "icon": "star", "name": "Wide Field", "val": "Storm Field +15% size", "text": "The Storm Field circle is 15% wider per copy."},
	"stormfast": {"kind": "rule", "rar": 2, "tags": ["Shield"], "only": "shield", "needs": "stormfield", "max": 2, "req": {"Shield": 4}, "w": 1.4, "icon": "star", "name": "Fast Recharge", "val": "Storm Field cooldown -10%", "text": "The Storm Field recharges 10% faster per copy."},
	"reach1": {"kind": "rule", "rar": 1, "tags": ["Shield"], "only": "shield", "max": 1, "req": {"Shield": 1}, "w": 1.8, "icon": "sight", "name": "Extended Coil", "val": "Tower range +5%", "text": "The Energy Tower reaches 5% farther. The first step of the range line: Long Coil and Far Coil follow."},
	"reach2": {"kind": "rule", "rar": 2, "tags": ["Shield"], "only": "shield", "needs": "reach1", "max": 1, "req": {"Shield": 2}, "w": 1.5, "icon": "sight", "name": "Long Coil", "val": "Tower range +8%", "text": "The Energy Tower reaches 8% farther (needs Extended Coil)."},
	"reach3": {"kind": "rule", "rar": 3, "tags": ["Shield"], "only": "shield", "needs": "reach2", "max": 1, "req": {"Shield": 3}, "w": 1.2, "icon": "sight", "name": "Far Coil", "val": "Tower range +10%", "text": "The Energy Tower reaches 10% farther (needs Long Coil). All three steps: +23%."},
	"tw_fire": {"kind": "rule", "rar": 2, "tags": ["Shield"], "only": "shield", "max": 3, "req": {"Shield": 2}, "w": 1.5, "icon": "flame", "name": "Plasma Coil", "val": "FIRE bolts", "text": "Fire: tower bolts burn mobs (30% of the bolt per second, 3 s) and deal 10% more."},
	# ---- Fortress Castle: thorns with an element ----
	"fort_fire": {"kind": "rule", "rar": 2, "tags": ["Armor"], "only": "fortress", "needs": "thorns", "max": 3, "req": {"Armor": 2}, "w": 1.4, "icon": "flame", "name": "Molten Plating", "val": "Thorns burn", "text": "Mobs hurt by your Thorns catch fire: 40% of the thorn damage per second for 3 s."},
	# ---- Drone Castle ----
	"stormdrone": {"kind": "rule", "rar": 3, "tags": ["Drone"], "only": "drone", "max": 2, "req": {"Drone": 3}, "w": 1.2, "icon": "star", "name": "Storm Drones", "val": "15% lightning strike", "text": "Each drone shot has a 15% chance (30% with a second copy) to call lightning that arcs through 3 mobs around the target."},
	"repairdrone": {"kind": "rule", "rar": 2, "tags": ["Drone"], "only": "drone", "max": 3, "req": {"Drone": 2}, "w": 1.5, "icon": "repair", "name": "Repair Drone", "val": "Heal 1.5% / 6 s", "text": "Every 6 s a drone patches the castle for 1.5% of its health (more per copy)."},
	"aegis": {"kind": "rule", "rar": 3, "tags": ["Shield"], "max": 1, "ult": true, "req": {"Shield": 4}, "w": 1.2, "icon": "sk_aegis", "name": "Sanctuary", "val": "Ultimate", "text": "ULTIMATE: for 4 s a holy light closes around the castle and nothing can hurt it. When it fades, the light bursts out: the shield refills and the mobs around you are blasted away. Cooldown 45 s. Only one ultimate per castle."},
}

static func ids() -> Array:
	return DATA.keys()

static func info(id: String) -> Dictionary:
	return DATA.get(id, {}) as Dictionary

static func valid(id: String) -> bool:
	return DATA.has(id)

static func name_of(id: String) -> String:
	return str(info(id).get("name", id))

static func icon_of(id: String) -> String:
	return str(info(id).get("icon", "star"))

static func tags_of(id: String) -> Array:
	return info(id).get("tags", []) as Array

static func is_evo(id: String) -> bool:
	return str(info(id).get("kind", "")) == "evo"

# ---- Weapon evolution: the weapon ladder runs through cards now ----
# The castle's build line is its type's first tag (Fire-rate for the Attack Castle, Armor for Fortress, ...). Evolving
# into a weapon needs Weapons.EVO_NEED cards of that line (the Void Gun also needs a relic). The evolution card then
# shows up in every level-up until it is taken. The tree branches (Weapons.NEXT): a fork offers two evolution cards.
const EVO_VOID_RELICS := 2

static func build_tag(b: Base) -> String:
	if CastleType.valid(b.ctype):
		var tg := CastleType.info(b.ctype)["tags"] as Array
		if not tg.is_empty():
			return str(tg[0])
	return ""

# The evolutions open to the castle right now (a fork gives two): [{id, tier, need, have, tag, relic, name}].
# Only castles with a type and a gun evolve through cards.
static func next_evos(b: Base) -> Array:
	var out: Array = []
	if b == null or not CastleType.valid(b.ctype) or not b.has_gun():
		return out
	var tg := build_tag(b)
	var have := int(tag_counts(b.cards).get(tg, 0))
	for t in Weapons.NEXT.get(b.weapon_tier, []):
		out.append({"id": "evo%d" % int(t), "tier": int(t), "need": int(Weapons.EVO_NEED[int(t)]), "have": have, "tag": tg, "relic": int(t) == Weapons.MAX_TIER, "chapter": int(Weapons.EVO_MIN_BIOME.get(int(t), 0)) + 1, "name": Weapons.name_of(int(t))})
	return out

# The evolution cards that can be offered right now.
static func evo_ready(b: Base) -> Array:
	var out: Array = []
	for e in next_evos(b):
		var ev: Dictionary = e
		if int(ev["have"]) < int(ev["need"]):
			continue
		if Enemy.terrain_biome + 1 < int(ev["chapter"]):
			continue                                       # the weapon opens in a later chapter
		if bool(ev["relic"]) and b.relics.size() < EVO_VOID_RELICS:
			continue
		out.append(str(ev["id"]))
	return out

# For an ordinary card: the evolutions it brings you closer to ([] when it does not count towards them).
static func evo_hint(b: Base, id: String) -> Array:
	if is_evo(id) or not valid(id):
		return []
	var opts := next_evos(b)
	if opts.is_empty() or str((opts[0] as Dictionary)["tag"]) == "" or not tags_of(id).has(str((opts[0] as Dictionary)["tag"])):
		return []
	return opts

static func is_rule(id: String) -> bool:
	return str(info(id).get("kind", "")) == "rule"

static func desc_of(id: String) -> String:
	return str(info(id).get("text", ""))

# The big line on a card: "+8%" for a stat card, a short effect for a rule card.
static func value_text(o: Dictionary) -> String:
	var id := str(o.get("id", ""))
	if is_rule(id) or is_evo(id):
		return Loc.t(str(info(id).get("val", "")))
	return Buffs.amount_text({"stat": str(info(id).get("stat", id)), "pts": int(o.get("pts", 0))})

# How many cards with each tag the castle holds: {tag: count}.
static func tag_counts(held: Dictionary) -> Dictionary:
	var out := {}
	for id in held.keys():
		if not DATA.has(id):
			continue
		for t in tags_of(str(id)):
			out[str(t)] = int(out.get(str(t), 0)) + int(held[id])
	return out

static func _unlocked(id: String, counts: Dictionary) -> bool:
	var req := info(id).get("req", {}) as Dictionary
	for t in req.keys():
		if int(counts.get(str(t), 0)) < int(req[t]):
			return false
	return true

static func _has_other_ult(held: Dictionary, id: String) -> bool:
	for k in held.keys():
		if str(k) != id and DATA.has(k) and (DATA[k] as Dictionary).has("ult") and int(held[k]) > 0:
			return true
	return false

# The ultimate the castle holds ("" when none) and its cooldown.
static func ult_of(held: Dictionary) -> String:
	for k in held.keys():
		if DATA.has(k) and (DATA[k] as Dictionary).has("ult") and int(held[k]) > 0:
			return str(k)
	return ""

static func ult_cd(id: String) -> float:
	match id:
		"rainfire":
			return RAIN_CD
		"phantom":
			return PHANTOM_CD
		"fortress":
			return FORT_CD
		"warden":
			return WARDEN_CD
		"droneswarm":
			return SWARM_CD
	return AEGIS_CD

# The Core card (the one card a castle's build stands on, see CastleType.core_of) is never left to luck: the first
# level-up always offers it, while the castle still has none its weight triples, and from the 4th pick on it is
# offered every single time. Counted from the picks made so far (the starter card is free), so it needs no save data.
const CORE_SURE_PICKS := 3

static func is_core(id: String) -> bool:
	return bool(info(id).get("core", false))

static func _picks_made(b: Base) -> int:
	var n := 0
	for k in b.cards.keys():
		n += int(b.cards[k])
	return maxi(n - 1, 0)

# The Core card to force into this offer, "" when none.
static func forced_core(b: Base) -> String:
	var id := CastleType.core_of(b.ctype)
	if id == "" or int(b.cards.get(id, 0)) >= CastleType.core_min_of(b.ctype):
		return ""
	var made := _picks_made(b)
	return id if (made == 0 or made >= CORE_SURE_PICKS) else ""

# Cards the castle can be offered right now, with their weights: [[id, weight]].
static func pool(b: Base) -> Array:
	var counts := tag_counts(b.cards)
	var cw: Dictionary = Buffs.WEIGHTS.get(b.cls, Buffs.WEIGHTS["standard"])
	var out: Array = []
	for id in DATA.keys():
		var sid := str(id)
		var d: Dictionary = DATA[id]
		if str(d["kind"]) == "evo":
			continue                                       # evolutions are added by offer() itself
		var mx := int(d["max"])
		if mx > 0 and int(b.cards.get(sid, 0)) >= mx:
			continue
		if not _unlocked(sid, counts):
			continue
		if d.has("laser") and b.weapon_tier != 4:
			continue                                       # Prism Lens only shows up for the Laser Gun
		if sid in ["hotbarrels", "rotors", "capacitor"] and b.atk_capped():
			continue                                       # attack speed is at its cap: no more cards of that kind
		if b.weapon_tier == 5 and Ammo.NON_VOID.has(sid):
			continue                                       # the Void Gun takes no Fire, Ice or Lightning
		if d.has("wt") and b.weapon_tier != int(d["wt"]):
			continue                                       # weapon cards (Void Gun, Rocket Launcher) only show up while that weapon is in your hands
		if d.has("excl") and int(b.cards.get(str(d["excl"]), 0)) > 0:
			continue                                       # fire and ice exclude each other
		if d.has("needs") and int(b.cards.get(str(d["needs"]), 0)) <= 0:
			continue                                       # Scorched Earth needs Fire, Glass Shards needs Ice
		if not CastleType.allows(b.ctype, sid, d):
			continue                                       # the castle type decides which cards can ever show up
		if d.has("ult") and _has_other_ult(b.cards, sid):
			continue                                       # one ultimate per castle: it lives in the ultimate slot
		var held := 0                                  # how much of its tags the castle already holds (offers lean that way)
		for t in d["tags"]:
			held = maxi(held, int(counts.get(str(t), 0)))
		var w := 0.0
		if str(d["kind"]) == "stat":
			var stat := str(d["stat"])
			w = float(cw.get(stat, 0))
			if stat == "autorate" and b.auto_rate_maxed():
				w = 0.0
			if stat == "attack" and b.atk_capped():
				w = 0.0
			w *= minf(1.0 + 0.15 * float(held), 2.5)
		else:
			w = float(d["w"]) * minf(1.0 + 0.3 * float(held), 3.0)
			if sid == CastleType.core_of(b.ctype) and int(b.cards.get(sid, 0)) < CastleType.core_min_of(b.ctype):
				w *= 3.0                                   # the Core card is never left to luck (see forced_core)
		if w > 0.0:
			out.append([sid, w])
	return out

# n different cards: [{"id", "stat", "pts", "rar"}].
static func offer(b: Base, n: int = 3) -> Array:
	var cand := pool(b)
	var wsum := 0.0
	for c in cand:
		wsum += float((c as Array)[1])
	var out: Array = []
	var evos := evo_ready(b)
	var want := maxi(n - evos.size(), 1)
	var forced := forced_core(b)
	while out.size() < want and not cand.is_empty():
		var r := randf() * wsum
		var pick := cand.size() - 1
		for i in cand.size():
			r -= float((cand[i] as Array)[1])
			if r <= 0.0:
				pick = i
				break
		if forced != "":
			for i in cand.size():
				if str((cand[i] as Array)[0]) == forced:
					pick = i                               # the Core card takes one of the slots
			forced = ""
		var chosen: Array = cand[pick]
		wsum -= float(chosen[1])
		cand.remove_at(pick)
		var id := str(chosen[0])
		var d := info(id)
		var rar := 0
		var pts := 0
		if str(d["kind"]) == "stat":
			var rr := randf() * 100.0
			for ri in Buffs.RARITY_W.size():
				rr -= float(Buffs.RARITY_W[ri])
				if rr < 0.0:
					rar = ri
					break
			pts = int((Buffs.PTS[str(d["stat"])] as Array)[rar])
		else:
			rar = int(d["rar"])
		out.append({"id": id, "stat": str(d.get("stat", id)), "pts": pts, "rar": rar})
	out.shuffle()                                          # the forced Core card must not always sit in the same slot
	for evo in evos:                                       # evolutions are always on offer (a fork shows both)
		out.insert(randi() % (out.size() + 1), {"id": str(evo), "stat": str(evo), "pts": 0, "rar": 3})
	while out.size() > n:
		out.remove_at(out.size() - 1)
	return out
