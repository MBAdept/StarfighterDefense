class_name ShopMenu
extends Control
## [Vorgabe 0.15.0] Shop an der Shop-Station (ab Normal): Upgrades und Bomben gegen Credits.
## 3 × 3 Karten mit gezeichneten Icons; anklickbar mit Maus, wählbar mit Pfeilen/Steuerkreuz, kaufen mit Enter/A.
## Höhere Stufen sind gesperrt, bis die niedrigere gekauft ist. ZURÜCK (Esc/B) schließt den Shop (angedockt bleiben,
## FEUER öffnet ihn wieder), ABFLUG öffnet die Systemkarte. Normal–Hart: die Strategiezeit steht still, solange der
## Shop offen ist (GameState.shop_open); Experte: sie läuft weiter.

signal closed

const CARD_SIZE := Vector2(380, 228)

var _cards: Array = []
var _credits_label: Label
var _info_label: Label
var _flash := {}          ## Karten-ID → Restzeit des Kauf-Aufblitzens
var _deny := {}           ## Karten-ID → Restzeit des Ablehnungs-Rots


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = UITheme.get_theme()
	mouse_filter = Control.MOUSE_FILTER_STOP
	var dim := ColorRect.new()
	dim.color = Color(0, 0.01, 0.03, 0.72)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var panel := PanelContainer.new()
	center.add_child(panel)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	panel.add_child(vb)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 40)
	vb.add_child(head)
	var title := UITheme.title_label("SHOP · %s" % GameState.SHOP_STATION_NAME.to_upper(), 40)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	_credits_label = UITheme.label("", 34, UITheme.AMBER, "display")
	_credits_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_credits_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	head.add_child(_credits_label)
	var note := "Die Zeit steht still, solange du einkaufst." if Config.shop_pauses_time else "Achtung: Die Zeit läuft weiter, während du einkaufst!"
	vb.add_child(UITheme.label(note, 20, UITheme.TEXT_DIM if Config.shop_pauses_time else UITheme.AMBER))
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 16)
	grid.add_theme_constant_override("v_separation", 16)
	vb.add_child(grid)
	for it in GameState.SHOP_ITEMS:
		var c := ShopCard.new()
		c.item_id = String(it.id)
		c.line = String(it.line)
		c.tier = int(it.tier)
		c.menu = self
		c.custom_minimum_size = CARD_SIZE
		c.focus_mode = Control.FOCUS_ALL
		c.pressed.connect(_on_card_pressed.bind(c))
		c.focus_entered.connect(func():
			Audio.ui("ui_move")
			_update_info(c))
		c.mouse_entered.connect(func(): c.grab_focus())
		grid.add_child(c)
		_cards.append(c)
	_info_label = UITheme.label("", 20, UITheme.TEXT)
	_info_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_info_label.custom_minimum_size = Vector2(0, 30)
	vb.add_child(_info_label)
	var foot := HBoxContainer.new()
	foot.alignment = BoxContainer.ALIGNMENT_CENTER
	foot.add_theme_constant_override("separation", 24)
	vb.add_child(foot)
	var back := UITheme.button("ZURÜCK", close_shop)
	foot.add_child(back)
	var leave := UITheme.button("ABFLUG · KARTE", _leave)
	foot.add_child(leave)
	vb.add_child(UITheme.label("Pfeile/Steuerkreuz: wählen · Enter/A/Klick: kaufen · Esc/B: zurück · LEERTASTE: Karte", 17, UITheme.TEXT_DIM))
	# Fokus-Nachbarn: von der unteren Kartenreihe zu den Knöpfen
	for i in range(6, 9):
		_cards[i].focus_neighbor_bottom = back.get_path()
	back.focus_neighbor_top = _cards[6].get_path()
	leave.focus_neighbor_top = _cards[7].get_path()
	_refresh()
	GameState.shop_open = true
	GameState.stats.shop_visits = int(GameState.stats.get("shop_visits", 0)) + 1
	Audio.sfx("map_open", -4.0, 1.15, 0.0, "UI")
	await get_tree().process_frame
	if not _cards.is_empty():
		_cards[0].grab_focus()


func _exit_tree() -> void:
	GameState.shop_open = false


func _process(delta: float) -> void:
	for k in _flash.keys():
		_flash[k] -= delta
		if _flash[k] <= 0.0:
			_flash.erase(k)
	for k in _deny.keys():
		_deny[k] -= delta
		if _deny[k] <= 0.0:
			_deny.erase(k)
	_refresh()


