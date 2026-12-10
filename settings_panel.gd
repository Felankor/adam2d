class_name SettingsPanel
extends VBoxContainer

# Reusable settings screen (main menu + in-game pause menu).
# Three sections: Game, Sounds, Controls.
signal back_pressed
signal edit_hud_pressed
var show_edit_hud: bool = false      # only the in-game pause menu can open the HUD editor

var _key_buttons: Dictionary = {}
var _waiting: String = ""
var _pages: Array[Control] = []
var _tab_buttons: Array[Button] = []

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	custom_minimum_size = Vector2(LABEL_W + CTRL_W + 16.0, 0)
	add_theme_constant_override("separation", 14)

	add_child(PixelTitle.make("SETTINGS", 40))

	# Section tabs
	var tabs := HBoxContainer.new()
	tabs.alignment = BoxContainer.ALIGNMENT_CENTER
	tabs.add_theme_constant_override("separation", 8)
	add_child(tabs)
	var names := ["Game", "Sounds", "Controls"]
	for i in names.size():
		var tb := Button.new()
		tb.text = names[i]
		tb.toggle_mode = true
		tb.focus_mode = Control.FOCUS_NONE
		tb.custom_minimum_size = Vector2(210, 52)
		tb.add_theme_font_size_override("font_size", PixelUI.mfs(22))
		tb.pressed.connect(_show_page.bind(i))
		tabs.add_child(tb)
		_tab_buttons.append(tb)

	_pages.append(_build_game_page())
	_pages.append(_build_sound_page())
	_pages.append(_build_controls_page())
	for p in _pages:
		add_child(p)

	add_child(_button("Back", _on_back))
	_show_page(0)
	_refresh()

# A container keeps the biggest size it ever had, so after a tab change the panel around the settings is shrunk to what the visible tab needs.
func _shrink_to_fit() -> void:
	if not is_inside_tree():
		return
	reset_size()
	var n: Node = get_parent()
	while n != null:
		if n is PanelContainer:
			(n as Control).reset_size()
			break
		n = n.get_parent()

func _show_page(index: int) -> void:
	_waiting = ""
	for i in _pages.size():
		_pages[i].visible = (i == index)
		_tab_buttons[i].button_pressed = (i == index)
	_refresh()
	_shrink_to_fit.call_deferred()
	_shrink_late()

# TextFit shrinks fonts one frame later; shrinking the panel again after that gives the same compact size you would otherwise only get after touching a slider.
func _shrink_late() -> void:
	if not is_inside_tree():
		return
	await get_tree().process_frame
	await get_tree().process_frame
	_shrink_to_fit()

# ---------- pages ----------

const LABEL_W := 340.0             # every row: the name on the left in a column of one width ...
const CTRL_W := 320.0              # ... and the control on the right in a column of one width
const ROW_H := 46.0
const FS := 20                    # one size for every name: wide enough that none of them has to step down to a smaller font

# One settings row: a name (with an optional tooltip) and the control on the right, all rows lined up the same way.
func _row(label_text: String, control: Control, tip: String = "") -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	var label := Label.new()
	label.text = label_text
	label.custom_minimum_size = Vector2(LABEL_W, ROW_H)
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", PixelUI.mfs(FS))
	label.add_theme_color_override("font_outline_color", Color(0.03, 0.02, 0.02))
	label.add_theme_constant_override("outline_size", PixelUI.ol(3))
	label.set_meta("fit", "shrink")
	if tip != "":
		label.mouse_filter = Control.MOUSE_FILTER_STOP
		Tip.attach(label, label_text, tip)
	row.add_child(label)
	control.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(control)
	return row

func _toggle_row(label_text: String, on: bool, handler: Callable, tip: String = "") -> HBoxContainer:
	var cb := CheckButton.new()
	cb.focus_mode = Control.FOCUS_NONE
	cb.button_pressed = on
	cb.toggled.connect(handler)
	cb.size_flags_horizontal = Control.SIZE_SHRINK_END
	cb.custom_minimum_size = Vector2(0, ROW_H)
	return _row(label_text, cb, tip)

