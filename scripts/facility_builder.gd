extends Node3D

## Facility station: Orion Drifts style multi-area hub.
## Spawn from pod -> central hub -> left (training/shop) | right (tutorial/kiosk) | ahead (arenas)
## Made by @g.u.tt

signal facility_action(action: String)

const HULL := Color(0.65, 0.66, 0.7)
const WALL := Color(0.72, 0.73, 0.76)
const FLOOR := Color(0.78, 0.79, 0.82)
const DARK := Color(0.3, 0.32, 0.36)
const CYAN := Color(0.212, 0.859, 0.98)
const VIOLET := Color(0.788, 0.471, 1.0)
const ORANGE := Color(0.95, 0.55, 0.08)
const BLUE := Color(0.15, 0.35, 0.75)
const GREEN := Color(0.15, 0.7, 0.3)
const PINK := Color(0.85, 0.2, 0.5)


func _ready() -> void:
	build()


func _mat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return m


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


func _kiosk_screen(pos: Vector3, sz: Vector2, accent: Color, title: String, items: Array, rot_y: float = 0.0) -> void:
	# Stand
	var stand_h: float = pos.y - sz.y * 0.5
	_box(pos + Vector3(0, -sz.y * 0.5 - stand_h * 0.5, 0), Vector3(0.1, stand_h, 0.1), _mat(DARK))
	# Screen bg
	_box(pos, Vector3(sz.x, sz.y, 0.04), _mat(Color(0.06, 0.07, 0.1)))
	# Frame
	_box(pos + Vector3(0, sz.y * 0.5 + 0.02, 0.01), Vector3(sz.x + 0.1, 0.03, 0.02), _mat(accent))
	_box(pos + Vector3(0, -sz.y * 0.5 - 0.02, 0.01), Vector3(sz.x + 0.1, 0.03, 0.02), _mat(accent))
	# Title
	_label(title, pos + Vector3(0, sz.y * 0.5 - 0.1, 0.03), 20, accent, rot_y)
	# Items
	for i in range(items.size()):
		_label("> " + items[i], pos + Vector3(-sz.x * 0.35, sz.y * 0.5 - 0.25 - float(i) * 0.15, 0.03), 13, Color(0.75, 0.78, 0.82), rot_y)


func build() -> void:
	_hub()
	_spawn_pod()
	_left_wing()
	_right_wing()
	_arena_entrance()


