extends Control

const BG_PATH := "res://art/menu_bg.png"

var _main_box: VBoxContainer
var _diff_box: VBoxContainer
var _slot_box: VBoxContainer
var _castle_box: VBoxContainer
var _new_diff: int = 0
var _slot_mode: String = "load"      # what the slot list is open for: "load" a save or "new" game
var _slots: SaveSlotsPanel
const K := 1.0                     # launcher size factor (buttons, text, logo)
const PAGE_W := 860.0               # panel width: about 45% of the screen so the castle painting stays visible
const MAIN_BTN_W := 480.0           # main-menu and Back buttons: narrower than the panel and centred
const NARROW_W := 640.0             # panel width of the main and difficulty pages (the other pages need PAGE_W)
const WIDE_BTN_W := 780.0           # buttons with long labels (difficulty choice)
const BTN_H := 64.0                 # button height (the same as the pause menu)
var _panel: PanelContainer
var _stack: VBoxContainer
var _logo: Control
var _subtitle: Label
var _settings: SettingsPanel

func _ready() -> void:
	GameState.dungeon_mode = false
	GameState.map_mode = false
	GameState.hub_mode = false
	PixelUI.setup(get_tree())
	MobArt.prewarm()
	PixelFx.prewarm()                    # the shape atlas (a few milliseconds), so the first fight does not build it
	TreeArt.start_prewarm()              # paint the trees of the big maps now, while the menu is showing (about a second on the worker threads)
	Settings.load_and_apply()
	Cursors.set_mode(Cursors.Mode.ARROW)

	# Background: the floating castle painting (falls back to a dark gradient).
	var bg := ColorRect.new()
	bg.color = Color(0.07, 0.10, 0.20)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	if ResourceLoader.exists(BG_PATH):
		var pic := TextureRect.new()
		pic.texture = load(BG_PATH) as Texture2D
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		pic.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		add_child(pic)

	# The menu sits in a column on the left so the castle stays visible.
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 80)
	margin.add_theme_constant_override("margin_right", 60)
	add_child(margin)

	var left := CenterContainer.new()
	left.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	margin.add_child(left)

	var panel := PanelContainer.new()
	var sb := PixelUI.box(Color(0.07, 0.05, 0.04, 0.82), Color(0.85, 0.65, 0.2))
	sb.set_content_margin_all(34)
	panel.add_theme_stylebox_override("panel", sb)
	left.add_child(panel)
	_panel = panel

	var stack := VBoxContainer.new()
	stack.custom_minimum_size = Vector2(NARROW_W, 0)    # every page and button lines up on one width
	_stack = stack
	stack.add_theme_constant_override("separation", 22)
	panel.add_child(stack)

	var logo := PixelLogo.new()
	logo.set_k(0.9)
	_logo = logo
	stack.add_child(logo)

	var subtitle := Label.new()
	subtitle.text = "Grow your village into an Eye of End"
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.add_theme_font_size_override("font_size", PixelUI.mfs(int(22 * K)))
	subtitle.add_theme_color_override("font_color", Color(1.0, 0.88, 0.55))
	stack.add_child(subtitle)
	_subtitle = subtitle

	# ----- main buttons -----
	_main_box = VBoxContainer.new()
	_main_box.add_theme_constant_override("separation", 12)
	stack.add_child(_main_box)
	GameState.init_saves()
	_build_main()

	# ----- difficulty choice -----
	_diff_box = VBoxContainer.new()
	_diff_box.add_theme_constant_override("separation", 12)
	_diff_box.visible = false
	stack.add_child(_diff_box)
	_build_diff()

	# ----- castle type (the build you start with) -----
	_castle_box = VBoxContainer.new()
	_castle_box.add_theme_constant_override("separation", 14)
	_castle_box.visible = false
	stack.add_child(_castle_box)

	# ----- save slots (load or choose where a new game is saved) -----
	_slot_box = VBoxContainer.new()
	_slot_box.add_theme_constant_override("separation", 12)
	_slot_box.visible = false
	stack.add_child(_slot_box)
	_slots = SaveSlotsPanel.new()
	_slots.slot_picked.connect(_on_slot_picked)
	_slots.back_pressed.connect(func() -> void:
		if _slot_mode == "load":
			_show_main()
		else:
			_open_castle_select())
	_slots.changed.connect(_build_main)           # the Continue button follows the saves
	_slot_box.add_child(_slots)

	# ----- settings -----
	_settings = SettingsPanel.new()
	_settings.visible = false
	_settings.back_pressed.connect(_show_main)
	stack.add_child(_settings)
	if GameState.reopen_slots:
		GameState.reopen_slots = false
		_open_slots.call_deferred("load")

