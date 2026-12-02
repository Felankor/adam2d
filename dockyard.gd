class_name Dockyard
extends Control

# The Dockyard: a shop between two chapters. Gold buys the next castle frame (hull HP and armor) and three cards
# picked for the build the castle already follows. Prices follow what the player earned in the chapter, so the shop
# stays fair at any point of the game.
signal buy_requested(kind: String, i: int)
signal sell_requested(id: String, rar: int)
signal closed

const PRICE_MULT := [0.12, 0.25, 0.45, 0.8, 1.5]        # per rarity, times the chapter income
const TIER_MULT := 1.0
const MIN_UNIT := 250                                   # per chapter number: a poor chapter does not make the shop free

var coins: int = 0
var offers: Array = []                                  # [{id, pts, rar, sold}]
var tier_sold: bool = false
var _base: Base
var _unit: int = 250
var _chapter: String = ""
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
	sb.set_content_margin_all(26)
	_panel.add_theme_stylebox_override("panel", sb)
	center.add_child(_panel)
	PixelUI.fit(_panel)
	_body = VBoxContainer.new()
	_body.custom_minimum_size = Vector2(1160, 0)           # a fixed width: the window no longer grows with the longest label
	_body.add_theme_constant_override("separation", 10)
	_panel.add_child(_body)

func _input(event: InputEvent) -> void:
	if not visible:
		return
	var k := event as InputEventKey
	if k != null and k.pressed and not k.echo:
		get_viewport().set_input_as_handled()           # the summary window below must not react
		match k.keycode:
			KEY_1: _ask("card", 0)
			KEY_2: _ask("card", 1)
			KEY_3: _ask("card", 2)
			KEY_T: _ask("tier", 0)
			KEY_ENTER, KEY_KP_ENTER, KEY_SPACE, KEY_ESCAPE: _leave()

# income: gold earned in the chapter that just ended; chapter_no: 1-based.
func open(b: Base, gold: int, income: int, chapter_no: int, chapter_name: String) -> void:
	_base = b
	coins = gold
	_unit = maxi(income, MIN_UNIT * chapter_no)
	_chapter = chapter_name
	tier_sold = false
	offers = []
	for o in Cards.offer(b, 5):
		if Cards.is_evo(str((o as Dictionary)["id"])) or offers.size() >= 3:
			continue                                       # weapon evolutions come from level-ups, they are not for sale
		var d: Dictionary = (o as Dictionary).duplicate()
		d["sold"] = false
		offers.append(d)
	_rebuild()
	visible = true

func tier_price() -> int:
	return _round(float(_unit) * TIER_MULT)

func card_price(i: int) -> int:
	var rar := clampi(int((offers[i] as Dictionary)["rar"]), 0, PRICE_MULT.size() - 1)
	return _round(float(_unit) * float(PRICE_MULT[rar]))

func price_of(kind: String, i: int) -> int:
	return tier_price() if kind == "tier" else card_price(i)

func can_buy_tier() -> bool:
	return _base != null and not tier_sold and _base.tier < Base.TIER_NAMES.size() - 1

func mark_sold(kind: String, i: int) -> void:
	if kind == "tier":
		tier_sold = true
	elif i >= 0 and i < offers.size():
		(offers[i] as Dictionary)["sold"] = true
	_rebuild()

# What a card sells for: half of what a new one of the same rarity costs here.
func sell_price(rar: int) -> int:
	var r := clampi(rar, 0, PRICE_MULT.size() - 1)
	return _round(float(_unit) * float(PRICE_MULT[r]) * 0.5)

func refresh() -> void:
	if visible:
		_rebuild()

func _round(v: float) -> int:
	return maxi(10, int(roundf(v / 10.0)) * 10)

func _ask(kind: String, i: int) -> void:
	if not visible:
		return
	if kind == "tier":
		if not can_buy_tier() or coins < tier_price():
			return
	else:
		if i >= offers.size() or bool((offers[i] as Dictionary)["sold"]) or coins < card_price(i):
			return
	Sfx.play("click")
	buy_requested.emit(kind, i)

func _leave() -> void:
	if not visible:
		return
	Sfx.play("click")
	visible = false
	closed.emit()

