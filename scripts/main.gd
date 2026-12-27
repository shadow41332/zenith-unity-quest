extends Node3D

## Main scene: initializes XR, builds space station lobby, Echo/NULL POINT style.
## Made by @g.u.tt

@onready var xr_origin: XROrigin3D = $VRPlayer/XROrigin3D
@onready var loading_screen: Node3D = $LoadingScreen
@onready var menu_panel: Node3D = $MenuPanel
@onready var arena_env: Node3D = $ArenaEnvironment
@onready var admin_kiosk: Node3D = $AdminKiosk
@onready var hud_3d: Node3D = $VRPlayer/XROrigin3D/XRCamera3D/HUD3D
@onready var fps_label: Label3D = $VRPlayer/XROrigin3D/XRCamera3D/HUD3D/FPSLabel
@onready var speed_label: Label3D = $VRPlayer/XROrigin3D/XRCamera3D/HUD3D/SpeedLabel
@onready var energy_bar: MeshInstance3D = $VRPlayer/XROrigin3D/XRCamera3D/HUD3D/EnergyBar
@onready var score_label: Label3D = $VRPlayer/XROrigin3D/XRCamera3D/HUD3D/ScoreLabel

var xr_interface: XRInterface
var loading_progress: float = 0.0
var is_xr_ready: bool = false
var frame_count: int = 0
var fps_timer: float = 0.0
var current_fps: int = 0
var hud_tick: int = 0
var lobby_root: Node3D

const CYAN := Color(0.212, 0.859, 0.98)
const VIOLET := Color(0.788, 0.471, 1.0)
const ORANGE_ACC := Color(0.95, 0.55, 0.08)
const WALL_LIGHT := Color(0.72, 0.73, 0.76)
const WALL_MID := Color(0.6, 0.62, 0.65)
const FLOOR_LIGHT := Color(0.78, 0.79, 0.82)
const FLOOR_TILE := Color(0.7, 0.71, 0.74)
const CEILING_LIGHT := Color(0.65, 0.66, 0.7)
const BLUE_ACCENT := Color(0.15, 0.35, 0.75)
const HULL_DARK := Color(0.3, 0.32, 0.36)
const SPACE_PURPLE := Color(0.25, 0.05, 0.35)
const SPACE_PINK := Color(0.4, 0.08, 0.3)
const SPACE_BLUE := Color(0.05, 0.1, 0.3)

var dev_panel: Node3D
var leaderboard_root: Node3D
var facility_root: Node3D
var compbuild_root: Node3D
var scraprun_root: Node3D
var parkour_root: Node3D

var lobby_kiosk: Node3D


func _ready() -> void:
	_build_galaxy_environment()
	_build_lobby()
	_init_xr()
	_show_loading()
	if admin_kiosk:
		admin_kiosk.kiosk_action.connect(_on_kiosk_action)
	if menu_panel:
		menu_panel.menu_action.connect(_on_menu_action)


func _build_galaxy_environment() -> void:
	var we := WorldEnvironment.new()
	var env := Environment.new()
	var sky := Sky.new()
	var sky_mat := PanoramaSkyMaterial.new()
	var sky_tex = load("res://assets/od_skybox_nebreya01.png")
	if not sky_tex:
		sky_tex = load("res://assets/galaxy.jpg")
	if sky_tex:
		sky_mat.panorama = sky_tex
	sky.sky_material = sky_mat
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.82, 0.86, 0.96)
	env.ambient_light_energy = 0.7
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.glow_enabled = true
	env.glow_intensity = 0.3
	env.glow_bloom = 0.1
	we.environment = env
	add_child(we)
	var key_light := DirectionalLight3D.new()
	key_light.light_color = Color(0.85, 0.91, 1.0)
	key_light.light_energy = 1.05
	key_light.rotation_degrees = Vector3(-48, -32, 0)
	key_light.shadow_enabled = false
	add_child(key_light)
	var fill_light := DirectionalLight3D.new()
	fill_light.light_color = Color(0.84, 0.72, 0.96)
	fill_light.light_energy = 0.3
	fill_light.rotation_degrees = Vector3(-12, 120, 0)
	add_child(fill_light)


func _make_mat(color: Color) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.65
	mat.metallic = 0.3
	mat.metallic_specular = 0.5
	return mat


func _lmesh(pos: Vector3, sz: Vector3, mat: StandardMaterial3D) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.position = pos
	mi.set_surface_override_material(0, mat)
	lobby_root.add_child(mi)


func _build_lobby() -> void:
	lobby_root = Node3D.new()
	lobby_root.name = "Lobby"
	add_child(lobby_root)

	_build_floor()
	_build_walls()
	_build_ceiling()
	_build_windows()
	_build_lobby_banner()
	_build_lobby_details()
	_build_leaderboard()


