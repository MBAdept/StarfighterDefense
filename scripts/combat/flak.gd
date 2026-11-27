class_name Flak
extends Enemy
## =============================================================================================
##  [Vorgabe 0.14.5] Flak auf Feindplaneten (Normal/Fortgeschritten 1, Hart 2, Experte 3 je Planet, auch auf den
##  Heimatwelten). Ein hoher Turm, dessen Geschützkopf auf Flughöhe sitzt – die Flughöhe ist fest [ORIGINAL], die
##  Ionen-Kanone schießt waagerecht. Jede Flak feuert alle flak_interval Sekunden einen Schuss wie ein grüner
##  Zerstörer (mehrere Flaks versetzt), nur wenn das eigene Schiff in Reichweite ist; vorher lädt der Kopf sichtbar
##  auf (langsames Aufleuchten, fotosicher). Nur die Ionen-Kanone zerstört sie (1 Treffer), Laser prallen ab,
##  Bomben wirken nicht. Zerstörte Flaks bleiben bis Spielende zerstört (PlanetData.flak_alive).
##  Der Knoten liegt im Geschützkopf (Zielerfassung, Abstand); der Turm reicht von dort bis zum Boden.
## =============================================================================================

const HEAD_R := 4.2          ## Radius des Geschützkopfs (m)
const PLINTH_R := 9.5

var index := 0               ## Nummer auf dem Planeten (PlanetData.flak_pos / flak_alive)
var ground_y := 0.0          ## Geländehöhe am Fuß (Weltkoordinaten)
var accent := Color(1.0, 0.35, 0.5)
var fire_t := 0.0            ## Sekunden bis zum nächsten Schuss
var charge_t := -1.0         ## ≥ 0: lädt seit so vielen Sekunden
var active := true           ## false: Planet ohne Städte (die Flak schützt nichts mehr) oder Sieg
var head: Node3D
var _core_mat: StandardMaterial3D
var _core_glow: MeshInstance3D
var _core_light: OmniLight3D
var _upper: Node3D           ## Mast und Kopf (fallen beim Zerstören weg)
var _wreck: Node3D
var _deflect_hint := 0.0


func _ready() -> void:
	kind = Kind.FLAK
	hit_radius = HEAD_R + 0.6
	hud_color = Color(1.0, 0.5, 0.22)
	display_name = "FLAK"
	_build()


