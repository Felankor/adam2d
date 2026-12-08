class_name PauseMenu
extends Control

# Opened with Esc while playing: Resume, Save, Settings, Help, Quit to Main Menu.
signal resume_requested
signal save_requested
signal save_to_slot_requested(slot: int, save_name: String)     # a slot (and a name for it) was picked in the Save window
signal quit_requested
signal edit_hud_requested

var _main_box: VBoxContainer
var base_ref: Base = null          # set by the game: the castle whose cards are shown below the buttons
var _hist: Control = null
var _status: Label
var _quit_btn: Button
var _settings: SettingsPanel
var _help: HelpPanel
var _slots: SaveSlotsPanel
var _quit_armed: bool = false
var _quit_text: String = "Quit to Main Menu"
var _quit_armed_text: String = "Click again to confirm"
var _quit_warn: String = "Unsaved progress is lost"      # shown on the status line while the button is armed (too long for the button itself)

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	theme = PixelUI.theme()       # the bronze buttons and the pixel font (a Control under a CanvasLayer may not inherit it)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false

	var dim := ColorRect.new()
	dim.color = Color(0.03, 0.02, 0.01, 0.7)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var panel := PanelContainer.new()
	var sb := PixelUI.box(PixelUI.WIN_BG, PixelUI.BRONZE)
	sb.set_content_margin_all(34)
	panel.add_theme_stylebox_override("panel", sb)
	center.add_child(panel)
	PixelUI.fit(panel)

	var holder := VBoxContainer.new()
	panel.add_child(holder)

	_main_box = VBoxContainer.new()
	_main_box.add_theme_constant_override("separation", 12)
	_main_box.custom_minimum_size = Vector2(640, 0)          # the window is as wide as this, not as wide as its longest text
	holder.add_child(_main_box)

	_main_box.add_child(PixelTitle.make("PAUSED", 42))

	_main_box.add_child(_button("Resume", _on_resume))
	_main_box.add_child(_button("Save", _on_save))
	_main_box.add_child(_button("Settings", _on_settings))
	_main_box.add_child(_button("Help", _on_help))
	_quit_btn = _button("Quit to Main Menu", _on_quit)
	_main_box.add_child(_quit_btn)

	_status = Label.new()
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status.add_theme_font_size_override("font_size", PixelUI.mfs(22))
	_status.add_theme_color_override("font_color", PixelUI.GOOD)
	_status.custom_minimum_size = Vector2(560, 40)
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_main_box.add_child(_status)

	_settings = SettingsPanel.new()
	_settings.show_edit_hud = true
	_settings.edit_hud_pressed.connect(func() -> void: edit_hud_requested.emit())
	_settings.visible = false
	_settings.back_pressed.connect(_show_main)
	holder.add_child(_settings)

	_help = HelpPanel.new()
	_help.visible = false
	_help.back_pressed.connect(_show_main)
	holder.add_child(_help)

	_slots = SaveSlotsPanel.new()
	_slots.visible = false
	_slots.back_pressed.connect(_show_main)
	_slots.slot_picked.connect(func(slot: int, save_name: String) -> void:
		_show_main()
		save_to_slot_requested.emit(slot, save_name))
	holder.add_child(_slots)

const BUTTON_TIPS := {
	"Resume": "Closes this menu and goes back to the game.",
	"Save": "Saves the game. Pick a slot and give the save a name.",
	"Settings": "Graphics, sound, controls and the HUD editor.",
	"Help": "How the game works: controls, weapons, enemies and more.",
	"Quit to Main Menu": "Leaves the game for the main menu. Click twice to confirm.",
}

func _button(text: String, handler: Callable) -> Button:
	var b := Button.new()
	b.text = text
	if BUTTON_TIPS.has(text):
		Tip.attach(b, text, str(BUTTON_TIPS[text]))
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(600, 60)
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER       # a button is as wide as its label needs, centred (not edge to edge)
	b.add_theme_font_size_override("font_size", PixelUI.mfs(28))
	b.pressed.connect(handler)
	return b

func open() -> void:
	if _hist != null and is_instance_valid(_hist):
		_hist.queue_free()
	_hist = null
	if base_ref != null and not base_ref.card_log.is_empty():
		_hist = CardHistory.make(base_ref, 600.0, 186.0)
		_main_box.add_child(_hist)
	visible = true
	_status.text = ""
	_show_main()

func close() -> void:
	visible = false
	_show_main()

# Returns true if it handled "back" itself (closing the settings page).
func go_back() -> bool:
	if _settings.visible or _help.visible or _slots.visible:
		_show_main()
		return true
	return false

# The Save window: pick the slot to save the running game into, and a name for it.
func open_save_slots() -> void:
	_reset_quit()
	_main_box.visible = false
	_slots.open("save", "Save the game in which slot?")
	_slots.visible = true

# Hub and map modes name the quit button differently.
func configure_quit(text: String, armed_text: String) -> void:
	_quit_text = text
	_quit_armed_text = armed_text
	_quit_warn = ""                     # hub and map modes keep their progress
	_reset_quit()

func set_status(text: String) -> void:
	_status.add_theme_color_override("font_color", PixelUI.GOOD)
	_status.text = text

func _show_main() -> void:
	_settings.visible = false
	_help.visible = false
	_slots.visible = false
	_main_box.visible = true
	_reset_quit()

func _reset_quit() -> void:
	if _quit_armed and _quit_warn != "" and _status != null and _status.text == Loc.t(_quit_warn):
		_status.text = ""
	_quit_armed = false
	_quit_btn.text = _quit_text

func _on_resume() -> void:
	Sfx.play("click")
	resume_requested.emit()

func _on_save() -> void:
	_reset_quit()
	save_requested.emit()

func _on_settings() -> void:
	Sfx.play("click")
	_reset_quit()
	_main_box.visible = false
	_settings.visible = true

func _on_help() -> void:
	Sfx.play("click")
	_reset_quit()
	_main_box.visible = false
	_help.refresh()
	_help.visible = true

func _on_quit() -> void:
	Sfx.play("click")
	if not _quit_armed:
		_quit_armed = true
		_quit_btn.text = _quit_armed_text
		if _quit_warn != "":
			_status.add_theme_color_override("font_color", PixelUI.BAD)         # a warning, not a "saved" message
			_status.text = Loc.t(_quit_warn)
		return
	quit_requested.emit()