func _option_row(label_text: String, items: Array, selected: int, handler: Callable, tip: String = "") -> HBoxContainer:
	var opt := OptionButton.new()
	opt.focus_mode = Control.FOCUS_NONE
	opt.custom_minimum_size = Vector2(CTRL_W, ROW_H)
	opt.add_theme_font_size_override("font_size", PixelUI.mfs(22))
	for n in items:
		opt.add_item(str(n))
	opt.selected = maxi(selected, 0)
	opt.item_selected.connect(handler)
	return _row(label_text, opt, tip)

var _res_opt: HBoxContainer

func _build_game_page() -> VBoxContainer:
	var page := VBoxContainer.new()
	page.add_theme_constant_override("separation", 12)
	page.add_child(_toggle_row("Fullscreen", Settings.fullscreen, _on_fullscreen))
	_res_opt = _option_row("Resolution", Settings.RES_NAMES, Settings.resolution, func(idx: int) -> void:
		Settings.set_resolution(idx)
		Sfx.play("click"), "The size of the game window (720p, 1080p, 1440p, 4K). Picking one leaves fullscreen. A size bigger than your screen is shrunk to fit. If the text is hard to read, raise HUD size and Menu size below.")
	page.add_child(_res_opt)
	page.add_child(_toggle_row("Autosave", Settings.autosave, func(on: bool) -> void:
		Settings.autosave = on
		Settings.save(), "Saves the game automatically at the start of every wave."))
	page.add_child(_toggle_row("Laser sight", Settings.laser_sight, func(on: bool) -> void:
		Settings.laser_sight = on
		Settings.save(), "Draws a red line from your castle along your aim, so you can see where your shots will go. It is only a visual aid."))
	page.add_child(_slider_row("HUD size", Settings.hud_scale, _on_hud_scale, 0.6, 1.6, true))
	page.add_child(_slider_row("Menu size", Settings.menu_scale, _on_menu_scale, 0.6, 1.2, true))
	var fonts: Array = []
	for fid: String in HudFonts.IDS:
		fonts.append(str(HudFonts.NAMES[fid]))
	page.add_child(_option_row("Menu font", fonts, HudFonts.IDS.find(Settings.menu_font), func(idx: int) -> void:
		Settings.menu_font = HudFonts.IDS[idx]
		Settings.save()
		Sfx.play("click"), "The font of the menus. It applies after a restart."))
	page.add_child(_slider_row("Screen shake", Settings.shake_scale, _on_shake, 0.0, 1.0, true))
	page.add_child(_slider_row("Screen flashes", Settings.flash_scale, _on_flash, 0.0, 1.0, true))
	page.add_child(_option_row("Language", Loc.LANG_NAMES, Loc.LANGS.find(Settings.language), _on_language))
	if show_edit_hud:
		page.add_child(_button("Edit HUD layout", func() -> void:
			Sfx.play("click")
			edit_hud_pressed.emit()))
	else:
		var gap := Control.new()
		gap.custom_minimum_size = Vector2(0, 10)
		page.add_child(gap)
		var hud_hint := Label.new()
		hud_hint.text = "Edit the HUD layout while playing: Esc > Settings > Edit HUD layout"
		hud_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		hud_hint.add_theme_font_size_override("font_size", PixelUI.mfs(20))
		hud_hint.add_theme_color_override("font_color", Color(0.82, 0.76, 0.62))
		hud_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		hud_hint.custom_minimum_size = Vector2(LABEL_W + CTRL_W, 0)
		page.add_child(hud_hint)
	return page

func _build_sound_page() -> VBoxContainer:
	var page := VBoxContainer.new()
	page.add_theme_constant_override("separation", 12)
	page.add_child(_toggle_row("Mute all sounds", Settings.muted, _on_mute))
	page.add_child(_slider_row("Master volume", Settings.volume, _on_volume, 0.0, 1.0, true))
	page.add_child(_slider_row("Effects volume", Settings.sfx_volume, _on_sfx_volume, 0.0, 1.0, true))
	page.add_child(_slider_row("Music volume", Settings.music_volume, _on_music_volume, 0.0, 1.0, true))
	return page

