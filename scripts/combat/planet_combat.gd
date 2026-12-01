class_name PlanetCombat
extends CombatBase
## =============================================================================================
##  Planetenkampf [ORIGINAL]: Cockpit mit Planetenoberfläche, Städte perspektivisch, feste Flughöhe,
##  Steuerung links/rechts (drehen) und vorwärts/rückwärts, Scanner mit eigenem Schiff und Städten.
##  Zerstörer bombardieren Städte (unbeweglich), können abbrechen und sich dem Spieler zuwenden.
##  Planet vorläufig gerettet, wenn alle Zerstörer auf ihm vernichtet sind.
##  Feindplaneten (planet.is_enemy): Verteidiger-Fighter in Dreierwellen ohne Regeneration, Städte werden
##  mit Bomben zerstört (manueller Waffenwechsel Bordlaser / Bomben, ballistischer Abwurf mit Aufschlagmarke).
## =============================================================================================

var planet: PlanetData
var squadron: SquadronData = null
var look: Dictionary
var yaw := 0.0
var turn_rate := 0.0
var speed := 0.0
var pos := Vector2.ZERO
var city_nodes: Array = []
var city_fx: Dictionary = {}       ## idx -> {root, light, fire}
var city_beacons: Array = []
var wave := 0
var wave_timer := -1.0
var _boundary_warn := 0.0
var _bob := 0.0
var _city_models := {}
# Feindplanet
var enemy_mode := false
var _bombs: Array = []            ## fallende Bomben: {p0, v0, t, t_hit, node}
var marker: MeshInstance3D        ## Aufschlagmarke am Boden
var marker_mat: ShaderMaterial
var impact_point := Vector3.ZERO  ## vorausberechneter Aufschlag einer jetzt abgeworfenen Bombe
var impact_city := -1             ## intakte Stadt im Trefferkreis (-1 = keine)
var impact_pending := false       ## auf diese Stadt fällt bereits eine Bombe (Marke nicht grün)
var _cam_pitch := 0.0
var _reinforce_t := -1.0          ## Zeit bis zur nächsten Verstärkung (nach Vernichtung der Verteidiger)
var terrain: PlanetTerrain = null ## [0.14.4] Gelände (Höhe für Bombenflug, Felsen)
var _ground_mat: ShaderMaterial
var _city_uniforms := []          ## [0.14.4] Vector4 je Stadt (x, z, Platzradius, intakt) für den Boden-Shader
var _road_ends := []              ## [0.14.4] je Straße/Ader die Städte an den Enden [a, b] (-1 = keine)
var flaks: Array = []             ## [0.14.5] Flak-Türme (lebende in enemies, zerstörte nur als Stumpf)
var _city_def := {}               ## [0.14.7] Stadtabwehr (Ixmora): idx -> {node: Abwehrknoten, t: Zeit bis zum Schuss (< 0 = außer Reichweite)}


static func create(p: PlanetData) -> PlanetCombat:
	var c := PlanetCombat.new()
	c.planet = p
	return c


func _ready() -> void:
	look = PlanetLook.surface(planet.type)
	enemy_mode = planet.is_enemy
	if not enemy_mode and planet.landed_squadron != -1:
		squadron = GameState.squadron_by_id(planet.landed_squadron)
	super._ready()
	location_name = planet.name.to_upper() + " · OBERFLÄCHE"
	if enemy_mode:
		GameState.enemy_city_destroyed.connect(_on_enemy_city_destroyed)
		_place_player()
		_update_camera(0.0)
		_setup_enemy_planet()
		return
	GameState.city_destroyed.connect(_on_city_destroyed)
	GameState.planet_saved.connect(_on_planet_saved)
	GameState.squadron_destroyed.connect(_on_squadron_destroyed)
	GameState.squadron_landed.connect(_on_squadron_landed)
	_place_player()
	_update_camera(0.0)
	if squadron:
		_begin_attack(false)
	else:
		location_sub = "Keine Feindaktivität · %d Städte" % planet.alive_cities()
		hint_text = "STEUERN: links/rechts drehen · rauf/runter vor/zurück  ·  LEERTASTE: Karte"
		hud.show_message(planet.name.to_upper(), "Keine Feindaktivität", 2.5, UITheme.CYAN)


func music_track() -> String:
	if enemy_mode:
		var fight := (planet.defenders > 0 or _fighters_alive() > 0) and planet.alive_cities() > 0
		return "combat_planet" if fight else "enemy_system_theme"
	return "combat_planet" if squadron and squadron.state != SquadronData.State.DESTROYED else "map_theme"


# =============================================================================================
#  Welt
# =============================================================================================
func _build_world() -> void:
	var sky := ShaderMaterial.new()
	sky.shader = load("res://shaders/planet_sky.gdshader")
	sky.set_shader_parameter("top_color", look.sky_top)
	sky.set_shader_parameter("horizon_color", look.sky_horizon)
	sky.set_shader_parameter("ground_color", (look.fog as Color).darkened(0.3))
	sky.set_shader_parameter("star_amount", look.stars)
	sky.set_shader_parameter("sun_intensity", 1.0)
	# großer Nachbarplanet am Himmel
	var moon_tex := Assets.tex("planets/gas_giant.png")
	if moon_tex:
		sky.set_shader_parameter("moon_tex", moon_tex)
		sky.set_shader_parameter("has_moon", true)
		var rng := RandomNumberGenerator.new()
		rng.seed = planet.seed
		var a := rng.randf() * TAU
		sky.set_shader_parameter("moon_dir", Vector3(cos(a), rng.randf_range(0.18, 0.4), sin(a)).normalized())
		sky.set_shader_parameter("moon_radius", rng.randf_range(0.08, 0.16))
	make_environment(sky, (look.sky_horizon as Color).lerp(look.sky_top, 0.5), 0.55)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_sky_contribution = 0.6
	env.fog_enabled = true
	env.fog_light_color = look.fog
	env.fog_light_energy = 1.0
	env.fog_density = 0.00055
	env.fog_sky_affect = 0.0
	env.fog_aerial_perspective = 0.35
	env.glow_hdr_threshold = 1.15
	env.ssao_enabled = Settings.ssao_enabled()
	env.ssao_radius = 2.0
	env.ssao_intensity = 1.5
	var rng2 := RandomNumberGenerator.new()
	rng2.seed = planet.seed + 3
	var sa := rng2.randf() * TAU
	make_sun(Vector3(cos(sa), rng2.randf_range(0.35, 0.6), sin(sa)), look.sun, 1.5, Settings.shadows_enabled())
	_build_ground()
	_build_cities()
	_build_rocks()
	_build_dust()


