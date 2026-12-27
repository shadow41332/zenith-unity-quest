extends Node3D

## Facility station: large multi-area hub with corridors, overhead structures,
## angular architecture, wall props, physical kiosks.
## Inspired by Orion Drift station scale and detail.
## Made by @g.u.tt

signal facility_action(action: String)

const HULL := Color(0.18, 0.2, 0.24)
const WALL := Color(0.28, 0.3, 0.34)
const WALL_LIGHT := Color(0.55, 0.57, 0.6)
const FLOOR_A := Color(0.35, 0.37, 0.4)
const FLOOR_B := Color(0.3, 0.32, 0.35)
const DARK := Color(0.06, 0.07, 0.1)
const FRAME := Color(0.12, 0.14, 0.18)
const CYAN := Color(0.212, 0.859, 0.98)
const VIOLET := Color(0.788, 0.471, 1.0)
const ORANGE := Color(0.95, 0.55, 0.08)
const GREEN := Color(0.15, 0.75, 0.35)
const PINK := Color(0.85, 0.2, 0.5)

var game_kiosk: Node3D
var dev_kiosk: Node3D
var cosm_kiosk: Node3D

var m_hull: StandardMaterial3D
var m_wall: StandardMaterial3D
var m_wl: StandardMaterial3D
var m_fl_a: StandardMaterial3D
var m_fl_b: StandardMaterial3D
var m_dark: StandardMaterial3D
var m_frame: StandardMaterial3D
var m_cyan: StandardMaterial3D
var m_violet: StandardMaterial3D
var m_orange: StandardMaterial3D
var m_green: StandardMaterial3D


func _mat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return m


func _init_mats() -> void:
	m_hull = _mat(HULL)
	m_wall = _mat(WALL)
	m_wl = _mat(WALL_LIGHT)
	m_fl_a = _mat(FLOOR_A)
	m_fl_b = _mat(FLOOR_B)
	m_dark = _mat(DARK)
	m_frame = _mat(FRAME)
	m_cyan = _mat(CYAN)
	m_violet = _mat(VIOLET)
	m_orange = _mat(ORANGE)
	m_green = _mat(GREEN)


func _box(pos: Vector3, sz: Vector3, mat: StandardMaterial3D, col: bool = false) -> void:
	var mi := MeshInstance3D.new()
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


func _cyl(pos: Vector3, r: float, h: float, mat: StandardMaterial3D, seg: int = 8) -> void:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = r
	cm.bottom_radius = r
	cm.height = h
	cm.radial_segments = seg
	mi.mesh = cm
	mi.position = pos
	mi.set_surface_override_material(0, mat)
	add_child(mi)


func _label(text: String, pos: Vector3, size: int, color: Color, rot_y: float = 0.0) -> void:
	var l := Label3D.new()
	l.text = text
	l.font_size = size
	l.pixel_size = 0.001
	l.position = pos
	l.modulate = color
	l.outline_size = 0
	if rot_y != 0.0:
		l.rotation_degrees.y = rot_y
	add_child(l)


func _ready() -> void:
	_init_mats()
	build()


func build() -> void:
	_hub()
	_spawn_pod()
	_corridor_left()
	_corridor_right()
	_corridor_front()
	_overhead_structure()
	_wall_props()
	_galaxy_windows()
	_build_kiosks()


