extends SceneTree

# Bakes the big bounded map of a chapter into res://maps/ (run it once, or after the map code changes):
#   Godot --headless --path <project> --script res://tools/bake_maps.gd -- 0
# The argument is the biome number (0 = Greenland). It writes map_<b>.png (the picture) and map_<b>_solid.png (white where
# the ground is water / lava / ice: walking mobs avoid it). The map is MAP_W x MAP_H picture pixels at Backdrop.WORLD_PX
# world units each.

const MAP_W := 1920
const MAP_H := 1080

func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var b := int(args[0]) if args.size() > 0 else 0
	var t0 := Time.get_ticks_msec()
	var res := Backdrop.build_map(b, MAP_W, MAP_H)
	var img: Image = res["img"]
	var solid: PackedByteArray = res["solid"]
	var mask := Image.create(MAP_W, MAP_H, false, Image.FORMAT_L8)
	var raw := PackedByteArray()
	raw.resize(MAP_W * MAP_H)
	for i in raw.size():
		raw[i] = solid[i]          # the water class byte (see water.gd)
	mask = Image.create_from_data(MAP_W, MAP_H, false, Image.FORMAT_L8, raw)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://maps"))
	var e1 := img.save_png("res://maps/map_%d.png" % b)
	var e2 := mask.save_png("res://maps/map_%d_solid.png" % b)
	# the scenery (trees, bushes, rocks): [kind, x, y] in picture pixels, streamed in as real pieces near the castle (see MapProps)
	var pf := FileAccess.open("res://maps/map_%d_props.json" % b, FileAccess.WRITE)
	if pf != null:
		pf.store_string(JSON.stringify({"w": MAP_W, "h": MAP_H, "props": res["props"]}))
		pf.close()
	print("baked map %d: %dx%d  png=%d mask=%d  %.1f s" % [b, MAP_W, MAP_H, e1, e2, float(Time.get_ticks_msec() - t0) / 1000.0])
	quit()