# A two-line button: the action in big letters and a smaller line under it (Continue, the difficulty choice).
func _button2(title: String, sub: String, handler: Callable, width: float) -> Button:
	var b := Button.new()
	b.text = ""
	b.custom_minimum_size = Vector2(width, 84.0)
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	if not handler.is_null():
		b.pressed.connect(handler)
	var v := VBoxContainer.new()
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 2)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(v)
	var t := Label.new()
	t.text = Loc.t(title)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.add_theme_font_size_override("font_size", PixelUI.mfs(int(28 * K)))
	t.add_theme_color_override("font_color", PixelUI.CREAM)
	t.add_theme_color_override("font_outline_color", Color(0.03, 0.02, 0.02))
	t.add_theme_constant_override("outline_size", PixelUI.ol(3))
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	t.clip_text = true
	v.add_child(t)
	var s := Label.new()
	s.text = sub
	s.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	s.add_theme_font_size_override("font_size", TextFit.best_size(PixelUI.ui_font(), sub, PixelUI.mfs(int(18 * K)), width - 28.0))
	s.add_theme_color_override("font_color", Color(0.86, 0.8, 0.66))
	s.add_theme_color_override("font_outline_color", Color(0.03, 0.02, 0.02))
	s.add_theme_constant_override("outline_size", PixelUI.ol(3))
	s.mouse_filter = Control.MOUSE_FILTER_IGNORE
	s.clip_text = true
	v.add_child(s)
	return b

func _button(text: String, handler: Callable, width: float = 0.0) -> Button:
	var b := Button.new()
	b.text = text
	b.add_theme_font_size_override("font_size", PixelUI.mfs(int(28 * K)))
	if width > 0.0:
		b.custom_minimum_size = Vector2(width, BTN_H)
		b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	else:
		b.custom_minimum_size = Vector2(0, BTN_H)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.alignment = HORIZONTAL_ALIGNMENT_CENTER
	if not handler.is_null():
		b.pressed.connect(handler)
	return b

func _build_diff() -> void:
	for c in _diff_box.get_children():
		_diff_box.remove_child(c)
		c.queue_free()
	_diff_box.add_child(PixelTitle.make("Choose your difficulty", int(30 * K)))
	_diff_box.add_child(_button2("Beginner", Loc.t("The standard experience"), _pick_difficulty.bind(0), 700.0))
	_diff_box.add_child(_button2("I Hate Myself", Loc.t("Denser waves, more rivals, double gold"), _pick_difficulty.bind(1), 700.0))
	_diff_box.add_child(_button("Back", _show_main, MAIN_BTN_W))

# The pages are built with already translated text (buttons with two lines, "Slot 1 - Wave 22"), which cannot be translated
# again by itself: when the language changes, build the pages that are made of such text once more.
func _notification(what: int) -> void:
	if what != NOTIFICATION_TRANSLATION_CHANGED or _main_box == null or _diff_box == null:
		return
	_build_main()
	_build_diff()
	if _castle_box.visible:
		_open_castle_select()                 # (the slot list builds itself again, see SaveSlotsPanel)

func _build_main() -> void:
	for c in _main_box.get_children():
		_main_box.remove_child(c)
		c.queue_free()
	var newest := GameState.newest_slot()
	if newest >= 0:
		var info := GameState.slot_info(newest)
		var sub := "%s  -  %s %d" % [GameState.display_name(newest, info), Loc.t("Wave"), int(info["level"])]
		_main_box.add_child(_button2("Continue", sub, _load_slot.bind(newest), MAIN_BTN_W))
		_main_box.add_child(_button("Load Game", _open_slots.bind("load"), MAIN_BTN_W))
	_main_box.add_child(_button("New Game", _on_new_game, MAIN_BTN_W))
	_main_box.add_child(_button2("The Hub", Loc.t("New mode"), _on_expedition, MAIN_BTN_W))
	_main_box.add_child(_button("Settings", _on_settings, MAIN_BTN_W))
	_main_box.add_child(_button("Quit", _on_quit, MAIN_BTN_W))