## [0.14.4] Gelände statt flacher Ebene und Bergring: Talkessel mit Hügeln/Bergen außerhalb des Einsatzgebiets,
## sanfte Bodenwellen und ebene Stadtplätze im Gebiet (siehe PlanetTerrain), Straßen bzw. Adern im Shader.
func _build_ground() -> void:
	var tl := PlanetLook.terrain(planet.type)
	terrain = PlanetTerrain.new(planet, tl, float(look.water))
	var res: Array = [[160, 320], [128, 256], [96, 224]][clampi(Settings.quality, 0, 2)]
	var g := MeshInstance3D.new()
	g.mesh = terrain.build_mesh(int(res[0]), int(res[1]))
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/ground.gdshader")
	m.set_shader_parameter("ground_a", look.ground_a)
	m.set_shader_parameter("ground_b", look.ground_b)
	m.set_shader_parameter("rock_color", tl.rock)
	m.set_shader_parameter("accent", tl.accent)
	m.set_shader_parameter("grid_color", look.grid)
	m.set_shader_parameter("noise_tex", Effects.noise_texture())
	m.set_shader_parameter("lava", look.lava)
	m.set_shader_parameter("water", look.water)
	m.set_shader_parameter("water_level", PlanetTerrain.WATER_LEVEL)
	if look.has("water_color"):
		m.set_shader_parameter("water_color", look.water_color)
	m.set_shader_parameter("snow", float(tl.get("snow", 0.0)))
	m.set_shader_parameter("style", int(tl.style))
	m.set_shader_parameter("area", planet.area())
	_city_uniforms.clear()
	for i in mini(planet.city_pos.size(), 24):
		var cp: Vector2 = planet.city_pos[i]
		_city_uniforms.append(Vector4(cp.x, cp.y, 28.0, 1.0 if planet.cities[i] else 0.0))
	m.set_shader_parameter("cities", _city_uniforms)
	m.set_shader_parameter("city_count", _city_uniforms.size())
	var rs: Array = terrain.road_segments(32)
	var roads := []
	_road_ends.clear()
	for r in rs:
		roads.append(r.seg)
		_road_ends.append([int(r.a), int(r.b)])
	m.set_shader_parameter("roads", roads)
	m.set_shader_parameter("road_count", roads.size())
	m.set_shader_parameter("road_alive", _road_alive())
	g.material_override = m
	g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(g)
	_ground_mat = m


## [0.14.4] Geländehöhe (m) an (x, z); ohne Gelände eben.
func ground_y(x: float, z: float) -> float:
	return terrain.height(x, z) if terrain else 0.0


## [0.14.4] Zerstörte Stadt: Platz im Boden-Shader verbrannt darstellen.
func _update_city_uniform(i: int, alive: bool) -> void:
	if _ground_mat == null or i < 0 or i >= _city_uniforms.size():
		return
	var v: Vector4 = _city_uniforms[i]
	v.w = 1.0 if alive else 0.0
	_city_uniforms[i] = v
	_ground_mat.set_shader_parameter("cities", _city_uniforms)
	_ground_mat.set_shader_parameter("road_alive", _road_alive())


## Je Straße/Ader: Zustand der Städte an beiden Enden (Vector2; Ausfallstraßen außen immer „intakt“).
func _road_alive() -> Array:
	var out := []
	for e in _road_ends:
		var a: int = e[0]
		var b: int = e[1]
		var fa := 1.0 if a < 0 or a >= _city_uniforms.size() else (_city_uniforms[a] as Vector4).w
		var fb := 1.0 if b < 0 or b >= _city_uniforms.size() else (_city_uniforms[b] as Vector4).w
		out.append(Vector2(fa, fb))
	return out


func _city_model_name(i: int) -> String:
	if enemy_mode and Assets.has_model("alien_city_a"):
		return ["alien_city_a", "alien_city_b", "alien_city_c"][int(planet.city_variant[i]) % 3]
	return ["city_a", "city_b", "city_c"][int(planet.city_variant[i]) % 3]


func _ruins_model_name() -> String:
	return "alien_city_ruins" if enemy_mode and Assets.has_model("alien_city_ruins") else "city_ruins"


func _build_cities() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = planet.seed + 11
	for i in planet.cities.size():
		var root := Node3D.new()
		add_child(root)
		var cp: Vector2 = planet.city_pos[i]
		root.position = Vector3(cp.x, 0.0, cp.y)
		root.rotation.y = rng.randf() * TAU
		city_nodes.append(root)
		_set_city_model(i, planet.cities[i])


func _set_city_model(i: int, alive: bool) -> void:
	_update_city_uniform(i, alive)
	var root: Node3D = city_nodes[i]
	for c in root.get_children():
		c.queue_free()
	var m := Assets.model(_city_model_name(i) if alive else _ruins_model_name())
	root.add_child(m)
	if alive:
		var b := Assets.find_node_named(m, "Beacon")
		if b:
			# Feindstädte magenta, im zweiten Feindsystem violett
			var bcol := (Color(0.62, 0.36, 1.0) if planet.system == 2 else Color(1.0, 0.18, 0.5)) if enemy_mode else Color(1.0, 0.3, 0.25)
			var g := Assets.glow_sprite(bcol, 5.0, 4.0)
			b.add_child(g)
			city_beacons.append(g)
		var l := OmniLight3D.new()
		l.light_color = (Color(0.68, 0.52, 1.0) if planet.system == 2 else Color(1.0, 0.35, 0.6)) if enemy_mode else Color(1.0, 0.8, 0.55)
		l.light_energy = 1.2
		l.omni_range = 45.0
		l.position = Vector3(0, 12, 0)
		root.add_child(l)
		if has_city_defense():
			_build_city_defense(i, root, b)
	else:
		_add_smoke(root, 0.5)
		_city_def.erase(i)


## [Vorgabe 0.14.7] Stadtabwehr nur in Ixmora (zweites Feindsystem).
func has_city_defense() -> bool:
	return enemy_mode and planet.system == 2 and Config.second_city_defense


## Abwehrknoten über dem Leuchtfeuer der Stadt: kurzer dunkler Mast mit leuchtendem Kern (blau-violett wie Ixmora).
func _build_city_defense(i: int, root: Node3D, beacon: Node3D) -> void:
	var top := 18.0
	if beacon:
		top = root.to_local(beacon.global_position).y
	var node := Node3D.new()
	root.add_child(node)
	node.position = Vector3(0, top + 4.5, 0)
	var mast := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.45
	cm.bottom_radius = 0.8
	cm.height = 4.0
	cm.radial_segments = 8
	cm.rings = 1
	mast.mesh = cm
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color(0.07, 0.06, 0.09)
	dark.metallic = 0.6
	dark.roughness = 0.5
	mast.material_override = dark
	node.add_child(mast)
	mast.position = Vector3(0, -2.2, 0)
	var core := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 1.7
	sm.height = 3.4
	sm.radial_segments = 12
	sm.rings = 6
	core.mesh = sm
	var glow := StandardMaterial3D.new()
	glow.albedo_color = Color(0.3, 0.32, 0.7)
	glow.emission_enabled = true
	glow.emission = Color(0.55, 0.6, 1.0)
	glow.emission_energy_multiplier = 3.0
	core.material_override = glow
	node.add_child(core)
	node.add_child(Assets.glow_sprite(Color(0.55, 0.6, 1.0), 9.0, 2.0))   # ruhiger Schein, damit man sie von weitem sieht
	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 2.3
	tm.outer_radius = 2.75
	tm.rings = 16
	tm.ring_segments = 6
	ring.mesh = tm
	ring.material_override = dark
	node.add_child(ring)
	_city_def[i] = {"node": node, "t": -1.0}