func _label(t: String, size: int, col: Color, center: bool = true) -> Label:
	var l := Label.new()
	l.text = t
	if center:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", PixelUI.mfs(size))
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_outline_color", Color(0.03, 0.02, 0.02))
	l.add_theme_constant_override("outline_size", PixelUI.ol(3))
	return l

func _rebuild() -> void:
	for c in _body.get_children():
		_body.remove_child(c)
		c.queue_free()
	_body.add_child(PixelTitle.make("Dockyard", 40, PixelUI.GOLD))
	_body.add_child(_label("%s   -   %s: %d" % [_chapter, Loc.t("Gold"), coins], 28, PixelUI.CREAM))
	# ---- the castle frame ----
	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override("panel", PixelUI.plate(Color(0.05, 0.04, 0.035, 0.95), PixelUI.BRONZE, 2))
	_body.add_child(frame)
	var fm := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		fm.add_theme_constant_override("margin_" + side, 16)
	frame.add_child(fm)
	var fr := HBoxContainer.new()
	fr.add_theme_constant_override("separation", 20)
	fm.add_child(fr)
	var ic := IconRect.new()
	ic.custom_minimum_size = Vector2(72, 72)
	ic.set_kind("walls")
	fr.add_child(ic)
	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fr.add_child(info)
	var t := _base.tier
	if t >= Base.TIER_NAMES.size() - 1:
		info.add_child(_label(Loc.t("Castle frame") + ":  " + Loc.t(Base.TIER_NAMES[t]), 28, PixelUI.GOLD, false))
		info.add_child(_label(Loc.t("The castle cannot grow any further."), 22, PixelUI.DIM, false))
	else:
		info.add_child(_label("%s:  %s  >  %s" % [Loc.t("Castle frame"), Loc.t(Base.TIER_NAMES[t]), Loc.t(Base.TIER_NAMES[t + 1])], 28, PixelUI.GOLD, false))
		info.add_child(_label("%s %d > %d      %s +3" % [Loc.t("Hull"), Base.TIER_HP[t], Base.TIER_HP[t + 1], Loc.t("Armor")], 24, PixelUI.GOOD, false))
		var btn := Button.new()
		btn.focus_mode = Control.FOCUS_NONE
		btn.custom_minimum_size = Vector2(400, 64)
		btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		btn.add_theme_font_size_override("font_size", PixelUI.mfs(28))
		if tier_sold:
			btn.text = Loc.t("Upgraded")
			btn.disabled = true
		else:
			btn.text = "[T] %s\n%d %s" % [Loc.t("Upgrade"), tier_price(), Loc.t("gold")]
			btn.custom_minimum_size = Vector2(400, 84)
			btn.disabled = coins < tier_price()
			btn.pressed.connect(_ask.bind("tier", 0))
		fr.add_child(btn)
	# ---- three cards for your build ----
	_body.add_child(_label(Loc.t("Modules for your build"), 28, PixelUI.GOLD))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 22)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	_body.add_child(row)
	for i in offers.size():
		row.add_child(_offer_card(i))
	# ---- the build so far, scrollable ----
	_body.add_child(_sell_section())
	var go := Button.new()
	go.focus_mode = Control.FOCUS_NONE
	go.custom_minimum_size = Vector2(380, 64)
	go.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	go.add_theme_font_size_override("font_size", PixelUI.mfs(30))
	go.text = Loc.t("Set sail")
	go.pressed.connect(_leave)
	_body.add_child(go)