func _hub() -> void:
	var fl := _mat(FLOOR)
	var wl := _mat(WALL)
	var dk := _mat(DARK)
	var ca := _mat(CYAN)
	var or_m := _mat(ORANGE)

	# Central hub floor (large open area)
	_box(Vector3(0, -0.1, 0), Vector3(30, 0.2, 30), fl, true)
	# Floor seams
	for i in range(-14, 15, 4):
		_box(Vector3(0, 0.005, float(i)), Vector3(30, 0.003, 0.02), _mat(Color(0.6, 0.62, 0.65)))
		_box(Vector3(float(i), 0.005, 0), Vector3(0.02, 0.003, 30), _mat(Color(0.6, 0.62, 0.65)))
	# Cyan center lines
	_box(Vector3(0, 0.01, 0), Vector3(0.04, 0.005, 30), ca)
	_box(Vector3(0, 0.01, 0), Vector3(30, 0.005, 0.04), ca)

	# Hub ceiling
	_box(Vector3(0, 6.1, 0), Vector3(30, 0.2, 30), _mat(Color(0.6, 0.62, 0.66)))
	# Ceiling beams
	for z in [-10.0, 0.0, 10.0]:
		_box(Vector3(0, 5.9, z), Vector3(30, 0.15, 0.2), dk)
	for x in [-10.0, 0.0, 10.0]:
		_box(Vector3(x, 5.9, 0), Vector3(0.2, 0.15, 30), dk)
	# Orange junction markers
	for x in [-10.0, 0.0, 10.0]:
		for z in [-10.0, 0.0, 10.0]:
			_box(Vector3(x, 5.8, z), Vector3(0.4, 0.06, 0.4), or_m)

	# Hub outer walls (back and sides, with openings for wings)
	# Back wall (behind spawn pod)
	_box(Vector3(0, 3, -15.1), Vector3(30, 6, 0.2), wl, true)
	_box(Vector3(0, 0.5, -15.0), Vector3(30, 0.03, 0.03), ca)
	# Back wall panels
	for px in [-10.0, -5.0, 5.0, 10.0]:
		_box(Vector3(px, 3.5, -14.95), Vector3(3.0, 2.0, 0.04), _mat(Color(0.6, 0.62, 0.66)))

	# Front wall (arena entrance area, with large opening)
	_box(Vector3(-12, 3, 15.1), Vector3(6, 6, 0.2), wl, true)
	_box(Vector3(12, 3, 15.1), Vector3(6, 6, 0.2), wl, true)
	_box(Vector3(0, 5.5, 15.1), Vector3(18, 1, 0.2), wl, true)
	# Arena entrance frame
	_box(Vector3(-9, 3, 15.0), Vector3(0.08, 6, 0.06), or_m)
	_box(Vector3(9, 3, 15.0), Vector3(0.08, 6, 0.06), or_m)
	_box(Vector3(0, 5.95, 15.0), Vector3(18, 0.06, 0.06), or_m)

	# Left wall (training wing opening)
	_box(Vector3(-15.1, 3, -10), Vector3(0.2, 6, 10), wl, true)
	_box(Vector3(-15.1, 3, 10), Vector3(0.2, 6, 10), wl, true)
	_box(Vector3(-15.1, 5.5, 0), Vector3(0.2, 1, 10), wl, true)
	_box(Vector3(-15.0, 3, -5), Vector3(0.06, 6, 0.08), or_m)
	_box(Vector3(-15.0, 3, 5), Vector3(0.06, 6, 0.08), or_m)

	# Right wall (tutorial wing opening)
	_box(Vector3(15.1, 3, -10), Vector3(0.2, 6, 10), wl, true)
	_box(Vector3(15.1, 3, 10), Vector3(0.2, 6, 10), wl, true)
	_box(Vector3(15.1, 5.5, 0), Vector3(0.2, 1, 10), wl, true)
	_box(Vector3(15.0, 3, -5), Vector3(0.06, 6, 0.08), ca)
	_box(Vector3(15.0, 3, 5), Vector3(0.06, 6, 0.08), ca)

	# Hub pillars (structural, at key points)
	for sx in [-10.0, 10.0]:
		for sz in [-10.0, 10.0]:
			_box(Vector3(sx, 3, sz), Vector3(0.4, 6, 0.4), dk, true)
			_box(Vector3(sx, 3, sz + 0.22), Vector3(0.32, 6, 0.03), _mat(Color(0.22, 0.24, 0.28)))
			_box(Vector3(sx, 3, sz - 0.22), Vector3(0.32, 6, 0.03), _mat(Color(0.22, 0.24, 0.28)))
			_box(Vector3(sx, 0.03, sz), Vector3(0.5, 0.06, 0.5), _mat(Color(0.2, 0.22, 0.26)))

	# Direction signs
	_label("< TRAINING", Vector3(-5, 3.5, 0), 32, CYAN)
	_label("TUTORIAL >", Vector3(5, 3.5, 0), 32, VIOLET)
	_label("ARENAS", Vector3(0, 4.0, 12), 40, ORANGE)
	_label("made by @g.u.tt", Vector3(0, 0.3, -14.8), 14, Color(0.4, 0.42, 0.45))


