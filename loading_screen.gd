class_name LoadingScreen
extends Control

# Shown between the menu and the game scene, so the window never looks frozen. Starting a game used to stop the window for
# about four seconds: the game scene's scripts take a second to compile and the trees of the big maps three seconds to
# paint. Now both run on worker threads while this screen keeps animating, with a progress bar and a hint.
#   LoadingScreen.go(get_tree(), "res://main.tscn")

const BG_PATH := "res://art/menu_bg.png"
const MIN_SHOW := 0.45          # seconds: even a very quick load shows the bar long enough to be seen, not as a flicker
const FILL_SPEED := 2.0         # the bar can fill at most this fast (per second), so it never jumps

# One tip per load (English keys: they are translated when shown). All of them are true of the game as it is.
const HINTS := [
	"Every kill gives XP. Each new level lets you choose one of three cards.",
	"You can pay gold to reroll the cards offered at a level-up.",
	"Stat cards add a percentage; rule cards change how your castle fights.",
	"Collect cards of your build's tag and your weapon evolves.",
	"Rogue Castles are tough rivals, but they give a lot of XP and gold.",
	"Bosses move and dodge. Keep moving to avoid their big attacks.",
	"Nothing in the Stash is lost when your castle falls.",
	"On a map or in the Dungeon you lose 10% of your XP when you fall, but you keep your items and gold.",
	"In the hub, fly close to a building and click it to use it.",
]

static var target: String = "res://main.tscn"

static func go(tree: SceneTree, path: String) -> void:
	target = path
	tree.change_scene_to_file("res://loading.tscn")

# The progress bar: a slim bronze trough, a stepped pixel fill with a lit upper half and a shine that keeps moving, so it
# looks alive even when the load itself is waiting on something.
class Bar extends Control:
	var value: float = 0.0
	var _t: float = 0.0

	func _init() -> void:
		custom_minimum_size = Vector2(640.0, 46.0)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _draw() -> void:
		draw_style_box(PixelUI.slim(Color(0.03, 0.02, 0.02, 0.96), PixelUI.BRONZE), Rect2(Vector2.ZERO, size))
		var inner := Rect2(Vector2(13.0, 13.0), size - Vector2(26.0, 26.0))
		var w := floorf(inner.size.x * clampf(value, 0.0, 1.0) / 4.0) * 4.0            # steps of 4 px: a pixel-art bar
		if w <= 0.0:
			return
		var h := inner.size.y
		draw_rect(Rect2(inner.position, Vector2(w, h)), Color(0.78, 0.5, 0.14))
		draw_rect(Rect2(inner.position, Vector2(w, floorf(h * 0.45))), Color(1.0, 0.82, 0.35))
		draw_rect(Rect2(inner.position + Vector2(0.0, h - 4.0), Vector2(w, 4.0)), Color(0.5, 0.3, 0.08))
		# the shine: a light band that runs along the filled part
		var sx := fposmod(_t * 240.0, w + 140.0) - 70.0
		var x0 := clampf(sx, 0.0, w)
		var x1 := clampf(sx + 28.0, 0.0, w)
		if x1 > x0:
			draw_rect(Rect2(inner.position + Vector2(x0, 0.0), Vector2(x1 - x0, floorf(h * 0.45))), Color(1.0, 0.95, 0.7, 0.55))

var _bar: Bar
var _status: Label
var _t: float = 0.0
var _shown: float = 0.0
var _needs_trees: bool = true
var _finishing: bool = false

func _ready() -> void:
	PixelUI.setup(get_tree())
	theme = PixelUI.theme()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var bg := ColorRect.new()
	bg.color = Color(0.07, 0.10, 0.20)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	if ResourceLoader.exists(BG_PATH):                    # the menu's picture, darkened (it is in memory already)
		var pic := TextureRect.new()
		pic.texture = load(BG_PATH) as Texture2D
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		pic.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		add_child(pic)
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.015, 0.01, 0.62)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 22)
	col.custom_minimum_size = Vector2(760.0, 0.0)
	center.add_child(col)
	PixelUI.fit(col)                                      # follows the Menu size setting like every other screen

	var logo := PixelLogo.new()
	logo.set_k(0.9)
	col.add_child(logo)

	_status = Label.new()
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status.custom_minimum_size = Vector2(760.0, 40.0)
	_status.add_theme_font_size_override("font_size", PixelUI.mfs(30))
	_status.add_theme_color_override("font_color", PixelUI.GOLD)
	_status.add_theme_color_override("font_outline_color", Color(0.03, 0.02, 0.02))
	_status.add_theme_constant_override("outline_size", PixelUI.ol(4))
	col.add_child(_status)

	_bar = Bar.new()
	_bar.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	col.add_child(_bar)

	var hint := Label.new()
	hint.text = Loc.t(str(HINTS[randi() % HINTS.size()]))
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.custom_minimum_size = Vector2(700.0, 64.0)
	hint.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	hint.add_theme_font_size_override("font_size", PixelUI.mfs(22))
	hint.add_theme_color_override("font_color", PixelUI.CREAM)
	hint.add_theme_color_override("font_outline_color", Color(0.03, 0.02, 0.02))
	hint.add_theme_constant_override("outline_size", PixelUI.ol(3))
	col.add_child(hint)

	# the work: the game scene loads on worker threads, the trees of the big maps are painted on worker threads (the menu
	# started that already, so most of it is usually done by now). The hub shows no trees: it need not wait for them.
	_needs_trees = not GameState.hub_mode
	if _needs_trees:
		TreeArt.start_prewarm()
	ResourceLoader.load_threaded_request(target, "", true)
	_update_status()

func _update_status() -> void:
	_status.text = "%s%s   %d%%" % [Loc.t("Loading"), ".".repeat(int(_t * 3.0) % 4), int(_shown * 100.0)]

func _process(delta: float) -> void:
	if _finishing:
		return
	_t += delta
	TreeArt.pump(6)
	var prog: Array = []
	var st := ResourceLoader.load_threaded_get_status(target, prog)
	if st == ResourceLoader.THREAD_LOAD_FAILED or st == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
		_finishing = true
		get_tree().change_scene_to_file(target)           # the safety net: the plain, blocking way
		return
	var scene_p := 1.0 if st == ResourceLoader.THREAD_LOAD_LOADED else (float(prog[0]) if not prog.is_empty() else 0.0)
	var tree_p := TreeArt.progress() if _needs_trees else 1.0
	var goal := 0.5 * scene_p + 0.5 * tree_p
	_shown = minf(move_toward(_shown, goal, delta * FILL_SPEED), goal)
	_bar.value = _shown
	_update_status()
	if st == ResourceLoader.THREAD_LOAD_LOADED and (TreeArt.is_ready() or not _needs_trees) and _shown >= 0.995 and _t >= MIN_SHOW:
		_finish()

func _finish() -> void:
	_finishing = true
	_bar.value = 1.0
	_status.text = "%s   100%%" % Loc.t("Starting")
	var packed := ResourceLoader.load_threaded_get(target) as PackedScene
	# two frames are drawn first, so "Starting 100%" is on screen while the game scene builds (that still takes a moment)
	await get_tree().process_frame
	await get_tree().process_frame
	if packed == null:
		get_tree().change_scene_to_file(target)
	else:
		get_tree().change_scene_to_packed(packed)
