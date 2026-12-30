class_name World
extends Node3D

const CHUNK := 40.0
const COUNT := 11

const MAPS := [
	{"name": "Mumbai Night", "sky": "0b1030", "horizon": "41306b", "ground": "14202e", "sun": 0.35, "sun_color": "9db4ff", "ambient": 0.55, "night": true},
	{"name": "Ahmedabad", "sky": "4f8fd9", "horizon": "f3c98b", "ground": "a98d63", "sun": 1.1, "sun_color": "ffe2b0", "ambient": 0.45, "night": false},
	{"name": "Delhi", "sky": "6b93c4", "horizon": "e7d3bd", "ground": "4f7a3a", "sun": 1.0, "sun_color": "fff0d8", "ambient": 0.5, "night": false},
	{"name": "Manali", "sky": "4579c4", "horizon": "cfe2f3", "ground": "e8eef5", "sun": 0.85, "sun_color": "ffffff", "ambient": 0.45, "night": false},
	{"name": "Ladakh", "sky": "1556b0", "horizon": "a9cdea", "ground": "a8825a", "sun": 1.25, "sun_color": "fff4df", "ambient": 0.4, "night": false},
	{"name": "Goa Sunset", "sky": "3b3f8f", "horizon": "ff9a5a", "ground": "d9b77a", "sun": 0.9, "sun_color": "ffac6b", "ambient": 0.5, "night": false},
]

var chunks: Array[Node3D] = []
var rng := RandomNumberGenerator.new()
var map := 0
var high := false

func setup(index: int) -> void:
	map = index
	for c in get_children():
		remove_child(c)
		c.queue_free()
	chunks.clear()
	rng.seed = 100 + index
	var d: Dictionary = MAPS[index]
	_sky(d)
	# fixed ground and road
	var asphalt := Build.mat(Color("2b2d33"), 0.1, 0.45 if d.night else 0.85)
	var mid := -COUNT * CHUNK / 2.0 + CHUNK
	Build.box(self, Vector3(500, 0.2, COUNT * CHUNK + 80), Vector3(0, -0.3, mid), Build.mat(Color(d.ground), 0.0, 0.95))
	Build.box(self, Vector3(14, 0.2, COUNT * CHUNK + 80), Vector3(0, -0.1, mid), asphalt)
	for side in [-1.0, 1.0]:
		Build.box(self, Vector3(0.18, 0.02, COUNT * CHUNK + 80), Vector3(side * 6.4, 0.01, mid), Build.mat(Color("f2c200")))
	if map == 0 or map == 5:
		Build.box(self, Vector3(200, 0.05, COUNT * CHUNK + 80), Vector3(-126, -0.17, mid), Build.mat(Color("12406a" if map == 0 else "2a7f9e"), 0.6, 0.1))
	_horizon()
	# six different chunks are built, so it looks varied
	for i in COUNT:
		var chunk := Node3D.new()
		chunk.position.z = -i * CHUNK + CHUNK / 2.0
		add_child(chunk)
		_fill(chunk, i)
		Build.merge(chunk)
		chunks.append(chunk)

func scroll(dist: float) -> void:
	for c in chunks:
		c.position.z += dist
		if c.position.z > CHUNK * 1.5:
			c.position.z -= CHUNK * COUNT

func _sky(d: Dictionary) -> void:
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(d.sky)
	sky_mat.sky_horizon_color = Color(d.horizon)
	sky_mat.ground_horizon_color = Color(d.horizon)
	sky_mat.ground_bottom_color = Color(d.ground)
	var sky := Sky.new()
	sky.sky_material = sky_mat
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(d.horizon).lerp(Color.WHITE, 0.6)
	env.ambient_light_energy = d.ambient
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_light_color = Color(d.horizon)
	env.fog_depth_begin = 90.0
	env.fog_depth_end = 390.0
	env.fog_sky_affect = 0.0
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-38, 35, 0)
	sun.light_energy = d.sun
	sun.light_color = Color(d.sun_color)
	sun.shadow_enabled = high
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 45.0
	add_child(sun)
	if d.night:
		var moon := Build.ball(self, 9, Vector3(-90, 90, -370), Build.mat(Color("f4f1dc"), 0, 1, 1.5))
		moon.material_override.disable_fog = true
	if map == 5:
		var s := Build.ball(self, 22, Vector3(-60, 25, -390), Build.mat(Color("ffb347"), 0, 1, 1.2))
		s.material_override.disable_fog = true

