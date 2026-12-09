class_name SaveSlotsPanel
extends VBoxContainer

# The save slot picker, shared by the main menu (Load Game, New Game) and the pause menu (Save).
# One card per slot, two columns. A card shows only what is needed to tell the saves apart: the castle, the name the
# player gave it (or "Slot N") and the wave. Everything else (castle, difficulty, play time, date) is in the hover tip.
# Rename and delete are small icon buttons on the card; both delete and overwrite ask for a second click.

signal slot_picked(slot: int, save_name: String)    # a card was chosen (save_name is what the player typed, "" = none)
signal back_pressed
signal changed                                       # a slot was renamed or deleted (the menu refreshes its Continue button)

const COLS := 2
const CARD_W := 400.0
const CARD_H := 108.0
const GAP := 14.0
const TEXT_X := 146.0                  # the name and the wave start here (the castle picture is on the left)

var mode: String = "load"              # "load": pick a save to play, "new": pick where a new game goes, "save": save the running game
var title_text: String = ""
var _typed_name: String = ""           # the name field of the new / save modes (kept when the list is built again)
var _armed_slot: int = -1              # the slot waiting for its second click ...
var _armed_kind: String = ""           # ... "overwrite" or "delete"
var _renaming: int = -1                # the slot whose name is being edited right now
var _name_edit: LineEdit = null
var _rename_edit: LineEdit = null

# A small round-less icon button drawn by hand (the pixel font has no pencil or cross): "rename" or "delete".
class GlyphButton extends Button:
	var kind: String = "rename"
	var danger: bool = false

	func _init() -> void:
		focus_mode = Control.FOCUS_NONE
		custom_minimum_size = Vector2(32.0, 32.0)
		mouse_entered.connect(queue_redraw)
		mouse_exited.connect(queue_redraw)

	func _draw() -> void:
		var c := size * 0.5
		var col := Color(1.0, 0.45, 0.35) if danger else (Color(1.0, 0.95, 0.6) if is_hovered() else Color(0.93, 0.88, 0.76))
		if kind == "delete":
			draw_line(c + Vector2(-7.0, -7.0), c + Vector2(7.0, 7.0), col, 4.0)
			draw_line(c + Vector2(-7.0, 7.0), c + Vector2(7.0, -7.0), col, 4.0)
		else:
			draw_line(c + Vector2(-5.0, 5.0), c + Vector2(6.0, -6.0), col, 5.0)     # the pencil
			draw_rect(Rect2(c + Vector2(-9.0, 5.0), Vector2(5.0, 5.0)), col)         # its tip

func _ready() -> void:
	visibility_changed.connect(func() -> void:
		if not is_visible_in_tree():                  # a hidden panel must not keep the keyboard in a text field
			for e in [_name_edit, _rename_edit]:
				var le := e as LineEdit
				if le != null and is_instance_valid(le) and le.has_focus():
					le.release_focus())

func open(p_mode: String, p_title: String) -> void:
	mode = p_mode
	title_text = p_title
	_typed_name = GameState.save_name if mode == "save" else ""
	_armed_slot = -1
	_renaming = -1
	rebuild()

func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and title_text != "" and is_inside_tree():
		rebuild()              # the cards hold translated text ("Wave 22", "Empty slot"): make them again

func rebuild() -> void:
	for c in get_children():
		remove_child(c)
		c.queue_free()
	_name_edit = null
	_rename_edit = null
	add_theme_constant_override("separation", 14)
	add_child(PixelTitle.make(title_text, 30))
	if mode != "load":
		add_child(_name_row())
	var grid := GridContainer.new()
	grid.columns = COLS
	grid.add_theme_constant_override("h_separation", int(GAP))
	grid.add_theme_constant_override("v_separation", int(GAP))
	grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	add_child(grid)
	for i in GameState.SLOT_COUNT:
		grid.add_child(_card(i, GameState.slot_info(i)))
	var back := Button.new()
	back.text = "Back"
	back.focus_mode = Control.FOCUS_NONE
	back.custom_minimum_size = Vector2(480.0, 64.0)
	back.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	back.add_theme_font_size_override("font_size", PixelUI.mfs(28))
	back.pressed.connect(func() -> void:
		Sfx.play("click")
		back_pressed.emit())
	add_child(back)