func _build_floor() -> void:
	var fl := MeshInstance3D.new()
	var fm := PlaneMesh.new()
	fm.size = Vector2(20, 30)
	fl.mesh = fm
	fl.set_surface_override_material(0, _make_mat(FLOOR_LIGHT))
	lobby_root.add_child(fl)

	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(20, 0.1, 30)
	shape.shape = box
	body.position.y = -0.05
	body.add_child(shape)
	lobby_root.add_child(body)

	# Tile seam lines (dark gaps between floor panels)
	var seam := _make_mat(Color(0.5, 0.52, 0.55))
	for i in range(-8, 9, 4):
		_lmesh(Vector3(0, 0.002, float(i)), Vector3(20, 0.003, 0.03), seam)
		_lmesh(Vector3(float(i), 0.002, 0), Vector3(0.03, 0.003, 30), seam)

	# Cyan edge strips along floor borders
	var ca := _make_mat(CYAN)
	for side in [-1.0, 1.0]:
		_lmesh(Vector3(side * 9.8, 0.004, 0), Vector3(0.04, 0.005, 28), ca)


func _build_walls() -> void:
	var wm := _make_mat(WALL_LIGHT)
	var pm := _make_mat(WALL_MID)
	var blue := _make_mat(BLUE_ACCENT)
	var orange := _make_mat(ORANGE_ACC)
	var ca := _make_mat(CYAN)
	var dk := _make_mat(HULL_DARK)

	# Side walls (light grey, Orion Drifts style)
	for side in [-1.0, 1.0]:
		_lmesh(Vector3(side * 10.0, 2.5, 0), Vector3(0.15, 5.0, 28), wm)
		# Wall collision
		var wb := StaticBody3D.new()
		wb.position = Vector3(side * 10.0, 2.5, 0)
		var ws := CollisionShape3D.new()
		var wbox := BoxShape3D.new()
		wbox.size = Vector3(0.15, 5.0, 28)
		ws.shape = wbox
		wb.add_child(ws)
		lobby_root.add_child(wb)

		# Blue accent panels (like Orion's colored wall sections)
		for pz in [-7.0, 7.0]:
			_lmesh(Vector3(side * 9.9, 2.8, pz), Vector3(0.04, 2.0, 4.0), blue)
			# Panel edge strips (makes it look structural)
			_lmesh(Vector3(side * 9.88, 3.85, pz), Vector3(0.03, 0.05, 4.1), pm)
			_lmesh(Vector3(side * 9.88, 1.75, pz), Vector3(0.03, 0.05, 4.1), pm)

		# Orange trim at mid-height (like Orion's orange accent bars)
		_lmesh(Vector3(side * 9.88, 1.0, 0), Vector3(0.03, 0.06, 26), orange)
		# Cyan line at floor edge
		_lmesh(Vector3(side * 9.88, 0.04, 0), Vector3(0.03, 0.04, 26), ca)
		# Structural beam at top
		_lmesh(Vector3(side * 9.88, 4.9, 0), Vector3(0.08, 0.15, 28), dk)

	# Back wall
	_lmesh(Vector3(0, 2.5, -14), Vector3(20, 5.0, 0.15), wm)
	var bwb := StaticBody3D.new()
	bwb.position = Vector3(0, 2.5, -14)
	var bws := CollisionShape3D.new()
	var bwbox := BoxShape3D.new()
	bwbox.size = Vector3(20, 5.0, 0.15)
	bws.shape = bwbox
	bwb.add_child(bws)
	lobby_root.add_child(bwb)

	# Back wall: blue accent section with orange frame
	_lmesh(Vector3(0, 2.8, -13.88), Vector3(6.0, 2.5, 0.04), blue)
	_lmesh(Vector3(0, 4.1, -13.86), Vector3(6.2, 0.06, 0.03), orange)
	_lmesh(Vector3(0, 1.5, -13.86), Vector3(6.2, 0.06, 0.03), orange)
	_lmesh(Vector3(-3.1, 2.8, -13.86), Vector3(0.06, 2.6, 0.03), orange)
	_lmesh(Vector3(3.1, 2.8, -13.86), Vector3(0.06, 2.6, 0.03), orange)

	# Front wall with opening
	for side in [-1.0, 1.0]:
		_lmesh(Vector3(side * 7.0, 2.5, 14), Vector3(6.0, 5.0, 0.15), wm)
		var fwb := StaticBody3D.new()
		fwb.position = Vector3(side * 7.0, 2.5, 14)
		var fws := CollisionShape3D.new()
		var fwbox := BoxShape3D.new()
		fwbox.size = Vector3(6.0, 5.0, 0.15)
		fws.shape = fwbox
		fwb.add_child(fws)
		lobby_root.add_child(fwb)
		# Door frame trim (orange)
		_lmesh(Vector3(side * 4.0, 2.5, 13.92), Vector3(0.08, 5.0, 0.06), orange)

	# Additional wall detail (structural ribs, equipment boxes)
	for side in [-1.0, 1.0]:
		for pz in [-10.0, -5.0, 0.0, 5.0, 10.0]:
			_lmesh(Vector3(side * 9.86, 2.5, pz), Vector3(0.04, 4.6, 0.08), dk)
		for pz in [-10.0, -4.0, 5.0, 10.0]:
			_lmesh(Vector3(side * 9.85, 1.5, pz), Vector3(0.06, 0.4, 0.4), dk)
			_lmesh(Vector3(side * 9.84, 1.72, pz), Vector3(0.04, 0.03, 0.42), orange)
		for pz in [-2.0, 0.0, 3.0]:
			_lmesh(Vector3(side * 9.9, 3.5, pz), Vector3(0.04, 1.0, 2.0), pm)