func _horizon() -> void:
	if map == 3 or map == 4:
		var rock := Build.mat(Color("5f6f86") if map == 3 else Color("8d6a4c"), 0, 1)
		var snow := Build.mat(Color("f4f8ff"), 0, 0.8)
		rock.disable_fog = true
		snow.disable_fog = true
		for i in 11:
			var x := (i - 5) * 75.0 + rng.randf_range(-20, 20)
			var h := rng.randf_range(55, 115) * (0.55 if abs(i - 5) < 2 else 1.0)
			Build.cyl(self, 65, 0, h, Vector3(x, h / 2.0 - 2, -430), rock, Vector3.ZERO, 7)
			Build.cyl(self, 65 * 0.33, 0, h * 0.33, Vector3(x, h * 0.835 - 2, -430), snow, Vector3(0, 0, 0), 7).scale = Vector3(1.04, 1.01, 1.04)
	if map == 2: # India Gate style arch, far ahead
		var stone := Build.mat(Color("c9a57a"), 0, 0.9)
		for x in [-17.0, 17.0]:
			Build.box(self, Vector3(12, 42, 10), Vector3(x, 21, -330), stone)
		Build.box(self, Vector3(46, 11, 10), Vector3(0, 46, -330), stone)
		Build.box(self, Vector3(34, 6, 8), Vector3(0, 54, -330), stone)
	if map == 0: # sea link towers and cables
		var white := Build.mat(Color("dfe6f5"), 0, 0.6, 0.5)
		for x in [-9.0, 9.0]:
			Build.box(self, Vector3(1.6, 62, 2), Vector3(x * 0.55, 30, -300), white, Vector3(0, 0, x * 0.9))
		for i in range(1, 8):
			for side in [-1.0, 1.0]:
				Build.box(self, Vector3(0.12, 64, 0.12), Vector3(side * i * 3.4, 29, -300), white, Vector3(0, 0, side * (12 + i * 5.5)))

func _fill(c: Node3D, i: int) -> void:
	var white := Build.mat(Color("eeeeee"), 0, 0.6)
	var rail := Build.mat(Color("8d949e"), 0.8, 0.35)
	for k in 5:
		var z := -CHUNK / 2.0 + k * 8.0 + 2.0
		for x in [-3.1, 0.0, 3.1]:
			Build.box(c, Vector3(0.14, 0.02, 3.2), Vector3(x, 0.012, z), white)
	for side in [-1.0, 1.0]:
		Build.box(c, Vector3(0.12, 0.28, CHUNK), Vector3(side * 7.4, 0.6, 0), rail)
		for k in 8:
			Build.box(c, Vector3(0.14, 0.7, 0.14), Vector3(side * 7.45, 0.3, -CHUNK / 2.0 + k * 5.0), rail)
		# street lamp
		var z := -12.0 if side < 0 else 8.0
		Build.cyl(c, 0.12, 0.08, 6.5, Vector3(side * 8.3, 3.25, z), rail, Vector3.ZERO, 6)
		Build.box(c, Vector3(1.6, 0.1, 0.1), Vector3(side * 7.6, 6.45, z), rail)
		Build.box(c, Vector3(0.6, 0.14, 0.3), Vector3(side * 6.8, 6.4, z), Build.mat(Color("ffe9a8"), 0, 0.5, 3.0 if map == 0 else 0.3))
		for slot in 2:
			var pos := Vector3(side * rng.randf_range(15, 20), -0.2, -10.0 + slot * 20.0 + rng.randf_range(-2, 2))
			var sea: bool = side < 0 and (map == 0 or map == 5)
			if sea:
				if map == 5:
					_palm(c, Vector3(-rng.randf_range(10, 22), -0.2, pos.z))
				continue
			match map:
				0:
					_tower(c, pos, true)
					_tower(c, pos + Vector3(side * 22, 0, 6), true)
				1:
					if (i + slot) % 3 == 0:
						_luxury(c, pos, side)
					else:
						_pol_house(c, pos, side)
					_tree(c, Vector3(side * 9.8, -0.2, pos.z + 8))
				2:
					if (i + slot) % 3 == 0:
						_luxury(c, pos, side)
					else:
						_tower(c, pos + Vector3(side * 6, 0, 0), false)
					_tree(c, Vector3(side * 9.8, -0.2, pos.z + 7))
					_tree(c, Vector3(side * 9.8, -0.2, pos.z - 4))
				3:
					if (i + slot) % 4 == 0 and slot == 0:
						_cottage(c, pos, side)
					for t in 5:
						_pine(c, Vector3(side * rng.randf_range(9.5, 34), -0.2, pos.z + rng.randf_range(-9, 9)))
				4:
					_rock(c, Vector3(side * rng.randf_range(11, 30), 0, pos.z))
					_rock(c, Vector3(side * rng.randf_range(30, 60), 0, pos.z + 7))
					if i % 4 == 1 and slot == 0:
						_stupa(c, pos)
				5:
					_luxury(c, pos, side)
					_palm(c, Vector3(side * 9.8, -0.2, pos.z + 8))
					_palm(c, Vector3(side * rng.randf_range(24, 32), -0.2, pos.z - 3))
	if map == 4 and i % 3 == 0: # prayer flags
		var cols := ["1565c0", "eeeeee", "d32f2f", "2e7d32", "f9a825"]
		for x in [-9.0, 9.0]:
			Build.cyl(c, 0.1, 0.1, 8, Vector3(x, 4, 0), rail, Vector3.ZERO, 6)
		for k in 30:
			var x := -8.7 + k * 0.6
			Build.box(c, Vector3(0.45, 0.5, 0.03), Vector3(x, 6.6 + pow(x / 9.0, 2) * 1.2, 0), Build.mat(Color(cols[k % 5])))

