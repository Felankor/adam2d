class_name Prof
extends RefCounted

# A tiny profiler for the play log: how long each kind of node spent in _process and _draw (script time, in
# microseconds), averaged per frame. The FPS_DIP lines of the play log print the biggest ones.
static var _us: Dictionary = {}
static var _calls: Dictionary = {}
static var frames: int = 0

static func add(key: String, us: int) -> void:
	_us[key] = int(_us.get(key, 0)) + us
	_calls[key] = int(_calls.get(key, 0)) + 1

static func tick() -> void:
	frames += 1
	if frames > 900:                       # no dip for a while: start a fresh window
		reset()

static func reset() -> void:
	_us.clear()
	_calls.clear()
	frames = 0

# "Enemy.draw=9.1ms(95) Projectile.process=4.2ms(180) ..." per frame, biggest first; clears the window.
static func report(top: int = 8) -> String:
	var rows: Array = []
	var n := maxi(frames, 1)
	var total := 0.0
	for k in _us.keys():
		total += float(_us[k]) / 1000.0 / float(n)
		rows.append([float(_us[k]) / 1000.0 / float(n), float(_calls[k]) / float(n), str(k)])
	rows.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) > float(b[0]))
	var out := " TOTAL=%.1fms |" % total
	for i in mini(top, rows.size()):
		out += " %s=%.1fms(%d)" % [rows[i][2], rows[i][0], int(rows[i][1])]
	reset()
	return out