func _build_ceiling() -> void:
	var ceil := MeshInstance3D.new()
	var cm := PlaneMesh.new()
	cm.size = Vector2(20, 28)
	ceil.mesh = cm
	ceil.position = Vector3(0, 5.0, 0)
	ceil.rotation_degrees.x = 180.0
	ceil.set_surface_override_material(0, _make_mat(CEILING_LIGHT))
	lobby_root.add_child(ceil)

	# Structural ceiling beams (Orion Drifts style cross-members)
	var beam := _make_mat(HULL_DARK)
	for z in [-8.0, 0.0, 8.0]:
		_lmesh(Vector3(0, 4.85, z), Vector3(20, 0.15, 0.2), beam)
		_lmesh(Vector3(0, 4.82, z), Vector3(20, 0.03, 0.03), _make_mat(CYAN))
	for x in [-6.0, 0.0, 6.0]:
		_lmesh(Vector3(x, 4.85, 0), Vector3(0.2, 0.15, 28), beam)

	# Orange accent at beam intersections
	var oa := _make_mat(ORANGE_ACC)
	for x in [-6.0, 0.0, 6.0]:
		for z in [-8.0, 0.0, 8.0]:
			_lmesh(Vector3(x, 4.78, z), Vector3(0.4, 0.06, 0.4), oa)


func _build_windows() -> void:
	# Galaxy/nebula space windows (Orion Drifts style: vivid purple/pink/blue)
	var frame := _make_mat(WALL_MID)

	for side in [-1.0, 1.0]:
		for wz in [-6.0, 6.0]:
			var xp: float = side * 9.82
			# Window frame (beveled look)
			_lmesh(Vector3(xp, 2.8, wz), Vector3(0.04, 2.4, 3.4), frame)
			# Galaxy backdrop (layered colors for nebula effect)
			_lmesh(Vector3(side * 9.78, 2.8, wz), Vector3(0.01, 2.0, 3.0), _make_mat(SPACE_BLUE))
			_lmesh(Vector3(side * 9.77, 3.2, wz + 0.3), Vector3(0.008, 0.8, 1.2), _make_mat(SPACE_PURPLE))
			_lmesh(Vector3(side * 9.77, 2.5, wz - 0.4), Vector3(0.008, 0.6, 0.9), _make_mat(SPACE_PINK))
			# Window edge trim (cyan)
			_lmesh(Vector3(xp, 4.0, wz), Vector3(0.03, 0.03, 3.4), _make_mat(CYAN))
			_lmesh(Vector3(xp, 1.6, wz), Vector3(0.03, 0.03, 3.4), _make_mat(CYAN))


func _build_lobby_banner() -> void:
	# Dark banner panel (station name display)
	_lmesh(Vector3(0, 4.2, -13.85), Vector3(5.0, 0.6, 0.03), _make_mat(Color(0.08, 0.1, 0.14)))
	# Orange border frame
	_lmesh(Vector3(0, 4.52, -13.84), Vector3(5.1, 0.04, 0.02), _make_mat(ORANGE_ACC))
	_lmesh(Vector3(0, 3.88, -13.84), Vector3(5.1, 0.04, 0.02), _make_mat(ORANGE_ACC))
	_lmesh(Vector3(-2.55, 4.2, -13.84), Vector3(0.04, 0.68, 0.02), _make_mat(ORANGE_ACC))
	_lmesh(Vector3(2.55, 4.2, -13.84), Vector3(0.04, 0.68, 0.02), _make_mat(ORANGE_ACC))

	var banner_text := Label3D.new()
	banner_text.text = "ZENITH STATION"
	banner_text.font_size = 56
	banner_text.pixel_size = 0.001
	banner_text.position = Vector3(0, 4.25, -13.78)
	banner_text.modulate = Color(0.95, 0.97, 1.0)
	banner_text.outline_size = 0
	lobby_root.add_child(banner_text)

	var sub := Label3D.new()
	sub.text = "COMPETITIVE VR ARENA"
	sub.font_size = 20
	sub.pixel_size = 0.001
	sub.position = Vector3(0, 4.05, -13.78)
	sub.modulate = CYAN
	sub.outline_size = 0
	lobby_root.add_child(sub)

	var credit := Label3D.new()
	credit.text = "made by @g.u.tt"
	credit.font_size = 16
	credit.pixel_size = 0.001
	credit.position = Vector3(0, 0.5, -13.78)
	credit.modulate = Color(0.35, 0.37, 0.4)
	credit.outline_size = 0
	lobby_root.add_child(credit)