func _hub() -> void:
	for tx in range(-5, 5):
		for tz in range(-5, 5):
			var mat = m_fl_a if (tx + tz) % 2 == 0 else m_fl_b
			_box(Vector3(float(tx) * 4.0 + 2.0, -0.1, float(tz) * 4.0 + 2.0), Vector3(4.0, 0.2, 4.0), mat)
	var fb := StaticBody3D.new()
	fb.position = Vector3(0, -0.1, 0)
	var fs := CollisionShape3D.new()
	var fbs := BoxShape3D.new()
	fbs.size = Vector3(40, 0.2, 40)
	fs.shape = fbs
	fb.add_child(fs)
	add_child(fb)

	for i in range(-20, 21, 4):
		_box(Vector3(0, 0.005, float(i)), Vector3(40, 0.005, 0.03), m_dark)
		_box(Vector3(float(i), 0.005, 0), Vector3(0.03, 0.005, 40), m_dark)
	_box(Vector3(0, 0.01, 0), Vector3(0.06, 0.005, 40), m_cyan)
	_box(Vector3(0, 0.01, 0), Vector3(40, 0.005, 0.06), m_cyan)

	_box(Vector3(0, 8.1, 0), Vector3(40, 0.2, 40), _mat(Color(0.1, 0.11, 0.14)))

	_box(Vector3(0, 4, -20.1), Vector3(40, 8, 0.2), m_wall, true)
	_box(Vector3(-20.1, 4, -12), Vector3(0.2, 8, 16), m_wall, true)
	_box(Vector3(-20.1, 4, 12), Vector3(0.2, 8, 16), m_wall, true)
	_box(Vector3(-20.1, 7, 0), Vector3(0.2, 2, 8), m_wall, true)
	_box(Vector3(20.1, 4, -12), Vector3(0.2, 8, 16), m_wall, true)
	_box(Vector3(20.1, 4, 12), Vector3(0.2, 8, 16), m_wall, true)
	_box(Vector3(20.1, 7, 0), Vector3(0.2, 2, 8), m_wall, true)
	_box(Vector3(-14, 4, 20.1), Vector3(12, 8, 0.2), m_wall, true)
	_box(Vector3(14, 4, 20.1), Vector3(12, 8, 0.2), m_wall, true)
	_box(Vector3(0, 7, 20.1), Vector3(16, 2, 0.2), m_wall, true)

	for px in [-14.0, -7.0, 0.0, 7.0, 14.0]:
		_box(Vector3(px, 3.5, -19.9), Vector3(5.0, 3.5, 0.06), _mat(Color(0.22, 0.24, 0.28)))
		_box(Vector3(px, 5.3, -19.85), Vector3(5.1, 0.04, 0.04), m_dark)
		_box(Vector3(px, 1.7, -19.85), Vector3(5.1, 0.04, 0.04), m_dark)

	for cx in [-18.0, 18.0]:
		for cz in [-18.0, 18.0]:
			_box(Vector3(cx, 4, cz), Vector3(0.6, 8, 0.6), m_dark, true)
			_box(Vector3(cx, 4, cz + 0.32), Vector3(0.5, 7.5, 0.04), _mat(Color(0.15, 0.17, 0.2)))
			_box(Vector3(cx, 4, cz - 0.32), Vector3(0.5, 7.5, 0.04), _mat(Color(0.15, 0.17, 0.2)))
			_box(Vector3(cx + 0.32, 4, cz), Vector3(0.04, 7.5, 0.5), _mat(Color(0.15, 0.17, 0.2)))
			_box(Vector3(cx - 0.32, 4, cz), Vector3(0.04, 7.5, 0.5), _mat(Color(0.15, 0.17, 0.2)))
			_box(Vector3(cx, 0.15, cz), Vector3(0.65, 0.03, 0.65), m_cyan)
			_box(Vector3(cx, 7.85, cz), Vector3(0.65, 0.04, 0.65), m_orange)

	for cx in [-8.0, 8.0]:
		for cz in [-8.0, 8.0]:
			_box(Vector3(cx, 4, cz), Vector3(0.5, 8, 0.5), m_hull, true)
			_box(Vector3(cx, 0.03, cz), Vector3(0.6, 0.06, 0.6), m_dark)
			_box(Vector3(cx, 7.95, cz), Vector3(0.6, 0.06, 0.6), m_dark)
			_cyl(Vector3(cx, 0.4, cz), 0.3, 0.06, m_cyan, 12)
			_box(Vector3(cx + 0.26, 4, cz), Vector3(0.02, 7.5, 0.04), m_cyan)
			_box(Vector3(cx - 0.26, 4, cz), Vector3(0.02, 7.5, 0.04), m_cyan)

	_box(Vector3(0, 0.15, -19.95), Vector3(40, 0.03, 0.02), m_cyan)
	_box(Vector3(0, 0.15, 19.95), Vector3(40, 0.03, 0.02), m_cyan)
	_box(Vector3(-19.95, 0.15, 0), Vector3(0.02, 0.03, 40), m_cyan)
	_box(Vector3(19.95, 0.15, 0), Vector3(0.02, 0.03, 40), m_cyan)
	_box(Vector3(0, 2.0, -19.92), Vector3(40, 0.04, 0.02), m_orange)

	_label("< TRAINING", Vector3(-8, 4.5, 0), 48, CYAN)
	_label("TUTORIAL >", Vector3(8, 4.5, 0), 48, VIOLET)
	_label("ARENAS", Vector3(0, 5.5, 16), 56, ORANGE, 180.0)
	_label("v", Vector3(0, 4.8, 16), 40, ORANGE, 180.0)

	_label("made by @g.u.tt", Vector3(0, 0.3, -19.8), 16, Color(0.3, 0.32, 0.35))
	_label("ZENITH STATION", Vector3(0, 6.5, -19.8), 40, CYAN)
	_label("COMPETITIVE VR ARENA", Vector3(0, 6.0, -19.8), 20, Color(0.5, 0.55, 0.6))


