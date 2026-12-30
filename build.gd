# Helper for building 3D shapes from code
class_name Build
extends RefCounted

static var _mats := {}

static func mat(color: Color, metal := 0.0, rough := 0.75, glow := 0.0) -> StandardMaterial3D:
	var key := "%s %s %s %s" % [color.to_html(), metal, rough, glow]
	if not _mats.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_color = color
		m.metallic = metal
		m.roughness = rough
		if glow > 0.0:
			m.emission_enabled = true
			m.emission = color
			m.emission_energy_multiplier = glow
		if color.a < 1.0:
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_mats[key] = m
	return _mats[key]

static func node(mesh: Mesh, material: Material, pos: Vector3, parent: Node3D, rot := Vector3.ZERO, scl := Vector3.ONE) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = mesh
	n.material_override = material
	n.position = pos
	n.rotation_degrees = rot
	n.scale = scl
	parent.add_child(n)
	return n

static func box(p: Node3D, size: Vector3, pos: Vector3, m: Material, rot := Vector3.ZERO) -> MeshInstance3D:
	var b := BoxMesh.new()
	b.size = size
	return node(b, m, pos, p, rot)

static func cyl(p: Node3D, bottom: float, top: float, h: float, pos: Vector3, m: Material, rot := Vector3.ZERO, sides := 12) -> MeshInstance3D:
	var c := CylinderMesh.new()
	c.bottom_radius = bottom
	c.top_radius = top
	c.height = h
	c.radial_segments = sides
	c.rings = 1
	return node(c, m, pos, p, rot)

static func ball(p: Node3D, r: float, pos: Vector3, m: Material, scl := Vector3.ONE) -> MeshInstance3D:
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0
	s.radial_segments = 16
	s.rings = 8
	return node(s, m, pos, p, Vector3.ZERO, scl)

static func torus(p: Node3D, inner: float, outer: float, pos: Vector3, m: Material, rot := Vector3.ZERO) -> MeshInstance3D:
	var t := TorusMesh.new()
	t.inner_radius = inner
	t.outer_radius = outer
	t.rings = 24
	t.ring_segments = 10
	return node(t, m, pos, p, rot)

# Join all shapes that share a material, so the phone draws much faster
static func merge(root: Node3D) -> void:
	var tools := {}
	for child in root.get_children():
		var mi := child as MeshInstance3D
		if mi == null:
			continue
		var m: Material = mi.material_override
		if not tools.has(m):
			tools[m] = SurfaceTool.new()
		tools[m].append_from(mi.mesh, 0, mi.transform)
		root.remove_child(mi)
		mi.free()
	for m in tools:
		var out := MeshInstance3D.new()
		out.mesh = tools[m].commit()
		out.material_override = m
		root.add_child(out)