func _build_lobby_details() -> void:
	var pm := _make_mat(WALL_MID)
	var ca := _make_mat(CYAN)
	var oa := _make_mat(ORANGE_ACC)
	var dk := _make_mat(HULL_DARK)

	# Structural pillars with beveled look (Orion Drifts style)
	for side in [-1.0, 1.0]:
		for pz in [-6.0, 6.0]:
			# Main pillar body
			_lmesh(Vector3(side * 8.5, 2.5, pz), Vector3(0.35, 5.0, 0.35), pm)
			# Collision
			var pb := StaticBody3D.new()
			pb.position = Vector3(side * 8.5, 2.5, pz)
			var ps := CollisionShape3D.new()
			var pbox := BoxShape3D.new()
			pbox.size = Vector3(0.35, 5.0, 0.35)
			ps.shape = pbox
			pb.add_child(ps)
			lobby_root.add_child(pb)
			# Beveled edges (layered strips that make it look 3D)
			_lmesh(Vector3(side * 8.5, 2.5, pz + 0.19), Vector3(0.28, 5.0, 0.03), dk)
			_lmesh(Vector3(side * 8.5, 2.5, pz - 0.19), Vector3(0.28, 5.0, 0.03), dk)
			# Cyan accent line running up pillar
			_lmesh(Vector3(side * 8.32, 2.5, pz), Vector3(0.02, 4.6, 0.02), ca)
			# Orange cap at top
			_lmesh(Vector3(side * 8.5, 4.95, pz), Vector3(0.4, 0.06, 0.4), oa)
			# Base pad
			_lmesh(Vector3(side * 8.5, 0.03, pz), Vector3(0.5, 0.06, 0.5), dk)

	# Central station kiosk (round console like Orion Drifts)
	var tb := MeshInstance3D.new()
	var tbm := CylinderMesh.new()
	tbm.top_radius = 0.7
	tbm.bottom_radius = 0.55
	tbm.height = 0.9
	tbm.radial_segments = 6
	tb.mesh = tbm
	tb.position = Vector3(0, 0.45, 4)
	tb.set_surface_override_material(0, pm)
	lobby_root.add_child(tb)

	# Kiosk top ring (cyan accent)
	var tr := MeshInstance3D.new()
	var trm := CylinderMesh.new()
	trm.top_radius = 0.72
	trm.bottom_radius = 0.72
	trm.height = 0.04
	trm.radial_segments = 6
	tr.mesh = trm
	tr.position = Vector3(0, 0.91, 4)
	tr.set_surface_override_material(0, ca)
	lobby_root.add_child(tr)

	# Orange crescent on top (like Orion Drifts team markers)
	_lmesh(Vector3(0, 0.94, 4), Vector3(0.5, 0.03, 0.15), oa)


func _build_leaderboard() -> void:
	# In-lobby leaderboard kiosk (shows player names in-game)
	leaderboard_root = Node3D.new()
	leaderboard_root.name = "Leaderboard"
	lobby_root.add_child(leaderboard_root)

	# Leaderboard stand
	_lb_mesh(Vector3(-6, 0.5, -10), Vector3(0.15, 1.0, 0.15), _make_mat(WALL_MID))
	_lb_mesh(Vector3(-6, 0.03, -10), Vector3(0.25, 0.06, 0.25), _make_mat(HULL_DARK))
	# Screen panel (dark background)
	_lb_mesh(Vector3(-6, 1.6, -10.08), Vector3(2.5, 1.6, 0.04), _make_mat(Color(0.06, 0.07, 0.1)))
	# Screen frame (cyan)
	_lb_mesh(Vector3(-6, 2.42, -10.06), Vector3(2.6, 0.04, 0.03), _make_mat(CYAN))
	_lb_mesh(Vector3(-6, 0.78, -10.06), Vector3(2.6, 0.04, 0.03), _make_mat(CYAN))
	_lb_mesh(Vector3(-7.3, 1.6, -10.06), Vector3(0.04, 1.68, 0.03), _make_mat(CYAN))
	_lb_mesh(Vector3(-4.7, 1.6, -10.06), Vector3(0.04, 1.68, 0.03), _make_mat(CYAN))

	# "LEADERBOARD" title
	var title := Label3D.new()
	title.text = "LEADERBOARD"
	title.font_size = 28
	title.pixel_size = 0.001
	title.position = Vector3(-6, 2.3, -10.0)
	title.modulate = CYAN
	title.outline_size = 0
	leaderboard_root.add_child(title)

	# Player name slots (simulated leaderboard entries)
	var names := ["GUT", "PHANTOM", "DRIFT_X", "NOVA", "ECHO_7", "ZERØ"]
	var scores := [2450, 2180, 1960, 1740, 1520, 1300]
	for i in range(names.size()):
		var rank_label := Label3D.new()
		rank_label.text = str(i + 1) + ". " + names[i]
		rank_label.font_size = 18
		rank_label.pixel_size = 0.001
		rank_label.position = Vector3(-6.8, 2.05 - float(i) * 0.2, -10.0)
		rank_label.modulate = Color(0.9, 0.92, 0.95) if i > 0 else ORANGE_ACC
		rank_label.outline_size = 0
		rank_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		leaderboard_root.add_child(rank_label)

		var score_label_lb := Label3D.new()
		score_label_lb.text = str(scores[i])
		score_label_lb.font_size = 16
		score_label_lb.pixel_size = 0.001
		score_label_lb.position = Vector3(-4.9, 2.05 - float(i) * 0.2, -10.0)
		score_label_lb.modulate = Color(0.6, 0.65, 0.7)
		score_label_lb.outline_size = 0
		score_label_lb.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		leaderboard_root.add_child(score_label_lb)

	# Second kiosk: Dev panel / station info (right side)
	_lb_mesh(Vector3(6, 0.5, -10), Vector3(0.15, 1.0, 0.15), _make_mat(WALL_MID))
	_lb_mesh(Vector3(6, 0.03, -10), Vector3(0.25, 0.06, 0.25), _make_mat(HULL_DARK))
	_lb_mesh(Vector3(6, 1.6, -10.08), Vector3(2.5, 1.6, 0.04), _make_mat(Color(0.06, 0.07, 0.1)))
	# Dev kiosk frame (violet)
	_lb_mesh(Vector3(6, 2.42, -10.06), Vector3(2.6, 0.04, 0.03), _make_mat(VIOLET))
	_lb_mesh(Vector3(6, 0.78, -10.06), Vector3(2.6, 0.04, 0.03), _make_mat(VIOLET))
	_lb_mesh(Vector3(4.7, 1.6, -10.06), Vector3(0.04, 1.68, 0.03), _make_mat(VIOLET))
	_lb_mesh(Vector3(7.3, 1.6, -10.06), Vector3(0.04, 1.68, 0.03), _make_mat(VIOLET))

	var dev_title := Label3D.new()
	dev_title.text = "DEV TOOLS"
	dev_title.font_size = 28
	dev_title.pixel_size = 0.001
	dev_title.position = Vector3(6, 2.3, -10.0)
	dev_title.modulate = VIOLET
	dev_title.outline_size = 0
	leaderboard_root.add_child(dev_title)

	var dev_items := ["SPAWN BOT", "TP: HUB", "TP: ARENA", "GOD MODE", "SPEED x2", "FPS TOGGLE"]
	for i in range(dev_items.size()):
		var dl := Label3D.new()
		dl.text = "> " + dev_items[i]
		dl.font_size = 16
		dl.pixel_size = 0.001
		dl.position = Vector3(5.0, 2.05 - float(i) * 0.2, -10.0)
		dl.modulate = Color(0.75, 0.78, 0.82)
		dl.outline_size = 0
		dl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		leaderboard_root.add_child(dl)