func _spawn_pod() -> void:
	_box(Vector3(0, 1.5, -18), Vector3(3.0, 3.0, 0.15), m_dark)
	_box(Vector3(-1.55, 1.5, -16.5), Vector3(0.15, 3.0, 3.0), m_dark)
	_box(Vector3(1.55, 1.5, -16.5), Vector3(0.15, 3.0, 3.0), m_dark)
	_box(Vector3(0, 3.05, -16.5), Vector3(3.0, 0.1, 3.0), m_dark)
	_box(Vector3(0, 0.03, -16.5), Vector3(2.9, 0.06, 2.9), _mat(Color(0.1, 0.12, 0.16)))
	_box(Vector3(0, 0.05, -17.9), Vector3(2.8, 0.03, 0.02), m_cyan)
	_box(Vector3(-1.47, 1.5, -16.5), Vector3(0.02, 2.8, 2.7), m_cyan)
	_box(Vector3(1.47, 1.5, -16.5), Vector3(0.02, 2.8, 2.7), m_cyan)
	_label("SPAWN POD A-1", Vector3(0, 2.7, -17.85), 20, CYAN)
	_label("GUT", Vector3(0, 2.3, -17.85), 28, ORANGE)
	_label("[DEVELOPER]", Vector3(0, 2.0, -17.85), 14, VIOLET)
	_box(Vector3(-1.4, 1.5, -15.0), Vector3(0.08, 3.0, 0.08), m_orange)
	_box(Vector3(1.4, 1.5, -15.0), Vector3(0.08, 3.0, 0.08), m_orange)
	_box(Vector3(0, 3.0, -15.0), Vector3(2.9, 0.08, 0.08), m_orange)


