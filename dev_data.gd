class_name DevData
extends RefCounted

# Test runs must never touch the player's real saves. Started with the user argument `--dev` (Godot: `-- --dev`),
# every save file lives under user://dev/ instead of user://. The first time that folder is used it is filled with a
# copy of the real saves, profile and settings, so a test starts from a real, well-advanced game.

const FILES := ["settings.cfg", "hub_profile.json", "hub_profile.json.bak", "castle_unlocks.json"]

static var _seeded: bool = false

static func active() -> bool:
	return OS.get_cmdline_user_args().has("--dev")

# user://<name>, or user://dev/<name> in a dev run.
static func p(name: String) -> String:
	if not active():
		return "user://" + name
	_seed()
	return "user://dev/" + name

static func _seed() -> void:
	if _seeded:
		return
	_seeded = true
	DirAccess.make_dir_recursive_absolute("user://dev/saves")
	for f in FILES:
		if FileAccess.file_exists("user://" + f) and not FileAccess.file_exists("user://dev/" + f):
			DirAccess.copy_absolute("user://" + f, "user://dev/" + f)
	var src := DirAccess.open("user://saves")
	if src == null:
		return
	for f in src.get_files():
		if not FileAccess.file_exists("user://dev/saves/" + f):
			DirAccess.copy_absolute("user://saves/" + f, "user://dev/saves/" + f)