## Turm aus einfachen Formen: sechseckiger Sockel, schlanker Mast mit Leuchtringen, Kopf mit Doppelrohr.
func _build() -> void:
	var metal := StandardMaterial3D.new()
	metal.albedo_color = Color(0.13, 0.11, 0.14)
	metal.metallic = 0.75
	metal.roughness = 0.42
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color(0.07, 0.06, 0.08)
	dark.metallic = 0.6
	dark.roughness = 0.6
	var glow := StandardMaterial3D.new()
	glow.albedo_color = accent.darkened(0.3)
	glow.emission_enabled = true
	glow.emission = accent
	glow.emission_energy_multiplier = 2.2
	var height := maxf(global_position.y - ground_y, 8.0) if is_inside_tree() else 30.0
	# Sockel (reicht etwas ins Gelände, falls der Boden uneben ist)
	var plinth := MeshInstance3D.new()
	var pm := CylinderMesh.new()
	pm.radial_segments = 6
	pm.rings = 1
	pm.bottom_radius = PLINTH_R
	pm.top_radius = PLINTH_R * 0.72
	pm.height = 9.0
	plinth.mesh = pm
	plinth.material_override = metal
	add_child(plinth)
	plinth.position = Vector3(0, -height + 1.5, 0)
	var ring0 := MeshInstance3D.new()
	var rm0 := CylinderMesh.new()
	rm0.radial_segments = 6
	rm0.rings = 1
	rm0.bottom_radius = PLINTH_R * 0.74
	rm0.top_radius = PLINTH_R * 0.74
	rm0.height = 0.5
	ring0.mesh = rm0
	ring0.material_override = glow
	add_child(ring0)
	ring0.position = Vector3(0, -height + 6.1, 0)
	_upper = Node3D.new()
	add_child(_upper)
	# Mast
	var mast := MeshInstance3D.new()
	var mm := CylinderMesh.new()
	mm.radial_segments = 8
	mm.rings = 1
	mm.bottom_radius = 3.0
	mm.top_radius = 1.9
	mm.height = height - 4.0
	mast.mesh = mm
	mast.material_override = metal
	_upper.add_child(mast)
	mast.position = Vector3(0, -height * 0.5 - 0.5, 0)
	# drei schräge Stützbeine (Dreibein-Silhouette)
	for k in 3:
		var a := TAU * k / 3.0 + 0.4
		var foot := Vector3(cos(a) * (PLINTH_R + 2.5), -height + 0.5, sin(a) * (PLINTH_R + 2.5))
		var top := Vector3(cos(a) * 2.2, -height * 0.45, sin(a) * 2.2)
		_beam(_upper, foot, top, 0.75, metal)
	for k in 3:
		var ring := MeshInstance3D.new()
		var rmk := TorusMesh.new()
		var rr := lerpf(2.5, 1.7, (k + 1) / 4.0)
		rmk.inner_radius = rr
		rmk.outer_radius = rr + 0.35
		rmk.rings = 16
		rmk.ring_segments = 6
		ring.mesh = rmk
		ring.material_override = glow
		_upper.add_child(ring)
		ring.position = Vector3(0, -height + 4.0 + (height - 8.0) * (k + 1) / 4.0, 0)
	# Kragen unter dem Kopf
	var collar := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.radial_segments = 8
	cm.rings = 1
	cm.bottom_radius = 1.6
	cm.top_radius = 3.0
	cm.height = 2.2
	collar.mesh = cm
	collar.material_override = dark
	_upper.add_child(collar)
	collar.position = Vector3(0, -HEAD_R - 0.6, 0)
	# Kopf (dreht zum Spieler)
	head = Node3D.new()
	_upper.add_child(head)
	var shell := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = HEAD_R
	sm.height = HEAD_R * 1.5
	sm.radial_segments = 12
	sm.rings = 6
	shell.mesh = sm
	shell.material_override = metal
	head.add_child(shell)
	var band := MeshInstance3D.new()
	var bt := TorusMesh.new()
	bt.inner_radius = HEAD_R * 0.98
	bt.outer_radius = HEAD_R * 1.12
	bt.rings = 24
	bt.ring_segments = 6
	band.mesh = bt
	band.material_override = glow
	head.add_child(band)
	for sx in [-1.0, 1.0]:
		var barrel := MeshInstance3D.new()
		var bm := CylinderMesh.new()
		bm.radial_segments = 8
		bm.rings = 1
		bm.top_radius = 0.45
		bm.bottom_radius = 0.7
		bm.height = 9.5
		barrel.mesh = bm
		barrel.material_override = dark
		head.add_child(barrel)
		barrel.rotation.x = -PI * 0.5   # Achse entlang -Z (vorn)
		barrel.position = Vector3(sx * 1.4, 0.4, -HEAD_R - 3.4)
		var tip := MeshInstance3D.new()
		var tm := CylinderMesh.new()
		tm.radial_segments = 8
		tm.rings = 1
		tm.top_radius = 0.6
		tm.bottom_radius = 0.6
		tm.height = 0.5
		tip.mesh = tm
		tip.material_override = glow
		head.add_child(tip)
		tip.rotation.x = -PI * 0.5
		tip.position = Vector3(sx * 1.4, 0.4, -HEAD_R - 7.9)
	# Ladekern vorn im Kopf
	var core := MeshInstance3D.new()
	var csm := SphereMesh.new()
	csm.radius = 1.1
	csm.height = 2.2
	csm.radial_segments = 10
	csm.rings = 5
	core.mesh = csm
	_core_mat = StandardMaterial3D.new()
	_core_mat.albedo_color = accent.darkened(0.5)
	_core_mat.emission_enabled = true
	_core_mat.emission = accent
	_core_mat.emission_energy_multiplier = 0.3
	core.material_override = _core_mat
	head.add_child(core)
	core.position = Vector3(0, -0.2, -HEAD_R + 0.5)
	_core_glow = Assets.glow_sprite(accent.lerp(Color(1, 1, 1), 0.3), 9.0, 3.0)
	head.add_child(_core_glow)
	_core_glow.position = Vector3(0, 0.3, -HEAD_R - 0.6)
	_core_glow.visible = false
	_core_light = OmniLight3D.new()
	_core_light.light_color = accent
	_core_light.omni_range = 36.0
	_core_light.light_energy = 0.0
	head.add_child(_core_light)
	_core_light.position = Vector3(0, 0.3, -HEAD_R - 1.5)
	model = _upper