func _corridor_left() -> void:
	_box(Vector3(-28, -0.1, 0), Vector3(16, 0.2, 8), m_fl_a, true)
	_box(Vector3(-28, 4, -4.1), Vector3(16, 8, 0.2), m_wall, true)
	_box(Vector3(-28, 4, 4.1), Vector3(16, 8, 0.2), m_wall, true)
	_box(Vector3(-28, 8.1, 0), Vector3(16, 0.2, 8), _mat(Color(0.1, 0.11, 0.14)))
	_box(Vector3(-36.1, 4, 0), Vector3(0.2, 8, 8), m_wall, true)
	for px in [-24.0, -28.0, -32.0]:
		_box(Vector3(px, 3.0, -3.9), Vector3(3.0, 2.5, 0.05), _mat(Color(0.22, 0.24, 0.28)))
		_box(Vector3(px, 3.0, 3.9), Vector3(3.0, 2.5, 0.05), _mat(Color(0.22, 0.24, 0.28)))
	_box(Vector3(-28, 0.01, 0), Vector3(16, 0.005, 0.06), m_cyan)
	_box(Vector3(-28, 7.9, 0), Vector3(16, 0.15, 0.2), m_dark)
	_label("TRAINING", Vector3(-24, 5.5, -3.9), 32, CYAN)
	_label("SPARKS SUPPLIES", Vector3(-32, 5.5, 3.9), 24, GREEN, 180.0)

	_box(Vector3(-40, -0.1, -10), Vector3(12, 0.2, 12), m_fl_b, true)
	_box(Vector3(-46.1, 4, -10), Vector3(0.2, 8, 12), m_wall, true)
	_box(Vector3(-40, 4, -16.1), Vector3(12, 8, 0.2), m_wall, true)
	_box(Vector3(-34.0, 4, -8.1), Vector3(0.15, 8, 4), m_wall, true)
	_box(Vector3(-40, 8.1, -10), Vector3(12, 0.2, 12), _mat(Color(0.1, 0.11, 0.14)))
	_label("TRAINING AREA", Vector3(-40, 6.0, -15.9), 36, CYAN)
	for i in range(3):
		var xp: float = -38.0 - float(i) * 3.0
		_cyl(Vector3(xp, 1.5, -14), 0.4, 0.06, m_cyan, 12)
		_box(Vector3(xp, 1.0, -14.5), Vector3(0.06, 2.0, 0.06), m_dark)

	_box(Vector3(-40, -0.1, 10), Vector3(12, 0.2, 12), m_fl_b, true)
	_box(Vector3(-46.1, 4, 10), Vector3(0.2, 8, 12), m_wall, true)
	_box(Vector3(-40, 4, 16.1), Vector3(12, 8, 0.2), m_wall, true)
	_box(Vector3(-34.0, 4, 8.1), Vector3(0.15, 8, 4), m_wall, true)
	_box(Vector3(-40, 8.1, 10), Vector3(12, 0.2, 12), _mat(Color(0.1, 0.11, 0.14)))
	_label("SPARKS SUPPLIES", Vector3(-40, 6.0, 15.9), 28, GREEN, 180.0)
	for i in range(4):
		var xp: float = -37.0 - float(i) * 2.5
		_box(Vector3(xp, 0.6, 14), Vector3(1.5, 1.2, 0.8), m_frame)
		_box(Vector3(xp, 1.22, 14), Vector3(1.6, 0.03, 0.9), m_green)
		_cyl(Vector3(xp, 1.3, 14), 0.3, 0.04, m_green, 12)