func _lb_mesh(pos: Vector3, sz: Vector3, mat: StandardMaterial3D) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.position = pos
	mi.set_surface_override_material(0, mat)
	leaderboard_root.add_child(mi)


func _init_xr() -> void:
	xr_interface = XRServer.find_interface("OpenXR")
	if xr_interface and xr_interface.is_initialized():
		is_xr_ready = true
		get_viewport().use_xr = true
	elif xr_interface:
		if xr_interface.initialize():
			is_xr_ready = true
			get_viewport().use_xr = true
		else:
			is_xr_ready = false
	else:
		is_xr_ready = false

	if is_xr_ready and xr_interface:
		# Request 90Hz refresh rate from Quest (default is 72Hz)
		xr_interface.set("display/refresh_rate", 90.0)
		Engine.max_fps = 0
		Engine.physics_ticks_per_second = 90
	else:
		Engine.max_fps = 90

	if not is_xr_ready:
		var cam := $VRPlayer/XROrigin3D/XRCamera3D as Camera3D
		if cam:
			cam.position = Vector3(0, 1.7, 0)


func _show_loading() -> void:
	GameManager.state = GameManager.GameState.LOADING
	if loading_screen:
		loading_screen.visible = true
	if menu_panel:
		menu_panel.visible = false
	if arena_env:
		arena_env.visible = false
	if admin_kiosk:
		admin_kiosk.visible = false
	var tween := create_tween()
	tween.tween_method(_update_loading, 0.0, 1.0, 2.0)
	tween.tween_callback(_loading_complete)


func _update_loading(progress: float) -> void:
	loading_progress = progress
	if loading_screen and loading_screen.has_method("set_progress"):
		loading_screen.set_progress(progress, _loading_status_text(progress))
	elif loading_screen and loading_screen.has_node("ProgressBar"):
		var bar: MeshInstance3D = loading_screen.get_node("ProgressBar")
		bar.scale.x = clampf(progress, 0.01, 1.0)
		bar.position.x = -0.3 + (0.3 * progress)


func _loading_status_text(p: float) -> String:
	if p < 0.2:
		return "INITIALIZING VR RUNTIME..."
	elif p < 0.4:
		return "LOADING ASSETS..."
	elif p < 0.6:
		return "BUILDING ARENA..."
	elif p < 0.8:
		return "CALIBRATING SYSTEMS..."
	else:
		return "READY"


func _loading_complete() -> void:
	if loading_screen:
		loading_screen.queue_free()
		loading_screen = null
	_show_menu()


func _show_menu() -> void:
	GameManager.state = GameManager.GameState.MENU
	if menu_panel:
		menu_panel.visible = false
	if arena_env:
		arena_env.visible = false
	if admin_kiosk:
		admin_kiosk.visible = false
	if hud_3d:
		hud_3d.visible = true
		GameManager.show_fps = true
	_build_lobby_kiosk()


func _process(delta: float) -> void:
	frame_count += 1
	fps_timer += delta
	if fps_timer >= 1.0:
		current_fps = frame_count
		frame_count = 0
		fps_timer = 0.0

	hud_tick += 1
	if hud_tick >= 5:
		hud_tick = 0
		_update_hud()


func _update_hud() -> void:
	if not hud_3d or not hud_3d.visible:
		return

	var player: CharacterBody3D = $VRPlayer
	if not player:
		return

	if fps_label and GameManager.show_fps:
		fps_label.text = str(current_fps) + " FPS"
		fps_label.visible = true
	elif fps_label:
		fps_label.visible = false

	if speed_label:
		var sp: float = player.get_speed() if player.has_method("get_speed") else 0.0
		speed_label.text = "%02d M/S" % int(sp)

	if energy_bar:
		var e: float = player.energy if "energy" in player else 1.0
		energy_bar.scale.x = e

	if score_label and GameManager.is_match_active:
		score_label.text = "%d - %d" % [GameManager.scores[0], GameManager.scores[1]]
		score_label.visible = true
	elif score_label:
		score_label.visible = false


