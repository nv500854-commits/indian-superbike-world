class_name Bikes
extends RefCounted

# style: sport (full fairing), naked, tourer (big sport), retro
# Top speed and acceleration are game values. Edit them as you like.
const LIST := [
	{"name": "Kawasaki Ninja H2R", "top": 400, "acc": 26.0, "grip": 8.0, "style": "sport", "color": "1c1f24", "trim": "39d353"},
	{"name": "Kawasaki Ninja ZX-10R", "top": 299, "acc": 21.0, "grip": 9.0, "style": "sport", "color": "35c84a", "trim": "111111"},
	{"name": "Kawasaki Z900", "top": 240, "acc": 17.0, "grip": 9.0, "style": "naked", "color": "1d1d1f", "trim": "35c84a"},
	{"name": "BMW S1000RR", "top": 303, "acc": 21.5, "grip": 9.2, "style": "sport", "color": "f2f2f2", "trim": "1565c0"},
	{"name": "BMW K1300R", "top": 270, "acc": 18.0, "grip": 7.5, "style": "naked", "color": "8a8f98", "trim": "f57c00"},
	{"name": "KTM Duke 390", "top": 170, "acc": 13.0, "grip": 10.5, "style": "naked", "color": "ff6a00", "trim": "151515"},
	{"name": "KTM 1390 Super Duke R", "top": 290, "acc": 22.0, "grip": 9.0, "style": "naked", "color": "151515", "trim": "ff6a00"},
	{"name": "Yamaha R1", "top": 299, "acc": 21.0, "grip": 9.3, "style": "sport", "color": "1238a8", "trim": "d9d9d9"},
	{"name": "Ducati Panigale V4", "top": 305, "acc": 22.5, "grip": 9.4, "style": "sport", "color": "d50000", "trim": "151515"},
	{"name": "Suzuki Hayabusa", "top": 299, "acc": 19.5, "grip": 7.8, "style": "tourer", "color": "2b3a55", "trim": "c9a227"},
	{"name": "Aprilia RSV4", "top": 305, "acc": 22.0, "grip": 9.5, "style": "sport", "color": "22202a", "trim": "e0103a"},
	{"name": "RE Continental GT 650", "top": 170, "acc": 11.0, "grip": 9.0, "style": "retro", "color": "7a1f1f", "trim": "d4af37"},
]
const PAINTS := ["", "d50000", "1565c0", "35c84a", "ff6a00", "f2c200", "f2f2f2", "151515", "8e24aa"]
const EXHAUSTS := ["Stock", "Slip-on", "Twin Race", "Underseat", "Titanium"]