func _corridor_right() -> void:
	_box(Vector3(28, -0.1, 0), Vector3(16, 0.2, 8), m_fl_a, true)
	_box(Vector3(28, 4, -4.1), Vector3(16, 8, 0.2), m_wall, true)
	_box(Vector3(28, 4, 4.1), Vector3(16, 8, 0.2), m_wall, true)
	_box(Vector3(28, 8.1, 0), Vector3(16, 0.2, 8), _mat(Color(0.1, 0.11, 0.14)))
	_box(Vector3(36.1, 4, 0), Vector3(0.2, 8, 8), m_wall, true)
	for px in [24.0, 28.0, 32.0]:
		_box(Vector3(px, 3.0, -3.9), Vector3(3.0, 2.5, 0.05), _mat(Color(0.22, 0.24, 0.28)))
		_box(Vector3(px, 3.0, 3.9), Vector3(3.0, 2.5, 0.05), _mat(Color(0.22, 0.24, 0.28)))
	_box(Vector3(28, 0.01, 0), Vector3(16, 0.005, 0.06), m_violet)
	_box(Vector3(28, 7.9, 0), Vector3(16, 0.15, 0.2), m_dark)
	_label("TUTORIAL", Vector3(24, 5.5, -3.9), 32, VIOLET)
	_label("GAME MODES", Vector3(32, 5.5, 3.9), 28, ORANGE, 180.0)

	_box(Vector3(40, -0.1, -10), Vector3(12, 0.2, 12), m_fl_b, true)
	_box(Vector3(46.1, 4, -10), Vector3(0.2, 8, 12), m_wall, true)
	_box(Vector3(40, 4, -16.1), Vector3(12, 8, 0.2), m_wall, true)
	_box(Vector3(34.0, 4, -8.1), Vector3(0.15, 8, 4), m_wall, true)
	_box(Vector3(40, 8.1, -10), Vector3(12, 0.2, 12), _mat(Color(0.1, 0.11, 0.14)))
	_label("TUTORIAL AREA", Vector3(40, 6.0, -15.9), 36, VIOLET)

	_box(Vector3(40, -0.1, 10), Vector3(12, 0.2, 12), m_fl_b, true)
	_box(Vector3(46.1, 4, 10), Vector3(0.2, 8, 12), m_wall, true)
	_box(Vector3(40, 4, 16.1), Vector3(12, 8, 0.2), m_wall, true)
	_box(Vector3(34.0, 4, 8.1), Vector3(0.15, 8, 4), m_wall, true)
	_box(Vector3(40, 8.1, 10), Vector3(12, 0.2, 12), _mat(Color(0.1, 0.11, 0.14)))
	_label("GAME MODES", Vector3(40, 6.0, 15.9), 32, ORANGE, 180.0)


func _corridor_front() -> void:
	_box(Vector3(0, -0.1, 28), Vector3(8, 0.2, 16), m_fl_a, true)
	_box(Vector3(-4.1, 4, 28), Vector3(0.2, 8, 16), m_wall, true)
	_box(Vector3(4.1, 4, 28), Vector3(0.2, 8, 16), m_wall, true)
	_box(Vector3(0, 8.1, 28), Vector3(8, 0.2, 16), _mat(Color(0.1, 0.11, 0.14)))
	_box(Vector3(0, 4, 36.1), Vector3(8, 8, 0.2), m_wall, true)
	for i in range(6):
		var zp: float = 22.0 + float(i) * 2.5
		_box(Vector3(-0.4, 0.01, zp), Vector3(0.5, 0.005, 0.06), m_orange)
		_box(Vector3(0.4, 0.01, zp), Vector3(0.5, 0.005, 0.06), m_orange)
	_box(Vector3(0, 0.01, 28), Vector3(0.06, 0.005, 16), m_orange)
	_box(Vector3(0, 7.9, 28), Vector3(8, 0.15, 0.2), m_dark)
	_box(Vector3(-4.0, 4, 20.0), Vector3(0.1, 8, 0.1), m_orange)
	_box(Vector3(4.0, 4, 20.0), Vector3(0.1, 8, 0.1), m_orange)
	_box(Vector3(0, 7.95, 20.0), Vector3(8.1, 0.08, 0.08), m_orange)
	_label("ARENAS", Vector3(0, 6.5, 35.9), 48, ORANGE, 180.0)
	_label("SELECT YOUR ARENA", Vector3(0, 5.8, 35.9), 18, Color(0.5, 0.55, 0.6), 180.0)