# ---------- the name field (new game / save) ----------

func _name_row() -> Control:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 12)
	var l := Label.new()
	l.text = Loc.t("Save name")
	l.add_theme_font_size_override("font_size", PixelUI.mfs(22))
	l.add_theme_color_override("font_color", PixelUI.CREAM)
	l.add_theme_color_override("font_outline_color", Color(0.03, 0.02, 0.02))
	l.add_theme_constant_override("outline_size", PixelUI.ol(3))
	row.add_child(l)
	_name_edit = _make_edit(_typed_name, Loc.t("My save"), Callable())
	_name_edit.custom_minimum_size = Vector2(440.0, 52.0)
	_name_edit.text_changed.connect(func(t: String) -> void: _typed_name = t)
	row.add_child(_name_edit)
	return row

# A text field in the game's look. on_cancel runs when Esc is pressed in it (Enter just ends the editing).
func _make_edit(text: String, placeholder: String, on_cancel: Callable) -> LineEdit:
	var e := LineEdit.new()
	e.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED       # a save called "Resume" must stay "Resume"
	e.text = text
	e.placeholder_text = placeholder
	e.max_length = GameState.MAX_NAME
	e.context_menu_enabled = false
	e.add_theme_font_size_override("font_size", PixelUI.mfs(22))
	e.add_theme_color_override("font_color", PixelUI.CREAM)
	e.add_theme_color_override("font_placeholder_color", PixelUI.DIM)
	e.add_theme_color_override("caret_color", PixelUI.GOLD)
	e.add_theme_color_override("selection_color", Color(0.85, 0.65, 0.2, 0.45))
	for state in ["normal", "focus"]:
		var sb := PixelUI.slim(Color(0.03, 0.02, 0.02, 0.95) if state == "normal" else Color(0.06, 0.045, 0.03, 0.98), PixelUI.BRONZE if state == "normal" else PixelUI.GOLD)
		sb.content_margin_left = 14.0
		sb.content_margin_right = 14.0
		sb.content_margin_top = 4.0
		sb.content_margin_bottom = 4.0
		e.add_theme_stylebox_override(state, sb)
	e.text_submitted.connect(func(_t: String) -> void: e.release_focus())
	e.gui_input.connect(func(ev: InputEvent) -> void:
		var k := ev as InputEventKey
		if k != null and k.pressed and k.keycode == KEY_ESCAPE:
			e.accept_event()
			if on_cancel.is_valid():
				on_cancel.call()               # only changes state (the list is built again later), so the field is still in the tree here
			e.release_focus())
	return e

# A click anywhere else ends the editing (a text field keeps the keyboard until something takes it); ending the
# renaming of a card saves the new name.
func _input(event: InputEvent) -> void:
	var mb := event as InputEventMouseButton
	if mb == null or not mb.pressed:
		return
	for e in [_name_edit, _rename_edit]:
		var le := e as LineEdit
		if le != null and is_instance_valid(le) and le.is_inside_tree() and le.has_focus():
			if not Rect2(Vector2.ZERO, le.size).has_point(le.get_local_mouse_position()):
				le.release_focus()

# ---------- one card ----------

