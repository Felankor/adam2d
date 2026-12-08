class_name LevelUpMenu
extends Control

# Shown on every level-up: three buffs to pick from (keys 1, 2, 3 or a click). The game stays paused meanwhile.
signal picked(id: String, pts: int, rar: int)
signal reroll_requested

const REROLL_BASE := 100          # gold, plus REROLL_PER_LEVEL per castle level
const REROLL_PER_LEVEL := 12
const REROLL_GROWTH := 1.5        # every reroll of the same pick costs this much more than the last

var coins: int = 0                # set by the game, so the button knows what you can afford
var _base: Base
var _rerolls: int = 0
var _reroll_btn: Button
var _reroll_lbl: Label
var _reroll_coin: IconRect
var _reroll_row: HBoxContainer

var _offers: Array = []
var _sub: Label
var _panels: Array[PanelContainer] = []
var _icons: Array[IconRect] = []
var _names: Array[Label] = []
var _vals: Array[Label] = []
var _rars: Array[Label] = []
var _descs: Array[Label] = []
var _tagl: Array[Label] = []
var _build: Label
var _frames: Array[RarityCell] = []
var _hint_rows: Array[HBoxContainer] = []
var _hint_icons: Array[IconRect] = []
var _hint_icons2: Array[IconRect] = []
var _hint_lbls: Array[Label] = []
var _btns: Array[Button] = []
var _picking: bool = false       # the "chosen" effect is playing: input is ignored until it ends
const PICK_DELAY := 0.5

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	theme = PixelUI.theme()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false
	var dim := ColorRect.new()
	dim.color = Color(0.0, 0.0, 0.04, 0.72)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var panel := PanelContainer.new()
	var sb := PixelUI.box(Color(0.07, 0.05, 0.04, 0.97), PixelUI.BRONZE)
	sb.set_content_margin_all(44)
	panel.add_theme_stylebox_override("panel", sb)
	center.add_child(panel)
	PixelUI.fit(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 18)
	panel.add_child(box)
	box.add_child(PixelTitle.make("Level up!  Choose a buff", 38, PixelUI.GOLD))
	_sub = Label.new()
	_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_sub.add_theme_font_size_override("font_size", PixelUI.mfs(26))
	_sub.add_theme_color_override("font_color", PixelUI.DIM)
	box.add_child(_sub)
	_build = Label.new()
	_build.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_build.add_theme_font_size_override("font_size", PixelUI.mfs(26))
	_build.add_theme_color_override("font_color", PixelUI.GOLD)
	box.add_child(_build)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 20)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_child(row)
	for i in 3:
		var card := PanelContainer.new()
		card.custom_minimum_size = Vector2(350, 0)
		card.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
		row.add_child(card)
		_panels.append(card)
		var fr := RarityCell.make("", Color.WHITE, 0, 0, 0.0)           # the rarity frame sits behind the card's content
		fr.frame_only = true
		fr.scale_k = 1.7
		fr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(fr)
		_frames.append(fr)
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 8)
		var pad := MarginContainer.new()
		for side in ["left", "right"]:
			pad.add_theme_constant_override("margin_" + side, 26)
		pad.add_theme_constant_override("margin_top", 22)
		pad.add_theme_constant_override("margin_bottom", 24)
		card.add_child(pad)
		pad.add_child(v)
		var rar := Label.new()
		rar.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		rar.add_theme_font_size_override("font_size", PixelUI.mfs(24))
		v.add_child(rar)
		_rars.append(rar)
		var ic := IconRect.new()
		ic.custom_minimum_size = Vector2(72, 72)
		ic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		v.add_child(ic)
		_icons.append(ic)
		var nm := Label.new()
		nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		nm.add_theme_font_size_override("font_size", PixelUI.mfs(28))
		nm.custom_minimum_size = Vector2(0, 44)
		nm.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		v.add_child(nm)
		_names.append(nm)
		var val := Label.new()
		val.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		val.add_theme_font_size_override("font_size", PixelUI.mfs(34))
		val.add_theme_color_override("font_color", PixelUI.GOOD)
		val.add_theme_constant_override("outline_size", PixelUI.ol(4))
		val.custom_minimum_size = Vector2(0, 60)
		val.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		val.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		v.add_child(val)
		_vals.append(val)
		var ds := Label.new()
		ds.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		ds.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		ds.custom_minimum_size = Vector2(296, 130)
		ds.size_flags_vertical = Control.SIZE_EXPAND_FILL      # the description takes the spare height, so tag, hint and button line up on all three cards
		ds.add_theme_font_size_override("font_size", PixelUI.mfs(22))
		ds.add_theme_color_override("font_color", Color(0.88, 0.82, 0.72))
		ds.add_theme_color_override("font_outline_color", Color(0.03, 0.02, 0.02))
		ds.add_theme_constant_override("outline_size", PixelUI.ol(3))
		ds.add_theme_constant_override("line_spacing", 4)
		v.add_child(ds)
		_descs.append(ds)
		var tg := Label.new()
		tg.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		tg.add_theme_font_size_override("font_size", PixelUI.mfs(22))
		v.add_child(tg)
		_tagl.append(tg)
		# a card that counts towards the next weapon evolution says so, with the weapon's icon
		var hr := HBoxContainer.new()
		hr.alignment = BoxContainer.ALIGNMENT_CENTER
		hr.add_theme_constant_override("separation", 8)
		var hic := IconRect.new()
		hic.custom_minimum_size = Vector2(36, 36)
		hic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		hr.add_child(hic)
		var hic2 := IconRect.new()                       # a fork in the weapon tree shows both weapons
		hic2.custom_minimum_size = Vector2(36, 36)
		hic2.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		hic2.visible = false
		hr.add_child(hic2)
		var hl := Label.new()
		hl.add_theme_font_size_override("font_size", PixelUI.mfs(20))
		hl.add_theme_color_override("font_color", Color(1.0, 0.85, 0.4))
		hl.add_theme_color_override("font_outline_color", Color(0.03, 0.02, 0.02))
		hl.add_theme_constant_override("outline_size", PixelUI.ol(3))
		hl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		hr.add_child(hl)
		hr.visible = false
		v.add_child(hr)
		_hint_rows.append(hr)
		_hint_icons.append(hic)
		_hint_icons2.append(hic2)
		_hint_lbls.append(hl)
		var btn := Button.new()
		btn.focus_mode = Control.FOCUS_NONE
		btn.custom_minimum_size = Vector2(240, 56)
		btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		btn.add_theme_font_size_override("font_size", PixelUI.mfs(26))
		btn.pressed.connect(choose.bind(i))
		v.add_child(btn)
		_btns.append(btn)
	_reroll_btn = Button.new()
	_reroll_btn.focus_mode = Control.FOCUS_NONE
	_reroll_btn.custom_minimum_size = Vector2(440, 46)
	_reroll_btn.autowrap_mode = TextServer.AUTOWRAP_OFF
	_reroll_btn.clip_text = true
	_reroll_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_reroll_btn.add_theme_font_size_override("font_size", PixelUI.mfs(24))
	_reroll_btn.pressed.connect(request_reroll)
	box.add_child(_reroll_btn)
	_reroll_row = HBoxContainer.new()                  # label + coin icon instead of the word "gold"
	_reroll_row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_reroll_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_reroll_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_reroll_row.add_theme_constant_override("separation", 10)
	_reroll_btn.add_child(_reroll_row)
	_reroll_lbl = Label.new()
	_reroll_lbl.add_theme_font_size_override("font_size", PixelUI.mfs(19))
	_reroll_lbl.add_theme_color_override("font_color", PixelUI.CREAM)
	_reroll_lbl.add_theme_constant_override("outline_size", PixelUI.ol(3))
	_reroll_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_reroll_lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_reroll_row.add_child(_reroll_lbl)
	_reroll_coin = IconRect.new()
	_reroll_coin.with_bg = false
	_reroll_coin.custom_minimum_size = Vector2(26, 26)
	_reroll_coin.set_kind("coin")
	_reroll_coin.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_reroll_row.add_child(_reroll_coin)