func _overhead_structure() -> void:
	for z in [-16.0, -8.0, 0.0, 8.0, 16.0]:
		_box(Vector3(0, 7.5, z), Vector3(40, 0.2, 0.3), m_dark)
	for x in [-16.0, -8.0, 0.0, 8.0, 16.0]:
		_box(Vector3(x, 7.5, 0), Vector3(0.3, 0.2, 40), m_dark)

	for x in [-16.0, -8.0, 8.0, 16.0]:
		for z in [-16.0, -8.0, 8.0, 16.0]:
			_box(Vector3(x, 7.4, z), Vector3(0.5, 0.15, 0.5), m_hull)
			_box(Vector3(x, 7.3, z), Vector3(0.3, 0.04, 0.3), m_orange)

	_box(Vector3(-6, 7.2, 0), Vector3(0.08, 0.08, 36), _mat(Color(0.25, 0.27, 0.3)))
	_box(Vector3(6, 7.2, 0), Vector3(0.08, 0.08, 36), _mat(Color(0.25, 0.27, 0.3)))
	_box(Vector3(0, 7.2, -6), Vector3(36, 0.08, 0.08), _mat(Color(0.25, 0.27, 0.3)))
	_box(Vector3(0, 7.35, 0), Vector3(40, 0.02, 0.04), m_cyan)


func _wall_props() -> void:
	for px in [-12.0, -8.0, 8.0, 12.0]:
		_box(Vector3(px, 2.5, -19.8), Vector3(1.2, 1.4, 0.4), m_frame)
		_box(Vector3(px, 2.5, -19.75), Vector3(0.9, 1.0, 0.04), _mat(Color(0.6, 0.45, 0.1)))
		_box(Vector3(px - 0.3, 2.9, -19.72), Vector3(0.04, 0.9, 0.02), _mat(Color(0.65, 0.5, 0.15)))
		_box(Vector3(px + 0.3, 2.9, -19.72), Vector3(0.04, 0.9, 0.02), _mat(Color(0.65, 0.5, 0.15)))

	for pz in [-12.0, -4.0, 4.0, 12.0]:
		for side in [-1.0, 1.0]:
			var xw: float = side * 19.9
			_box(Vector3(xw, 3.0, pz), Vector3(0.04, 1.2, 1.8), m_dark)
			_box(Vector3(xw + side * 0.01, 3.62, pz), Vector3(0.02, 0.03, 1.9), m_orange)
			_box(Vector3(xw + side * 0.01, 2.38, pz), Vector3(0.02, 0.03, 1.9), m_orange)

	for pz in [-15.0, -10.0, -5.0, 5.0, 10.0, 15.0]:
		for side in [-1.0, 1.0]:
			_box(Vector3(side * 19.8, 0.4, pz), Vector3(0.3, 0.8, 0.5), m_frame)
			_box(Vector3(side * 19.75, 0.82, pz), Vector3(0.04, 0.03, 0.55), m_cyan)

	for pz in [-16.0, -8.0, 0.0, 8.0, 16.0]:
		for side in [-1.0, 1.0]:
			_box(Vector3(side * 19.95, 4, pz), Vector3(0.06, 7.5, 0.12), m_dark)


func _galaxy_windows() -> void:
	for side in [-1.0, 1.0]:
		var xw: float = side * 19.85
		_box(Vector3(xw, 5.0, 0), Vector3(0.06, 2.5, 8.0), _mat(Color(0.02, 0.03, 0.06)))
		_box(Vector3(xw + side * 0.01, 5.0, 0), Vector3(0.02, 2.3, 7.8), _mat(Color(0.15, 0.03, 0.2)))
		_box(Vector3(xw + side * 0.01, 5.3, -1.5), Vector3(0.01, 1.5, 3.0), _mat(Color(0.35, 0.05, 0.25)))
		_box(Vector3(xw + side * 0.01, 4.7, 2.0), Vector3(0.01, 1.2, 2.5), _mat(Color(0.08, 0.12, 0.4)))
		_box(Vector3(xw + side * 0.01, 5.5, 1.0), Vector3(0.01, 0.8, 1.5), _mat(Color(0.4, 0.08, 0.3)))
		var planet := MeshInstance3D.new()
		var pm := SphereMesh.new()
		pm.radius = 0.35
		pm.height = 0.7
		pm.radial_segments = 8
		pm.rings = 4
		planet.mesh = pm
		planet.position = Vector3(xw + side * 0.03, 5.2, -0.5)
		planet.set_surface_override_material(0, _mat(Color(0.02, 0.03, 0.05)))
		add_child(planet)
		_box(Vector3(xw, 6.28, 0), Vector3(0.04, 0.04, 8.1), m_cyan)
		_box(Vector3(xw, 3.72, 0), Vector3(0.04, 0.04, 8.1), m_cyan)
		_box(Vector3(xw, 5.0, -4.05), Vector3(0.04, 2.6, 0.04), m_cyan)
		_box(Vector3(xw, 5.0, 4.05), Vector3(0.04, 2.6, 0.04), m_cyan)


