class_name PlayLog
extends RefCounted

# A play-session recorder for testing: one text file per app launch in user://playlogs/ (Godot's user data folder,
# "Castle in the Sky/playlogs"). It writes what happens (waves, cards, big hits, deaths), a snapshot every few
# seconds (HP, shield, charge, mobs, FPS, memory) and every engine error or warning, so a play session can be
# reviewed afterwards without watching it. Costs one short line per event; nothing is sent anywhere.

const DIR := "user://playlogs"
const MAX_REPEATS := 3                      # the same error line is logged this many times, then hidden

static var _file: FileAccess = null
static var _t0: int = 0
static var _path: String = ""
static var _mutex: Mutex = Mutex.new()
static var _pending: PackedStringArray = PackedStringArray()
static var _seen: Dictionary = {}
static var _logger: Capture = null

# Collects errors and warnings from every thread; the main thread writes them out.
class Capture extends Logger:
	func _log_error(function: String, file: String, line: int, code: String, rationale: String, _editor_notify: bool, error_type: int, _backtraces: Array[ScriptBacktrace]) -> void:
		PlayLog._push_error(function, file, line, code, rationale, error_type)

	func _log_message(_message: String, _error: bool) -> void:
		pass

static func path() -> String:
	return ProjectSettings.globalize_path(_path) if _path != "" else ""

static func _ensure() -> bool:
	if _file != null:
		return true
	DirAccess.make_dir_recursive_absolute(DIR)
	var stamp := Time.get_datetime_string_from_system().replace(":", "-").replace("T", "_")
	_path = "%s/play_%s.log" % [DIR, stamp]
	_file = FileAccess.open(_path, FileAccess.WRITE)
	if _file == null:
		_path = ""
		return false
	_t0 = Time.get_ticks_msec()
	_file.store_line("Castle in the Sky play log  %s" % Time.get_datetime_string_from_system())
	_file.store_line("version %s   engine %s   %s   debug=%s" % [str(ProjectSettings.get_setting("application/config/version", "?")), str(Engine.get_version_info().get("string", "?")), OS.get_name(), str(OS.is_debug_build())])
	_file.store_line("gpu %s   window %s   menu_font=%s" % [RenderingServer.get_video_adapter_name(), str(DisplayServer.window_get_size()), Settings.menu_font])
	_file.store_line("---")
	_file.flush()
	_logger = Capture.new()
	OS.add_logger(_logger)
	return true

static func _stamp() -> String:
	var s := (Time.get_ticks_msec() - _t0) / 1000
	return "%02d:%02d" % [s / 60, s % 60]

static func event(tag: String, msg: String = "") -> void:
	if not _ensure():
		return
	_flush_pending()
	_file.store_line("[%s] %-11s %s" % [_stamp(), tag, msg])
	_file.flush()

static func _flush_pending() -> void:
	_mutex.lock()
	var lines := _pending.duplicate()
	_pending.clear()
	_mutex.unlock()
	for l in lines:
		_file.store_line(l)

static func _push_error(function: String, file: String, line: int, code: String, rationale: String, error_type: int) -> void:
	var key := "%s:%d" % [file, line]
	_mutex.lock()
	var n := int(_seen.get(key, 0)) + 1
	_seen[key] = n
	if n <= MAX_REPEATS:
		var kind := "WARNING" if error_type == 1 else ("SCRIPT ERR" if error_type == 2 else ("SHADER ERR" if error_type == 3 else "ERROR"))
		var why := rationale if rationale != "" else code
		var tail := "   (more of these hidden)" if n == MAX_REPEATS else ""
		_pending.append("[%s] %-11s %s:%d %s: %s%s" % [_stamp(), kind, file.get_file(), line, function, why.replace("\n", " "), tail])
	_mutex.unlock()

# the game window was closed or the scene left
static func leave(why: String) -> void:
	if _file != null:
		event("LEAVE", why)