func _refresh() -> void:
	_credits_label.text = "%s %s" % [I18n.t("CREDITS"), I18n.num(GameState.credits())]
	for c in _cards:
		c.queue_redraw()


func flash_of(id: String) -> float:
	return clampf(float(_flash.get(id, 0.0)) / 0.5, 0.0, 1.0)


func deny_of(id: String) -> float:
	return clampf(float(_deny.get(id, 0.0)) / 0.4, 0.0, 1.0)


func _on_card_pressed(c: ShopCard) -> void:
	var st := GameState.shop_state(c.item_id)
	if GameState.shop_buy(c.item_id):
		_flash[c.item_id] = 0.5
		Audio.sfx("refuel_complete" if c.line != "bomb" else "refuel_tick", -2.0, 1.2, 0.0, "UI")
	else:
		_deny[c.item_id] = 0.4
		Audio.ui("ui_error", -4.0)
		var why := {"owned": "Schon gekauft.", "locked": "Erst die Stufe davor kaufen.", "poor": "Zu wenig Credits.",
			"full": "Kein Platz mehr für Bomben – Laderaum ausbauen."}
		_info_label.text = I18n.t(why.get(st, ""))
		return
	_update_info(c)


func _update_info(c: ShopCard) -> void:
	_info_label.text = I18n.t(ShopCard.describe(c.item_id))


func close_shop() -> void:
	Audio.sfx("map_close", -4.0, 1.15, 0.0, "UI")
	GameState.shop_open = false
	closed.emit()
	queue_free()


func _leave() -> void:
	close_shop()
	Main.instance.open_map()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		close_shop()
		get_viewport().set_input_as_handled()