func reroll_cost() -> int:
	if _base != null and _base.cls == "standard" and _rerolls == 0:
		return 0                                  # Standard is the adaptable castle: one free reroll on every level-up
	var lvl := _base.xp_level if _base != null else 1
	return int(round(float(REROLL_BASE + REROLL_PER_LEVEL * lvl) * pow(REROLL_GROWTH, _rerolls)))

func request_reroll() -> void:
	if visible and not _picking and coins >= reroll_cost():
		reroll_requested.emit()

# Called by the game once the gold is paid: three fresh cards for the same pick.
func reroll() -> void:
	_rerolls += 1
	Sfx.play("click")
	_show(_base)

func refresh_button() -> void:
	var cost := reroll_cost()
	_reroll_lbl.text = ("[R]  %s  -  %s" % [Loc.t("Reroll"), Loc.t("Free")]) if cost <= 0 else ("[R]  %s  -  %d" % [Loc.t("Reroll"), cost])
	_reroll_coin.visible = cost > 0
	_reroll_btn.disabled = coins < cost
	_reroll_row.modulate = Color(1, 1, 1, 0.5) if _reroll_btn.disabled else Color.WHITE

func open(b: Base) -> void:
	_rerolls = 0
	_show(b)

func _show(b: Base) -> void:
	_reset_cards()
	_picking = false
	_base = b
	_offers = Cards.offer(b)
	var offered: PackedStringArray = PackedStringArray()
	for o: Dictionary in _offers:
		offered.append("%s(r%d)" % [str(o["id"]), int(o["rar"])])
	PlayLog.event("OFFER", "xp_lv=%d  %s   pool=%d" % [b.xp_level, " | ".join(offered), Cards.pool(b).size()])
	_sub.text = "%s %d   -   %s: %d" % [Loc.t("Level"), b.xp_level, Loc.t("Picks left"), b.picks]
	var counts := b.tag_counts()
	var bt := ""
	for t in Cards.TAGS:
		if int(counts.get(str(t), 0)) > 0:
			bt += ("    " if bt != "" else "") + "%s %d" % [Loc.t(str(t)), int(counts[t])]
	_build.text = ("%s:  %s" % [Loc.t("Build"), bt]) if bt != "" else Loc.t("Build: pick cards to shape your castle")
	for i in 3:
		var shown := i < _offers.size()
		_panels[i].visible = shown
		if not shown:
			continue
		var o: Dictionary = _offers[i]
		var col: Color = Buffs.RARITY_COL[int(o["rar"])]
		var is_core := Cards.is_core(str(o["id"]))
		if is_core:
			col = Color(1.0, 0.82, 0.3)                           # Core cards get their own gold frame and label
		_frames[i].set_style(col, int(o["rar"]))
		_rars[i].text = Loc.t("Core") if is_core else Loc.t(str(Buffs.RARITY[int(o["rar"])]))
		_rars[i].add_theme_color_override("font_color", col)
		var cid := str(o["id"])
		_icons[i].set_kind(Cards.icon_of(cid))
		_names[i].text = Loc.t(Cards.name_of(cid))
		_vals[i].text = Cards.value_text(o)
		var have := int(b.cards.get(cid, 0))
		var mx := int(Cards.info(cid)["max"])
		var own := ("   (%s %d/%d)" % [Loc.t("owned"), have, mx]) if (have > 0 and mx > 0) else (("   (%s %d)" % [Loc.t("owned"), have]) if have > 0 else "")
		_descs[i].text = Loc.t(Cards.desc_of(cid)) + own
		var tl := ""
		for t in Cards.tags_of(cid):
			tl += ("  " if tl != "" else "") + Loc.t(str(t))
		_tagl[i].text = tl
		var hint := Cards.evo_hint(b, cid)
		_hint_rows[i].visible = not hint.is_empty()
		_hint_icons2[i].visible = hint.size() > 1
		if not hint.is_empty():
			var h0: Dictionary = hint[0]
			var hn: Array = []
			for hh in hint:
				hn.append(Loc.t(str((hh as Dictionary)["name"])))
			var prog := "%d / %d" % [mini(int(h0["have"]), int(h0["need"])), int(h0["need"])]
			var tip_body := Loc.t("This card brings you closer to the next weapon. At %d cards of your build line (%s) its evolution card is offered at every level-up.") % [int(h0["need"]), Loc.t(str(h0["tag"]))]
			_hint_icons[i].set_kind(Weapons.id_of(int(h0["tier"])))
			if hint.size() > 1:
				_hint_icons2[i].set_kind(Weapons.id_of(int((hint[1] as Dictionary)["tier"])))
			_hint_lbls[i].text = "%s  %s" % [Loc.t("Evolve"), prog]
			for hc: Control in [_hint_icons[i], _hint_icons2[i], _hint_lbls[i]]:
				Tip.attach(hc, " / ".join(hn), tip_body, Weapons.id_of(int(h0["tier"])), prog)
		if Cards.is_evo(cid):
			_tagl[i].text = Loc.t("Weapon evolution")
		_tagl[i].add_theme_color_override("font_color", Cards.TAG_COL.get(str((Cards.tags_of(cid) as Array)[0]), PixelUI.DIM) if not (Cards.tags_of(cid) as Array).is_empty() else PixelUI.DIM)
		if Cards.is_evo(cid):
			_tagl[i].add_theme_color_override("font_color", PixelUI.GOLD)
		_btns[i].text = "[%d]  %s" % [i + 1, Loc.t("Choose")]
	# One shared font size per row, so the three cards line up (the longest text decides).
	var ns := PixelUI.mfs(28)
	for i in mini(_offers.size(), 3):
		ns = mini(ns, TextFit.best_size(_names[i].get_theme_font("font"), _names[i].text, PixelUI.mfs(28), 300.0))
	for i in 3:
		_names[i].add_theme_font_size_override("font_size", ns)
	# The big value of each card keeps its own size (a long one used to shrink all three); a text that is still too
	# wide at the smallest size wraps onto a second line.
	for i in mini(_offers.size(), 3):
		var vsz := maxi(TextFit.best_size(_vals[i].get_theme_font("font"), _vals[i].text, PixelUI.mfs(34), 300.0), PixelUI.mfs(26))
		_vals[i].add_theme_font_size_override("font_size", vsz)
	refresh_button()
	visible = true