## [Vorgabe 0.14.7] Jede intakte Ixmora-Stadt schießt wie ein Fighter, solange das Schiff näher als city_defense_range ist.
## Der Takt läuft nur in Reichweite; beim Hereinfliegen kommt der erste Schuss nach fighter_first_fire_min…max.
func _update_city_defense(delta: float) -> void:
	if _city_def.is_empty() or victory_mode or dying or GameState.game_over:
		return
	var cp := camera.global_position
	var fmin := Config.city_defense_fire_min if Config.city_defense_fire_min >= 0.0 else Config.fighter_fire_min
	var fmax := Config.city_defense_fire_max if Config.city_defense_fire_max >= 0.0 else Config.fighter_fire_max
	for i in _city_def.keys():
		if not planet.cities[i]:
			_city_def.erase(i)
			continue
		var d: Dictionary = _city_def[i]
		var node: Node3D = d.node
		if not is_instance_valid(node):
			_city_def.erase(i)
			continue
		var c: Vector2 = planet.city_pos[i]
		if Vector2(cp.x - c.x, cp.z - c.y).length() > Config.city_defense_range:
			d.t = -1.0
			continue
		if d.t < 0.0:
			d.t = randf_range(Config.fighter_first_fire_min, Config.fighter_first_fire_max)
		d.t -= delta
		if d.t <= 0.0:
			d.t = randf_range(fmin, maxf(fmin, fmax))
			_city_defense_fire(node)


func _city_defense_fire(node: Node3D) -> void:
	var from := node.global_position
	var dmg := Config.city_defense_damage if Config.city_defense_damage >= 0.0 else Config.enemy_fighter_damage
	var hit := Config.city_defense_hit_chance if Config.city_defense_hit_chance >= 0.0 else Config.fighter_hit_chance
	shots.fire_enemy(ShotSystem.Kind.E_FIGHTER, from, dmg, hit, Config.fighter_shot_speed, node)
	Audio.sfx_3d("enemy_shot_fighter_ix", self, from, 0.0, 0.06, 0, 70.0)


func _add_smoke(root: Node3D, intensity: float) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = int(10 + 22 * intensity)
	p.lifetime = 6.0
	p.preprocess = 3.0
	p.local_coords = false
	p.visibility_aabb = AABB(Vector3(-60, -10, -60), Vector3(120, 200, 120))
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = 10.0
	pm.direction = Vector3(0, 1, 0)
	pm.spread = 15.0
	pm.initial_velocity_min = 4.0
	pm.initial_velocity_max = 9.0
	pm.gravity = Vector3(1.5, 0.8, 0.5)
	pm.scale_min = 8.0
	pm.scale_max = 16.0
	var sc := Curve.new()
	sc.add_point(Vector2(0, 0.4))
	sc.add_point(Vector2(1, 1.6))
	var sct := CurveTexture.new()
	sct.curve = sc
	pm.scale_curve = sct
	var g := Gradient.new()
	g.set_color(0, Color(0.25, 0.2, 0.18, 0.0))
	g.add_point(0.12, Color(0.2, 0.17, 0.15, 0.6 * intensity + 0.2))
	g.set_color(1, Color(0.1, 0.1, 0.1, 0.0))
	var gt := GradientTexture1D.new()
	gt.gradient = g
	pm.color_ramp = gt
	p.process_material = pm
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.vertex_color_use_as_albedo = true
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	var st := Assets.tex("fx/smoke_puff.png")
	m.albedo_texture = st if st else FallbackModels.radial_texture()
	var q := QuadMesh.new()
	q.material = m
	p.draw_pass_1 = q
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(p)
	p.position = Vector3(0, 6, 0)
	return p


func _build_rocks() -> void:
	var meshes := Assets.model_meshes("rocks")
	if meshes.is_empty():
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = planet.seed + 5
	var per := int(90 * Settings.particle_scale())
	for mesh in meshes:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = mesh
		mm.instance_count = per
		for i in per:
			var p := Vector2.ZERO
			for tries in 10:
				var a := rng.randf() * TAU
				var r := sqrt(rng.randf()) * 2200.0
				p = Vector2(cos(a), sin(a)) * r
				var ok := true
				for c in planet.city_pos:
					if c.distance_to(p) < 45.0:
						ok = false
						break
				if ok:
					break
			var s := rng.randf_range(0.6, 2.4)
			var b := Basis().rotated(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s * rng.randf_range(0.7, 1.4), s))
			var gy := terrain.surface_height(p.x, p.y) if terrain else 0.0   # auf der sichtbaren Oberfläche
			mm.set_instance_transform(i, Transform3D(b, Vector3(p.x, gy - 0.3, p.y)))
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		var rm := StandardMaterial3D.new()
		rm.albedo_color = (look.ground_b as Color).lerp(Color(0.4, 0.38, 0.36), 0.4)
		rm.roughness = 0.95
		mmi.material_override = rm
		add_child(mmi)


func _build_dust() -> void:
	var p := GPUParticles3D.new()
	p.amount = int(200 * Settings.particle_scale())
	p.lifetime = 6.0
	p.preprocess = 6.0
	p.local_coords = false
	p.visibility_aabb = AABB(Vector3(-200, -60, -200), Vector3(400, 120, 400))
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(160, 25, 160)
	pm.gravity = Vector3(2.0, 0.0, 1.0)
	pm.initial_velocity_min = 0.0
	pm.initial_velocity_max = 1.0
	pm.scale_min = 0.12
	pm.scale_max = 0.3
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 0))
	g.add_point(0.3, Color(1, 1, 1, 0.5))
	g.set_color(1, Color(1, 1, 1, 0))
	var gt := GradientTexture1D.new()
	gt.gradient = g
	pm.color_ramp = gt
	p.process_material = pm
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.vertex_color_use_as_albedo = true
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.albedo_color = Color((look.fog as Color).lightened(0.4), 1.0)
	m.albedo_texture = Assets.tex("fx/glow.png") if Assets.tex("fx/glow.png") else FallbackModels.radial_texture()
	var q := QuadMesh.new()
	q.material = m
	p.draw_pass_1 = q
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	camera.add_child(p)


