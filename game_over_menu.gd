class_name GameOverMenu
extends Control

# Window shown when the base is destroyed: Retry or Quit.
signal retry_requested
signal quit_requested

var _info: Label
var base_ref: Base = null          # set by the game: the castle whose cards are shown
var _box: VBoxContainer
var _hist: Control = null
var _retry: Button

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	theme = PixelUI.theme()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false

	var dim := ColorRect.new()
	dim.color = Color(0.1, 0.0, 0.0, 0.7)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var panel := PanelContainer.new()
	var sb := PixelUI.box(Color(0.1, 0.05, 0.04, 0.97), Color(0.7, 0.32, 0.18))
	sb.set_content_margin_all(34)
	panel.add_theme_stylebox_override("panel", sb)
	center.add_child(panel)
	PixelUI.fit(panel)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 16)
	box.custom_minimum_size = Vector2(820, 0)
	panel.add_child(box)
	_box = box

	box.add_child(PixelTitle.make("Your castle has been destroyed!", 30, PixelUI.BAD))

	_info = Label.new()
	_info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_info.add_theme_font_size_override("font_size", PixelUI.mfs(26))
	_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_info.custom_minimum_size = Vector2(780, 0)
	_info.add_theme_color_override("font_outline_color", Color(0.03, 0.02, 0.02))
	_info.add_theme_constant_override("outline_size", PixelUI.ol(3))
	_info.add_theme_constant_override("line_spacing", 6)
	box.add_child(_info)

	box.add_child(HSeparator.new())
	_retry = _button("Retry", _on_retry)
	box.add_child(_retry)
	box.add_child(_button("Quit to Main Menu", _on_quit))

func _button(text: String, handler: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(600, 60)
	b.add_theme_font_size_override("font_size", PixelUI.mfs(28))
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	b.pressed.connect(handler)
	return b

func open(info: String, retry_text: String) -> void:
	if _hist != null and is_instance_valid(_hist):
		_hist.queue_free()
	_hist = null
	if base_ref != null and not base_ref.card_log.is_empty():
		_hist = CardHistory.make(base_ref, 640.0, 186.0)      # three whole rows of cells (58 px + 6 px gap), so nothing is cut in half
		_box.add_child(_hist)
		_box.move_child(_hist, _info.get_index() + 1)
	# the stats line (kills / gold / play time) is the last one: shrink the font until it fits on one line, but never below
	# a readable size - the pixel font is one em wide per letter, so the line only fits at about 10 px. Then it goes one figure per line.
	var lines := info.split("\n")
	var stats := lines[lines.size() - 1]
	var fs := TextFit.best_size(PixelUI.ui_font(), stats, PixelUI.mfs(26), _info.custom_minimum_size.x - 4.0)
	var readable := PixelUI.mfs(22)
	if fs < readable:
		lines[lines.size() - 1] = stats.replace("   ", "\n")
		fs = readable
	_info.text = "\n".join(lines)
	_info.add_theme_font_size_override("font_size", fs)
	_retry.text = retry_text
	modulate.a = 0.0
	visible = true
	var tw := create_tween()
	tw.tween_property(self, "modulate:a", 1.0, 0.6)

func _on_retry() -> void:
	Sfx.play("click")
	retry_requested.emit()

func _on_quit() -> void:
	Sfx.play("click")
	quit_requested.emit()