# The cards the castle holds, stacked (x3, x5) and sorted into one row per rarity. Click a card to sell one of it.
func _sell_section() -> Control:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	var n := _base.card_log.size()
	box.add_child(_label("%s (%d)   -   %s" % [Loc.t("Your cards"), n, Loc.t("click a card to sell one")], 24, PixelUI.GOLD))
	if n == 0:
		return box
	var groups := {}                                     # rarity -> {card id -> picks}
	for e in _base.card_log:
		var arr: Array = e
		var cid := str(arr[0])
		if not Cards.valid(cid) or Cards.is_evo(cid):
			continue
		var rar := clampi(int(arr[2]), 0, Buffs.RARITY.size() - 1)
		if not groups.has(rar):
			groups[rar] = {}
		var g: Dictionary = groups[rar]
		g[cid] = int(g.get(cid, 0)) + 1
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(1080.0, 214.0)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(sc)
	var col_box := VBoxContainer.new()
	col_box.add_theme_constant_override("separation", 6)
	col_box.custom_minimum_size = Vector2(1060.0, 0.0)
	sc.add_child(col_box)
	var rars := groups.keys()
	rars.sort()
	rars.reverse()                                       # the best cards on top
	for r in rars:
		var rar := int(r)
		var g: Dictionary = groups[rar]
		var rc: Color = Buffs.RARITY_COL[rar]
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		col_box.add_child(row)
		var head := _label(Loc.t(str(Buffs.RARITY[rar])), 24, rc, false)
		head.custom_minimum_size = Vector2(150.0, 0.0)
		head.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(head)
		var flow := HFlowContainer.new()
		flow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		flow.add_theme_constant_override("h_separation", 8)
		flow.add_theme_constant_override("v_separation", 8)
		row.add_child(flow)
		var ids := g.keys()
		ids.sort()
		for cid in ids:
			flow.add_child(_sell_cell(str(cid), rar, int(g[cid]), rc))
		col_box.add_child(HSeparator.new())
	return box

func _sell_cell(cid: String, rar: int, count: int, rc: Color) -> Control:
	var cell := RarityCell.make(Cards.icon_of(cid), rc, rar, count, 64.0)
	cell.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var d := Cards.info(cid)
	var effect := ""
	if str(d["kind"]) == "stat":
		var stat := str(d["stat"])
		var per := int((Buffs.PTS[stat] as Array)[clampi(rar, 0, (Buffs.PTS[stat] as Array).size() - 1)])
		effect = "%s: %s" % [Loc.t("Total"), Buffs.amount_text({"stat": stat, "pts": per * count})]
	else:
		effect = "%s: %s" % [Loc.t("Effect"), Loc.t(str(d.get("val", "")))]
	var body := Loc.t(Cards.desc_of(cid)) + "\n" + effect
	var foot := "x%d  -  %s    %s: +%d %s" % [count, Loc.t(str(Buffs.RARITY[rar])), Loc.t("Click to sell one"), sell_price(rar), Loc.t("gold")]
	Tip.attach(cell, Loc.t(Cards.name_of(cid)), body, Cards.icon_of(cid), foot)
	cell.gui_input.connect(func(ev: InputEvent) -> void:
		var mb := ev as InputEventMouseButton
		if mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			Sfx.play("click")
			_ask_sell(cid, rar))
	return cell

# Selling asks first: a small window with the card, the price and Sell / Keep it. Esc or a click outside keeps the card.
var _confirm: Control = null

func _close_confirm() -> void:
	if _confirm != null and is_instance_valid(_confirm):
		_confirm.queue_free()
	_confirm = null

func _ask_sell(cid: String, rar: int) -> void:
	_close_confirm()
	var layer := Control.new()
	layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(layer)
	_confirm = layer
	var dim := ColorRect.new()
	dim.color = Color(0.0, 0.0, 0.03, 0.6)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.gui_input.connect(func(ev: InputEvent) -> void:
		var mb := ev as InputEventMouseButton
		if mb != null and mb.pressed:
			_close_confirm())
	layer.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(center)
	var pc := PanelContainer.new()
	pc.add_theme_stylebox_override("panel", PixelUI.plate(Color(0.05, 0.035, 0.025, 0.98), PixelUI.GOLD, 2))
	center.add_child(pc)
	var mg := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		mg.add_theme_constant_override("margin_" + side, 26)
	pc.add_child(mg)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 16)
	mg.add_child(v)
	var rcol: Color = Buffs.RARITY_COL[clampi(rar, 0, Buffs.RARITY_COL.size() - 1)]
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 16)
	v.add_child(top)
	top.add_child(RarityCell.make(Cards.icon_of(cid), rcol, rar, 1, 64.0))
	var q := _label("%s\n%s" % [Loc.t(Cards.name_of(cid)), Loc.t("Sell this card?")], 26, PixelUI.CREAM)
	q.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top.add_child(q)
	v.add_child(_label("%s: +%d %s   -   %s" % [Loc.t("You get"), sell_price(rar), Loc.t("gold"), Loc.t("This cannot be undone.")], 20, PixelUI.GOLD))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 18)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(row)
	var keep := Button.new()
	keep.text = Loc.t("Keep it")
	keep.custom_minimum_size = Vector2(220, 52)
	keep.focus_mode = Control.FOCUS_NONE
	keep.add_theme_font_size_override("font_size", PixelUI.mfs(22))
	keep.pressed.connect(func() -> void:
		Sfx.play("click")
		_close_confirm())
	row.add_child(keep)
	var sell := Button.new()
	sell.text = "%s  +%d" % [Loc.t("Sell"), sell_price(rar)]
	sell.custom_minimum_size = Vector2(220, 52)
	sell.focus_mode = Control.FOCUS_NONE
	sell.add_theme_font_size_override("font_size", PixelUI.mfs(22))
	sell.pressed.connect(func() -> void:
		Sfx.play("click")
		_close_confirm()
		sell_requested.emit(cid, rar))
	row.add_child(sell)