# =============================================================================================
#  Spieler
# =============================================================================================
func _place_player() -> void:
	var target := Vector2.ZERO
	if enemy_mode:
		# Feindplanet: Blick auf die Mitte der verbliebenen Städte
		var n := 0
		var sum := Vector2.ZERO
		for i in planet.cities.size():
			if planet.cities[i]:
				sum += planet.city_pos[i]
				n += 1
		if n > 0:
			target = sum / n
	elif squadron and squadron.group_city >= 0 and squadron.group_city < planet.city_pos.size():
		target = planet.city_pos[squadron.group_city]
	var a := randf() * TAU
	pos = target + Vector2(cos(a), sin(a)) * 330.0
	if pos.length() > planet.area():
		pos = pos.normalized() * planet.area() * 0.9
	var d := target - pos
	yaw = atan2(-d.x, -d.y)


func player_xz() -> Vector2:
	return pos


## Geschwindigkeit des eigenen Schiffs über Grund (m/s) – [0.14.5] die Fighter rechnen sie mit ein.
func player_velocity() -> Vector3:
	var fwd := Vector2(-sin(yaw), -cos(yaw))
	return Vector3(fwd.x, 0.0, fwd.y) * speed


func _update_controls(delta: float) -> void:
	var inp := steer_input()
	if Settings.invert_y:
		inp.y = -inp.y   # auf Planeten: rauf = vorwärts, unabhängig von der Y-Invertierung
	var tr := deg_to_rad(Config.planet_turn_rate)
	var k := 1.0 - exp(-7.0 * delta)
	turn_rate = lerpf(turn_rate, -inp.x * tr, k)
	yaw += turn_rate * delta
	var target_speed := inp.y * (Config.planet_speed_forward if inp.y > 0.0 else Config.planet_speed_backward)
	speed = lerpf(speed, target_speed, 1.0 - exp(-Config.planet_response * delta))
	var fwd := Vector2(-sin(yaw), -cos(yaw))
	pos += fwd * speed * delta
	if not flaks.is_empty():
		_push_from_flaks()
	var lim := planet.area()
	if pos.length() > lim:
		pos = pos.normalized() * lim
		_boundary_warn -= delta
		if _boundary_warn <= 0.0:
			_boundary_warn = 3.0
			hud.show_message("GRENZE DES EINSATZGEBIETS", "Wende, um zurückzufliegen", 1.5, UITheme.AMBER, true)
	turn_norm = maxf(absf(turn_rate) / tr, absf(speed) / Config.planet_speed_forward * 0.9)
	_update_camera(delta)


func _update_camera(delta: float) -> void:
	_bob += delta
	var alt := Config.planet_altitude + sin(_bob * 1.1) * 0.25
	camera.position = Vector3(pos.x, alt, pos.y)
	camera.rotation = Vector3(_cam_pitch, yaw, -turn_rate * 0.06)


func _process(delta: float) -> void:
	super._process(delta)
	if dying:
		return
	for i in city_beacons.size():
		if is_instance_valid(city_beacons[i]):
			city_beacons[i].visible = fmod(Time.get_ticks_msec() / 1000.0 + i * 0.37, 1.6) < 0.2
	_update_city_fx(delta)
	if enemy_mode:
		if not victory_mode:
			_update_defender_waves(delta)
		if not victory_mode:
			_update_city_defense(delta)
		var cities_left := planet.alive_cities() > 0
		for f in flaks:
			if is_instance_valid(f):
				(f as Flak).active = cities_left   # ohne Städte schützt die Flak nichts mehr
		_update_bombs(delta)
		_update_marker(delta)
		return
	if squadron and squadron.state != SquadronData.State.DESTROYED:
		_update_waves(delta)
	_update_bombard_audio()


# =============================================================================================
#  Angriff / Wellen
# =============================================================================================
func _begin_attack(landing_now: bool) -> void:
	location_sub = "WIRD ANGEGRIFFEN!"
	hint_text = "Scanner: blinkende Stadt = Bombardement  ·  LEERTASTE: Karte"
	for dd in squadron.destroyers:
		var d := Destroyer.new()
		d.data = dd
		d.planet_mode = true
		d.setup(self, squadron)
		var start := city_world_pos(dd.city) + Vector3(0, Config.planet_destroyer_altitude, 0) if dd.city >= 0 else Vector3(0, 60, 0)
		add_enemy(d, start)
	wave_timer = 2.0
	var sub := "%d Zerstörer bombardieren die Städte" % squadron.destroyers.size()
	if not Config.combat_intel:
		sub = "Zerstörer bombardieren die Städte"   # [Vorgabe 0.14.4] ab Normal ohne Anzahl
	if landing_now:
		hud.show_message("FEINDLICHE LANDUNG!", sub, 3.0, UITheme.RED)
		Audio.alarm(-4.0)
	else:
		hud.show_message(planet.name.to_upper() + " WIRD ANGEGRIFFEN", sub, 3.0, UITheme.RED)
	if not frozen:
		Audio.play_music("combat_planet", 1.5)   # bei offener Karte übernimmt close_map() die Musik


func _on_squadron_landed(sq: SquadronData, p: PlanetData) -> void:
	if p != planet or squadron != null:
		return
	squadron = sq
	_begin_attack(true)


## Lebende Verstärkungs-Fighter (Anzeige im Lagefeld).
func reinforcements_alive() -> int:
	var n := 0
	for e in enemies:
		if is_instance_valid(e) and e.alive and e.kind == Enemy.Kind.FIGHTER and e.has_meta("reinforcement"):
			n += 1
	return n


func _fighters_alive() -> int:
	var n := 0
	for e in enemies:
		if is_instance_valid(e) and e.alive and e.kind == Enemy.Kind.FIGHTER:
			n += 1
	return n


func _update_waves(delta: float) -> void:
	if _fighters_alive() > 0:
		return
	var left := squadron.fighters
	if left <= 0:
		return
	if wave_timer < 0.0:
		wave_timer = Config.wave_delay + 1.5
	wave_timer -= delta
	if wave_timer > 0.0:
		return
	wave_timer = -1.0
	wave += 1
	var n := mini(Config.fighters_per_wave, left)
	var cb := camera.global_transform.basis
	for i in n:
		var f := Fighter.new()
		f.planet_mode = true
		f.setup(self, squadron)
		var local := Vector3(randf_range(-70, 70), 0, -randf_range(180, 240))
		var wp := camera.global_position + cb * local
		wp.y = Config.planet_altitude + randf_range(0, 6)
		add_enemy(f, wp)
	Audio.sfx("wave_incoming", -2.0)
	# [Vorgabe 0.14.5] Ansage je Stufe (fighter_wave_info): ab Normal keine, Anfänger ohne Wellennummer
	if Config.fighter_wave_info >= 2:
		hud.show_message("FIGHTER IM ANFLUG", "%d Fighter · Welle %d" % [n, wave], 1.6, UITheme.FIGHTER_COLOR, true)
	elif Config.fighter_wave_info == 1:
		hud.show_message("FIGHTER IM ANFLUG", "%d Fighter" % n, 1.6, UITheme.FIGHTER_COLOR, true)