## Zylinder von a nach b (lokale Koordinaten von parent).
static func _beam(parent: Node3D, a: Vector3, b: Vector3, r: float, mat: Material) -> void:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.radial_segments = 6
	cm.rings = 1
	cm.top_radius = r * 0.8
	cm.bottom_radius = r
	cm.height = a.distance_to(b)
	mi.mesh = cm
	mi.material_override = mat
	parent.add_child(mi)
	var y := (b - a).normalized()
	var x := y.cross(Vector3.FORWARD if absf(y.dot(Vector3.FORWARD)) < 0.9 else Vector3.RIGHT).normalized()
	var z := x.cross(y).normalized()
	mi.transform = Transform3D(Basis(x, y, z), (a + b) * 0.5)


## Zerstörte Flak (beim Betreten des Planeten oder nach dem Ionen-Treffer): nur ein Stumpf mit Rauch.
func show_wreck(with_smoke := true) -> void:
	alive = false
	if is_instance_valid(_upper):
		_upper.visible = false
	if is_instance_valid(_wreck):
		return
	_wreck = Node3D.new()
	add_child(_wreck)
	var height := maxf(global_position.y - ground_y, 8.0)
	var stub := MeshInstance3D.new()
	var mm := CylinderMesh.new()
	mm.radial_segments = 8
	mm.rings = 1
	mm.bottom_radius = 2.6
	mm.top_radius = 1.9
	mm.height = 7.0
	stub.mesh = mm
	var burnt := StandardMaterial3D.new()
	burnt.albedo_color = Color(0.05, 0.045, 0.045)
	burnt.roughness = 0.9
	stub.material_override = burnt
	_wreck.add_child(stub)
	stub.position = Vector3(0, -height + 8.0, 0)
	if with_smoke and combat is PlanetCombat:
		var sm := (combat as PlanetCombat)._add_smoke(_wreck, 0.25)
		if sm:
			sm.position = Vector3(0, -height + 12.0, 0)


func _process(delta: float) -> void:
	_deflect_hint = maxf(_deflect_hint - delta, 0.0)
	if not alive or combat == null:
		return
	var cam := combat.camera
	var cp := cam.global_position
	# Kopf langsam zum Spieler drehen (Rohre zeigen auf ihn)
	var to := cp - head.global_position
	if to.length() > 1.0:
		var want := head.global_transform.looking_at(cp, Vector3.UP)
		head.global_transform = head.global_transform.interpolate_with(want, 1.0 - exp(-2.0 * delta))
	if not active or combat.dying or combat.victory_mode or GameState.game_over:
		_set_charge(0.0)
		charge_t = -1.0
		return
	fire_t -= delta
	if charge_t < 0.0:
		if fire_t <= Config.flak_charge_time:
			if in_range():
				charge_t = 0.0
			else:
				# Schiff außer Reichweite: dieser Schuss entfällt, der Takt (und damit der Versatz zu den anderen
				# Flaks) bleibt erhalten
				fire_t += Config.flak_interval
		return
	var before := charge_t
	charge_t += delta
	# Schussgeräusch wie beim Zerstörer gut 1 s vor dem Schuss (Ladeklang + Abschuss)
	var snd_at := maxf(Config.flak_charge_time - 1.1, 0.0)
	if before < snd_at and charge_t >= snd_at:
		Audio.sfx_3d("enemy_shot_destroyer", combat, head.global_position, 4.0, 0.0, 0, 600.0)
	_set_charge(clampf(charge_t / maxf(Config.flak_charge_time, 0.1), 0.0, 1.0))
	if charge_t >= Config.flak_charge_time:
		if in_range():   # während des Ladens aus der Reichweite geflogen: der Schuss verpufft
			_fire()
		charge_t = -1.0
		fire_t += Config.flak_interval   # fire_t ≈ 0 hier: nächster Schuss genau einen Takt später
		_set_charge(0.0)