func _pick(list: Array) -> Color:
	return Color(list[rng.randi() % list.size()])

func _tower(c: Node3D, p: Vector3, night: bool) -> void:
	var w := rng.randf_range(7, 10)
	var h := rng.randf_range(14, 38) if night else rng.randf_range(10, 22)
	var wall := Build.mat(_pick(["1c2740", "26223d", "172f3d"] if night else ["d8cfc0", "c9b6a6", "b9c3cc"]), 0.1, 0.7)
	var glass := Build.mat(_pick(["ffd27a", "8fd8ff", "ffb0e0"]) if night else Color("31475e"), 0.6, 0.15, 1.4 if night else 0.0)
	Build.box(c, Vector3(w, h, w), p + Vector3(0, h / 2.0, 0), wall)
	var floors := int(h / 3.0)
	for f in floors:
		var y := 1.8 + f * 3.0
		for face in [-1.0, 1.0]:
			Build.box(c, Vector3(0.06, 1.2, w * 0.8), p + Vector3(face * (w / 2.0 + 0.02), y, 0), glass)
		Build.box(c, Vector3(w * 0.8, 1.2, 0.06), p + Vector3(0, y, w / 2.0 + 0.02), glass)

func _luxury(c: Node3D, p: Vector3, side: float) -> void:
	var wall := Build.mat(_pick(["f7f3ea", "f2e3cf", "e8edf0"]), 0, 0.7)
	var wood := Build.mat(Color("7a5232"), 0, 0.6)
	var glass := Build.mat(Color("5d97b8"), 0.8, 0.08, 0.15)
	var front := p.x - side * 3.0
	Build.box(c, Vector3(6, 3.4, 9), p + Vector3(0, 1.7, 0), wall)
	Build.box(c, Vector3(5, 3.0, 6), p + Vector3(side * 0.5, 4.9, -1), wall)
	Build.box(c, Vector3(6.6, 0.25, 9.6), p + Vector3(0, 3.5, 0), wood)
	Build.box(c, Vector3(5.6, 0.25, 6.6), p + Vector3(side * 0.5, 6.5, -1), wood)
	for z in [-2.8, 0.0, 2.8]:
		Build.box(c, Vector3(0.08, 2.2, 2.0), Vector3(front, 1.4, p.z + z), glass)
	Build.box(c, Vector3(0.08, 2.0, 4.4), Vector3(p.x - side * 2.0, 4.9, p.z - 1), glass)
	# pool, garden wall and gate posts
	Build.box(c, Vector3(2.4, 0.15, 5), Vector3(p.x - side * 4.8, 0.05, p.z + 1), Build.mat(Color("29c4e8"), 0.3, 0.05, 0.25))
	for z in [-5.2, 5.2]:
		Build.box(c, Vector3(0.5, 1.8, 0.5), Vector3(p.x - side * 6.3, 0.9, p.z + z), wall)
		Build.ball(c, 0.7, Vector3(p.x - side * 4.6, 0.6, p.z + z), Build.mat(Color("2f7d32")))