# The finished trees become textures here, a few per frame, until all of them are there.
func _process(_delta: float) -> void:
	if TreeArt.is_busy():
		TreeArt.pump(4)

# Shows exactly one page (main, difficulty, slots, settings) and hides all the others.
func _show_page(page: Control) -> void:
	for p: Control in [_main_box, _diff_box, _castle_box, _slot_box, _settings]:
		p.visible = p == page
	# the big logo only shows on the first two pages, so the settings and save lists never run off the screen
	var show_logo := page == _main_box or page == _diff_box
	_stack.custom_minimum_size.x = NARROW_W if show_logo else PAGE_W      # the first two pages are narrow, like the pause menu
	_logo.visible = show_logo
	_subtitle.visible = show_logo
	_panel.reset_size.call_deferred()        # shrink the panel to the page that is showing now (it never shrank back before)

func _show_main() -> void:
	_show_page(_main_box)

func _on_new_game() -> void:
	Sfx.play("click")
	_show_page(_diff_box)

func _pick_difficulty(difficulty: int) -> void:
	Sfx.play("click")
	_new_diff = difficulty
	_open_castle_select()

# Pick the castle type for the new game: previews of every build, only the unlocked ones can be chosen.
func _open_castle_select() -> void:
	_show_page(_castle_box)
	for c in _castle_box.get_children():
		_castle_box.remove_child(c)
		c.queue_free()
	_castle_box.add_child(PixelTitle.make("Choose your castle", int(30 * K)))
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 14)
	grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_castle_box.add_child(grid)
	for tid: String in CastleType.IDS:
		var card := CastleTypeCard.new()
		card.setup(tid)
		card.picked.connect(_pick_castle)
		grid.add_child(card)
	_castle_box.add_child(_button("Back", _on_new_game, MAIN_BTN_W))

func _pick_castle(id: String) -> void:
	Sfx.play("click")
	CastleType.selected = id
	_open_slots("new")

# The save slots (see SaveSlotsPanel). mode "load": pick a save to play. mode "new": pick where the new game is saved.
func _open_slots(mode: String) -> void:
	_slot_mode = mode
	_show_page(_slot_box)
	_slots.open(mode, "Load which save?" if mode == "load" else "Save the new game in which slot?")

func _on_slot_picked(slot: int, save_name: String) -> void:
	if _slot_mode == "load":
		_load_slot(slot)
	else:
		_start_new(slot, save_name)

func _start_new(slot: int, save_name: String) -> void:
	Sfx.play("click")
	GameState.difficulty = _new_diff
	GameState.current_slot = slot
	GameState.save_name = save_name
	GameState.pending_load = {}
	LoadingScreen.go(get_tree(), "res://main.tscn")

func _load_slot(slot: int) -> void:
	Sfx.play("click")
	var save := GameState.read_slot(slot)
	if save.is_empty():
		return
	GameState.difficulty = clampi(int(save.get("difficulty", 0)), 0, 1)
	GameState.current_slot = slot
	GameState.save_name = GameState.clean_name(str(save.get("name", "")))
	GameState.pending_load = save
	LoadingScreen.go(get_tree(), "res://main.tscn")

# Phase 2: the safe hub with its own profile (castle, gold, inventory, stash). Maps are entered from the Map Table.
func _on_expedition() -> void:
	Sfx.play("click")
	GameState.difficulty = 0
	GameState.current_slot = -1
	GameState.save_name = ""
	GameState.pending_load = {}
	GameState.dungeon_mode = false
	GameState.map_mode = false
	GameState.hub_mode = true
	LoadingScreen.go(get_tree(), "res://main.tscn")

func _on_settings() -> void:
	Sfx.play("click")
	_show_page(_settings)

func _on_quit() -> void:
	get_tree().quit()