# =============================================================================================
#  Karte eines Angebots (gezeichnet: Rahmen nach Zustand, Icon, Titel, Wirkung, Preis/Zustand)
# =============================================================================================
class ShopCard extends Button:
	var item_id := ""
	var line := ""
	var tier := 0
	var menu: ShopMenu

	func _ready() -> void:
		flat = true
		auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		var empty := StyleBoxEmpty.new()
		for st in ["normal", "hover", "pressed", "focus", "disabled", "hover_pressed"]:
			add_theme_stylebox_override(st, empty)

	static func title_of(id: String) -> String:
		match id:
			"laser1":
				return "LASER-TAKT I"
			"laser2":
				return "LASER-TAKT II"
			"reload":
				return "ENERGIE-RELOAD"
			"motor1":
				return "MOTOR-EFFIZIENZ I"
			"motor2":
				return "MOTOR-EFFIZIENZ II"
			"bomb":
				return "BOMBE"
			"cargo1":
				return "LADERAUM I"
			"cargo2":
				return "LADERAUM II"
			"bombs_fill":
				return "BOMBEN AUFFÜLLEN"
		return id

	## Wirkung in einer Zeile (deutscher Ausgangstext, Zahlen aus den Spielwerten).
	static func effect_of(id: String) -> String:
		var li: Array = Config.shop_laser_intervals
		var mf: Array = Config.shop_motor_factors
		var ce: Array = Config.shop_cargo_extra
		match id:
			"laser1":
				return "Schussfolge %s → %s s" % [I18n.dec(li[0], 2), I18n.dec(li[1], 2)]
			"laser2":
				return "Schussfolge %s → %s s" % [I18n.dec(li[1], 2), I18n.dec(li[2], 2)]
			"reload":
				return "+%d %% Energie alle %d s" % [int(Config.shop_reload_amount), int(Config.shop_reload_interval)]
			"motor1":
				return "Sprünge kosten %d %% weniger Energie" % int(round((1.0 - float(mf[1])) * 100.0))
			"motor2":
				return "Sprünge kosten %d %% weniger Energie" % int(round((1.0 - float(mf[2])) * 100.0))
			"bomb":
				return "+1 Bombe · an Bord %d / %d" % [GameState.bombs, GameState.bombs_capacity()]
			"cargo1":
				return "+%d Bombenplätze (%d)" % [int(ce[1]) - int(ce[0]), Config.bombs_max + int(ce[1])]
			"cargo2":
				return "+%d Bombenplätze (%d)" % [int(ce[2]) - int(ce[1]), Config.bombs_max + int(ce[2])]
			"bombs_fill":
				return "+%d Bomben · an Bord %d / %d" % [GameState.shop_fill_count(), GameState.bombs, GameState.bombs_capacity()]
		return ""

	## Ausführlichere Zeile unter dem Raster.
	static func describe(id: String) -> String:
		match id:
			"laser1", "laser2":
				return "Bordlaser schießt schneller (Dauerfeuer bei gehaltenem Feuerknopf)."
			"reload":
				return "Lädt die Energie langsam nach, überall und jederzeit (nicht über 100 %)."
			"motor1", "motor2":
				return "Gilt für alle Sprünge, auch ins Feindsystem und zurück."
			"bomb", "bombs_fill":
				return "Bomben gibt es nur hier – die Stationen laden keine Bomben mehr."
			"cargo1", "cargo2":
				return "Mehr Bomben an Bord – weniger Flüge zum Shop."
		return ""

	func _draw() -> void:
		var st := GameState.shop_state(item_id)
		var r := Rect2(Vector2.ZERO, size)
		var col := UITheme.CYAN
		match st:
			"owned":
				col = UITheme.GREEN
			"locked":
				col = Color(0.4, 0.45, 0.5)
			"poor", "full":
				col = UITheme.TEXT_DIM
		var fl := menu.flash_of(item_id) if menu else 0.0
		var dn := menu.deny_of(item_id) if menu else 0.0
		var focus := has_focus()
		var bg := Color(0.03, 0.08, 0.14, 0.92).lerp(Color(col, 0.35), fl * 0.6)
		if focus:
			bg = bg.lerp(Color(col, 0.22), 0.5)
		draw_rect(r, bg)
		var border := col.lerp(UITheme.RED, dn)
		draw_rect(r.grow(-1), Color(border, 1.0 if focus else 0.55), false, 3.0 if focus else 1.5)
		# Icon links
		var icon_c := Vector2(76, size.y * 0.5 - 8)
		var icol := col if st != "locked" else Color(0.45, 0.5, 0.55)
		_draw_icon(icon_c, 46.0, icol)
		if tier > 0:
			var f := Assets.font("display")
			draw_string(f, Vector2(18, 34), "I" if tier == 1 else "II", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(icol, 0.9))
		# Texte rechts
		var x := 146.0
		var w := size.x - x - 14.0
		var fdisp := Assets.font("display")
		var fbody := Assets.font("body")
		var fmono := Assets.font("mono")
		var t := I18n.t(title_of(item_id))
		var fs := 24
		while fs > 15 and fdisp.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > w:
			fs -= 1
		draw_string(fdisp, Vector2(x, 52), t, HORIZONTAL_ALIGNMENT_LEFT, w, fs, Color(UITheme.TEXT if st != "locked" else UITheme.TEXT_DIM, 1.0))
		var eff := I18n.t(effect_of(item_id))
		draw_multiline_string(fbody, Vector2(x, 88), eff, HORIZONTAL_ALIGNMENT_LEFT, w, 19, 3, Color(UITheme.TEXT_DIM, 0.95))
		# Preis bzw. Zustand unten
		var bottom := ""
		var bcol := UITheme.AMBER
		match st:
			"owned":
				bottom = I18n.t("GEKAUFT")
				bcol = UITheme.GREEN
			"locked":
				bottom = I18n.t("GESPERRT")
				bcol = Color(0.55, 0.6, 0.65)
			"full":
				bottom = I18n.t("LADERAUM VOLL")
				bcol = UITheme.TEXT_DIM
			_:
				var price := GameState.shop_price(item_id)
				if item_id == "bombs_fill" and price <= 0:
					price = Config.shop_bomb_price
				bottom = "%s CR" % I18n.num(price)
				bcol = UITheme.AMBER if st == "buy" else UITheme.RED
		draw_string(fmono, Vector2(x, size.y - 22), bottom, HORIZONTAL_ALIGNMENT_LEFT, w, 26, bcol)
		if st == "poor":
			draw_string(fbody, Vector2(x, size.y - 52), I18n.t("zu wenig Credits"), HORIZONTAL_ALIGNMENT_LEFT, w, 16, Color(UITheme.RED, 0.85))
		elif st == "locked":
			draw_string(fbody, Vector2(x, size.y - 52), I18n.t("erst Stufe I kaufen"), HORIZONTAL_ALIGNMENT_LEFT, w, 16, Color(0.6, 0.65, 0.7, 0.9))

	# --- Icons (selbst gezeichnet) -------------------------------------------------------------
	func _draw_icon(c: Vector2, s: float, col: Color) -> void:
		draw_circle(c, s * 1.18, Color(col, 0.08))
		draw_arc(c, s * 1.18, 0, TAU, 48, Color(col, 0.45), 2.0, true)
		match line:
			"laser":
				# Kanone mit drei Strahlen
				draw_rect(Rect2(c + Vector2(-s * 0.75, -s * 0.16), Vector2(s * 0.7, s * 0.32)), col)
				draw_rect(Rect2(c + Vector2(-s * 0.95, -s * 0.3), Vector2(s * 0.28, s * 0.6)), Color(col, 0.7))
				for i in 3:
					var y := (i - 1) * s * 0.28
					draw_line(c + Vector2(-s * 0.02, 0), c + Vector2(s * 0.85, y), Color(col.lightened(0.3), 0.95), 3.0, true)
				draw_circle(c + Vector2(-s * 0.02, 0), s * 0.12, col.lightened(0.4))
			"motor":
				# Triebwerksdüse mit Flamme
				var noz := PackedVector2Array([c + Vector2(-s * 0.8, -s * 0.35), c + Vector2(-s * 0.15, -s * 0.22),
					c + Vector2(-s * 0.15, s * 0.22), c + Vector2(-s * 0.8, s * 0.35)])
				draw_colored_polygon(noz, col)
				var flame := PackedVector2Array([c + Vector2(-s * 0.12, -s * 0.24), c + Vector2(s * 0.85, 0), c + Vector2(-s * 0.12, s * 0.24)])
				draw_colored_polygon(flame, Color(UITheme.AMBER, 0.85))
				var core := PackedVector2Array([c + Vector2(-s * 0.1, -s * 0.11), c + Vector2(s * 0.45, 0), c + Vector2(-s * 0.1, s * 0.11)])
				draw_colored_polygon(core, Color(1, 1, 0.85, 0.95))
			"cargo":
				# Frachtkiste mit Bomben
				var box := Rect2(c + Vector2(-s * 0.8, -s * 0.55), Vector2(s * 1.6, s * 1.1))
				draw_rect(box, Color(col, 0.18))
				draw_rect(box, col, false, 3.0)
				draw_line(box.position + Vector2(0, box.size.y * 0.3), box.position + Vector2(box.size.x, box.size.y * 0.3), Color(col, 0.7), 2.0)
				for i in 3:
					_bomb_shape(c + Vector2((i - 1) * s * 0.48, s * 0.12), s * 0.18, col)
			"reload":
				# Batterie mit Blitz
				var bat := Rect2(c + Vector2(-s * 0.75, -s * 0.42), Vector2(s * 1.4, s * 0.84))
				draw_rect(bat, Color(col, 0.15))
				draw_rect(bat, col, false, 3.0)
				draw_rect(Rect2(c + Vector2(s * 0.65, -s * 0.18), Vector2(s * 0.16, s * 0.36)), col)
				var bolt := PackedVector2Array([c + Vector2(s * 0.08, -s * 0.36), c + Vector2(-s * 0.28, s * 0.06), c + Vector2(-s * 0.02, s * 0.06),
					c + Vector2(-s * 0.12, s * 0.38), c + Vector2(s * 0.3, -s * 0.08), c + Vector2(s * 0.03, -s * 0.08)])
				draw_colored_polygon(bolt, UITheme.AMBER)
			"bomb":
				if item_id == "bombs_fill":
					for i in 3:
						_bomb_shape(c + Vector2((i - 1) * s * 0.55, (0.15 if i == 1 else -0.1) * s), s * 0.28, col)
				else:
					_bomb_shape(c, s * 0.5, col)

	func _bomb_shape(p: Vector2, r: float, col: Color) -> void:
		draw_circle(p, r, col)
		draw_circle(p + Vector2(-r * 0.3, -r * 0.3), r * 0.28, Color(1, 1, 1, 0.35))
		var fin := PackedVector2Array([p + Vector2(-r * 0.5, -r * 0.8), p + Vector2(0, -r * 1.55), p + Vector2(r * 0.5, -r * 0.8)])
		draw_colored_polygon(fin, Color(col, 0.8))
		draw_line(p + Vector2(0, -r * 1.55), p + Vector2(r * 0.4, -r * 1.9), Color(UITheme.AMBER, 0.9), 2.0)