func _build_lobby_kiosk() -> void:
	if lobby_kiosk:
		return
	if not lobby_root:
		return
	var ik_script = load("res://scripts/interactive_kiosk.gd")
	lobby_kiosk = Node3D.new()
	lobby_kiosk.name = "LobbyKiosk"
	lobby_kiosk.set_script(ik_script)
	lobby_kiosk.position = Vector3(0, 0, 4)
	lobby_root.add_child(lobby_kiosk)
	lobby_kiosk.setup("ZENITH STATION", CYAN, 1.6, 1.4)
	lobby_kiosk.add_button("ENTER FACILITY", "facility", 0, 0, 2, 0.65, 0.1)
	lobby_kiosk.add_button("QUICK TRAINING", "practice", 0, 1, 2, 0.65, 0.1)
	lobby_kiosk.add_button("TUTORIAL", "tutorial", 1, 0, 2, 0.65, 0.1)
	lobby_kiosk.add_button("DEV TOOLS", "dev_tools", 1, 1, 2, 0.65, 0.1)
	lobby_kiosk.add_button("COSMETICS", "cosmetics", 2, 0, 2, 0.65, 0.1)
	lobby_kiosk.add_button("SETTINGS", "settings", 2, 1, 2, 0.65, 0.1)
	lobby_kiosk.set_status("DEVELOPER BUILD  |  made by @g.u.tt")
	lobby_kiosk.kiosk_action.connect(_on_lobby_kiosk_action)


func _on_lobby_kiosk_action(action: String, _params: Dictionary) -> void:
	match action:
		"facility":
			enter_facility()
		"practice":
			enter_training()
		"tutorial":
			enter_training()
		"dev_tools":
			if admin_kiosk:
				admin_kiosk.visible = true
				admin_kiosk.position = Vector3(2, 0, 2)
		"cosmetics":
			if admin_kiosk:
				admin_kiosk.visible = true
				admin_kiosk.position = Vector3(-2, 0, 2)
		_:
			print("ZENITH: Lobby kiosk: ", action)


func _on_menu_action(action: String) -> void:
	match action:
		"play", "practice", "tutorial":
			enter_training()
		"facility":
			enter_facility()
		"cosmetics":
			if admin_kiosk:
				admin_kiosk.visible = true
		"dev_tools":
			if admin_kiosk:
				admin_kiosk.visible = true
		_:
			print("ZENITH: Menu: ", action)


func enter_training() -> void:
	GameManager.start_match(GameManager.GameMode.TRAINING, GameManager.ArenaType.APEX)
	if menu_panel:
		menu_panel.visible = false
	if arena_env:
		arena_env.visible = true
	if admin_kiosk:
		admin_kiosk.visible = true
	if lobby_root:
		lobby_root.queue_free()
		lobby_root = null
	if hud_3d:
		hud_3d.visible = true
	_build_arena_kiosks()
	$VRPlayer.respawn(Vector3(0, 2, 0))