func _build_kiosks() -> void:
	var ik_script = load("res://scripts/interactive_kiosk.gd")

	dev_kiosk = Node3D.new()
	dev_kiosk.name = "DevKiosk"
	dev_kiosk.set_script(ik_script)
	dev_kiosk.position = Vector3(0, 0, -8)
	add_child(dev_kiosk)
	dev_kiosk.setup("ADMIN TERMINAL", VIOLET, 1.6, 1.4)
	dev_kiosk.add_button("TELEPORT HUB", "tp_hub", 0, 0, 2, 0.65, 0.09)
	dev_kiosk.add_button("TELEPORT ARENA", "tp_arena", 0, 1, 2, 0.65, 0.09)
	dev_kiosk.add_button("NOCLIP FLY", "noclip", 1, 0, 2, 0.65, 0.09)
	dev_kiosk.add_button("SPEED BOOST", "speed_boost", 1, 1, 2, 0.65, 0.09)
	dev_kiosk.add_button("SPAWN BOT", "spawn_bot", 2, 0, 2, 0.65, 0.09)
	dev_kiosk.add_button("SPAWN BALL", "spawn_ball", 2, 1, 2, 0.65, 0.09)
	dev_kiosk.add_button("TOGGLE FPS", "toggle_fps", 3, 0, 2, 0.65, 0.09)
	dev_kiosk.add_button("GOAL EXPLOSION", "goal_fx", 3, 1, 2, 0.65, 0.09)
	dev_kiosk.add_button("ALL COSMETICS", "all_cosmetics", 4, 0, 2, 0.65, 0.09)
	dev_kiosk.add_button("RESET MATCH", "reset_match", 4, 1, 2, 0.65, 0.09)
	dev_kiosk.add_button("72 HZ MODE", "fps_72", 5, 0, 2, 0.65, 0.09)
	dev_kiosk.add_button("90 HZ MODE", "fps_90", 5, 1, 2, 0.65, 0.09)
	dev_kiosk.set_status("DEV BUILD  |  ALL FEATURES UNLOCKED")
	dev_kiosk.kiosk_action.connect(_on_dev_action)

	game_kiosk = Node3D.new()
	game_kiosk.name = "GameKiosk"
	game_kiosk.set_script(ik_script)
	game_kiosk.position = Vector3(40, 0, 12)
	game_kiosk.rotation_degrees.y = 180.0
	add_child(game_kiosk)
	game_kiosk.setup("GAME MODES", ORANGE, 1.6, 1.6)
	game_kiosk.add_button("OG SCRAP RUN", "scraprun", 0, 0, 2, 0.65, 0.1)
	game_kiosk.add_button("OG COMPBUILD", "compbuild", 0, 1, 2, 0.65, 0.1)
	game_kiosk.add_button("PARKOUR", "parkour", 1, 0, 2, 0.65, 0.1)
	game_kiosk.add_button("QUESTS", "quests", 1, 1, 2, 0.65, 0.1)
	game_kiosk.add_button("CLUBHOUSE", "clubhouse", 2, 0, 2, 0.65, 0.1)
	game_kiosk.add_button("CASUAL MATCH", "casual", 2, 1, 2, 0.65, 0.1)
	game_kiosk.add_button("CUSTOM MATCH", "custom", 3, 0, 2, 0.65, 0.1)
	game_kiosk.add_button("FREE PRACTICE", "practice", 3, 1, 2, 0.65, 0.1)
	game_kiosk.set_status("SELECT A MODE  |  ALL MODES UNLOCKED")
	game_kiosk.kiosk_action.connect(_on_game_action)

	cosm_kiosk = Node3D.new()
	cosm_kiosk.name = "CosmeticKiosk"
	cosm_kiosk.set_script(ik_script)
	cosm_kiosk.position = Vector3(-40, 0, 12)
	cosm_kiosk.rotation_degrees.y = 180.0
	add_child(cosm_kiosk)
	cosm_kiosk.setup("COSMETIC CHANGER", GREEN, 1.8, 1.6)
	cosm_kiosk.add_button("COLOR", "tab_color", 0, 0, 3, 0.48, 0.1)
	cosm_kiosk.add_button("PATTERN", "tab_pattern", 0, 1, 3, 0.48, 0.1)
	cosm_kiosk.add_button("OPTICS", "tab_optics", 0, 2, 3, 0.48, 0.1)
	cosm_kiosk.add_button("FROST SKIN", "skin_frost", 1, 0, 2, 0.72, 0.1)
	cosm_kiosk.add_button("AMETHYST SKIN", "skin_amethyst", 1, 1, 2, 0.72, 0.1)
	cosm_kiosk.add_button("SOLAR SKIN", "skin_solar", 2, 0, 2, 0.72, 0.1)
	cosm_kiosk.add_button("MIDNIGHT SKIN", "skin_midnight", 2, 1, 2, 0.72, 0.1)
	cosm_kiosk.add_button("DRAGON TRAIL", "trail_dragon", 3, 0, 2, 0.72, 0.1)
	cosm_kiosk.add_button("GALAXY TRAIL", "trail_galaxy", 3, 1, 2, 0.72, 0.1)
	cosm_kiosk.add_button("EQUIP SELECTED", "equip", 4, 0, 1, 1.5, 0.12)
	cosm_kiosk.set_status("ALL ITEMS FREE  |  DEV BUILD")
	cosm_kiosk.kiosk_action.connect(_on_cosm_action)

	var arena_kiosk := Node3D.new()
	arena_kiosk.name = "ArenaKiosk"
	arena_kiosk.set_script(ik_script)
	arena_kiosk.position = Vector3(0, 0, 34)
	arena_kiosk.rotation_degrees.y = 180.0
	add_child(arena_kiosk)
	arena_kiosk.setup("SELECT ARENA", ORANGE, 1.4, 1.2)
	arena_kiosk.add_button("APEX ARENA", "arena_apex", 0, 0, 2, 0.55, 0.1)
	arena_kiosk.add_button("ECHO ZONE", "arena_echo", 0, 1, 2, 0.55, 0.1)
	arena_kiosk.add_button("DRIFT COURT", "arena_drift", 1, 0, 2, 0.55, 0.1)
	arena_kiosk.add_button("RANDOM", "arena_random", 1, 1, 2, 0.55, 0.1)
	arena_kiosk.set_status("FLY TO AN ARENA")
	arena_kiosk.kiosk_action.connect(_on_arena_action)


func _on_dev_action(action: String, _p: Dictionary) -> void:
	facility_action.emit(action)


func _on_game_action(action: String, _p: Dictionary) -> void:
	facility_action.emit(action)


func _on_cosm_action(action: String, _p: Dictionary) -> void:
	facility_action.emit(action)


func _on_arena_action(action: String, _p: Dictionary) -> void:
	facility_action.emit(action)
