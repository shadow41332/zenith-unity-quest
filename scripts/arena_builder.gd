extends Node3D

## Arena: Echo VR dark metallic style with Orion structural color.
## Faceted panels, cyan edge lines, floating obstacles, structural framework.
## Made by @g.u.tt

var m_hull: StandardMaterial3D
var m_panel: StandardMaterial3D
var m_edge: StandardMaterial3D
var m_cyan: StandardMaterial3D
var m_violet: StandardMaterial3D
var m_orange: StandardMaterial3D
var m_dark: StandardMaterial3D
var m_frame: StandardMaterial3D
var m_floor_a: StandardMaterial3D
var m_floor_b: StandardMaterial3D
var m_white: StandardMaterial3D

const CYAN := Color(0.212, 0.859, 0.98)
const VIOLET := Color(0.788, 0.471, 1.0)


func _ready() -> void:
	_init_mats()
	build_training_arena()


func _mat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.6
	m.metallic = 0.35
	m.metallic_specular = 0.5
	return m


func _init_mats() -> void:
	m_hull = _mat(Color(0.14, 0.16, 0.2))
	m_panel = _mat(Color(0.18, 0.2, 0.25))
	m_edge = _mat(Color(0.4, 0.42, 0.45))
	m_cyan = _mat(CYAN)
	m_violet = _mat(VIOLET)
	m_orange = _mat(Color(0.95, 0.55, 0.08))
	m_dark = _mat(Color(0.06, 0.07, 0.1))
	m_frame = _mat(Color(0.5, 0.52, 0.55))
	m_floor_a = _mat(Color(0.22, 0.23, 0.27))
	m_floor_b = _mat(Color(0.17, 0.18, 0.22))
	m_white = _mat(Color(0.85, 0.87, 0.9))


func build_training_arena() -> void:
	_clear()
	_floor()
	_walls()
	_platforms()
	_goals()
	_ceiling()
	_obstacles()
	_spawn_disc()


func _floor() -> void:
	# Tiled floor: alternating dark tiles with gap lines
	_box("FloorBase", Vector3.ZERO, Vector3(60, 0.15, 34), m_floor_a, true)

	# Tile grid lines (visible seams between floor panels)
	var seam := m_dark
	for i in range(-28, 29, 4):
		_mesh(Vector3(float(i), 0.08, 0), Vector3(0.04, 0.02, 34), seam)
	for j in range(-16, 17, 4):
		_mesh(Vector3(0, 0.08, float(j)), Vector3(60, 0.02, 0.04), seam)

	# Alternating darker tiles (checkerboard feel)
	for ix in range(-6, 7, 2):
		for jz in range(-4, 5, 2):
			_mesh(Vector3(float(ix) * 4.0, 0.079, float(jz) * 4.0), Vector3(3.9, 0.01, 3.9), m_floor_b)

	# Center court line
	_mesh(Vector3(0, 0.085, 0), Vector3(0.08, 0.02, 34), m_cyan)
	# Half court accent lines
	_mesh(Vector3(0, 0.085, -17), Vector3(60, 0.02, 0.06), m_cyan)
	_mesh(Vector3(0, 0.085, 17), Vector3(60, 0.02, 0.06), m_cyan)
	# Orange zone lines near goals
	_mesh(Vector3(-24, 0.085, 0), Vector3(0.06, 0.02, 20), m_orange)
	_mesh(Vector3(24, 0.085, 0), Vector3(0.06, 0.02, 20), m_orange)


func _walls() -> void:
	# Main hull walls (dark metallic)
	_box("WN", Vector3(0, 4.5, -17.2), Vector3(60.6, 9, 0.4), m_hull, true)
	_box("WS", Vector3(0, 4.5, 17.2), Vector3(60.6, 9, 0.4), m_hull, true)
	_box("WE", Vector3(-30.3, 4.5, 0), Vector3(0.4, 9, 34.4), m_hull, true)
	_box("WW", Vector3(30.3, 4.5, 0), Vector3(0.4, 9, 34.4), m_hull, true)

	# Faceted panels on walls (layered inset panels with edge strips)
	_wall_panels()
	# Structural edge lines on every wall
	_wall_edges()