func _card(i: int, info: Dictionary) -> Control:
	var empty := info.is_empty()
	var armed := _armed_slot == i
	var card := Control.new()
	card.custom_minimum_size = Vector2(CARD_W, CARD_H)

	# the plate and the click area: the theme's bronze button
	var btn := Button.new()
	btn.focus_mode = Control.FOCUS_NONE
	btn.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	btn.disabled = empty and mode == "load"
	btn.pressed.connect(_on_card.bind(i, info))
	card.add_child(btn)

	if empty:
		var l := Label.new()
		l.text = Loc.t("Empty slot")
		l.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		l.add_theme_font_size_override("font_size", PixelUI.mfs(22))
		l.add_theme_color_override("font_color", PixelUI.DIM)
		card.add_child(l)
		return card

	# the living castle picture
	var prev := SavePreview.new()
	prev.setup(int(info["tier"]), str(info["ctype"]), float(i))
	prev.custom_minimum_size = Vector2(124.0, 88.0)
	prev.position = Vector2(10.0, 10.0)
	prev.size = prev.custom_minimum_size
	card.add_child(prev)

	# the name (or the field it is edited in) and the wave. The name has the whole width and wraps onto a second line.
	var text_w := CARD_W - TEXT_X - 14.0
	var shown := GameState.display_name(i, info)
	if _renaming == i:
		var e := _make_edit(str(info.get("name", "")), shown, func() -> void:
			_renaming = -1                    # Esc: forget the new name
			rebuild.call_deferred())
		_rename_edit = e
		e.position = Vector2(TEXT_X - 8.0, 14.0)
		e.size = Vector2(text_w + 8.0, 50.0)
		e.focus_exited.connect(func() -> void:
			if _renaming == i:
				_commit_rename(i, e.text))
		e.text_submitted.connect(func(t: String) -> void:
			if _renaming == i:
				_commit_rename(i, t))
		card.add_child(e)
		e.grab_focus.call_deferred()
	else:
		var nm := Label.new()
		nm.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		var name_txt := shown
		var name_col := PixelUI.GOLD if i == GameState.current_slot and mode == "save" else PixelUI.CREAM
		var base_fs := PixelUI.mfs(24)
		if armed:
			name_txt = Loc.t("Click again to overwrite") if _armed_kind == "overwrite" else Loc.t("Click again to delete")
			name_col = PixelUI.BAD                 # the question takes the place of the name until the second click
			base_fs = PixelUI.mfs(18)
		nm.text = name_txt
		nm.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		nm.max_lines_visible = 2
		nm.position = Vector2(TEXT_X, 8.0)
		nm.size = Vector2(text_w, 58.0)
		nm.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		nm.mouse_filter = Control.MOUSE_FILTER_IGNORE
		nm.add_theme_font_size_override("font_size", _fit_lines(name_txt, base_fs, text_w, 2))
		nm.add_theme_constant_override("line_spacing", 2)
		nm.add_theme_color_override("font_color", name_col)
		nm.add_theme_color_override("font_outline_color", Color(0.03, 0.02, 0.02))
		nm.add_theme_constant_override("outline_size", PixelUI.ol(3))
		card.add_child(nm)

	var sub := Label.new()
	sub.position = Vector2(TEXT_X, 70.0)
	sub.size = Vector2(text_w - 84.0, 28.0)         # (the rename and delete buttons are to the right of it)
	sub.clip_text = true
	sub.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	sub.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sub_txt := "%s %d" % [Loc.t("Wave"), int(info["level"])]
	sub.text = sub_txt
	sub.add_theme_font_size_override("font_size", TextFit.best_size(PixelUI.ui_font(), sub_txt, PixelUI.mfs(20), text_w - 84.0))
	sub.add_theme_color_override("font_color", PixelUI.DIM)
	sub.add_theme_color_override("font_outline_color", Color(0.03, 0.02, 0.02))
	sub.add_theme_constant_override("outline_size", PixelUI.ol(3))
	card.add_child(sub)

	# hover: everything else about the save
	Tip.attach(btn, "%s %d" % [Loc.t("Slot"), i + 1], _details(info))      # (the player's name is not passed to the tip: it would be "translated")

	# rename and delete (the running game's own slot cannot be deleted from the Save window)
	var rn := GlyphButton.new()
	rn.kind = "rename"
	rn.position = Vector2(CARD_W - 82.0, CARD_H - 42.0)
	rn.size = Vector2(32.0, 32.0)
	rn.pressed.connect(_on_rename.bind(i))
	card.add_child(rn)
	Tip.attach(rn, "Rename", "Give this save a name you like.")
	if not (mode == "save" and i == GameState.current_slot):
		var dl := GlyphButton.new()
		dl.kind = "delete"
		dl.danger = armed and _armed_kind == "delete"
		dl.position = Vector2(CARD_W - 44.0, CARD_H - 42.0)
		dl.size = Vector2(32.0, 32.0)
		dl.pressed.connect(_on_delete.bind(i))
		card.add_child(dl)
		Tip.attach(dl, "Delete", "Deletes this save for good. Click twice to confirm.")
	return card