func _spawn_pod() -> void:
	# Spawn pod (player appears here, back wall area)
	var dk := _mat(DARK)
	var ca := _mat(CYAN)

	# Pod shell (semi-enclosed bay)
	_box(Vector3(0, 1.5, -13), Vector3(2.5, 3, 0.15), dk)
	_box(Vector3(-1.3, 1.5, -12), Vector3(0.15, 3, 2), dk)
	_box(Vector3(1.3, 1.5, -12), Vector3(0.15, 3, 2), dk)
	_box(Vector3(0, 3.05, -12), Vector3(2.5, 0.1, 2), dk)
	# Pod floor plate
	_box(Vector3(0, 0.02, -12), Vector3(2.4, 0.04, 2), _mat(Color(0.18, 0.2, 0.24)))
	# Cyan accent lines on pod
	_box(Vector3(0, 0.03, -12.95), Vector3(2.3, 0.03, 0.02), ca)
	_box(Vector3(-1.22, 1.5, -12), Vector3(0.02, 2.8, 1.8), ca)
	_box(Vector3(1.22, 1.5, -12), Vector3(0.02, 2.8, 1.8), ca)
	# Pod label
	_label("SPAWN POD A-1", Vector3(0, 2.8, -12.9), 16, CYAN)


func _left_wing() -> void:
	# Left wing: TRAINING + SHOP (Sparks Supplies)
	var fl := _mat(FLOOR)
	var wl := _mat(WALL)
	var dk := _mat(DARK)
	var ca := _mat(CYAN)
	var gn := _mat(GREEN)

	# Wing floor and walls
	_box(Vector3(-25, -0.1, 0), Vector3(20, 0.2, 14), fl, true)
	_box(Vector3(-35.1, 3, 0), Vector3(0.2, 6, 14), wl, true)
	_box(Vector3(-25, 3, -7.1), Vector3(20, 6, 0.2), wl, true)
	_box(Vector3(-25, 3, 7.1), Vector3(20, 6, 0.2), wl, true)
	_box(Vector3(-25, 6.1, 0), Vector3(20, 0.2, 14), _mat(Color(0.6, 0.62, 0.66)))

	# TRAINING area (left side of wing)
	_label("TRAINING", Vector3(-22, 4.5, -6.9), 36, CYAN)
	_box(Vector3(-22, 3, -6.9), Vector3(8, 2.5, 0.04), _mat(Color(0.06, 0.07, 0.1)))
	_box(Vector3(-22, 4.28, -6.88), Vector3(8.1, 0.04, 0.03), ca)
	_box(Vector3(-22, 1.72, -6.88), Vector3(8.1, 0.04, 0.03), ca)
	# Training options
	_label("> SOLO PRACTICE", Vector3(-25, 3.8, -6.8), 16, Color(0.8, 0.82, 0.85))
	_label("> TARGET RANGE", Vector3(-25, 3.5, -6.8), 16, Color(0.8, 0.82, 0.85))
	_label("> MOVEMENT DRILL", Vector3(-25, 3.2, -6.8), 16, Color(0.8, 0.82, 0.85))
	_label("> FREE ROAM", Vector3(-25, 2.9, -6.8), 16, Color(0.8, 0.82, 0.85))

	# SHOP: Sparks Supplies (right side of wing)
	_label("SPARKS SUPPLIES", Vector3(-28, 4.5, 6.9), 28, GREEN, 180.0)
	_box(Vector3(-28, 3, 6.9), Vector3(10, 2.5, 0.04), _mat(Color(0.06, 0.07, 0.1)))
	_box(Vector3(-28, 4.28, 6.88), Vector3(10.1, 0.04, 0.03), gn)
	_box(Vector3(-28, 1.72, 6.88), Vector3(10.1, 0.04, 0.03), gn)
	# Shop items
	_label("> SKINS", Vector3(-31.5, 3.8, 6.8), 16, Color(0.8, 0.82, 0.85), 180.0)
	_label("> COLORS", Vector3(-31.5, 3.5, 6.8), 16, Color(0.8, 0.82, 0.85), 180.0)
	_label("> EFFECTS", Vector3(-31.5, 3.2, 6.8), 16, Color(0.8, 0.82, 0.85), 180.0)
	_label("> EMOTES", Vector3(-31.5, 2.9, 6.8), 16, Color(0.8, 0.82, 0.85), 180.0)
	# Cosmetic changer station
	_box(Vector3(-30, 0.5, 4), Vector3(1.5, 1.0, 1.5), dk)
	_box(Vector3(-30, 1.02, 4), Vector3(1.6, 0.04, 1.6), gn)
	_label("COSMETIC\nCHANGER", Vector3(-30, 1.3, 3.2), 14, GREEN)
	# Shop display cases
	for i in range(3):
		var xp: float = -24.0 - float(i) * 3.0
		_box(Vector3(xp, 1.0, 5.5), Vector3(1.2, 2.0, 0.6), _mat(Color(0.08, 0.09, 0.12)))
		_box(Vector3(xp, 2.02, 5.5), Vector3(1.3, 0.03, 0.7), gn)

	# Wing wall accent lines
	_box(Vector3(-25, 0.5, -6.98), Vector3(20, 0.03, 0.02), ca)
	_box(Vector3(-25, 0.5, 6.98), Vector3(20, 0.03, 0.02), gn)
	_box(Vector3(-35.0, 0.5, 0), Vector3(0.02, 0.03, 14), ca)