func _on_enemy_removed(e: Enemy) -> void:
	if e is Flak:
		GameState.on_flak_destroyed(planet, (e as Flak).index)
		var left := planet.alive_flaks()
		hud.show_message("FLAK ZERSTÖRT", "+%d Punkte%s" % [Config.flak_points, (" · noch %d" % left) if left > 0 and Config.combat_intel else ""], 2.4, UITheme.GREEN)
		_update_enemy_texts()
		return
	if e.kind == Enemy.Kind.FIGHTER:
		if enemy_mode:
			if e.has_meta("reinforcement"):
				GameState.on_fighter_killed(null)   # Verstärkung: zählt nicht zum Verteidiger-Bestand
				if _fighters_alive() == 0 and not GameState.game_over:
					Audio.play_music(music_track(), 3.0)   # Ruhe bis zur nächsten Verstärkung
				return
			# [Vorgabe] der Verteidiger-Bestand regeneriert sich nicht
			GameState.on_defender_killed(planet)
			if planet.defenders <= 0 and _fighters_alive() == 0 and not GameState.game_over:
				var sub := ""
				if planet.alive_cities() > 0:
					sub = "Jetzt bombardieren (Q: Bomben) – Verstärkung kann eintreffen" if Config.enemy_reinforce_enabled else "Jetzt in Ruhe bombardieren (Q: Bomben)"
				hud.show_message("LUFTVERTEIDIGUNG AUSGESCHALTET", sub, 3.2, UITheme.GREEN)
				Audio.sfx("squadron_destroyed")
				Audio.play_music(music_track(), 3.0)
		else:
			GameState.on_fighter_killed(squadron)


func on_destroyer_engages(d: Destroyer) -> void:
	hud.show_message("ZERSTÖRER BRICHT BOMBARDEMENT AB", "Er wendet sich dir zu!", 1.8, UITheme.AMBER, true)


func _on_planet_saved(p: PlanetData) -> void:
	if p != planet:
		return
	hud.show_message("PLANET GERETTET!", "%d Städte gehalten · +%d Bonus" % [p.alive_cities(), Config.bonus_city_saved * p.alive_cities()], 4.0, UITheme.GREEN)
	Audio.sfx("planet_saved")
	location_sub = "Vorerst gerettet"


func _on_squadron_destroyed(sq: SquadronData) -> void:
	if sq != squadron:
		return
	hud.show_message("SCHWADRON VERNICHTET", "+%d Bonus · LEERTASTE: Karte" % Config.bonus_squadron_destroyed, 3.5, UITheme.GREEN)
	Audio.sfx("squadron_destroyed")
	location_sub = "Feind vernichtet · %d Städte" % planet.alive_cities()
	hint_text = "LEERTASTE: Systemkarte"
	squadron = null
	Audio.play_music("map_theme", 3.0)


# =============================================================================================
#  Städte (Schnittstelle für Zerstörer)
# =============================================================================================
func city_world_pos(idx: int) -> Vector3:
	if idx < 0 or idx >= planet.city_pos.size():
		return Vector3.ZERO
	var p: Vector2 = planet.city_pos[idx]
	return Vector3(p.x, 0.0, p.y)


func city_alive(idx: int) -> bool:
	return idx >= 0 and idx < planet.cities.size() and planet.cities[idx]


func next_city_for(d: Destroyer) -> int:
	if squadron == null:
		return -1
	return GameState.next_city_for(squadron, planet, d.data)


func city_under_attack(idx: int) -> bool:
	for e in enemies:
		if e is Destroyer and is_instance_valid(e) and e.alive and e.is_bombarding() and e.data.city == idx:
			return true
	return false


func on_city_bombarded(idx: int, progress: float) -> void:
	if not city_fx.has(idx):
		var root: Node3D = city_nodes[idx]
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.4, 0.15)
		l.omni_range = 70.0
		root.add_child(l)
		l.position = Vector3(0, 8, 0)
		var smoke := _add_smoke(root, 0.4)
		city_fx[idx] = {"light": l, "smoke": smoke, "p": 0.0, "t": 0.0}
	city_fx[idx].p = progress
	city_fx[idx].t = 0.0


func _update_city_fx(delta: float) -> void:
	for idx in city_fx.keys():
		var fx: Dictionary = city_fx[idx]
		fx.t += delta
		var l: OmniLight3D = fx.light
		if is_instance_valid(l):
			var active: bool = fx.t < 0.3
			l.light_energy = (2.0 + 6.0 * fx.p) * (0.6 + 0.4 * sin(Time.get_ticks_msec() / 60.0)) if active else maxf(l.light_energy - delta * 4.0, 0.0)
		if fx.t < 0.3 and randf() < delta * (2.0 + 6.0 * fx.p):
			var root: Node3D = city_nodes[idx]
			var off := Vector3(randf_range(-14, 14), randf_range(2, 14), randf_range(-14, 14))
			Effects.flash(fx_root, root.global_position + off, Color(1.0, 0.55, 0.2), randf_range(6, 14), 0.25)


func _update_bombard_audio() -> void:
	var any := false
	var nearest := INF
	for e in enemies:
		if e is Destroyer and is_instance_valid(e) and e.alive and e.is_bombarding():
			any = true
			nearest = minf(nearest, e.distance_to_player())
	if any:
		var vol := clampf(-4.0 - nearest / 40.0, -24.0, -4.0)
		if not Audio.has_loop("bombard"):
			Audio.loop_start("bombard", "bombard_loop", vol, 0.6)
		else:
			Audio.loop_set("bombard", -1.0, vol)
	elif Audio.has_loop("bombard"):
		Audio.loop_stop("bombard", 0.6)


func destroy_city(idx: int) -> void:
	GameState.destroy_city(planet, idx)


func _on_city_destroyed(p: PlanetData, idx: int) -> void:
	if p != planet:
		return
	var root: Node3D = city_nodes[idx]
	Effects.explosion(fx_root, root.global_position + Vector3(0, 8, 0), 26.0, Color(1.0, 0.5, 0.2))
	Effects.explosion(fx_root, root.global_position + Vector3(8, 4, -6), 18.0, Color(1.0, 0.45, 0.15), false, true)
	Audio.sfx_3d("city_destroyed", self, root.global_position, 8.0, 0.0, 0, 300.0)
	Audio.sfx("city_destroyed", -6.0)
	shake = maxf(shake, 0.6)
	if city_fx.has(idx):
		city_fx.erase(idx)
	_set_city_model(idx, false)
	hud.show_message("STADT %s ZERSTÖRT" % p.city_names[idx].to_upper(), "%d Städte übrig" % p.alive_cities(), 2.4, UITheme.RED)


func _on_unfrozen() -> void:
	if squadron and squadron.state == SquadronData.State.DESTROYED:
		squadron = null


