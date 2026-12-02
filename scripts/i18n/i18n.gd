class_name I18n
extends RefCounted
## =============================================================================================
##  [0.14.8] Übersetzung (Deutsch = Ausgangssprache, Englisch = scripts/i18n/catalog_en.gd).
##  Übersetzt wird zentral dort, wo Text auf den Bildschirm kommt (Banner, HUD-Zeichenfunktionen, Karte, Menüs,
##  Funkmeldungen) – die Spiellogik bleibt deutsch. Ein Eintrag mit Platzhaltern (%s, %d, %.1f …) übersetzt auch
##  den fertig formatierten Text: Er wird als Muster erkannt, die eingesetzten Werte werden übernommen (Text-Werte
##  selbst wieder übersetzt). Die englische Vorlage hat dieselben Platzhalter in derselben Reihenfolge.
##  Ganze Texte stehen zusätzlich im TranslationServer, damit Godot Label/Button-Texte automatisch übersetzt.
## =============================================================================================

const CATALOG := preload("res://scripts/i18n/catalog_en.gd")
const MAX_CACHE := 6000

static var _lang := "de"
static var _cache := {}
## Muster: [RegEx, englische Teile, Platzhalter-Typen, längster fester Textteil, Spezifität]. Vorsortiert nach dem
## ersten Zeichen (fester Anfang) bzw. dem letzten Zeichen (fester Schluss), damit pro Text nur wenige geprüft werden.
static var _pat_first := {}
static var _pat_last := {}
static var _pat_rest: Array = []
static var _letters: RegEx
static var _loaded := false
static var _upper := {}              ## GROSSGESCHRIEBENE Fassung ganzer Einträge (z. B. Stadtnamen in Bannern)
static var _alt := {}                ## Zusatzschlüssel: „  ·  “ zu „ · “ zusammengezogen (Kopfspalte im Cockpit)
static var missing := {}             ## Testhilfe: nicht übersetzte Texte mit deutschen Merkmalen (nur Englisch)
static var record_missing := false   ## Testhilfe an (--i18n_dump); sonst kein Aufwand dafür
static var _de_marker: RegEx


## Sprache setzen: "auto" (Systemsprache: Deutsch → de, sonst en), "de" oder "en".
static func set_language(choice: String) -> void:
	var lang := choice
	if choice == "auto" or choice == "":
		lang = "de" if OS.get_locale_language() == "de" else "en"
	if lang != "de" and lang != "en":
		lang = "en"
	_lang = lang
	_cache.clear()
	if lang == "en":
		_load()
	TranslationServer.set_locale(lang)


static func language() -> String:
	return _lang


static func is_english() -> bool:
	return _lang == "en"


## Text übersetzen (Deutsch: unverändert).
static func t(text: String) -> String:
	if _lang == "de" or text.is_empty():
		return text
	if _cache.has(text):
		return _cache[text]
	if _letters != null and _letters.search(text) == null:
		return text   # nur Zahlen/Zeichen (Punkte, Prozent, Uhrzeit …): nichts zu übersetzen, nicht zwischenspeichern
	var out := _translate(text)
	if _cache.size() > MAX_CACHE:
		_cache.clear()
	_cache[text] = out
	return out


## [0.15.0] Ganzzahl mit Tausenderpunkt (Deutsch: 12.345) bzw. Tausenderkomma (Englisch: 12,345).
static func num(n: int) -> String:
	var neg := n < 0
	var s := str(absi(n))
	var out := ""
	while s.length() > 3:
		out = ("," if _lang == "en" else ".") + s.right(3) + out
		s = s.left(s.length() - 3)
	return ("-" if neg else "") + s + out


## Dezimalzahl mit Komma (Deutsch) bzw. Punkt (Englisch).
static func dec(x: float, digits := 1) -> String:
	var s := ("%." + str(digits) + "f") % x
	return s.replace(".", ",") if _lang == "de" else s


static func _translate(text: String) -> String:
	var d: Dictionary = CATALOG.MESSAGES
	if d.has(text):
		return d[text]
	# führende/abschließende Leerzeichen erhalten
	var stripped := text.strip_edges()
	if stripped != text and d.has(stripped):
		return text.replace(stripped, d[stripped])
	if _alt.has(text):
		return _alt[text]
	if _upper.has(text):
		return _upper[text]
	# Muster: das spezifischste passende aus den drei Vorauswahl-Listen (jede nach Spezifität sortiert)
	var best: Array = []
	var best_m: RegExMatch = null
	for lst in [_pat_first.get(text[0], []), _pat_last.get(text[text.length() - 1], []), _pat_rest]:
		for p in lst:
			if not best.is_empty() and int(p[4]) <= int(best[4]):
				break
			if not text.contains(p[3]):   # schneller Vorfilter: längster fester Teil des Musters
				continue
			var m := (p[0] as RegEx).search(text)
			if m != null:
				best = p
				best_m = m
				break
	if not best.is_empty():
		var parts: Array = best[1]
		var types: Array = best[2]
		var out := ""
		for i in parts.size():
			out += parts[i]
			if i < types.size():
				var v := best_m.get_string(i + 1)
				out += t(v) if types[i] == "s" else v
		return out
	# Zusammengesetzte Zeilen mit " · " einzeln übersetzen (z. B. „BEREIT · gegen Fighter“)
	if text.contains(" · "):
		var segs := text.split(" · ")
		var changed := false
		for i in segs.size():
			var tr_seg := t(segs[i])
			if tr_seg != segs[i]:
				changed = true
			segs[i] = tr_seg
		if changed:
			return " · ".join(segs)
	_note_missing(text)
	return text


