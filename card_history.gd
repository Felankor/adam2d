class_name CardHistory
extends RefCounted

# The run history: every card picked, in order, as small icons framed in their rarity colour, with the tag counts
# on top. Hover a card to read it and see the level it was picked at. Shown on the pause and game-over windows.

static func make(b: Base, width: float = 620.0, max_h: float = 150.0) -> Control:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	if b == null or b.card_log.is_empty():
		return box
	var counts := b.tag_counts()
	var tl := ""
	for t in Cards.TAGS:
		if int(counts.get(str(t), 0)) > 0:
			tl += ("   " if tl != "" else "") + "%s %d" % [Loc.t(str(t)), int(counts[t])]
	var head := Label.new()
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	head.add_theme_font_size_override("font_size", PixelUI.mfs(24))
	head.add_theme_color_override("font_color", PixelUI.GOLD)
	head.text = "%s (%d)" % [Loc.t("Cards"), b.card_log.size()]
	box.add_child(head)
	if tl != "":
		var tags := Label.new()                      # the build counts get their own line and wrap inside the window
		tags.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		tags.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		tags.custom_minimum_size = Vector2(width, 0.0)
		tags.add_theme_font_size_override("font_size", PixelUI.mfs(22))
		tags.add_theme_color_override("font_color", PixelUI.CREAM)
		tags.add_theme_color_override("font_outline_color", Color(0.03, 0.02, 0.02))
		tags.add_theme_constant_override("outline_size", PixelUI.ol(3))
		tags.text = tl
		box.add_child(tags)
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(width, max_h)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(sc)
	var flow := HFlowContainer.new()
	flow.custom_minimum_size = Vector2(width - 18.0, 0.0)
	flow.add_theme_constant_override("h_separation", 6)
	flow.add_theme_constant_override("v_separation", 6)
	sc.add_child(flow)
	for e in b.card_log:
		var arr: Array = e
		var cid := str(arr[0])
		if not Cards.valid(cid):
			continue
		var rar := clampi(int(arr[2]), 0, Buffs.RARITY.size() - 1)
		var cell := RarityCell.make(Cards.icon_of(cid), Buffs.RARITY_COL[rar], rar, 0, 58.0)
		flow.add_child(cell)
		Tip.attach(cell, Loc.t(Cards.name_of(cid)), Loc.t(Cards.desc_of(cid)), Cards.icon_of(cid), "%s %d  -  %s" % [Loc.t("Level"), int(arr[1]), Loc.t(str(Buffs.RARITY[rar]))])
	return box

# The build as it stands: one cell per card (not per pick) with its stack count, rule cards first, highest rarity first.
# Scrolls when it grows. Used by the Castle (Tab) window.
static func make_stacks(b: Base, width: float = 680.0, max_h: float = 190.0) -> Control:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	var counts := b.tag_counts() if b != null else {}
	var tl := ""
	for t in Cards.TAGS:
		if int(counts.get(str(t), 0)) > 0:
			tl += ("   " if tl != "" else "") + "%s %d" % [Loc.t(str(t)), int(counts[t])]
	var best := {}                                   # id -> highest rarity picked
	if b != null:
		for e in b.card_log:
			var arr: Array = e
			var cid := str(arr[0])
			best[cid] = maxi(int(best.get(cid, 0)), clampi(int(arr[2]), 0, Buffs.RARITY.size() - 1))
	var ids: Array = []
	for cid in (b.cards.keys() if b != null else []):
		if Cards.valid(str(cid)) and int(b.cards[cid]) > 0:
			ids.append(str(cid))
	ids.sort_custom(func(x: String, y: String) -> bool:
		var rx := 1 if Cards.is_rule(x) else 0
		var ry := 1 if Cards.is_rule(y) else 0
		if rx != ry:
			return rx > ry
		var qx := int(best.get(x, 0))
		var qy := int(best.get(y, 0))
		if qx != qy:
			return qx > qy
		return x < y)
	var head := Label.new()
	head.add_theme_font_size_override("font_size", PixelUI.mfs(22))
	head.add_theme_color_override("font_color", PixelUI.GOLD if not ids.is_empty() else PixelUI.DIM)
	head.text = ("%s: %s" % [Loc.t("Build"), tl]) if tl != "" else Loc.t("No cards yet: pick one on your next level-up")
	head.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	head.custom_minimum_size = Vector2(width, 0.0)
	box.add_child(head)
	if ids.is_empty():
		return box
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(width, max_h)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(sc)
	var flow := HFlowContainer.new()
	flow.custom_minimum_size = Vector2(width - 18.0, 0.0)
	flow.add_theme_constant_override("h_separation", 8)
	flow.add_theme_constant_override("v_separation", 8)
	sc.add_child(flow)
	for cid in ids:
		var n := int(b.cards[cid])
		var rar := int(best.get(cid, 0))
		if Cards.is_rule(cid):
			rar = int(Cards.info(cid)["rar"])
		var cell := RarityCell.make(Cards.icon_of(cid), Buffs.RARITY_COL[rar], rar, n, 70.0)
		flow.add_child(cell)
		Tip.attach(cell, Loc.t(Cards.name_of(cid)), Loc.t(Cards.desc_of(cid)), Cards.icon_of(cid), "x%d  -  %s" % [n, Loc.t(str(Buffs.RARITY[rar]))])
	return box

# The relics held, as framed icons in the colour of their build. Used by the Castle (Tab) window.
static func make_relics(b: Base) -> Control:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	if b == null or b.relics.is_empty():
		var l := Label.new()
		l.text = Loc.t("No relics yet: defeat Rogue Castles")
		l.add_theme_font_size_override("font_size", PixelUI.mfs(22))
		l.add_theme_color_override("font_color", PixelUI.DIM)
		box.add_child(l)
		return box
	var flow := HFlowContainer.new()
	flow.custom_minimum_size = Vector2(660.0, 0.0)
	flow.add_theme_constant_override("h_separation", 8)
	flow.add_theme_constant_override("v_separation", 8)
	box.add_child(flow)
	for rid in b.relics:
		var id := str(rid)
		if not Relics.valid(id):
			continue
		var cell := RarityCell.make(Relics.icon_of(id), Relics.color_of(id), 4, 0, 70.0)
		flow.add_child(cell)
		Tip.attach(cell, Loc.t(Relics.name_of(id)), Loc.t(Relics.desc_of(id)), Relics.icon_of(id), "%s  -  %s" % [Loc.t("Relic"), Loc.t(Relics.tag_of(id))])
	return box