## Spieler waagerecht näher als flak_range?
func in_range() -> bool:
	var cp := combat.camera.global_position
	return Vector2(cp.x - global_position.x, cp.z - global_position.z).length() <= Config.flak_range


## Aufleuchten des Ladekerns (0..1) – gleichmäßig ansteigend, ohne Flackern (fotosicher).
func _set_charge(k: float) -> void:
	_core_mat.emission_energy_multiplier = 0.3 + k * k * 7.0
	_core_glow.visible = k > 0.05
	_core_glow.scale = Vector3.ONE * (0.25 + k * 0.9)
	_core_light.light_energy = k * k * 5.0


func _fire() -> void:
	var from := head.global_position + (-head.global_transform.basis.z) * (HEAD_R + 6.0)
	combat.shots.fire_enemy(ShotSystem.Kind.E_DESTROYER, from, float(Config.by_color(Config.destroyer_damage, Config.flak_shot_color)),
		Config.destroyer_hit_chance, Config.destroyer_shot_speed, self)
	combat.on_heavy_shot_fired(self)
	Effects.flash(combat.fx_root, from, accent, 10.0, 0.35)


## Trefferzone: senkrechte Kapsel vom Fuß bis über den Kopf (die waagerecht fliegende Ionen-Kugel trifft den Kopf
## oder den oberen Mast).
func segment_hit(p0: Vector3, p1: Vector3, tolerance: float) -> Dictionary:
	if not alive:
		return {}
	var top := global_position + Vector3(0, HEAD_R, 0)
	var foot := Vector3(global_position.x, ground_y, global_position.z)
	var pts := Geometry3D.get_closest_points_between_segments(p0, p1, foot, top)
	var r := hit_radius if pts[1].y > global_position.y - HEAD_R - 1.0 else 2.8
	if pts[0].distance_to(pts[1]) <= r + tolerance:
		return {"point": pts[0], "part": "tower"}
	return {}


## Laser prallen ab (nur die Ionen-Kanone zerstört die Flak).
func on_laser_hit(res: Dictionary) -> void:
	var p: Vector3 = res.get("point", global_position)
	Effects.sparks(combat.fx_root, Vector3.ZERO, Color(1.0, 0.75, 0.45), 10, 12.0, 0.18, 0.35).global_position = p
	Audio.sfx_3d("laser_deflect", combat, p, -6.0, 0.15)
	if _deflect_hint <= 0.0:
		_deflect_hint = 6.0
		combat.on_flak_deflect(self)


func on_ion_hit(res: Dictionary) -> void:
	if not alive:
		return
	var p: Vector3 = res.get("point", global_position)
	alive = false
	Effects.explosion(combat.fx_root, head.global_position, 22.0, accent.lerp(Color(1.0, 0.55, 0.2), 0.6))
	Effects.explosion(combat.fx_root, global_position + Vector3(0, -10, 0), 14.0, Color(1.0, 0.5, 0.2), false, true)
	Effects.flash(combat.fx_root, p, accent.lightened(0.4), 20.0, 0.4)
	Audio.sfx_3d("explosion_large", combat, global_position, 6.0, 0.06, 2, 400.0)
	show_wreck()
	combat.on_enemy_destroyed(self)


## Sieg: Flak schaltet ab (bleibt stehen, ohne Punkte).
func shut_down() -> void:
	active = false
	alive = false
	_set_charge(0.0)