# The biggest font size (at most base) at which the text fits the width in the given number of lines.
func _fit_lines(text: String, base: int, w: float, lines: int) -> int:
	var f := PixelUI.ui_font()
	var fs := base
	while fs > 12:
		var sz := f.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, w, fs)
		if sz.x <= w + 0.5 and sz.y <= f.get_height(fs) * (float(lines) + 0.1):
			break
		fs -= 1
	return fs

# The hover text: the details left off the card.
func _details(info: Dictionary) -> String:
	var ctype := str(info["ctype"])
	var castle := Loc.t(CastleType.cname(ctype)) if ctype != "" else Loc.t(Base.TIER_NAMES[int(info["tier"])])
	var lines := PackedStringArray()
	lines.append("%s: %s  (%s %d)" % [Loc.t("Castle"), castle, Loc.t("Level"), int(info["castle_level"])])
	lines.append("%s: %d" % [Loc.t("Wave"), int(info["level"])])
	lines.append("%s: %s" % [Loc.t("Difficulty"), Loc.t(GameState.DIFFICULTY_NAMES[int(info["difficulty"])])])
	if int(info["play_time"]) > 0:
		lines.append("%s: %s" % [Loc.t("Play time"), GameState.play_time_text(int(info["play_time"]))])
	lines.append("%s: %s" % [Loc.t("Saved"), GameState.time_text(int(info["time"]))])
	return "\n".join(lines)

# ---------- actions ----------

func _on_card(i: int, info: Dictionary) -> void:
	Sfx.play("click")
	if mode == "load":
		slot_picked.emit(i, "")
		return
	var own := mode == "save" and i == GameState.current_slot
	if info.is_empty() or own or (_armed_slot == i and _armed_kind == "overwrite"):
		slot_picked.emit(i, _chosen_name(i))
		return
	_armed_slot = i                          # a save that holds another game: ask once more before it is overwritten
	_armed_kind = "overwrite"
	rebuild()

# The name the player typed; an empty field keeps the name of the running game when it saves into its own slot.
func _chosen_name(i: int) -> String:
	var n := GameState.clean_name(_typed_name)
	if n == "" and mode == "save" and i == GameState.current_slot:
		n = GameState.save_name
	return n

func _on_delete(i: int) -> void:
	Sfx.play("click")
	if _armed_slot == i and _armed_kind == "delete":
		GameState.delete_slot(i)
		_armed_slot = -1
		rebuild()
		changed.emit()
		return
	_armed_slot = i
	_armed_kind = "delete"
	rebuild()

func _on_rename(i: int) -> void:
	Sfx.play("click")
	_armed_slot = -1
	_renaming = i
	rebuild()

func _commit_rename(i: int, text: String) -> void:
	_renaming = -1
	GameState.rename_slot(i, text)
	# later, not now: this can run while the click that ended the editing is still on its way to the button under the mouse,
	# and building the cards again at once would swallow that click
	_refresh.call_deferred()

func _refresh() -> void:
	rebuild()
	changed.emit()