static func _note_missing(text: String) -> void:
	if not record_missing:
		return
	if _de_marker == null:
		_de_marker = RegEx.new()
		_de_marker.compile("[äöüÄÖÜß]|\\b(und|oder|der|die|das|dem|den|des|ein|eine|mit|nicht|noch|auf|für|ist|sind|bei|nach|im|zum|zur|vom|wird|werden|keine?|Städte|Stadt|Schwadron\\w*|Zerstörer|Flaggschiff\\w*|Energie|Bomben|Karte|Feind\\w*|LEERTASTE|BEREIT|WIRD|LÄDT|gesichtet|zerstört|vernichtet)\\b")
	if _de_marker.search(text) != null and missing.size() < 2000:
		missing[text] = true


static func _load() -> void:
	if _loaded:
		return
	_loaded = true
	_letters = RegEx.new()
	_letters.compile("[A-Za-zÄÖÜäöüß]")
	var d: Dictionary = CATALOG.MESSAGES
	var trn := Translation.new()
	trn.locale = "en"
	var ph := RegEx.new()
	ph.compile("%(?:[-+0]*\\d*(?:\\.\\d+)?)([sdf%])")
	var entries := []
	var pairs := []
	for k in d.keys():
		pairs.append([k, d[k]])
		if str(k).contains("  ·  ") and not d.has(str(k).replace("  ·  ", " · ")):
			pairs.append([str(k).replace("  ·  ", " · "), str(d[k]).replace("  ·  ", " · ")])
	for kv in pairs:
		var key: String = kv[0]
		var en: String = kv[1]
		if not d.has(key):
			_alt[key] = en
		trn.add_message(key, en)
		if not ph.search(key):
			var up := key.to_upper()
			if up != key and not d.has(up):
				_upper[up] = en.to_upper()
			continue
		# Muster aus dem deutschen Eintrag, Teile aus dem englischen
		var types := []
		var pattern := "^"
		var last := 0
		var needle := ""
		var prefix := ""
		var first_ph := true
		for m in ph.search_all(key):
			var lit := key.substr(last, m.get_start() - last)
			if first_ph:
				prefix = lit
				first_ph = false
			if lit.length() > needle.length():
				needle = lit
			pattern += _escape(lit)
			var ty := m.get_string(1)
			if ty == "%":
				pattern += "%"
			else:
				types.append(ty)
				pattern += "(.*?)" if ty == "s" else ("(-?\\d+)" if ty == "d" else "(-?\\d+(?:[.,]\\d+)?)")
			last = m.get_end()
		if key.substr(last).length() > needle.length():
			needle = key.substr(last)
		pattern += _escape(key.substr(last)) + "$"
		var parts := []
		var lastp := 0
		var en_types := 0
		for m in ph.search_all(en):
			if m.get_string(1) == "%":
				continue
			parts.append(en.substr(lastp, m.get_start() - lastp).replace("%%", "%"))
			lastp = m.get_end()
			en_types += 1
		parts.append(en.substr(lastp).replace("%%", "%"))
		if en_types != types.size():
			push_warning("I18n: Platzhalter passen nicht: '%s' → '%s'" % [key, en])
			continue
		var re := RegEx.new()
		if re.compile(pattern) != OK:
			continue
		# spezifischere Muster (mehr fester Text) zuerst
		var fixed := key.length() - types.size() * 2
		entries.append([fixed, re, parts, types, needle, prefix, key.substr(last).replace("%%", "%")])
	entries.sort_custom(func(a, b): return a[0] > b[0])
	for e in entries:
		var entry := [e[1], e[2], e[3], e[4], e[0]]
		var pre: String = e[5]
		var suf: String = e[6]
		if pre != "":
			if not _pat_first.has(pre[0]):
				_pat_first[pre[0]] = []
			_pat_first[pre[0]].append(entry)
		elif suf != "":
			var c := suf[suf.length() - 1]
			if not _pat_last.has(c):
				_pat_last[c] = []
			_pat_last[c].append(entry)
		else:
			_pat_rest.append(entry)
	TranslationServer.add_translation(trn)


static func _escape(s: String) -> String:
	var out := ""
	for ch in s:
		if "\\^$.|?*+()[]{}".contains(ch):
			out += "\\" + ch
		else:
			out += ch
	return out
