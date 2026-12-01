extends SceneTree
## Integration test: real input dispatch through the main scene and its paused menus.
## Run: Godot --path . --script tools/test_macos_input.gd

var _failures := 0
var _settings_existed := false
var _settings_bytes := PackedByteArray()


func _initialize() -> void:
	_run.call_deferred()


func _check(condition: bool, message: String) -> void:
	if not condition:
		_failures += 1
		push_error(message)
	else:
		print("PASS: ", message)


func _key(code: Key, ctrl := false, meta := false, echo := false) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.ctrl_pressed = ctrl
	event.meta_pressed = meta
	event.pressed = true
	event.echo = echo
	Input.parse_input_event(event)
	Input.flush_buffered_events()
	event = event.duplicate()
	event.pressed = false
	event.echo = false
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func _run() -> void:
	if not OS.has_feature("macos"):
		push_error("This integration test requires macOS.")
		quit(1)
		return
	var settings := root.get_node("Settings")
	_settings_existed = FileAccess.file_exists(settings.PATH)
	if _settings_existed:
		_settings_bytes = FileAccess.get_file_as_bytes(settings.PATH)
	var original_fullscreen: bool = settings.fullscreen
	settings.fullscreen = false
	settings.apply()
	change_scene_to_file("res://scenes/main.tscn")
	await create_timer(0.5).timeout
	var main := current_scene

	_key(KEY_F)
	await process_frame
	_check(not settings.fullscreen, "F remains a fire key and does not toggle fullscreen")
	_key(KEY_F, true, true)
	await create_timer(0.6).timeout
	_check(settings.fullscreen, "Ctrl+Cmd+F enters fullscreen from the title screen")
	if DisplayServer.get_name() != "headless":
		_check(DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN, "Native window enters fullscreen")
	_key(KEY_F, true, true, true)
	await process_frame
	_check(settings.fullscreen, "Key repeat does not toggle fullscreen again")
	_key(KEY_F11)
	await create_timer(0.6).timeout
	_check(not settings.fullscreen, "F11 exits fullscreen")

	main.open_pause()
	await process_frame
	main.pause_menu._open_sub(load("res://scripts/ui/options_menu.gd").new(), 2)
	await process_frame
	_key(KEY_F, true, true)
	await create_timer(0.6).timeout
	_check(paused and settings.fullscreen, "Fullscreen shortcut works in paused options")
	_key(KEY_F, true, true)
	await create_timer(0.6).timeout
	_check(paused and not settings.fullscreen, "Fullscreen shortcut also exits in paused options")

	paused = false
	settings.fullscreen = original_fullscreen
	settings.apply()
	# Tests must not change the player's saved preferences.
	if _settings_existed:
		var file := FileAccess.open(settings.PATH, FileAccess.WRITE)
		file.store_buffer(_settings_bytes)
		file.close()
	else:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(settings.PATH))
	print("macOS input test: ", "PASS" if _failures == 0 else "FAIL")
	if _failures > 0:
		quit(1)
	else:
		# Derselbe Abschluss wie Schließen des nativen Fensters / Cmd+Q.
		root.close_requested.emit()
		root.close_requested.emit()  # wiederholte Quit-Anforderungen sind harmlos
