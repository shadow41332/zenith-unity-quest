extends Node3D

## Orion Drift style loader: dark entry room with galaxy window, corridor to station.
## Player spawns looking at massive space window, loading info on screens.
## Made by @g.u.tt

@onready var title_label: Label3D = $TitleLabel
@onready var subtitle_label: Label3D = $SubtitleLabel
@onready var progress_bar: MeshInstance3D = $ProgressBar
@onready var progress_bg: MeshInstance3D = $ProgressBG
@onready var status_label: Label3D = $StatusLabel

var anim_time: float = 0.0
var target_progress: float = 0.0
var room_built: bool = false

const HULL := Color(0.12, 0.13, 0.17)
const PANEL := Color(0.16, 0.18, 0.22)
const EDGE := Color(0.35, 0.37, 0.4)
const CYAN := Color(0.212, 0.859, 0.98)
const ORANGE := Color(0.95, 0.55, 0.08)
const DARK := Color(0.04, 0.05, 0.07)
const NEBULA_PURPLE := Color(0.35, 0.05, 0.25)
const NEBULA_PINK := Color(0.5, 0.08, 0.35)
const NEBULA_BLUE := Color(0.08, 0.12, 0.4)
const NEBULA_DEEP := Color(0.15, 0.03, 0.2)


func _ready() -> void:
	if title_label:
		title_label.text = "ZENITH"
		title_label.position = Vector3(0, 2.8, -3.9)
		title_label.font_size = 72
		title_label.modulate = Color(0.95, 0.97, 1.0)
	if subtitle_label:
		subtitle_label.text = "COMPETITIVE VR ARENA"
		subtitle_label.position = Vector3(0, 2.4, -3.9)
		subtitle_label.font_size = 24
		subtitle_label.modulate = CYAN
	if status_label:
		status_label.text = "INITIALIZING..."
		status_label.position = Vector3(0, 1.6, -3.9)
		status_label.font_size = 16
		status_label.modulate = ORANGE
	if progress_bg:
		progress_bg.position = Vector3(0, 1.3, -3.9)
	if progress_bar:
		progress_bar.position = Vector3(-0.3, 1.3, -3.88)

	_build_entry_room()


func _mat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.6
	m.metallic = 0.35
	m.metallic_specular = 0.5
	return m


func _box(pos: Vector3, sz: Vector3, mat: StandardMaterial3D) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.position = pos
	mi.set_surface_override_material(0, mat)
	add_child(mi)