func _build_controls_page() -> VBoxContainer:
	var page := VBoxContainer.new()
	page.add_theme_constant_override("separation", 8)
	var hint := Label.new()
	hint.text = "Click a key, then press the new key (Esc cancels)"
	hint.add_theme_font_size_override("font_size", PixelUI.mfs(20))
	hint.add_theme_color_override("font_color", Color(0.82, 0.76, 0.62))
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	page.add_child(hint)
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 6)
	page.add_child(gap)

	for action in Keybinds.ORDER:
		var a: String = action
		var kb := Button.new()
		kb.focus_mode = Control.FOCUS_NONE
		kb.custom_minimum_size = Vector2(CTRL_W, ROW_H)
		kb.add_theme_font_size_override("font_size", PixelUI.mfs(22))
		kb.pressed.connect(_on_rebind.bind(a))
		page.add_child(_row(Keybinds.label_of(a), kb))
		_key_buttons[a] = kb

	page.add_child(_button("Reset controls to default", _on_reset))
	return page

func _slider_row(label_text: String, value: float, handler: Callable, lo: float = 0.0, hi: float = 1.0, show_pct: bool = true) -> HBoxContainer:
	var inner := HBoxContainer.new()
	inner.add_theme_constant_override("separation", 12)
	var sl := HSlider.new()
	sl.min_value = lo
	sl.max_value = hi
	sl.step = 0.05
	sl.value = value
	sl.focus_mode = Control.FOCUS_NONE
	sl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	sl.custom_minimum_size = Vector2(CTRL_W - 90.0, 28)
	sl.value_changed.connect(handler)
	sl.drag_ended.connect(_on_slider_done)
	inner.add_child(sl)
	var pct := Label.new()
	pct.text = "%d%%" % roundi(value * 100.0)
	pct.custom_minimum_size = Vector2(78, 0)
	pct.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	pct.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	pct.add_theme_font_size_override("font_size", PixelUI.mfs(22))
	pct.add_theme_color_override("font_color", PixelUI.GOLD)
	pct.visible = show_pct
	inner.add_child(pct)
	sl.value_changed.connect(func(v: float) -> void: pct.text = "%d%%" % roundi(v * 100.0))
	return _row(label_text, inner)

func _button(text: String, handler: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(440, 60)
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	b.add_theme_font_size_override("font_size", PixelUI.mfs(26))
	b.pressed.connect(handler)
	return b

# ---------- handlers ----------

func _refresh() -> void:
	for a in _key_buttons:
		var kb: Button = _key_buttons[a]
		kb.text = "Press a key..." if a == _waiting else Keybinds.key_text(a)

func _on_rebind(action: String) -> void:
	_waiting = action
	_refresh()

func _input(event: InputEvent) -> void:
	if _waiting == "" or not is_visible_in_tree():
		return
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	get_viewport().set_input_as_handled()
	if key.keycode != KEY_ESCAPE:
		Keybinds.set_key(_waiting, key.keycode)
		Settings.save()
	_waiting = ""
	_refresh()

func _on_reset() -> void:
	_waiting = ""
	Keybinds.reset_defaults()
	Settings.save()
	_refresh()

func _on_language(index: int) -> void:
	Settings.language = str(Loc.LANGS[index])
	Loc.set_language(Settings.language)
	Settings.save()

func _on_fullscreen(on: bool) -> void:
	Settings.fullscreen = on
	if not on:
		Settings._res_dirty = true
	Settings.apply()
	Settings.save()

func _on_mute(on: bool) -> void:
	Settings.muted = on
	Settings.apply()
	Settings.save()

func _on_volume(v: float) -> void:
	Settings.volume = v
	Settings.apply()

func _on_sfx_volume(v: float) -> void:
	Settings.sfx_volume = v

func _on_music_volume(v: float) -> void:
	Settings.music_volume = v
	Music.refresh_volume()

func _on_hud_scale(v: float) -> void:
	Settings.hud_scale = v

func _on_menu_scale(v: float) -> void:
	Settings.menu_scale = v

func _on_shake(v: float) -> void:
	Settings.shake_scale = v

func _on_flash(v: float) -> void:
	Settings.flash_scale = v

func _on_slider_done(_changed: bool) -> void:
	PixelUI.refit()
	Settings.save()
	Sfx.play("hit")

func _on_back() -> void:
	_waiting = ""
	Settings.save()
	back_pressed.emit()