func _wall_panels() -> void:
	# North/South wall panels: 3 inset sections with beveled edge strips
	for wz in [-17.0, 17.0]:
		var zoff := 0.05 if wz < 0 else -0.05
		for px in [-18.0, -6.0, 6.0, 18.0]:
			# Inset panel (lighter than wall)
			_mesh(Vector3(px, 4.0, wz + zoff), Vector3(10.0, 5.0, 0.06), m_panel)
			# Top edge strip
			_mesh(Vector3(px, 6.6, wz + zoff * 1.5), Vector3(10.2, 0.06, 0.03), m_edge)
			# Bottom edge strip
			_mesh(Vector3(px, 1.4, wz + zoff * 1.5), Vector3(10.2, 0.06, 0.03), m_edge)
			# Side edge strips
			_mesh(Vector3(px - 5.1, 4.0, wz + zoff * 1.5), Vector3(0.06, 5.2, 0.03), m_edge)
			_mesh(Vector3(px + 5.1, 4.0, wz + zoff * 1.5), Vector3(0.06, 5.2, 0.03), m_edge)

	# East/West wall panels
	for wx in [-30.1, 30.1]:
		var xoff := 0.05 if wx < 0 else -0.05
		for pz in [-8.0, 0.0, 8.0]:
			_mesh(Vector3(wx + xoff, 4.0, pz), Vector3(0.06, 5.0, 8.0), m_panel)
			_mesh(Vector3(wx + xoff * 1.5, 6.6, pz), Vector3(0.03, 0.06, 8.2), m_edge)
			_mesh(Vector3(wx + xoff * 1.5, 1.4, pz), Vector3(0.03, 0.06, 8.2), m_edge)


func _wall_edges() -> void:
	# Horizontal cyan accent lines at key heights
	for h in [0.08, 4.5, 8.9]:
		_mesh(Vector3(0, h, -17.05), Vector3(60, 0.04, 0.03), m_cyan)
		_mesh(Vector3(0, h, 17.05), Vector3(60, 0.04, 0.03), m_cyan)
		_mesh(Vector3(-30.15, h, 0), Vector3(0.03, 0.04, 34), m_cyan)
		_mesh(Vector3(30.15, h, 0), Vector3(0.03, 0.04, 34), m_cyan)

	# Orange accent at mid-height
	_mesh(Vector3(0, 2.5, -17.05), Vector3(60, 0.03, 0.03), m_orange)
	_mesh(Vector3(0, 2.5, 17.05), Vector3(60, 0.03, 0.03), m_orange)
	_mesh(Vector3(-30.15, 2.5, 0), Vector3(0.03, 0.03, 34), m_orange)
	_mesh(Vector3(30.15, 2.5, 0), Vector3(0.03, 0.03, 34), m_orange)


func _platforms() -> void:
	# Center platform: layered (base + top surface + edges)
	_box("CPlat", Vector3(0, 0.9, 0), Vector3(14, 0.3, 10), m_panel, true)
	_mesh(Vector3(0, 1.06, 0), Vector3(13.6, 0.02, 9.6), m_floor_a)
	# Edge strips on center platform
	_mesh(Vector3(0, 1.08, -5.0), Vector3(14, 0.04, 0.06), m_cyan)
	_mesh(Vector3(0, 1.08, 5.0), Vector3(14, 0.04, 0.06), m_cyan)
	_mesh(Vector3(-7.0, 1.08, 0), Vector3(0.06, 0.04, 10), m_violet)
	_mesh(Vector3(7.0, 1.08, 0), Vector3(0.06, 0.04, 10), m_violet)
	# Platform support pillars
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			_mesh(Vector3(sx * 5.0, 0.45, sz * 3.5), Vector3(0.4, 0.9, 0.4), m_edge)
			_mesh(Vector3(sx * 5.0, 0.0, sz * 3.5), Vector3(0.5, 0.06, 0.5), m_dark)

	# Side elevated platforms with structural supports
	for side in [-1.0, 1.0]:
		var sx: float = side * 20.0
		var accent := m_cyan if side < 0 else m_violet
		_box("SPlat" + str(side), Vector3(sx, 3.0, 0), Vector3(10, 0.25, 12), m_panel, true)
		_mesh(Vector3(sx, 3.14, 0), Vector3(9.6, 0.02, 11.6), m_floor_a)
		_mesh(Vector3(sx, 3.16, -6.0), Vector3(10, 0.04, 0.06), accent)
		_mesh(Vector3(sx, 3.16, 6.0), Vector3(10, 0.04, 0.06), accent)
		# Support columns
		for sz in [-4.0, 4.0]:
			_mesh(Vector3(sx, 1.5, sz), Vector3(0.3, 3.0, 0.3), m_frame)
			_mesh(Vector3(sx, 0.0, sz), Vector3(0.4, 0.06, 0.4), m_dark)

	# High catwalks with edge detail
	for side in [-1.0, 1.0]:
		var hx: float = side * 13.0
		_box("HCat" + str(side), Vector3(hx, 6.5, 0), Vector3(8, 0.15, 3.5), m_dark, true)
		_mesh(Vector3(hx, 6.59, 0), Vector3(7.6, 0.02, 3.1), m_panel)
		_mesh(Vector3(hx, 6.6, -1.75), Vector3(8, 0.03, 0.04), m_orange)
		_mesh(Vector3(hx, 6.6, 1.75), Vector3(8, 0.03, 0.04), m_orange)

	# Corner platforms
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			var cp := Vector3(sx * 24, 2.0, sz * 13)
			_box("Corn", cp, Vector3(6, 0.15, 6), m_edge, true)
			_mesh(cp + Vector3(0, 0.09, 0), Vector3(5.6, 0.02, 5.6), m_floor_b)
			_mesh(cp + Vector3(0, 0.1, -3.0), Vector3(6, 0.03, 0.04), m_orange)
			_mesh(cp + Vector3(0, 0.1, 3.0), Vector3(6, 0.03, 0.04), m_orange)

	# Ramps between levels
	_ramp(Vector3(-14, 1.5, -4), Vector3(7, 0.2, 3), 18.0)
	_ramp(Vector3(-14, 1.5, 4), Vector3(7, 0.2, 3), 18.0)
	_ramp(Vector3(14, 1.5, -4), Vector3(7, 0.2, 3), -18.0)
	_ramp(Vector3(14, 1.5, 4), Vector3(7, 0.2, 3), -18.0)