func _unhandled_key_input(ev: InputEvent) -> void:
	if _confirm != null and ev.is_action_pressed("ui_cancel"):
		_close_confirm()
		get_viewport().set_input_as_handled()

func _offer_card(i: int) -> Control:
	var o: Dictionary = offers[i]
	var cid := str(o["id"])
	var rar := clampi(int(o["rar"]), 0, Buffs.RARITY.size() - 1)
	var col: Color = Buffs.RARITY_COL[rar]
	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(340, 0)
	card.add_theme_stylebox_override("panel", PixelUI.plate(Color(0.05, 0.04, 0.035, 0.95), col, 2))
	var pad := MarginContainer.new()
	for side in ["left", "right"]:
		pad.add_theme_constant_override("margin_" + side, 14)
	pad.add_theme_constant_override("margin_top", 10)
	pad.add_theme_constant_override("margin_bottom", 14)
	card.add_child(pad)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	pad.add_child(v)
	v.add_child(_label(Loc.t(str(Buffs.RARITY[rar])), 24, col))
	var icon := IconRect.new()
	icon.custom_minimum_size = Vector2(60, 60)
	icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	icon.set_kind(Cards.icon_of(cid))
	v.add_child(icon)
	v.add_child(_label(Loc.t(Cards.name_of(cid)), 28, Color.WHITE))
	var val := _label(Cards.value_text(o), 30, PixelUI.GOOD)
	val.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	val.custom_minimum_size = Vector2(300, 0)
	v.add_child(val)
	var have := int(_base.cards.get(cid, 0))
	var mx := int(Cards.info(cid)["max"])
	var own := ("   (%s %d/%d)" % [Loc.t("owned"), have, mx]) if (have > 0 and mx > 0) else (("   (%s %d)" % [Loc.t("owned"), have]) if have > 0 else "")
	var ds := _label(Loc.t(Cards.desc_of(cid)) + own, 22, Color(0.86, 0.82, 0.72))
	ds.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ds.custom_minimum_size = Vector2(300, 84)
	ds.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(ds)
	var tl := ""
	for tg in Cards.tags_of(cid):
		tl += ("  " if tl != "" else "") + Loc.t(str(tg))
	var tags := Cards.tags_of(cid) as Array
	v.add_child(_label(tl, 22, Cards.TAG_COL.get(str(tags[0]), PixelUI.DIM) if not tags.is_empty() else PixelUI.DIM))
	var btn := Button.new()
	btn.focus_mode = Control.FOCUS_NONE
	btn.custom_minimum_size = Vector2(300, 60)
	btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	btn.add_theme_font_size_override("font_size", PixelUI.mfs(26))
	if bool(o["sold"]):
		btn.text = Loc.t("Sold")
		btn.disabled = true
	else:
		btn.text = "[%d]  %d %s" % [i + 1, card_price(i), Loc.t("gold")]
		btn.disabled = coins < card_price(i)
		btn.pressed.connect(_ask.bind("card", i))
	v.add_child(btn)
	return card