# Returns a bike facing -Z, with metadata "wheels" and "tips" (exhaust ends)
static func make(index: int, paint: int, exhaust: int, rider := true) -> Node3D:
	var d: Dictionary = LIST[index]
	var style: String = d.style
	var root := Node3D.new()
	var body := Node3D.new()
	root.add_child(body)
	var base := Color(d.color) if paint == 0 else Color(PAINTS[paint])
	var col := Build.mat(base, 0.55, 0.22)
	var trim := Build.mat(Color(d.trim), 0.5, 0.3)
	var black := Build.mat(Color("101012"), 0.2, 0.6)
	var metal := Build.mat(Color("b9bec6"), 0.9, 0.28)
	var gold := Build.mat(Color("c79a3b"), 0.9, 0.3)

	var wheels: Array[Node3D] = []
	for z in [-0.78, 0.74]:
		var w := Node3D.new()
		w.position = Vector3(0, 0.34, z)
		root.add_child(w)
		var width := 1.0 if z < 0 else 1.45
		var tyre := Build.torus(w, 0.23, 0.35, Vector3.ZERO, black, Vector3(0, 0, 90))
		tyre.scale.y = width
		Build.torus(w, 0.20, 0.235, Vector3.ZERO, trim, Vector3(0, 0, 90))
		Build.cyl(w, 0.06, 0.06, 0.2, Vector3.ZERO, metal, Vector3(0, 0, 90))
		for i in 5:
			Build.box(w, Vector3(0.04, 0.43, 0.045), Vector3.ZERO, metal, Vector3(i * 36, 0, 0))
		if z < 0:
			Build.cyl(w, 0.15, 0.15, 0.015, Vector3(0.09, 0, 0), metal, Vector3(0, 0, 90), 20)
		wheels.append(w)

	for x in [-0.12, 0.12]:
		Build.cyl(body, 0.033, 0.033, 0.78, Vector3(x, 0.66, -0.64), gold, Vector3(22, 0, 0))
		Build.box(body, Vector3(0.05, 0.09, 0.62), Vector3(x, 0.42, 0.48), black, Vector3(-12, 0, 0))
	Build.box(body, Vector3(0.3, 0.3, 0.5), Vector3(0, 0.46, 0.0), black)
	for i in 4:
		Build.box(body, Vector3(0.36, 0.02, 0.34), Vector3(0, 0.38 + i * 0.06, -0.08), metal)
	# tank and seat
	Build.ball(body, 0.24, Vector3(0, 0.83, -0.15), col, Vector3(0.95, 0.75, 1.45))
	Build.box(body, Vector3(0.05, 0.02, 0.55), Vector3(0, 1.005, -0.15), trim)
	Build.box(body, Vector3(0.24, 0.08, 0.52), Vector3(0, 0.82, 0.34), black, Vector3(-4, 0, 0))
	# handlebar and mirrors
	var bar_y := 0.98 if style == "sport" or style == "tourer" else 1.08
	Build.cyl(body, 0.022, 0.022, 0.66, Vector3(0, bar_y, -0.48), black, Vector3(0, 0, 90))
	for x in [-0.34, 0.34]:
		Build.ball(body, 0.055, Vector3(x, bar_y + 0.09, -0.52), black, Vector3(1.5, 0.8, 0.5))

	if style == "sport" or style == "tourer":
		var fat := 1.25 if style == "tourer" else 1.0
		Build.ball(body, 0.25, Vector3(0, 0.82, -0.62), col, Vector3(0.85 * fat, 0.95, 1.15))
		for x in [-0.16, 0.16]:
			Build.box(body, Vector3(0.07, 0.34, 0.66), Vector3(x * fat, 0.6, -0.26), col, Vector3(24, 0, 0))
			Build.box(body, Vector3(0.075, 0.07, 0.62), Vector3(x * fat * 1.04, 0.52, -0.2), trim, Vector3(24, 0, 0))
			Build.box(body, Vector3(0.22, 0.025, 0.13), Vector3(x * 1.9 * fat, 0.74, -0.68), black)
		Build.ball(body, 0.17, Vector3(0, 1.05, -0.64), Build.mat(Color(0.3, 0.45, 0.6, 0.45), 0.6, 0.05), Vector3(0.95, 0.8, 0.7))
		Build.box(body, Vector3(0.3, 0.14, 0.55), Vector3(0, 0.34, -0.1), col)
		Build.box(body, Vector3(0.26, 0.17, 0.5), Vector3(0, 0.89, 0.72), col, Vector3(14, 0, 0))
	elif style == "naked":
		Build.box(body, Vector3(0.28, 0.2, 0.22), Vector3(0, 0.93, -0.66), col, Vector3(-20, 0, 0))
		for x in [-0.19, 0.19]:
			Build.box(body, Vector3(0.07, 0.2, 0.45), Vector3(x, 0.72, -0.22), col, Vector3(20, 0, 0))
			Build.box(body, Vector3(0.035, 0.035, 0.75), Vector3(x * 0.85, 0.62, 0.1), trim, Vector3(-14, 0, 0))
		Build.box(body, Vector3(0.2, 0.14, 0.45), Vector3(0, 0.89, 0.7), col, Vector3(16, 0, 0))
	else: # retro
		Build.ball(body, 0.15, Vector3(0, 0.96, -0.68), metal)
		Build.ball(body, 0.16, Vector3(0, 0.82, 0.62), col, Vector3(0.9, 0.7, 1.5))
		for z in [-0.78, 0.74]:
			Build.box(body, Vector3(0.18, 0.04, 0.45), Vector3(0, 0.73, z), metal)

	Build.ball(body, 0.07, Vector3(0, 0.9, -0.89), Build.mat(Color("fff6d5"), 0.0, 0.2, 2.5), Vector3(1.6, 0.7, 0.5))
	Build.box(body, Vector3(0.14, 0.05, 0.04), Vector3(0, 0.9, 0.98), Build.mat(Color("ff1010"), 0.0, 0.3, 2.0))
	Build.box(body, Vector3(0.22, 0.13, 0.02), Vector3(0, 0.66, 1.06), Build.mat(Color.WHITE))

	var tips: Array[Vector3] = []
	var pipes: Array = [[Vector3(0.21, 0.42, 0.7), 0.075, 0.55, 8.0]]
	var pipe_mat := black
	match exhaust:
		1: pipes = [[Vector3(0.21, 0.45, 0.72), 0.095, 0.42, 14.0]]
		2: pipes = [[Vector3(0.21, 0.42, 0.72), 0.07, 0.6, 10.0], [Vector3(-0.21, 0.42, 0.72), 0.07, 0.6, 10.0]]
		3: pipes = [[Vector3(0.08, 0.76, 0.86), 0.055, 0.36, 8.0], [Vector3(-0.08, 0.76, 0.86), 0.055, 0.36, 8.0]]
		4: pipes = [[Vector3(0.22, 0.52, 0.72), 0.09, 0.62, 18.0]]
	if exhaust == 4:
		pipe_mat = Build.mat(Color("7f8fd0"), 0.95, 0.2)
	elif exhaust > 0 or style == "retro":
		pipe_mat = metal
	for p in pipes:
		var pos: Vector3 = p[0]
		Build.cyl(body, p[1] * 0.8, p[1], p[2], pos, pipe_mat, Vector3(90 - p[3], 0, 0))
		var tip: Vector3 = pos + Vector3(0, sin(deg_to_rad(p[3])), cos(deg_to_rad(p[3]))) * p[2] / 2.0
		Build.cyl(body, p[1] * 0.7, p[1] * 0.7, 0.02, tip, black, Vector3(90 - p[3], 0, 0))
		tips.append(tip)

	if rider:
		var suit := Build.mat(Color("1b1f2b"), 0.2, 0.55)
		var lean := -48.0 if style == "sport" or style == "tourer" else -28.0
		var chest := Vector3(0, 1.17, -0.02 if lean < -40 else 0.08)
		_capsule(body, 0.17, 0.66, chest, suit, Vector3(lean, 0, 0))
		Build.box(body, Vector3(0.09, 0.4, 0.04), chest + Vector3(0, 0.11, 0.13), col, Vector3(lean, 0, 0))
		var head := chest + Vector3(0, 0.3 if lean < -40 else 0.4, -0.3 if lean < -40 else -0.2)
		Build.ball(body, 0.165, head, col)
		Build.ball(body, 0.13, head + Vector3(0, -0.005, -0.065), Build.mat(Color("0a0f18"), 0.9, 0.05), Vector3(1.05, 0.6, 0.9))
		for x in [-1.0, 1.0]:
			_limb(body, chest + Vector3(x * 0.19, 0.13, -0.12), Vector3(x * 0.29, bar_y, -0.46), 0.058, suit)
			var hip := Vector3(x * 0.12, 0.92, 0.3)
			var knee := Vector3(x * 0.25, 0.75, -0.12)
			_limb(body, hip, knee, 0.085, suit)
			_limb(body, knee, Vector3(x * 0.23, 0.4, 0.2), 0.065, suit)
			Build.box(body, Vector3(0.11, 0.09, 0.22), Vector3(x * 0.23, 0.38, 0.16), black)

	Build.merge(body)
	for w in wheels:
		Build.merge(w)
	root.set_meta("wheels", wheels)
	root.set_meta("tips", tips)
	return root

static func _capsule(p: Node3D, r: float, h: float, pos: Vector3, m: Material, rot := Vector3.ZERO) -> MeshInstance3D:
	var c := CapsuleMesh.new()
	c.radius = r
	c.height = h
	c.radial_segments = 10
	c.rings = 4
	return Build.node(c, m, pos, p, rot)

static func _limb(p: Node3D, a: Vector3, b: Vector3, r: float, m: Material) -> void:
	var n := _capsule(p, r, a.distance_to(b) + r, (a + b) / 2.0, m)
	var y := (b - a).normalized()
	var x := y.cross(Vector3.FORWARD).normalized()
	n.basis = Basis(x, y, x.cross(y))