func choose(i: int) -> void:
	if not visible or _picking or i < 0 or i >= _offers.size():
		return
	var o: Dictionary = _offers[i]
	var rar := clampi(int(o["rar"]), 0, 4)
	_picking = true
	Sfx.play("card_pick_%d" % rar)
	# the chosen card bursts and swells, the other two fade; then the pick is applied
	_frames[i].play_pick()
	var chosen := _panels[i]
	chosen.pivot_offset = chosen.size * 0.5
	var tw := create_tween().set_parallel(true)
	tw.tween_property(chosen, "scale", Vector2(1.07, 1.07), 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	for j in mini(_offers.size(), 3):
		if j != i:
			_panels[j].pivot_offset = _panels[j].size * 0.5
			tw.tween_property(_panels[j], "modulate:a", 0.25, 0.25)
			tw.tween_property(_panels[j], "scale", Vector2(0.94, 0.94), 0.25)
	tw.chain().tween_interval(maxf(PICK_DELAY - 0.25, 0.05))
	tw.chain().tween_callback(_finish_pick.bind(i))

func _finish_pick(i: int) -> void:
	_reset_cards()
	_picking = false
	if i < 0 or i >= _offers.size():
		return
	var o: Dictionary = _offers[i]
	picked.emit(str(o["id"]), int(o["pts"]), int(o["rar"]))

func _reset_cards() -> void:
	for p in _panels:
		p.scale = Vector2.ONE
		p.modulate.a = 1.0