func _goals() -> void:
	_goal(Vector3(-29.9, 3.5, 0), m_cyan, m_orange)
	_goal(Vector3(29.9, 3.5, 0), m_violet, m_orange)


func _goal(pos: Vector3, accent: StandardMaterial3D, trim: StandardMaterial3D) -> void:
	# Structural frame posts
	_mesh(pos + Vector3(0, 3.5, 0), Vector3(0.35, 0.35, 7.0), m_frame)
	_mesh(pos + Vector3(0, -0.5, 0), Vector3(0.35, 0.35, 7.0), m_frame)
	_mesh(pos + Vector3(0, 1.5, -3.5), Vector3(0.35, 8.0, 0.35), m_frame)
	_mesh(pos + Vector3(0, 1.5, 3.5), Vector3(0.35, 8.0, 0.35), m_frame)
	# Corner junction boxes (makes it look structural)
	for sy in [-0.3, 3.3]:
		for sz in [-3.3, 3.3]:
			_mesh(pos + Vector3(0, sy, sz), Vector3(0.4, 0.4, 0.4), m_edge)
	# Inner accent frame
	_mesh(pos + Vector3(0, 3.2, 0), Vector3(0.08, 0.08, 6.4), accent)
	_mesh(pos + Vector3(0, -0.2, 0), Vector3(0.08, 0.08, 6.4), accent)
	_mesh(pos + Vector3(0, 1.5, -3.2), Vector3(0.08, 7.0, 0.08), accent)
	_mesh(pos + Vector3(0, 1.5, 3.2), Vector3(0.08, 7.0, 0.08), accent)
	# Trim line (orange) slightly inside
	_mesh(pos + Vector3(0, 3.0, 0), Vector3(0.04, 0.04, 6.0), trim)
	_mesh(pos + Vector3(0, 0.0, 0), Vector3(0.04, 0.04, 6.0), trim)
	# Goal trigger zone
	var trigger := StaticBody3D.new()
	trigger.position = pos
	var ts := CollisionShape3D.new()
	var tbox := BoxShape3D.new()
	tbox.size = Vector3(0.3, 7.0, 7.0)
	ts.shape = tbox
	trigger.add_child(ts)
	add_child(trigger)


func _ceiling() -> void:
	_mesh(Vector3(0, 9.3, 0), Vector3(60, 0.2, 34), m_dark)

	# Structural truss beams (like Echo's overhead framework)
	for z in [-12.0, 0.0, 12.0]:
		_mesh(Vector3(0, 8.8, z), Vector3(58, 0.2, 0.2), m_frame)
		_mesh(Vector3(0, 8.6, z), Vector3(58, 0.03, 0.03), m_cyan)
	for x in [-22.0, -11.0, 0.0, 11.0, 22.0]:
		_mesh(Vector3(x, 8.8, 0), Vector3(0.2, 0.2, 30), m_frame)

	# Diagonal braces at corners (structural cross members)
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			var brace := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = Vector3(8.0, 0.12, 0.12)
			brace.mesh = bm
			brace.position = Vector3(sx * 24, 8.7, sz * 10)
			brace.rotation_degrees.y = sz * sx * 35.0
			brace.set_surface_override_material(0, m_edge)
			add_child(brace)

	# Center ceiling accent ring
	var ring := MeshInstance3D.new()
	var rm := CylinderMesh.new()
	rm.top_radius = 2.0
	rm.bottom_radius = 2.0
	rm.height = 0.08
	rm.radial_segments = 8
	ring.mesh = rm
	ring.position = Vector3(0, 9.1, 0)
	ring.set_surface_override_material(0, m_white)
	add_child(ring)

	# Cyan ring inside
	var ring2 := MeshInstance3D.new()
	var rm2 := CylinderMesh.new()
	rm2.top_radius = 1.6
	rm2.bottom_radius = 1.6
	rm2.height = 0.06
	rm2.radial_segments = 8
	ring2.mesh = rm2
	ring2.position = Vector3(0, 9.08, 0)
	ring2.set_surface_override_material(0, m_cyan)
	add_child(ring2)