func _build_entry_room() -> void:
	if room_built:
		return
	room_built = true

	var hull := _mat(HULL)
	var panel := _mat(PANEL)
	var edge := _mat(EDGE)
	var cyan := _mat(CYAN)
	var orange := _mat(ORANGE)
	var dark := _mat(DARK)

	# Entry room: 8x5x10 dark metallic box
	# Floor
	_box(Vector3(0, -0.1, 0), Vector3(8, 0.2, 10), hull)
	# Ceiling
	_box(Vector3(0, 5.1, 0), Vector3(8, 0.2, 10), dark)
	# Left wall
	_box(Vector3(-4.1, 2.5, 0), Vector3(0.2, 5, 10), hull)
	# Right wall
	_box(Vector3(4.1, 2.5, 0), Vector3(0.2, 5, 10), hull)
	# Back wall (behind player)
	_box(Vector3(0, 2.5, 5.1), Vector3(8, 5, 0.2), hull)
	# Front wall (with window cutout area, screen wall)
	_box(Vector3(0, 4.3, -4.1), Vector3(8, 1.4, 0.2), hull)
	_box(Vector3(0, 0.3, -4.1), Vector3(8, 0.6, 0.2), hull)
	_box(Vector3(-3.5, 2.5, -4.1), Vector3(1, 3.4, 0.2), hull)
	_box(Vector3(3.5, 2.5, -4.1), Vector3(1, 3.4, 0.2), hull)

	# === GALAXY WINDOW (the main visual) ===
	# Large window showing nebula/space (layered colored panels)
	_box(Vector3(0, 2.2, -4.0), Vector3(6.0, 3.0, 0.02), _mat(NEBULA_DEEP))
	_box(Vector3(-0.8, 2.6, -3.98), Vector3(2.5, 1.8, 0.01), _mat(NEBULA_PURPLE))
	_box(Vector3(1.0, 1.8, -3.98), Vector3(2.0, 1.4, 0.01), _mat(NEBULA_PINK))
	_box(Vector3(-1.5, 1.6, -3.98), Vector3(1.8, 1.0, 0.01), _mat(NEBULA_BLUE))
	_box(Vector3(0.5, 3.0, -3.98), Vector3(1.5, 0.8, 0.01), _mat(NEBULA_PINK))
	# Planet (dark sphere in the nebula)
	var planet := MeshInstance3D.new()
	var pm := SphereMesh.new()
	pm.radius = 0.4
	pm.height = 0.8
	pm.radial_segments = 8
	pm.rings = 4
	planet.mesh = pm
	planet.position = Vector3(-0.3, 2.3, -3.95)
	planet.set_surface_override_material(0, _mat(Color(0.02, 0.03, 0.05)))
	add_child(planet)
	# Planet atmosphere edge
	var atmo := MeshInstance3D.new()
	var am := SphereMesh.new()
	am.radius = 0.42
	am.height = 0.84
	am.radial_segments = 8
	am.rings = 4
	atmo.mesh = am
	atmo.position = Vector3(-0.3, 2.3, -3.96)
	atmo.set_surface_override_material(0, _mat(Color(0.1, 0.2, 0.5)))
	add_child(atmo)

	# Cyan edge glow around galaxy window
	_box(Vector3(0, 3.72, -3.96), Vector3(6.1, 0.06, 0.03), cyan)
	_box(Vector3(0, 0.68, -3.96), Vector3(6.1, 0.06, 0.03), cyan)
	_box(Vector3(-3.02, 2.2, -3.96), Vector3(0.06, 3.1, 0.03), cyan)
	_box(Vector3(3.02, 2.2, -3.96), Vector3(0.06, 3.1, 0.03), cyan)

	# === WALL PANELS (layered insets for depth) ===
	for side in [-1.0, 1.0]:
		var xw: float = side * 3.98
		# Recessed panel sections
		for pz in [-2.0, 2.0]:
			_box(Vector3(xw, 2.5, pz), Vector3(0.04, 2.0, 2.5), panel)
			# Panel edge strips
			_box(Vector3(xw + side * 0.01, 3.52, pz), Vector3(0.02, 0.04, 2.6), edge)
			_box(Vector3(xw + side * 0.01, 1.48, pz), Vector3(0.02, 0.04, 2.6), edge)
		# Cyan accent line at mid-height
		_box(Vector3(xw + side * 0.02, 1.0, 0), Vector3(0.02, 0.03, 10), cyan)

	# === FLOOR DETAILS ===
	# Chevron arrows pointing toward galaxy window (Orion Drift style)
	for i in range(3):
		var zp: float = 3.0 - float(i) * 2.0
		# Left side of chevron
		var cl := MeshInstance3D.new()
		var clm := BoxMesh.new()
		clm.size = Vector3(1.0, 0.01, 0.08)
		cl.mesh = clm
		cl.position = Vector3(-0.4, 0.01, zp)
		cl.rotation_degrees.y = 30.0
		cl.set_surface_override_material(0, _mat(Color(0.7, 0.72, 0.75)))
		add_child(cl)
		# Right side of chevron
		var cr := MeshInstance3D.new()
		var crm := BoxMesh.new()
		crm.size = Vector3(1.0, 0.01, 0.08)
		cr.mesh = crm
		cr.position = Vector3(0.4, 0.01, zp)
		cr.rotation_degrees.y = -30.0
		cr.set_surface_override_material(0, _mat(Color(0.7, 0.72, 0.75)))
		add_child(cr)

	# Floor seam lines
	for z in range(-4, 5, 2):
		_box(Vector3(0, 0.005, float(z)), Vector3(8, 0.003, 0.02), _mat(Color(0.08, 0.09, 0.12)))

	# === INFO PANELS ON WALLS ===
	# Left wall: Code of Conduct panel
	_box(Vector3(-3.95, 2.8, -1.5), Vector3(0.03, 1.2, 1.8), _mat(Color(0.08, 0.09, 0.13)))
	_box(Vector3(-3.93, 3.42, -1.5), Vector3(0.02, 0.04, 1.9), orange)
	var coc := Label3D.new()
	coc.text = "DRIFTER CODE"
	coc.font_size = 18
	coc.pixel_size = 0.001
	coc.position = Vector3(-3.9, 3.3, -1.5)
	coc.rotation_degrees.y = 90.0
	coc.modulate = ORANGE
	coc.outline_size = 0
	add_child(coc)

	var rules := Label3D.new()
	rules.text = "NO TOXICITY\nPLAY FAIR\nHAVE FUN\nREPORT BUGS"
	rules.font_size = 12
	rules.pixel_size = 0.001
	rules.position = Vector3(-3.9, 2.8, -1.5)
	rules.rotation_degrees.y = 90.0
	rules.modulate = Color(0.6, 0.65, 0.7)
	rules.outline_size = 0
	add_child(rules)

	# Right wall: Station Protocols panel
	_box(Vector3(3.95, 2.8, -1.5), Vector3(0.03, 1.2, 1.8), _mat(Color(0.08, 0.09, 0.13)))
	_box(Vector3(3.93, 3.42, -1.5), Vector3(0.02, 0.04, 1.9), orange)
	var proto := Label3D.new()
	proto.text = "STATION PROTOCOLS"
	proto.font_size = 16
	proto.pixel_size = 0.001
	proto.position = Vector3(3.9, 3.3, -1.5)
	proto.rotation_degrees.y = -90.0
	proto.modulate = ORANGE
	proto.outline_size = 0
	add_child(proto)

	var proto_text := Label3D.new()
	proto_text.text = "GRIP TO GRAB\nBOOST WITH TRIGGER\nBRAKE WITH A/X\nFLOAT IN ZERO-G"
	proto_text.font_size = 11
	proto_text.pixel_size = 0.001
	proto_text.position = Vector3(3.9, 2.8, -1.5)
	proto_text.rotation_degrees.y = -90.0
	proto_text.modulate = Color(0.6, 0.65, 0.7)
	proto_text.outline_size = 0
	add_child(proto_text)

	# === CEILING DETAILS ===
	# Structural beam across ceiling
	_box(Vector3(0, 4.9, 0), Vector3(8, 0.1, 0.15), edge)
	_box(Vector3(0, 4.9, -3), Vector3(8, 0.1, 0.15), edge)
	_box(Vector3(0, 4.9, 3), Vector3(8, 0.1, 0.15), edge)
	# Ceiling light strip (cyan accent)
	_box(Vector3(0, 4.85, 0), Vector3(6, 0.02, 0.04), cyan)

	# === BACK WALL DETAILS ===
	# Orange EXIT sign
	_box(Vector3(-2.5, 3.5, 4.95), Vector3(1.0, 0.5, 0.03), _mat(Color(0.9, 0.5, 0.05)))
	var exit_label := Label3D.new()
	exit_label.text = "EXIT"
	exit_label.font_size = 32
	exit_label.pixel_size = 0.001
	exit_label.position = Vector3(-2.5, 3.5, 4.9)
	exit_label.rotation_degrees.y = 180.0
	exit_label.modulate = Color(0.95, 0.97, 1.0)
	exit_label.outline_size = 0
	add_child(exit_label)

	# Credit
	var credit := Label3D.new()
	credit.text = "made by @g.u.tt"
	credit.font_size = 12
	credit.pixel_size = 0.001
	credit.position = Vector3(0, 0.15, 4.9)
	credit.rotation_degrees.y = 180.0
	credit.modulate = Color(0.3, 0.32, 0.35)
	credit.outline_size = 0
	add_child(credit)


func _process(delta: float) -> void:
	anim_time += delta

	# Subtle title float
	if title_label:
		title_label.position.y = 2.8 + sin(anim_time * 0.5) * 0.01

	# Cyan subtitle pulse (color brightness, no alpha)
	if subtitle_label:
		var pulse: float = 0.7 + 0.3 * sin(anim_time * 1.0)
		subtitle_label.modulate = Color(CYAN.r * pulse, CYAN.g * pulse, CYAN.b * pulse)

	# Progress bar animation
	if progress_bar:
		progress_bar.scale.x = lerpf(progress_bar.scale.x, target_progress, delta * 4.0)


func set_progress(value: float, status_text: String = "") -> void:
	target_progress = clampf(value, 0.0, 1.0)
	if status_label and status_text != "":
		status_label.text = status_text