func _right_wing() -> void:
	# Right wing: TUTORIAL + GAME MODE KIOSK
	var fl := _mat(FLOOR)
	var wl := _mat(WALL)
	var dk := _mat(DARK)
	var vi := _mat(VIOLET)
	var or_m := _mat(ORANGE)

	# Wing floor and walls
	_box(Vector3(25, -0.1, 0), Vector3(20, 0.2, 14), fl, true)
	_box(Vector3(35.1, 3, 0), Vector3(0.2, 6, 14), wl, true)
	_box(Vector3(25, 3, -7.1), Vector3(20, 6, 0.2), wl, true)
	_box(Vector3(25, 3, 7.1), Vector3(20, 6, 0.2), wl, true)
	_box(Vector3(25, 6.1, 0), Vector3(20, 0.2, 14), _mat(Color(0.6, 0.62, 0.66)))

	# TUTORIAL area (right side, near hub)
	_label("TUTORIAL", Vector3(22, 4.5, -6.9), 36, VIOLET)
	_box(Vector3(22, 3, -6.9), Vector3(8, 2.5, 0.04), _mat(Color(0.06, 0.07, 0.1)))
	_box(Vector3(22, 4.28, -6.88), Vector3(8.1, 0.04, 0.03), vi)
	_box(Vector3(22, 1.72, -6.88), Vector3(8.1, 0.04, 0.03), vi)
	_label("> BASICS", Vector3(19, 3.8, -6.8), 16, Color(0.8, 0.82, 0.85))
	_label("> MOVEMENT 101", Vector3(19, 3.5, -6.8), 16, Color(0.8, 0.82, 0.85))
	_label("> COMBAT INTRO", Vector3(19, 3.2, -6.8), 16, Color(0.8, 0.82, 0.85))
	_label("> ADVANCED TECH", Vector3(19, 2.9, -6.8), 16, Color(0.8, 0.82, 0.85))

	# GAME MODE KIOSK (the main kiosk with all game modes)
	_label("GAME MODES", Vector3(28, 4.5, 6.9), 32, ORANGE, 180.0)
	_box(Vector3(28, 3, 6.9), Vector3(10, 3.0, 0.04), _mat(Color(0.06, 0.07, 0.1)))
	_box(Vector3(28, 4.52, 6.88), Vector3(10.1, 0.04, 0.03), or_m)
	_box(Vector3(28, 1.48, 6.88), Vector3(10.1, 0.04, 0.03), or_m)
	_box(Vector3(22.9, 3, 6.88), Vector3(0.04, 3.1, 0.03), or_m)
	_box(Vector3(33.1, 3, 6.88), Vector3(0.04, 3.1, 0.03), or_m)

	# Game mode entries
	var modes := ["OG SCRAPRUN", "OG COMPBUILD", "PARKOUR", "QUESTS", "CLUBHOUSE"]
	var mode_colors := [CYAN, VIOLET, ORANGE, GREEN, PINK]
	for i in range(modes.size()):
		var yp: float = 4.2 - float(i) * 0.45
		_label(modes[i], Vector3(25, yp, 6.8), 20, mode_colors[i], 180.0)
		# Accent dot
		_box(Vector3(32, yp, 6.85), Vector3(0.15, 0.15, 0.02), _mat(mode_colors[i]))

	# Clubhouse description
	_label("SPORTS MODE", Vector3(29, 1.65, 6.8), 11, Color(0.5, 0.52, 0.55), 180.0)

	# Wing accents
	_box(Vector3(25, 0.5, -6.98), Vector3(20, 0.03, 0.02), vi)
	_box(Vector3(25, 0.5, 6.98), Vector3(20, 0.03, 0.02), or_m)
	_box(Vector3(35.0, 0.5, 0), Vector3(0.02, 0.03, 14), vi)


