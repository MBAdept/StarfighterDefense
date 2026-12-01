class_name OptionsMenu
extends Control
## Optionen: Audio, Grafik, Steuerung und Spieloptionen (inkl. [VERMUTET]-Schalter).

signal closed

var _first: Control
var _lang_opt: Control


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = UITheme.get_theme()
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build()
	await get_tree().process_frame
	if _first:
		_first.grab_focus()


## [0.14.8] Aufbau ausgelagert: Nach einem Sprachwechsel wird das Menü in der neuen Sprache neu aufgebaut.
func _build() -> void:
	var dim := ColorRect.new()
	dim.color = Color(0, 0.01, 0.03, 0.78)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(1060, 0)
	center.add_child(panel)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 14)
	panel.add_child(vb)
	vb.add_child(UITheme.title_label("OPTIONEN", 46))
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(1000, 700)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true   # [0.14.3] Steuerkreuz/Pfeile: die Liste rollt zum gewählten Eintrag mit
	vb.add_child(scroll)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 30)
	grid.add_theme_constant_override("v_separation", 10)
	scroll.add_child(grid)

	_section(grid, "AUDIO")
	_first = _slider(grid, "Gesamtlautstärke", "master_volume", 0.0, 1.0)
	_slider(grid, "Musik", "music_volume", 0.0, 1.0)
	_slider(grid, "Effekte", "sfx_volume", 0.0, 1.0)
	_section(grid, "GRAFIK")
	_check(grid, "Vollbild (%s)" % Settings.fullscreen_shortcut_label(), "fullscreen")
	_check(grid, "VSync", "vsync")
	_choice(grid, "Grafikqualität", "quality", Settings.QUALITY_NAMES, [0, 1, 2])
	_check(grid, "Cockpit mit Head-Up-Display (aus = klassisch)", "cockpit_view")
	_check(grid, "Retro-Filter (Scanlines/Vignette)", "retro_filter")
	_slider(grid, "Bildschirmwackeln", "screen_shake", 0.0, 1.5)
	_section(grid, "STEUERUNG & ANZEIGE")
	_check(grid, "Automatische Waffenwahl", "auto_weapon")
	_check(grid, "Y-Achse invertieren", "invert_y")
	_check(grid, "Pfeile zu Gegnern außerhalb der Sicht", "offscreen_indicators")
	_check(grid, "Planetenscanner dreht mit Flugrichtung", "scanner_heading_up")
	_section(grid, "SPIEL")
	_lang_opt = _choice(grid, "Sprache", "language", Settings.LANGUAGE_NAMES, Settings.LANGUAGE_VALUES)
	(_lang_opt as OptionButton).item_selected.connect(func(_i): _on_language_changed.call_deferred())
	_choice(grid, "Orbit-Start: Fighter", "orbit_fighters", ["9 Fighter", "12 Fighter"], [9, 12])
	_check(grid, "Schwadron mit nur 1 Zerstörer fliegt im Dritteltempo", "single_destroyer_slow")
	var dvals := []
	for i in Config.DIFFICULTY_LEVELS.size():
		dvals.append(i)
	var dopt := _choice(grid, "Schwierigkeit", "difficulty", Settings.difficulty_names(), dvals)
	(dopt as OptionButton).tooltip_text = _difficulty_help()
	# [0.14.0] Beschreibung der Stufe sichtbar unter der Auswahl (auch für Tastatur/Gamepad, ohne Tooltip)
	_row_label(grid, "")
	var dl := UITheme.label("", 18, UITheme.TEXT_DIM)
	dl.text = Config.difficulty_desc(Settings.difficulty)   # schon übersetzt (Platzhalter eingesetzt)
	dl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dl.custom_minimum_size = Vector2(520, 0)
	grid.add_child(dl)
	(dopt as OptionButton).item_selected.connect(func(_i):
		(dopt as OptionButton).tooltip_text = _difficulty_help()
		dl.text = Config.difficulty_desc(Settings.difficulty))
	if GameState.in_game:
		# die Stufe gilt für die ganze Partie (eigene Highscore-Liste) – nur im Hauptmenü änderbar
		(dopt as OptionButton).disabled = true
		(dopt as OptionButton).focus_mode = Control.FOCUS_NONE
		_row_label(grid, "")
		grid.add_child(UITheme.label("Schwierigkeit nur im Hauptmenü änderbar", 18, UITheme.TEXT_DIM))
	# [0.14.3] Mit Steuerkreuz/Pfeilen rollt die Liste nur bis zum gewählten Eintrag. Beim letzten wählbaren Eintrag
	# ganz nach unten rollen, damit auch die Zeilen darunter (Beschreibung der Schwierigkeit, Hinweis) sichtbar sind.
	for i in range(grid.get_child_count() - 1, -1, -1):
		var c := grid.get_child(i) as Control
		if c and c.focus_mode != Control.FOCUS_NONE:
			c.focus_entered.connect(_scroll_to_end.bind(scroll))
			break

	var back := UITheme.button("ZURÜCK", _close)
	back.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	vb.add_child(back)