func _obstacles() -> void:
	# Floating wireframe cubes (Echo VR style)
	_wireframe_cube(Vector3(-8, 5, -6), 1.5, m_cyan)
	_wireframe_cube(Vector3(8, 5, 6), 1.5, m_cyan)
	_wireframe_cube(Vector3(-6, 3.5, 8), 1.0, m_violet)
	_wireframe_cube(Vector3(6, 3.5, -8), 1.0, m_violet)
	_wireframe_cube(Vector3(0, 6.5, 0), 2.0, m_orange)

	# Diamond/octahedron center marker
	_diamond(Vector3(0, 4.5, 0), 0.8, m_cyan)


func _wireframe_cube(pos: Vector3, s: float, mat: StandardMaterial3D) -> void:
	var t := 0.025
	var h := s * 0.5
	# 12 edges of a cube
	for axis in range(3):
		for i in [-1.0, 1.0]:
			for j in [-1.0, 1.0]:
				var edge := MeshInstance3D.new()
				var em := BoxMesh.new()
				if axis == 0:
					em.size = Vector3(s, t, t)
					edge.position = pos + Vector3(0, i * h, j * h)
				elif axis == 1:
					em.size = Vector3(t, s, t)
					edge.position = pos + Vector3(i * h, 0, j * h)
				else:
					em.size = Vector3(t, t, s)
					edge.position = pos + Vector3(i * h, j * h, 0)
				edge.mesh = em
				edge.set_surface_override_material(0, mat)
				add_child(edge)


func _diamond(pos: Vector3, s: float, mat: StandardMaterial3D) -> void:
	# Simple diamond shape from 3 crossed planes (looks like octahedron)
	for rot_y in [0.0, 60.0, 120.0]:
		var d := MeshInstance3D.new()
		var dm := BoxMesh.new()
		dm.size = Vector3(s * 1.4, s * 1.4, 0.03)
		d.mesh = dm
		d.position = pos
		d.rotation_degrees = Vector3(45, rot_y, 0)
		d.set_surface_override_material(0, mat)
		add_child(d)


func _spawn_disc() -> void:
	var ring := MeshInstance3D.new()
	var rm := CylinderMesh.new()
	rm.top_radius = 0.6
	rm.bottom_radius = 0.6
	rm.height = 0.04
	rm.radial_segments = 8
	ring.mesh = rm
	ring.position = Vector3(0, 1.1, 0)
	ring.set_surface_override_material(0, m_cyan)
	add_child(ring)

	var inner := MeshInstance3D.new()
	var im := CylinderMesh.new()
	im.top_radius = 0.35
	im.bottom_radius = 0.35
	im.height = 0.05
	im.radial_segments = 6
	inner.mesh = im
	inner.position = Vector3(0, 1.11, 0)
	inner.set_surface_override_material(0, m_dark)
	add_child(inner)


func _box(bname: String, pos: Vector3, sz: Vector3, mat: StandardMaterial3D, col: bool) -> void:
	var mi := MeshInstance3D.new()
	mi.name = bname
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.position = pos
	mi.set_surface_override_material(0, mat)
	add_child(mi)
	if col:
		var body := StaticBody3D.new()
		body.position = pos
		var shape := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = sz
		shape.shape = bs
		body.add_child(shape)
		add_child(body)


func _mesh(pos: Vector3, sz: Vector3, mat: StandardMaterial3D) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.position = pos
	mi.set_surface_override_material(0, mat)
	add_child(mi)


func _ramp(pos: Vector3, sz: Vector3, angle: float) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.position = pos
	mi.rotation_degrees.z = angle
	mi.set_surface_override_material(0, m_frame)
	add_child(mi)
	var body := StaticBody3D.new()
	body.position = pos
	body.rotation_degrees.z = angle
	var shape := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = sz
	shape.shape = bs
	body.add_child(shape)
	add_child(body)


func _clear() -> void:
	for child in get_children():
		child.queue_free()