func _arena_entrance() -> void:
	# Straight ahead: ARENAS entrance
	var dk := _mat(DARK)
	var or_m := _mat(ORANGE)

	# "ARENAS" sign above entrance
	_box(Vector3(0, 5.2, 14.9), Vector3(8, 0.8, 0.04), _mat(Color(0.06, 0.07, 0.1)))
	_box(Vector3(0, 5.62, 14.88), Vector3(8.1, 0.04, 0.03), or_m)
	_box(Vector3(0, 4.78, 14.88), Vector3(8.1, 0.04, 0.03), or_m)
	_label("ARENAS", Vector3(0, 5.2, 14.82), 48, ORANGE, 180.0)
	_label("SELECT YOUR ARENA BEYOND THIS POINT", Vector3(0, 4.85, 14.82), 12, Color(0.6, 0.65, 0.7), 180.0)

	# Corridor beyond entrance
	_box(Vector3(0, -0.1, 20), Vector3(10, 0.2, 10), _mat(FLOOR), true)
	_box(Vector3(-5.1, 3, 20), Vector3(0.2, 6, 10), _mat(WALL), true)
	_box(Vector3(5.1, 3, 20), Vector3(0.2, 6, 10), _mat(WALL), true)
	_box(Vector3(0, 6.1, 20), Vector3(10, 0.2, 10), _mat(Color(0.6, 0.62, 0.66)))
	_box(Vector3(0, 3, 25.1), Vector3(10, 6, 0.2), _mat(WALL), true)

	# Arena selection kiosk at end of corridor
	_box(Vector3(0, 2.5, 24.9), Vector3(6, 3, 0.04), _mat(Color(0.06, 0.07, 0.1)))
	_box(Vector3(0, 4.02, 24.88), Vector3(6.1, 0.04, 0.03), or_m)
	_box(Vector3(0, 0.98, 24.88), Vector3(6.1, 0.04, 0.03), or_m)
	_label("SELECT ARENA", Vector3(0, 3.8, 24.82), 24, ORANGE, 180.0)
	var arenas := ["APEX ARENA", "ECHO ZONE", "DRIFT COURT", "RANDOM"]
	for i in range(arenas.size()):
		_label("> " + arenas[i], Vector3(-2.0, 3.3 - float(i) * 0.35, 24.82), 18, Color(0.8, 0.82, 0.85), 180.0)

	# Orange floor arrows leading to arenas
	for i in range(4):
		var zp: float = 16.0 + float(i) * 2.0
		_box(Vector3(-0.3, 0.01, zp), Vector3(0.6, 0.01, 0.06), or_m)
		_box(Vector3(0.3, 0.01, zp), Vector3(0.6, 0.01, 0.06), or_m)