## Sprachwechsel: Menü in der neuen Sprache neu aufbauen, Fokus bleibt auf der Sprachauswahl.
func _on_language_changed() -> void:
	for c in get_children():
		remove_child(c)
		c.queue_free()
	_first = null
	_build()
	await get_tree().process_frame
	if is_instance_valid(_lang_opt):
		_lang_opt.grab_focus()


func _scroll_to_end(scroll: ScrollContainer) -> void:
	await get_tree().process_frame   # nach dem Mitrollen von follow_focus
	if is_instance_valid(scroll):
		scroll.scroll_vertical = int(scroll.get_v_scroll_bar().max_value)


func _section(grid: GridContainer, text: String) -> void:
	var l := UITheme.label(text, 22, UITheme.CYAN, "display")
	grid.add_child(l)
	grid.add_child(Control.new())


func _row_label(grid: GridContainer, text: String) -> void:
	var l := UITheme.label(text, 26, UITheme.TEXT)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_child(l)


func _slider(grid: GridContainer, text: String, key: String, mn: float, mx: float) -> Control:
	_row_label(grid, text)
	var s := HSlider.new()
	s.min_value = mn
	s.max_value = mx
	s.step = 0.05
	s.value = Settings.get(key)
	s.custom_minimum_size = Vector2(320, 36)
	s.focus_mode = Control.FOCUS_ALL
	s.value_changed.connect(func(v):
		Settings.set(key, v)
		Settings.apply()
		Audio.ui("ui_move", -6.0)
	)
	grid.add_child(s)
	return s


func _check(grid: GridContainer, text: String, key: String) -> Control:
	_row_label(grid, text)
	var c := CheckButton.new()
	c.button_pressed = Settings.get(key)
	UITheme.set_text(c, "AN" if c.button_pressed else "AUS")
	c.focus_mode = Control.FOCUS_ALL
	c.toggled.connect(func(on):
		Settings.set(key, on)
		UITheme.set_text(c, "AN" if on else "AUS")
		Settings.apply()
		Audio.ui("ui_select")
	)
	grid.add_child(c)
	return c


func _choice(grid: GridContainer, text: String, key: String, labels: Array, values: Array) -> Control:
	_row_label(grid, text)
	var o := OptionButton.new()
	UITheme.set_items(o, labels)
	o.selected = maxi(values.find(Settings.get(key)), 0)
	o.focus_mode = Control.FOCUS_ALL
	o.item_selected.connect(func(i):
		Settings.set(key, values[i])
		Settings.apply()
		Audio.ui("ui_select")
	)
	grid.add_child(o)
	return o


## Beschreibung der gewählten Stufe (Tooltip; Struktur der Stufe gilt ab der nächsten Partie).
func _difficulty_help() -> String:
	var lvl: Dictionary = Config.difficulty_level(Settings.difficulty)
	return "%s: %s" % [I18n.t(lvl.name), Config.difficulty_desc(Settings.difficulty)]


func _close() -> void:
	Settings.save_settings()
	closed.emit()
	queue_free()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("pause"):
		Audio.ui("ui_back")
		_close()
		get_viewport().set_input_as_handled()