func _build_arena_kiosks() -> void:
	if not arena_env:
		return
	var arena_kiosks := Node3D.new()
	arena_kiosks.name = "ArenaKiosks"
	arena_env.add_child(arena_kiosks)

	var dk := _make_mat(Color(0.08, 0.09, 0.12))
	var fr := _make_mat(Color(0.4, 0.42, 0.45))
	var ca := _make_mat(CYAN)
	var vi := _make_mat(VIOLET)

	# Leaderboard kiosk (near spawn)
	var lb := Node3D.new()
	lb.name = "ArenaLB"
	arena_kiosks.add_child(lb)

	# Stand and screen
	var s1 := MeshInstance3D.new()
	var s1m := BoxMesh.new()
	s1m.size = Vector3(0.12, 1.2, 0.12)
	s1.mesh = s1m
	s1.position = Vector3(-8, 0.6, -14)
	s1.set_surface_override_material(0, fr)
	lb.add_child(s1)

	var sc := MeshInstance3D.new()
	var scm := BoxMesh.new()
	scm.size = Vector3(2.0, 1.4, 0.04)
	sc.mesh = scm
	sc.position = Vector3(-8, 1.9, -14.08)
	sc.set_surface_override_material(0, dk)
	lb.add_child(sc)

	# Frame
	for fy in [2.62, 1.18]:
		var fl := MeshInstance3D.new()
		var flm := BoxMesh.new()
		flm.size = Vector3(2.1, 0.03, 0.03)
		fl.mesh = flm
		fl.position = Vector3(-8, fy, -14.06)
		fl.set_surface_override_material(0, ca)
		lb.add_child(fl)

	var lb_title := Label3D.new()
	lb_title.text = "PLAYERS IN MATCH"
	lb_title.font_size = 22
	lb_title.pixel_size = 0.001
	lb_title.position = Vector3(-8, 2.5, -14.0)
	lb_title.modulate = CYAN
	lb_title.outline_size = 0
	lb.add_child(lb_title)

	var pnames := ["GUT [HOST]", "PHANTOM", "DRIFT_X", "NOVA_7", "...", "..."]
	for i in range(pnames.size()):
		var pl := Label3D.new()
		pl.text = pnames[i]
		pl.font_size = 16
		pl.pixel_size = 0.001
		pl.position = Vector3(-8.6, 2.3 - float(i) * 0.18, -14.0)
		pl.modulate = ORANGE_ACC if i == 0 else Color(0.8, 0.82, 0.85)
		pl.outline_size = 0
		pl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		lb.add_child(pl)

	# Dev kiosk (next to leaderboard)
	var dv := Node3D.new()
	dv.name = "ArenaDevKiosk"
	arena_kiosks.add_child(dv)

	var s2 := MeshInstance3D.new()
	var s2m := BoxMesh.new()
	s2m.size = Vector3(0.12, 1.2, 0.12)
	s2.mesh = s2m
	s2.position = Vector3(-4, 0.6, -14)
	s2.set_surface_override_material(0, fr)
	dv.add_child(s2)

	var sc2 := MeshInstance3D.new()
	var sc2m := BoxMesh.new()
	sc2m.size = Vector3(2.0, 1.4, 0.04)
	sc2.mesh = sc2m
	sc2.position = Vector3(-4, 1.9, -14.08)
	sc2.set_surface_override_material(0, dk)
	dv.add_child(sc2)

	for fy in [2.62, 1.18]:
		var fl := MeshInstance3D.new()
		var flm := BoxMesh.new()
		flm.size = Vector3(2.1, 0.03, 0.03)
		fl.mesh = flm
		fl.position = Vector3(-4, fy, -14.06)
		fl.set_surface_override_material(0, vi)
		dv.add_child(fl)

	var dv_title := Label3D.new()
	dv_title.text = "DEV PANEL"
	dv_title.font_size = 22
	dv_title.pixel_size = 0.001
	dv_title.position = Vector3(-4, 2.5, -14.0)
	dv_title.modulate = VIOLET
	dv_title.outline_size = 0
	dv.add_child(dv_title)

	var dev_items := ["SPAWN BOT", "TP: HUB", "TP: ARENA", "GOD MODE", "SPEED x2", "TOGGLE FPS"]
	for i in range(dev_items.size()):
		var dl := Label3D.new()
		dl.text = "> " + dev_items[i]
		dl.font_size = 14
		dl.pixel_size = 0.001
		dl.position = Vector3(-4.6, 2.3 - float(i) * 0.18, -14.0)
		dl.modulate = Color(0.7, 0.72, 0.75)
		dl.outline_size = 0
		dl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		dv.add_child(dl)


func enter_facility() -> void:
	GameManager.state = GameManager.GameState.FACILITY
	if menu_panel:
		menu_panel.visible = false
	if lobby_root:
		lobby_root.queue_free()
		lobby_root = null
	if loading_screen:
		loading_screen.queue_free()
		loading_screen = null
	# Build facility station
	if not facility_root:
		var fb_script = load("res://scripts/facility_builder.gd")
		facility_root = Node3D.new()
		facility_root.name = "FacilityStation"
		facility_root.set_script(fb_script)
		add_child(facility_root)
	facility_root.visible = true
	if facility_root.has_signal("facility_action"):
		if not facility_root.is_connected("facility_action", _on_facility_action):
			facility_root.facility_action.connect(_on_facility_action)
	if hud_3d:
		hud_3d.visible = true
	# Spawn at pod
	$VRPlayer.respawn(Vector3(0, 1.0, -16))


func enter_compbuild() -> void:
	GameManager.start_match(GameManager.GameMode.OG_COMP, GameManager.ArenaType.APEX)
	if menu_panel:
		menu_panel.visible = false
	if arena_env:
		arena_env.visible = false
	if admin_kiosk:
		admin_kiosk.visible = false
	if lobby_root:
		lobby_root.queue_free()
		lobby_root = null
	if facility_root:
		facility_root.queue_free()
		facility_root = null
	if not compbuild_root:
		var cb_script = load("res://scripts/compbuild_arena.gd")
		compbuild_root = Node3D.new()
		compbuild_root.name = "CompbuildArena"
		compbuild_root.set_script(cb_script)
		add_child(compbuild_root)
	compbuild_root.visible = true
	if compbuild_root.has_signal("compbuild_action"):
		if not compbuild_root.is_connected("compbuild_action", _on_compbuild_action):
			compbuild_root.compbuild_action.connect(_on_compbuild_action)
	if hud_3d:
		hud_3d.visible = true
	$VRPlayer.respawn(Vector3(0, 1.5, -42))


func _on_compbuild_action(action: String) -> void:
	if action == "return_facility":
		if compbuild_root:
			compbuild_root.queue_free()
			compbuild_root = null
		GameManager.is_match_active = false
		enter_facility()


