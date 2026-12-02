class_name RelicPick
extends Control

# A reward window: three relics, the player keeps one. The relics lean towards the build of the castle type of this run.
signal picked(id: String)

var offers: Array = []
var _body: VBoxContainer
var _panel: PanelContainer

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	theme = PixelUI.theme()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false
	var dim := ColorRect.new()
	dim.color = Color(0.0, 0.0, 0.04, 0.8)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	_panel = PanelContainer.new()
	var sb := PixelUI.box(Color(0.07, 0.05, 0.04, 0.97), PixelUI.BRONZE)
	sb.set_content_margin_all(36)
	_panel.add_theme_stylebox_override("panel", sb)
	center.add_child(_panel)
	PixelUI.fit(_panel)
	_body = VBoxContainer.new()
	_body.add_theme_constant_override("separation", 16)
	_panel.add_child(_body)

func _input(event: InputEvent) -> void:
	if not visible:
		return
	var k := event as InputEventKey
	if k != null and k.pressed and not k.echo:
		get_viewport().set_input_as_handled()
		match k.keycode:
			KEY_1: _pick(0)
			KEY_2: _pick(1)
			KEY_3: _pick(2)

# Opens with up to three relics the castle does not hold yet. Returns false when there is nothing to offer.
func open(held: Array, tag: String, counts: Dictionary, why: String) -> bool:
	offers = Relics.roll_n(held, tag, counts, 3)
	if offers.is_empty():
		return false
	_rebuild(why)
	visible = true
	return true

func _pick(i: int) -> void:
	if not visible or i >= offers.size():
		return
	Sfx.play("click")
	visible = false
	picked.emit(str(offers[i]))

func _label(t: String, size: int, col: Color, center: bool = true) -> Label:
	var l := Label.new()
	l.text = t
	if center:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", PixelUI.mfs(size))
	l.add_theme_color_override("font_color", col)
	return l

func _rebuild(why: String) -> void:
	for c in _body.get_children():
		_body.remove_child(c)
		c.queue_free()
	_body.add_child(PixelTitle.make("Choose a relic", 40, PixelUI.GOLD))
	_body.add_child(_label(why, 22, PixelUI.DIM))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	_body.add_child(row)
	for i in offers.size():
		row.add_child(_card(i))

func _card(i: int) -> Control:
	var rid := str(offers[i])
	var col := Relics.color_of(rid)
	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(260, 0)
	card.add_theme_stylebox_override("panel", PixelUI.plate(Color(0.05, 0.04, 0.035, 0.95), col, 2))
	var pad := MarginContainer.new()
	for side in ["left", "right"]:
		pad.add_theme_constant_override("margin_" + side, 14)
	pad.add_theme_constant_override("margin_top", 12)
	pad.add_theme_constant_override("margin_bottom", 14)
	card.add_child(pad)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	pad.add_child(v)
	v.add_child(_label(Loc.t(Relics.tag_of(rid)), 18, col))
	var icon := IconRect.new()
	icon.custom_minimum_size = Vector2(64, 64)
	icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	icon.set_kind(Relics.icon_of(rid))
	v.add_child(icon)
	v.add_child(_label(Loc.t(Relics.name_of(rid)), 24, Color.WHITE))
	var ds := _label(Loc.t(Relics.desc_of(rid)), 18, PixelUI.GOOD)
	ds.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ds.custom_minimum_size = Vector2(230, 70)
	v.add_child(ds)
	var btn := Button.new()
	btn.focus_mode = Control.FOCUS_NONE
	btn.custom_minimum_size = Vector2(220, 50)
	btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	btn.add_theme_font_size_override("font_size", PixelUI.mfs(22))
	btn.text = "[%d]  %s" % [i + 1, Loc.t("Take")]
	btn.pressed.connect(_pick.bind(i))
	v.add_child(btn)
	return card