# =============================================================================================
#  Feindplanet: Verteidiger, Bomben, Aufschlagmarke
# =============================================================================================
func _setup_enemy_planet() -> void:
	weapon_manual = Weapon.LASER
	_build_marker()
	_build_flaks()
	_update_enemy_texts()
	var title := ("HEIMATWELT " if planet.is_home else "") + planet.name.to_upper()
	var alive := planet.alive_cities()
	if alive == 0:
		hud.show_message(title, "Alle Städte zerstört", 2.5, UITheme.TEXT_DIM)
	elif planet.defenders > 0:
		wave_timer = Config.enemy_defender_first_wave
		if Config.combat_intel:
			hud.show_message(title, "%d Verteidiger steigen auf · %d Bomben an Bord (Q: Bomben)%s" % [planet.defenders, GameState.bombs, _flak_note()], 3.4, UITheme.RED)
		else:
			hud.show_message(title, "Verteidiger steigen auf · %d Bomben an Bord (Q: Bomben)%s" % [GameState.bombs, _flak_note()], 3.4, UITheme.RED)
		Audio.alarm(-6.0)
	else:
		hud.show_message(title, "Keine Luftverteidigung · %d Bomben an Bord (Q: Bomben)%s" % [GameState.bombs, _flak_note()], 3.2, UITheme.AMBER)


## [0.14.5] Hinweis auf stehende Flaks in der Ankunftsmeldung (Anzahl nur bis Anfänger – dort gibt es keine),
## [0.14.7] in Ixmora auf die Stadtabwehr.
func _flak_note() -> String:
	if planet.alive_cities() == 0:
		return ""
	var note := ""
	if planet.alive_flaks() > 0:
		note += " · Flak: Ionen-Kanone"
	if has_city_defense():
		note += " · Städte mit Abwehr (%d m)" % int(Config.city_defense_range)
	return note


## [Vorgabe 0.14.5] Flak-Türme bauen: Kopf auf Flughöhe, Fuß auf dem Gelände. Lebende feuern versetzt
## (erster Schuss flak_first_delay, dann je Flak um flak_interval / Anzahl verschoben), zerstörte stehen als Stumpf.
func _build_flaks() -> void:
	var n := planet.flak_pos.size()
	var accent := MapScreen.enemy_accent(planet.system)
	for i in n:
		var fp: Vector2 = planet.flak_pos[i]
		var f := Flak.new()
		f.index = i
		f.accent = accent
		f.ground_y = terrain.surface_height(fp.x, fp.y) if terrain else 0.0
		f.setup(self, null)
		f.fire_t = Config.flak_first_delay + float(i) * Config.flak_interval / float(maxi(n, 1))
		var wp := Vector3(fp.x, Config.planet_altitude, fp.y)
		if planet.flak_alive[i]:
			add_enemy(f, wp)
		else:
			f.position = wp
			add_child(f)
			f.show_wreck()
		flaks.append(f)


## [0.14.5] Türme sind fest: das Schiff schiebt sich an ihnen vorbei statt hindurch.
func _push_from_flaks() -> void:
	for f in flaks:
		if not is_instance_valid(f) or not (f as Flak).alive:
			continue
		var c := Vector2((f as Flak).global_position.x, (f as Flak).global_position.z)
		var d := pos - c
		var r := Flak.HEAD_R + 6.0
		if d.length() < r:
			pos = c + (d.normalized() if d.length() > 0.01 else Vector2(1, 0)) * r


func on_flak_deflect(_f: Flak) -> void:
	hud.show_message("FLAK", "Der Laser prallt ab – nur die Ionen-Kanone zerstört sie", 1.8, UITheme.AMBER, true)


func _update_enemy_texts() -> void:
	var alive := planet.alive_cities()
	location_sub = ("FEINDLICHE HEIMATWELT · " if planet.is_home else "Feindplanet · ") + (UITheme.cities_text(alive) if alive > 0 else "alle Städte zerstört")
	if alive > 0:
		hint_text = "Q / TAB: Bordlaser / Bomben  ·  Aufschlagmarke auf eine Stadt, dann FEUER  ·  LEERTASTE: Karte"
		if planet.alive_flaks() > 0:
			hint_text = "Q / TAB: Bordlaser / Bomben  ·  Flak im Visier: Ionen-Kanone  ·  LEERTASTE: Karte"
	else:
		hint_text = "LEERTASTE: Feindkarte"


func bombs_allowed() -> bool:
	return enemy_mode and not dying and not victory_mode


## Verteidiger steigen in Wellen auf (fighters_per_wave), bis der Bestand des Planeten aufgebraucht ist.
func _update_defender_waves(delta: float) -> void:
	# Verteidiger schützen Städte: ohne Städte steigen keine neuen Wellen mehr auf
	if planet.alive_cities() == 0:
		return
	if planet.defenders <= 0:
		_update_reinforcements(delta)
		return
	if _fighters_alive() > 0:
		return
	if wave_timer < 0.0:
		wave_timer = Config.enemy_defender_wave_delay   # [Vorgabe] kaum Pause: keine Zeit zum Bomben
	wave_timer -= delta
	if wave_timer > 0.0:
		return
	wave_timer = -1.0
	wave += 1
	var n := mini(Config.fighters_per_wave, planet.defenders)
	_spawn_defenders(n, false)
	Audio.sfx("wave_incoming", -2.0)
	if Config.fighter_wave_info > 0:   # [Vorgabe 0.14.5] ab Normal keine Ansage
		hud.show_message("VERTEIDIGER IM ANFLUG", ("%d Fighter · Bestand %d" % [n, planet.defenders]) if Config.combat_intel else "", 1.6, UITheme.FIGHTER_COLOR, true)


## [Vorgabe] Verteidiger vernichtet: gelegentlich trifft Verstärkung ein (1–3 Fighter), solange Städte stehen.
func _update_reinforcements(delta: float) -> void:
	if not Config.enemy_reinforce_enabled or _fighters_alive() > 0:
		return
	if _reinforce_t < 0.0:
		_reinforce_t = randf_range(Config.enemy_reinforce_interval_min, maxf(Config.enemy_reinforce_interval_min, Config.enemy_reinforce_interval_max))
	_reinforce_t -= delta
	if _reinforce_t > 0.0:
		return
	_reinforce_t = -1.0
	var n := randi_range(Config.enemy_reinforce_min, maxi(Config.enemy_reinforce_min, Config.enemy_reinforce_max))
	if n <= 0:
		return
	_spawn_defenders(n, true)
	Audio.sfx("wave_incoming", -2.0)
	Audio.play_music(music_track(), 2.0)
	if Config.fighter_wave_info > 0:   # [Vorgabe 0.14.5] ab Normal keine Ansage
		hud.show_message("VERSTÄRKUNG IM ANFLUG", ("%d Fighter" % n) if Config.combat_intel else "", 1.6, UITheme.FIGHTER_COLOR, true)