func enter_scraprun() -> void:
	GameManager.start_match(GameManager.GameMode.SCRAP_RUN, GameManager.ArenaType.SCRAPYARD)
	if menu_panel:
		menu_panel.visible = false
	if arena_env:
		arena_env.visible = false
	if admin_kiosk:
		admin_kiosk.visible = false
	if lobby_root:
		lobby_root.queue_free()
		lobby_root = null
	if facility_root:
		facility_root.queue_free()
		facility_root = null
	if not scraprun_root:
		var sr_script = load("res://scripts/scraprun_arena.gd")
		scraprun_root = Node3D.new()
		scraprun_root.name = "ScrapRunArena"
		scraprun_root.set_script(sr_script)
		add_child(scraprun_root)
	scraprun_root.visible = true
	if scraprun_root.has_signal("scraprun_action"):
		if not scraprun_root.is_connected("scraprun_action", _on_scraprun_action):
			scraprun_root.scraprun_action.connect(_on_scraprun_action)
	if hud_3d:
		hud_3d.visible = true
	$VRPlayer.respawn(Vector3(0, 3.75, 5))


func _on_scraprun_action(action: String) -> void:
	if action == "return_facility":
		if scraprun_root:
			scraprun_root.queue_free()
			scraprun_root = null
		GameManager.is_match_active = false
		enter_facility()


func enter_parkour() -> void:
	GameManager.start_match(GameManager.GameMode.TRAINING, GameManager.ArenaType.TRAINING_COURSE)
	if menu_panel:
		menu_panel.visible = false
	if arena_env:
		arena_env.visible = false
	if admin_kiosk:
		admin_kiosk.visible = false
	if lobby_root:
		lobby_root.queue_free()
		lobby_root = null
	if facility_root:
		facility_root.queue_free()
		facility_root = null
	if not parkour_root:
		var pk_script = load("res://scripts/parkour_arena.gd")
		parkour_root = Node3D.new()
		parkour_root.name = "ParkourArena"
		parkour_root.set_script(pk_script)
		add_child(parkour_root)
	parkour_root.visible = true
	if parkour_root.has_signal("parkour_action"):
		if not parkour_root.is_connected("parkour_action", _on_parkour_action):
			parkour_root.parkour_action.connect(_on_parkour_action)
	if hud_3d:
		hud_3d.visible = true
	$VRPlayer.respawn(Vector3(0, 3.75, 0))


func _on_parkour_action(action: String) -> void:
	if action == "return_facility":
		if parkour_root:
			parkour_root.queue_free()
			parkour_root = null
		GameManager.is_match_active = false
		enter_facility()


func return_to_menu() -> void:
	GameManager.is_match_active = false
	GameManager.state = GameManager.GameState.MENU
	if arena_env:
		arena_env.visible = false
	if facility_root:
		facility_root.queue_free()
		facility_root = null
	if compbuild_root:
		compbuild_root.queue_free()
		compbuild_root = null
	if scraprun_root:
		scraprun_root.queue_free()
		scraprun_root = null
	if parkour_root:
		parkour_root.queue_free()
		parkour_root = null
	if lobby_kiosk:
		lobby_kiosk = null
	if not lobby_root:
		_build_lobby()
	else:
		lobby_root.visible = true
	_show_menu()
	if hud_3d:
		hud_3d.visible = false


func _on_kiosk_action(action: String, _params: Dictionary) -> void:
	match action:
		"start_og_comp":
			enter_training()
		"arena_training", "arena_practice":
			enter_training()
		"tp_hub":
			$VRPlayer.respawn(Vector3(0, 2, 0))
		"tp_arena":
			$VRPlayer.respawn(Vector3(0, 2, -15))
		"respawn":
			$VRPlayer.respawn(Vector3(0, 2, 0))
		"toggle_fps":
			GameManager.show_fps = not GameManager.show_fps
		"toggle_collision":
			GameManager.show_collision_shapes = not GameManager.show_collision_shapes
		"fps_72":
			Engine.max_fps = 72
		"fps_90":
			Engine.max_fps = 90
		_:
			print("ZENITH: Kiosk action: ", action)


func _on_facility_action(action: String) -> void:
	match action:
		"tp_hub":
			$VRPlayer.respawn(Vector3(0, 1.0, 0))
		"tp_arena":
			enter_training()
		"noclip":
			$VRPlayer.toggle_noclip()
		"speed_boost":
			$VRPlayer.boost_speed()
		"spawn_bot":
			print("ZENITH: Bot spawn (placeholder)")
		"spawn_ball":
			print("ZENITH: Ball spawn (placeholder)")
		"toggle_fps":
			GameManager.show_fps = not GameManager.show_fps
		"goal_fx":
			print("ZENITH: Goal explosion (placeholder)")
		"all_cosmetics":
			print("ZENITH: All cosmetics unlocked")
		"reset_match":
			print("ZENITH: Match reset")
		"fps_72":
			Engine.max_fps = 72
		"fps_90":
			Engine.max_fps = 90
		"scraprun":
			enter_scraprun()
		"compbuild":
			enter_compbuild()
		"parkour":
			enter_parkour()
		"quests":
			print("ZENITH: Quests (placeholder)")
		"clubhouse":
			print("ZENITH: Clubhouse (placeholder)")
		"casual", "custom", "practice":
			enter_training()
		"arena_apex", "arena_echo", "arena_drift", "arena_random":
			enter_training()
		"tab_color", "tab_pattern", "tab_optics":
			print("ZENITH: Cosmetic tab: ", action)
		"equip":
			print("ZENITH: Equip cosmetic")
		_:
			if action.begins_with("skin_"):
				print("ZENITH: Select skin: ", action)
			elif action.begins_with("trail_"):
				print("ZENITH: Select trail: ", action)
			else:
				print("ZENITH: Facility: ", action)