func _pol_house(c: Node3D, p: Vector3, side: float) -> void:
	var wall := Build.mat(_pick(["d9774b", "e0a458", "c65d57", "d8b48a", "6fa8a1"]), 0, 0.85)
	var dark := Build.mat(Color("4a2f22"), 0, 0.7)
	var h := rng.randf_range(5, 9)
	var front := p.x - side * 3.5
	Build.box(c, Vector3(7, h, 9), p + Vector3(0, h / 2.0, 0), wall)
	Build.box(c, Vector3(7.6, 0.35, 9.6), p + Vector3(0, h, 0), dark)
	Build.box(c, Vector3(1.2, 0.18, 9), Vector3(front - side * 0.4, 3.0, p.z), dark)
	for z in [-2.8, 0.0, 2.8]:
		Build.box(c, Vector3(0.1, 2.2, 1.4), Vector3(front, 1.1, p.z + z), dark)
		Build.box(c, Vector3(0.1, 1.3, 1.4), Vector3(front, 4.3, p.z + z), dark)
	Build.ball(c, 1.5, p + Vector3(0, h, 0), wall)

func _cottage(c: Node3D, p: Vector3, side: float) -> void:
	var wood := Build.mat(Color("8a5a36"), 0, 0.8)
	Build.box(c, Vector3(6, 3.5, 7), p + Vector3(0, 1.75, 0), wood)
	var roof := PrismMesh.new()
	roof.size = Vector3(7, 2.8, 8)
	Build.node(roof, Build.mat(Color("a83232"), 0.2, 0.6), p + Vector3(0, 4.9, 0), c)
	for z in [-1.8, 1.8]:
		Build.box(c, Vector3(0.1, 1.3, 1.3), Vector3(p.x - side * 3.0, 1.8, p.z + z), Build.mat(Color("ffd98a"), 0, 0.4, 0.8))

func _tree(c: Node3D, p: Vector3) -> void:
	Build.cyl(c, 0.22, 0.16, 2.6, p + Vector3(0, 1.3, 0), Build.mat(Color("6b4a32")), Vector3.ZERO, 6)
	var leaf := Build.mat(Color("2e7d36"), 0, 0.9)
	Build.ball(c, 1.4, p + Vector3(0, 3.4, 0), leaf)
	Build.ball(c, 1.0, p + Vector3(0.6, 4.3, 0.3), leaf)

func _pine(c: Node3D, p: Vector3) -> void:
	var h := rng.randf_range(0.8, 1.5)
	var leaf := Build.mat(Color("1f5c46"), 0, 0.9)
	Build.cyl(c, 0.2, 0.15, 1.2 * h, p + Vector3(0, 0.6 * h, 0), Build.mat(Color("5a3d2b")), Vector3.ZERO, 6)
	for k in 3:
		Build.cyl(c, (1.7 - k * 0.4) * h, 0, 2.0 * h, p + Vector3(0, (2.0 + k * 1.1) * h, 0), leaf, Vector3.ZERO, 8)

func _palm(c: Node3D, p: Vector3) -> void:
	Build.cyl(c, 0.25, 0.15, 6, p + Vector3(0, 3, 0), Build.mat(Color("8b6b43")), Vector3.ZERO, 7)
	var leaf := Build.mat(Color("2f8f3a"), 0, 0.8)
	for k in 7:
		var a := k * TAU / 7.0
		Build.box(c, Vector3(0.6, 0.06, 3.0), p + Vector3(sin(a) * 1.3, 5.9, cos(a) * 1.3), leaf, Vector3(18, rad_to_deg(a), 0))

func _rock(c: Node3D, p: Vector3) -> void:
	var r := rng.randf_range(1.0, 4.0)
	Build.cyl(c, r, r * 0.25, r * rng.randf_range(0.7, 1.6), p + Vector3(0, r * 0.3, 0), Build.mat(_pick(["8a6a4e", "9c7b5a", "75604d"]), 0, 1), Vector3(0, rng.randf() * 360, 0), 6)

func _stupa(c: Node3D, p: Vector3) -> void:
	var white := Build.mat(Color("f3efe4"), 0, 0.8)
	Build.box(c, Vector3(4, 1.4, 4), p + Vector3(0, 0.7, 0), white)
	Build.ball(c, 1.7, p + Vector3(0, 2.6, 0), white)
	Build.cyl(c, 0.6, 0, 2.6, p + Vector3(0, 5.3, 0), Build.mat(Color("d8a31a"), 0.8, 0.3), Vector3.ZERO, 8)