func _spawn_defenders(n: int, reinforcement: bool) -> void:
	var cb := camera.global_transform.basis
	for i in n:
		var f := Fighter.new()
		f.planet_mode = true
		f.fire_rate_factor = Config.enemy_home_fire_rate_factor if planet.is_home else Config.enemy_defender_fire_rate_factor
		f.burst_shots = Config.enemy_home_burst_shots if planet.is_home else Config.enemy_defender_burst_shots
		f.damage = Config.enemy_fighter_damage
		f.setup(self, null)
		f.ixmora = planet.system == 2   # [0.14.5] Verteidiger der Ixmora-Planeten
		if reinforcement:
			f.set_meta("reinforcement", true)
		var local := Vector3(randf_range(-70, 70), 0, -randf_range(180, 240))
		var wp := camera.global_position + cb * local
		wp.y = Config.planet_altitude + randf_range(0, 6)
		add_enemy(f, wp)


func _build_marker() -> void:
	marker = MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2.ONE * Config.bomb_hit_radius * 2.0 / 0.92   # Ring (r = 0.92) = Trefferradius
	marker.mesh = pm
	marker_mat = ShaderMaterial.new()
	marker_mat.shader = load("res://shaders/bomb_marker.gdshader")
	marker.material_override = marker_mat
	marker.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	marker.visible = false
	add_child(marker)


## Abwurfpunkt und Anfangsgeschwindigkeit einer jetzt abgeworfenen Bombe.
func _bomb_release() -> Array:
	var fwd := Vector3(-sin(yaw), 0.0, -cos(yaw))
	var p0 := camera.global_position + Vector3(0.0, -1.6, 0.0) + fwd * 1.2
	var v0 := fwd * (speed + Config.bomb_forward_speed) + Vector3(0.0, -Config.bomb_drop_speed, 0.0)
	return [p0, v0]


static func _fall_time(h: float, vy: float) -> float:
	var g := maxf(Config.bomb_gravity, 0.1)
	return (vy + sqrt(maxf(vy * vy + 2.0 * g * h, 0.0))) / g


static func _ballistic(p0: Vector3, v0: Vector3, t: float) -> Vector3:
	return p0 + v0 * t + Vector3(0.0, -0.5 * Config.bomb_gravity * t * t, 0.0)


## [0.14.4] Fallzeit bis zum Gelände (Halbierungsverfahren entlang der Flugbahn; auch an steilen Seeufern genau).
## Auf den Stadtplätzen ist der Boden exakt y = 0 – dort ist der Aufschlag genau wie bisher.
func _impact_time(p0: Vector3, v0: Vector3) -> float:
	if terrain == null:
		return _fall_time(p0.y, v0.y)
	var lo := 0.0
	var hi := _fall_time(p0.y - PlanetTerrain.LAKE_DEPTH + 1.0, v0.y)   # sicher unter dem tiefsten Seegrund
	for i in 18:
		var mid := (lo + hi) * 0.5
		var q := _ballistic(p0, v0, mid)
		if q.y > terrain.height(q.x, q.z):
			lo = mid
		else:
			hi = mid
	return hi


## [FREI] Ballistischer Aufschlagpunkt einer jetzt abgeworfenen Bombe (auf dem Gelände).
func predict_impact() -> Vector3:
	var r := _bomb_release()
	var p0: Vector3 = r[0]
	var v0: Vector3 = r[1]
	var hit := _ballistic(p0, v0, _impact_time(p0, v0))
	return Vector3(hit.x, ground_y(hit.x, hit.z), hit.z)


## Punkte der vorausberechneten Flugbahn (für die HUD-Darstellung).
func bomb_trajectory(n: int) -> Array:
	var r := _bomb_release()
	var p0: Vector3 = r[0]
	var v0: Vector3 = r[1]
	var tf := _impact_time(p0, v0)
	var out := []
	for i in range(1, n + 1):
		out.append(_ballistic(p0, v0, tf * float(i) / float(n)))
	return out


func drop_bomb() -> void:
	if not bombs_allowed() or GameState.has_damage("bombs") or not GameState.use_bomb():
		return
	var r := _bomb_release()
	var p0: Vector3 = r[0]
	var v0: Vector3 = r[1]
	var node := _make_bomb_node()
	add_child(node)
	node.global_position = p0
	var t_hit := _impact_time(p0, v0)
	var hit := _ballistic(p0, v0, t_hit)
	_bombs.append({"p0": p0, "v0": v0, "t": 0.0, "t_hit": t_hit, "node": node, "city": _city_at(Vector2(hit.x, hit.z))})
	if Audio.has_sound("bomb_release"):
		Audio.sfx("bomb_release", -2.0)
	else:
		Audio.sfx("dock_clamp", -6.0, 1.6)
	if Audio.has_sound("bomb_fall"):
		Audio.sfx("bomb_fall", -5.0)
	shake = maxf(shake, 0.15)


func _make_bomb_node() -> Node3D:
	var root := Node3D.new()
	var m: Node3D
	if Assets.has_model("bomb"):
		m = Assets.model("bomb")
	else:
		m = Node3D.new()
		var mi := MeshInstance3D.new()
		var cm := CapsuleMesh.new()
		cm.radius = 0.24
		cm.height = 1.8
		mi.mesh = cm
		mi.rotation.x = PI * 0.5   # Längsachse entlang Z (Bug = -Z)
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.55, 0.58, 0.62)
		mat.metallic = 0.7
		mat.roughness = 0.35
		mi.material_override = mat
		m.add_child(mi)
	root.add_child(m)
	var tail := Assets.find_node_named(m, "Tail")
	var g := Assets.glow_sprite(Color(1.0, 0.75, 0.35), 2.4, 3.0)
	if tail:
		tail.add_child(g)
	else:
		root.add_child(g)
		g.position = Vector3(0, 0, 1.0)
	return root


func _update_bombs(delta: float) -> void:
	for b in _bombs.duplicate():
		b.t = minf(float(b.t) + delta, float(b.t_hit))
		var p0: Vector3 = b.p0
		var v0: Vector3 = b.v0
		var t: float = b.t
		var pos := _ballistic(p0, v0, t)
		var vel := v0 + Vector3(0.0, -Config.bomb_gravity * t, 0.0)
		var n: Node3D = b.node
		if is_instance_valid(n):
			n.global_position = pos
			var vd := vel.normalized()
			if vel.length_squared() > 0.01:
				n.look_at(pos + vd, Vector3.UP if absf(vd.y) < 0.98 else Vector3.FORWARD)
		if t >= float(b.t_hit):
			_bombs.erase(b)
			if is_instance_valid(n):
				n.queue_free()
			_bomb_impact(Vector3(pos.x, ground_y(pos.x, pos.z), pos.z))


## Beim Verlassen des Planeten (Sprung über die Karte): noch fallende Bomben schlagen sofort ein –
## ihre Flugbahn steht beim Abwurf fest, die Bombe ist bereits verbraucht.
func resolve_pending_bombs() -> void:
	for b in _bombs.duplicate():
		_bombs.erase(b)
		var hit := _ballistic(b.p0, b.v0, float(b.t_hit))
		if is_instance_valid(b.node):
			b.node.queue_free()
		_bomb_impact(Vector3(hit.x, ground_y(hit.x, hit.z), hit.z))


## Intakte Stadt, deren Mitte höchstens bomb_hit_radius vom Punkt entfernt ist (-1 = keine).
func _city_at(xz: Vector2) -> int:
	var best := -1
	var bd := Config.bomb_hit_radius
	for i in planet.cities.size():
		if planet.cities[i]:
			var d: float = (planet.city_pos[i] as Vector2).distance_to(xz)
			if d <= bd:
				bd = d
				best = i
	return best


## [Vorgabe] 1 Treffer zerstört eine Stadt; ein Fehlwurf ist verloren.
func _bomb_impact(p: Vector3) -> void:
	var idx := _city_at(Vector2(p.x, p.z))
	if idx >= 0 and not GameState.game_over:
		GameState.destroy_enemy_city(planet, idx)   # Effekte: _on_enemy_city_destroyed
		return
	Effects.explosion(fx_root, p + Vector3(0, 4.0, 0), 13.0, Color(1.0, 0.6, 0.28))
	_add_scorch(p, 9.0)
	if Audio.has_sound("bomb_impact"):
		Audio.sfx_3d("bomb_impact", self, p, 4.0, 0.06, 0, 260.0)
	else:
		Audio.sfx_3d("explosion_large", self, p, 4.0, 0.06, 2, 260.0)
	shake = maxf(shake, 0.45)
	if not GameState.game_over:
		hud.show_message("FEHLWURF", "Bombe verloren · noch %d" % GameState.bombs, 1.5, UITheme.AMBER, true)


func _add_scorch(p: Vector3, size: float) -> void:
	var t := Assets.tex("fx/smoke_puff.png")
	if t == null:
		return
	var d := Decal.new()
	d.texture_albedo = t
	d.modulate = Color(0.05, 0.03, 0.03, 0.9)
	d.size = Vector3(size * 2.0, 14.0, size * 2.0)
	add_child(d)
	d.global_position = Vector3(p.x, p.y, p.z)   # [0.14.4] auf dem Gelände (Projektionsbox ±7 m)
	d.rotation.y = randf() * TAU


func _update_marker(delta: float) -> void:
	var bomb_mode := weapon == Weapon.BOMB and not dying and not victory_mode
	var target_pitch := deg_to_rad(Config.bomb_camera_pitch) if bomb_mode else 0.0
	_cam_pitch = lerpf(_cam_pitch, target_pitch, 1.0 - exp(-4.0 * delta))
	if marker == null:
		return
	marker.visible = bomb_mode
	if not bomb_mode:
		impact_city = -1
		return
	impact_point = predict_impact()
	impact_city = _city_at(Vector2(impact_point.x, impact_point.z))
	impact_pending = impact_city >= 0 and is_city_pending(impact_city)
	marker.global_position = impact_point + Vector3(0.0, 0.35, 0.0)
	var col := UITheme.AMBER
	if GameState.bombs <= 0:
		col = Color(0.6, 0.6, 0.65)
	elif impact_city >= 0 and not impact_pending:
		col = UITheme.GREEN
	marker_mat.set_shader_parameter("marker_color", col)
	marker_mat.set_shader_parameter("lock", 1.0 if impact_city >= 0 and not impact_pending and GameState.bombs > 0 else 0.0)


## Fällt bereits eine Bombe auf diese Stadt? (Die Marke wird dann nicht grün – keine Bombe verschwenden.)
func is_city_pending(idx: int) -> bool:
	for b in _bombs:
		if int(b.get("city", -1)) == idx:
			return true
	return false


func _on_enemy_city_destroyed(p: PlanetData, idx: int) -> void:
	if p != planet:
		return
	var root: Node3D = city_nodes[idx]
	var c := root.global_position
	Effects.explosion(fx_root, c + Vector3(0, 10, 0), 30.0, Color(1.0, 0.42, 0.62))
	var tw := create_tween()
	for k in 3:
		var off := Vector3(randf_range(-14, 14), randf_range(4, 16), randf_range(-14, 14))
		tw.tween_interval(0.22)
		tw.tween_callback(func(): Effects.explosion(fx_root, c + off, randf_range(16.0, 24.0), Color(1.0, 0.55, 0.25), false, true))   # weich (fotosicher)
	_add_scorch(c, 26.0)
	var alien_snd := Audio.has_sound("alien_city_destroyed")
	# alien_city_destroyed ist ~2,5 dB lauter gemischt als city_destroyed → etwas weniger Anhebung
	Audio.sfx_3d("alien_city_destroyed" if alien_snd else "city_destroyed", self, c, 5.5 if alien_snd else 8.0, 0.0, 0, 400.0)
	Audio.sfx("explosion_huge", -6.0)
	shake = maxf(shake, 0.6)   # fotosicher: kein zusätzlicher Bildschirm-Farbblitz zur Explosionsfolge
	_set_city_model(idx, false)
	hud.add_popup(c + Vector3(0, 30, 0), "+%d" % Config.enemy_city_points, UITheme.GREEN)
	_update_enemy_texts()
	var left := planet.alive_cities()
	# das Signal kommt vor der Siegprüfung: letzte Stadt → gleich folgt die Siegsequenz (Meldung, Musik)
	if GameState.game_over or GameState.victory_cities_left() == 0:
		return
	if left == 0:
		var sys := maxi(planet.system, 1)
		var rest := GameState.enemy_cities_alive(sys)   # tatsächlich verbleibende Städte in diesem System
		var sub := "Noch %s im Feindsystem · LEERTASTE: Feindkarte" % UITheme.cities_text(rest)
		if rest == 0:
			# [0.14.0] dieses System ist erledigt, der Sieg verlangt noch das andere
			sub = "%s-System ausgeschaltet · noch %s bis zum Sieg" % [GameState.star_name(sys), UITheme.cities_text(GameState.victory_cities_left())]
		elif not planet.is_home:
			sub = "Von hier starten keine Schwadrone mehr · noch %s im System" % UITheme.cities_text(rest)
			if not Config.victory_all_enemy_cities:
				sub += " · Heimatwelt: noch %s bis zum Sieg" % UITheme.cities_text(GameState.victory_cities_left())
		hud.show_message("%s AUSGESCHALTET" % planet.name.to_upper(), sub, 4.0, UITheme.GREEN)
		Audio.sfx("planet_saved")
		Audio.play_music(music_track(), 3.0)
	else:
		hud.show_message("FEINDSTADT %s ZERSTÖRT" % p.city_names[idx].to_upper(), "+%d Punkte · %s übrig · %d Bomben" % [Config.enemy_city_points, UITheme.cities_text(left), GameState.bombs], 2.6, UITheme.GREEN)


func debug_kill_all() -> void:
	for e in enemies.duplicate():
		if is_instance_valid(e) and e.alive:
			if e.kind == Enemy.Kind.FIGHTER:
				e.on_laser_hit({})
			elif e.kind == Enemy.Kind.DESTROYER:
				while e.alive:
					e.on_ion_hit({"point": e.global_position})
