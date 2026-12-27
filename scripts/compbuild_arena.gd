extends Node3D

## OG Compbuild arena: competitive zero-G building mode.
## Players place/grab/destroy building blocks in team zones.
## Left trigger places blocks, right grip grabs, right trigger deletes.
## Made by @g.u.tt

signal compbuild_action(action: String)

const CYAN := Color(0.212, 0.859, 0.98)
const VIOLET := Color(0.788, 0.471, 1.0)
const ORANGE := Color(0.95, 0.55, 0.08)
const GREEN := Color(0.15, 0.75, 0.35)

const GRID_SIZE := 1.0
const ARENA_HALF := 50.0
const ARENA_HEIGHT := 24.0
const BUILD_COOLDOWN := 0.2
const MAX_BLOCKS_PER_TEAM := 60

var m_hull: StandardMaterial3D
var m_panel: StandardMaterial3D
var m_cyan: StandardMaterial3D
var m_violet: StandardMaterial3D
var m_orange: StandardMaterial3D
var m_dark: StandardMaterial3D
var m_frame: StandardMaterial3D
var m_floor: StandardMaterial3D

var team_blocks: Array[Array] = [[], []]
var current_block_type: int = 0
var build_timer: float = 0.0
var match_timer: float = 0.0
var match_duration: float = 180.0
var match_active: bool = true
var player_team: int = 0

var ghost_block: MeshInstance3D
var ghost_valid: bool = false
var ghost_pos: Vector3 = Vector3.ZERO

var hud_kiosk: Node3D
var ball_game: Node3D

const BLOCK_TYPES := [
	{"name": "CUBE 1M", "size": Vector3(1, 1, 1)},
	{"name": "PLATFORM 2M", "size": Vector3(2, 0.25, 2)},
	{"name": "BEAM 3M", "size": Vector3(0.3, 3, 0.3)},
	{"name": "RAMP 2M", "size": Vector3(2, 0.2, 2), "ramp": true},
	{"name": "WALL 2x3", "size": Vector3(2, 3, 0.25)},
]


func _mat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.6
	m.metallic = 0.35
	m.metallic_specular = 0.5
	return m


func _init_mats() -> void:
	m_hull = _mat(Color(0.78, 0.8, 0.82))
	m_panel = _mat(Color(0.85, 0.87, 0.9))
	m_cyan = _mat(CYAN)
	m_violet = _mat(VIOLET)
	m_orange = _mat(ORANGE)
	m_dark = _mat(Color(0.12, 0.13, 0.17))
	m_frame = _mat(Color(0.65, 0.67, 0.7))
	m_floor = _mat(Color(0.82, 0.84, 0.86))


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


func _mesh(pos: Vector3, sz: Vector3, mat: StandardMaterial3D) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.position = pos
	mi.set_surface_override_material(0, mat)
	add_child(mi)


func _label(text: String, pos: Vector3, size: int, color: Color, rot_y: float = 0.0) -> Label3D:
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
	return l


func _ready() -> void:
	_init_mats()
	build()


func build() -> void:
	_arena_shell()
	_build_grid()
	_team_zones()
	_build_control_kiosk()
	_create_ghost_block()
	_spawn_ball_game()
	match_timer = 0.0
	match_active = true
	team_blocks = [[], []]


func _spawn_ball_game() -> void:
	var bg_script = load("res://scripts/ball_game.gd")
	ball_game = Node3D.new()
	ball_game.name = "BallGame"
	ball_game.set_script(bg_script)
	add_child(ball_game)
	ball_game.ball_scored.connect(_on_ball_scored)


func _on_ball_scored(team: int) -> void:
	var team_name := "TEAM A" if team == 0 else "TEAM B"
	if hud_kiosk:
		hud_kiosk.set_status("%s SCORED!  |  A:%d  B:%d" % [team_name, ball_game.score[0], ball_game.score[1]])


func _arena_shell() -> void:
	var m_white := _mat(Color(0.88, 0.9, 0.92))
	var m_tile := _mat(Color(0.82, 0.84, 0.87))
	var m_purple_floor := _mat(Color(0.45, 0.2, 0.65))
	var m_purple_dark := _mat(Color(0.25, 0.1, 0.4))
	var m_orange_line := _mat(Color(0.95, 0.55, 0.08))
	var m_wall_white := _mat(Color(0.85, 0.87, 0.9))
	var m_wall_accent := _mat(Color(0.9, 0.92, 0.94))
	var m_galaxy := _mat(Color(0.08, 0.02, 0.15))
	var m_nebula_pink := _mat(Color(0.6, 0.15, 0.35))
	var m_nebula_orange := _mat(Color(0.7, 0.35, 0.12))
	var m_hex_wire := _mat(Color(0.4, 0.42, 0.5))

	# Main floor: white/gray tiled surface
	_box(Vector3(0, -0.15, 0), Vector3(ARENA_HALF * 2, 0.3, ARENA_HALF * 2), m_tile, true)

	# Floor tile grid (visible tile seams, lighter)
	var tile_seam := _mat(Color(0.72, 0.74, 0.77))
	for x in range(-50, 51, 5):
		_mesh(Vector3(float(x), 0.005, 0), Vector3(0.04, 0.005, ARENA_HALF * 2), tile_seam)
	for z in range(-50, 51, 5):
		_mesh(Vector3(0, 0.005, float(z)), Vector3(ARENA_HALF * 2, 0.005, 0.04), tile_seam)

	# Purple floor zones (OG comp build had purple sections with circular shapes)
	# Center circle
	_build_floor_circle(Vector3(0, 0.01, 0), 12.0, m_purple_floor)
	_build_floor_circle(Vector3(0, 0.015, 0), 8.0, m_purple_dark)
	_build_floor_circle(Vector3(0, 0.02, 0), 3.0, m_white)

	# Corner circular platforms
	for cx in [-30.0, 30.0]:
		for cz in [-30.0, 30.0]:
			_build_floor_circle(Vector3(cx, 0.01, cz), 8.0, m_purple_floor)
			_build_floor_circle(Vector3(cx, 0.015, cz), 5.0, m_purple_dark)
			_build_floor_circle(Vector3(cx, 0.02, cz), 2.0, m_white)

	# Side circular platforms
	for cx in [-35.0, 35.0]:
		_build_floor_circle(Vector3(cx, 0.01, 0), 6.0, m_purple_floor)
	for cz in [-35.0, 35.0]:
		_build_floor_circle(Vector3(0, 0.01, cz), 6.0, m_purple_floor)

	# Orange accent lines on floor (divider + radial)
	_mesh(Vector3(0, 0.025, 0), Vector3(0.1, 0.005, ARENA_HALF * 2), m_orange_line)
	_mesh(Vector3(0, 0.025, 0), Vector3(ARENA_HALF * 2, 0.005, 0.1), m_orange_line)
	# Diagonal accent lines
	for d in [-1.0, 1.0]:
		for e in [-1.0, 1.0]:
			var diag := MeshInstance3D.new()
			var dm := BoxMesh.new()
			dm.size = Vector3(0.08, 0.005, 35.0)
			diag.mesh = dm
			diag.position = Vector3(d * 17.0, 0.025, e * 17.0)
			diag.rotation_degrees.y = 45.0 * d * e
			diag.set_surface_override_material(0, m_orange_line)
			add_child(diag)

	# Perimeter walls: white structural walls, shorter (arena is open-topped)
	var wall_h: float = 8.0
	_box(Vector3(0, wall_h * 0.5, -ARENA_HALF), Vector3(ARENA_HALF * 2, wall_h, 0.5), m_wall_white, true)
	_box(Vector3(0, wall_h * 0.5, ARENA_HALF), Vector3(ARENA_HALF * 2, wall_h, 0.5), m_wall_white, true)
	_box(Vector3(-ARENA_HALF, wall_h * 0.5, 0), Vector3(0.5, wall_h, ARENA_HALF * 2), m_wall_white, true)
	_box(Vector3(ARENA_HALF, wall_h * 0.5, 0), Vector3(0.5, wall_h, ARENA_HALF * 2), m_wall_white, true)

	# Wall panel insets with orange accent strips
	for wz in [-ARENA_HALF, ARENA_HALF]:
		var zoff: float = 0.15 if wz < 0.0 else -0.15
		for px_i in range(-40, 41, 20):
			var px: float = float(px_i)
			_mesh(Vector3(px, wall_h * 0.5, wz + zoff), Vector3(12.0, wall_h - 1.0, 0.08), m_wall_accent)
			_mesh(Vector3(px, wall_h - 0.1, wz + zoff * 1.5), Vector3(12.5, 0.08, 0.04), m_orange_line)
			_mesh(Vector3(px, 0.1, wz + zoff * 1.5), Vector3(12.5, 0.08, 0.04), m_orange_line)
	for wx in [-ARENA_HALF, ARENA_HALF]:
		var xoff: float = 0.15 if wx < 0.0 else -0.15
		for pz_i in range(-40, 41, 20):
			var pz: float = float(pz_i)
			_mesh(Vector3(wx + xoff, wall_h * 0.5, pz), Vector3(0.08, wall_h - 1.0, 12.0), m_wall_accent)

	# Orange accent stripe at wall top
	for wz in [-ARENA_HALF, ARENA_HALF]:
		_mesh(Vector3(0, wall_h, wz), Vector3(ARENA_HALF * 2, 0.1, 0.52), m_orange_line)
	for wx in [-ARENA_HALF, ARENA_HALF]:
		_mesh(Vector3(wx, wall_h, 0), Vector3(0.52, 0.1, ARENA_HALF * 2), m_orange_line)

	# Galaxy sky dome (open ceiling, dark space with nebula)
	_mesh(Vector3(0, ARENA_HEIGHT + 5, 0), Vector3(ARENA_HALF * 2 + 20, 0.5, ARENA_HALF * 2 + 20), m_galaxy)
	# Nebula color patches
	_mesh(Vector3(-20, ARENA_HEIGHT + 4, -15), Vector3(40.0, 0.4, 25.0), m_nebula_pink)
	_mesh(Vector3(15, ARENA_HEIGHT + 3.5, 20), Vector3(35.0, 0.4, 20.0), m_nebula_orange)
	_mesh(Vector3(-30, ARENA_HEIGHT + 3, 25), Vector3(25.0, 0.3, 15.0), _mat(Color(0.3, 0.1, 0.5)))

	# Wireframe hex ceiling grid (thin beams forming a hex pattern)
	_build_hex_ceiling(ARENA_HEIGHT + 0.5, m_hex_wire)

	# Raised platform spawns
	_box(Vector3(-25, 0.6, -40), Vector3(10, 0.4, 8), m_wall_white, true)
	_mesh(Vector3(-25, 0.82, -40), Vector3(9.6, 0.02, 7.6), m_tile)
	_mesh(Vector3(-25, 0.83, -44.0), Vector3(10, 0.06, 0.06), m_cyan)
	_mesh(Vector3(-25, 0.83, -36.0), Vector3(10, 0.06, 0.06), m_cyan)

	_box(Vector3(25, 0.6, -40), Vector3(10, 0.4, 8), m_wall_white, true)
	_mesh(Vector3(25, 0.82, -40), Vector3(9.6, 0.02, 7.6), m_tile)
	_mesh(Vector3(25, 0.83, -44.0), Vector3(10, 0.06, 0.06), m_violet)
	_mesh(Vector3(25, 0.83, -36.0), Vector3(10, 0.06, 0.06), m_violet)

	_label("OG COMPBUILD", Vector3(0, wall_h - 0.5, -ARENA_HALF + 0.4), 72, ORANGE)
	_label("COMPETITIVE BUILDING", Vector3(0, wall_h - 1.5, -ARENA_HALF + 0.4), 24, Color(0.6, 0.62, 0.65))
	_label("made by @g.u.tt", Vector3(0, 0.5, -ARENA_HALF + 0.4), 16, Color(0.4, 0.42, 0.45))


func _build_floor_circle(center: Vector3, radius: float, mat: StandardMaterial3D) -> void:
	var segments: int = 24
	var angle_step: float = TAU / float(segments)
	for i in range(segments):
		var a: float = angle_step * float(i)
		var a2: float = angle_step * float(i + 1)
		var mid_a: float = (a + a2) * 0.5
		var seg_len: float = 2.0 * radius * sin(angle_step * 0.5)
		var cx: float = center.x + cos(mid_a) * radius * 0.5
		var cz: float = center.z + sin(mid_a) * radius * 0.5

		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(seg_len, 0.01, radius)
		mi.mesh = bm
		mi.position = Vector3(cx, center.y, cz)
		mi.rotation.y = -mid_a + PI * 0.5
		mi.set_surface_override_material(0, mat)
		add_child(mi)


func _build_hex_ceiling(height: float, mat: StandardMaterial3D) -> void:
	var hex_r: float = 6.0
	var hex_w: float = hex_r * 2.0
	var hex_h: float = hex_r * sqrt(3.0)
	var beam_thick: float = 0.08
	for col in range(-5, 6):
		for row in range(-5, 6):
			var cx: float = float(col) * hex_w * 0.75
			var cz: float = float(row) * hex_h + (hex_h * 0.5 if col % 2 != 0 else 0.0)
			if absf(cx) > ARENA_HALF + 5 or absf(cz) > ARENA_HALF + 5:
				continue
			for s in range(6):
				var a: float = PI / 3.0 * float(s)
				var a2: float = PI / 3.0 * float(s + 1)
				var x1: float = cx + cos(a) * hex_r
				var z1: float = cz + sin(a) * hex_r
				var x2: float = cx + cos(a2) * hex_r
				var z2: float = cz + sin(a2) * hex_r
				var mx: float = (x1 + x2) * 0.5
				var mz: float = (z1 + z2) * 0.5
				var seg_len: float = sqrt((x2 - x1) * (x2 - x1) + (z2 - z1) * (z2 - z1))
				var angle: float = atan2(z2 - z1, x2 - x1)

				var beam := MeshInstance3D.new()
				var bm := BoxMesh.new()
				bm.size = Vector3(seg_len, beam_thick, beam_thick)
				beam.mesh = bm
				beam.position = Vector3(mx, height, mz)
				beam.rotation.y = -angle
				beam.set_surface_override_material(0, mat)
				add_child(beam)


func _build_grid() -> void:
	# Major grid lines every 5m (subtle on white floor)
	var grid_mat := _mat(Color(0.72, 0.74, 0.77))
	for x in range(int(-ARENA_HALF), int(ARENA_HALF) + 1, 5):
		_mesh(Vector3(float(x), 0.007, 0), Vector3(0.03, 0.004, ARENA_HALF * 2), grid_mat)
	for z in range(int(-ARENA_HALF), int(ARENA_HALF) + 1, 5):
		_mesh(Vector3(0, 0.007, float(z)), Vector3(ARENA_HALF * 2, 0.004, 0.03), grid_mat)


func _team_zones() -> void:
	# Team zone boundary lines on the floor
	var zone_line := _mat(Color(0.6, 0.62, 0.65))
	_mesh(Vector3(-ARENA_HALF * 0.5, 0.03, 0), Vector3(0.06, 0.005, ARENA_HALF * 2 - 4), zone_line)
	_mesh(Vector3(ARENA_HALF * 0.5, 0.03, 0), Vector3(0.06, 0.005, ARENA_HALF * 2 - 4), zone_line)

	_label("TEAM A", Vector3(-25, 0.3, -ARENA_HALF + 3), 36, CYAN)
	_label("TEAM B", Vector3(25, 0.3, -ARENA_HALF + 3), 36, VIOLET)


func _build_control_kiosk() -> void:
	var ik_script = load("res://scripts/interactive_kiosk.gd")
	hud_kiosk = Node3D.new()
	hud_kiosk.name = "CompbuildKiosk"
	hud_kiosk.set_script(ik_script)
	hud_kiosk.position = Vector3(0, 0, -ARENA_HALF + 4)
	add_child(hud_kiosk)
	hud_kiosk.setup("COMPBUILD CONTROLS", ORANGE, 1.8, 1.8)
	hud_kiosk.add_button("CUBE 1M", "block_0", 0, 0, 2, 0.72, 0.09)
	hud_kiosk.add_button("PLATFORM 2M", "block_1", 0, 1, 2, 0.72, 0.09)
	hud_kiosk.add_button("BEAM 3M", "block_2", 1, 0, 2, 0.72, 0.09)
	hud_kiosk.add_button("RAMP 2M", "block_3", 1, 1, 2, 0.72, 0.09)
	hud_kiosk.add_button("WALL 2x3", "block_4", 2, 0, 2, 0.72, 0.09)
	hud_kiosk.add_button("UNDO LAST", "undo", 2, 1, 2, 0.72, 0.09)
	hud_kiosk.add_button("CLEAR ALL", "clear_team", 3, 0, 2, 0.72, 0.09)
	hud_kiosk.add_button("ROTATE BLOCK", "rotate", 3, 1, 2, 0.72, 0.09)
	hud_kiosk.add_button("TEAM A (CYAN)", "team_a", 4, 0, 2, 0.72, 0.09)
	hud_kiosk.add_button("TEAM B (VIOLET)", "team_b", 4, 1, 2, 0.72, 0.09)
	hud_kiosk.add_button("SPAWN BALL", "spawn_ball", 5, 0, 2, 0.72, 0.09)
	hud_kiosk.add_button("RESET SCORE", "reset_score", 5, 1, 2, 0.72, 0.09)
	hud_kiosk.add_button("RESET MATCH", "reset", 6, 0, 2, 0.72, 0.09)
	hud_kiosk.add_button("RETURN TO FACILITY", "return", 6, 1, 2, 0.72, 0.09)
	hud_kiosk.set_status("BLOCK: CUBE 1M  |  TEAM: A  |  BLOCKS: 0/" + str(MAX_BLOCKS_PER_TEAM))
	hud_kiosk.kiosk_action.connect(_on_kiosk_action)


func _create_ghost_block() -> void:
	ghost_block = MeshInstance3D.new()
	ghost_block.name = "GhostBlock"
	var bm := BoxMesh.new()
	bm.size = BLOCK_TYPES[0]["size"]
	ghost_block.mesh = bm
	var gmat := StandardMaterial3D.new()
	gmat.albedo_color = Color(CYAN.r, CYAN.g, CYAN.b, 0.3)
	gmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	gmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ghost_block.set_surface_override_material(0, gmat)
	ghost_block.visible = false
	add_child(ghost_block)


var block_rotation: float = 0.0


func _process(delta: float) -> void:
	build_timer = maxf(0.0, build_timer - delta)

	if match_active:
		match_timer += delta
		if match_timer >= match_duration:
			match_active = false
			_update_status()

	_update_ghost()
	_check_build_input()


func _update_ghost() -> void:
	var player := get_node_or_null("/root/Main/VRPlayer")
	if not player:
		ghost_block.visible = false
		return

	var space := get_world_3d().direct_space_state
	if not space:
		ghost_block.visible = false
		return

	var best_pos := Vector3.ZERO
	var found := false

	for hand_name in ["XROrigin3D/LeftHand", "XROrigin3D/RightHand"]:
		var hand := player.get_node_or_null(hand_name) as XRController3D
		if not hand:
			continue

		var from := hand.global_position
		var forward := -hand.global_basis.z
		var to := from + forward * 15.0

		var query := PhysicsRayQueryParameters3D.create(from, to, 1)
		var result := space.intersect_ray(query)
		if result.is_empty():
			continue

		var hit_pos: Vector3 = result["position"]
		var hit_normal: Vector3 = result["normal"]
		var block_sz: Vector3 = BLOCK_TYPES[current_block_type]["size"]

		var place_pos := hit_pos + hit_normal * (block_sz.y * 0.5 if hit_normal.y > 0.5 else block_sz.x * 0.5)
		place_pos = _snap_to_grid(place_pos, block_sz)

		if not found or from.distance_to(place_pos) < from.distance_to(best_pos):
			best_pos = place_pos
			found = true

	if found:
		ghost_block.visible = true
		ghost_block.position = best_pos
		ghost_block.rotation_degrees.y = block_rotation
		ghost_pos = best_pos

		var block_sz: Vector3 = BLOCK_TYPES[current_block_type]["size"]
		var bm := ghost_block.mesh as BoxMesh
		if bm.size != block_sz:
			bm.size = block_sz

		var in_own_zone := (player_team == 0 and best_pos.x < 0) or (player_team == 1 and best_pos.x > 0)
		ghost_valid = in_own_zone and team_blocks[player_team].size() < MAX_BLOCKS_PER_TEAM

		var gmat := ghost_block.get_surface_override_material(0) as StandardMaterial3D
		if gmat:
			var team_col := CYAN if player_team == 0 else VIOLET
			if ghost_valid:
				gmat.albedo_color = Color(team_col.r, team_col.g, team_col.b, 0.35)
			else:
				gmat.albedo_color = Color(1.0, 0.2, 0.2, 0.35)
	else:
		ghost_block.visible = false
		ghost_valid = false


func _snap_to_grid(pos: Vector3, block_sz: Vector3) -> Vector3:
	var snapped := Vector3.ZERO
	snapped.x = roundf(pos.x / GRID_SIZE) * GRID_SIZE
	snapped.y = maxf(block_sz.y * 0.5, roundf(pos.y / GRID_SIZE) * GRID_SIZE)
	snapped.z = roundf(pos.z / GRID_SIZE) * GRID_SIZE
	return snapped


func _check_build_input() -> void:
	if build_timer > 0.0:
		return

	var player := get_node_or_null("/root/Main/VRPlayer")
	if not player:
		return

	var left_hand := player.get_node_or_null("XROrigin3D/LeftHand") as XRController3D
	if not left_hand:
		return

	var left_trigger := left_hand.get_float("trigger_left")
	if left_trigger > 0.7 and ghost_valid and ghost_block.visible:
		_place_block(ghost_pos)
		build_timer = BUILD_COOLDOWN


func _place_block(pos: Vector3) -> void:
	if team_blocks[player_team].size() >= MAX_BLOCKS_PER_TEAM:
		return

	var block_info = BLOCK_TYPES[current_block_type]
	var sz: Vector3 = block_info["size"]
	var team_col := CYAN if player_team == 0 else VIOLET
	var block_mat := _mat(Color(team_col.r * 0.5, team_col.g * 0.5, team_col.b * 0.5))

	var body := StaticBody3D.new()
	body.name = "Block_%d_%d" % [player_team, team_blocks[player_team].size()]
	body.position = pos
	body.rotation_degrees.y = block_rotation
	body.collision_layer = 1

	var shape := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = sz
	shape.shape = bs
	body.add_child(shape)

	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.set_surface_override_material(0, block_mat)
	body.add_child(mi)

	# Edge highlight
	var edge_mat := _mat(team_col)
	for axis in range(3):
		for i in [-1.0, 1.0]:
			for j in [-1.0, 1.0]:
				var edge := MeshInstance3D.new()
				var em := BoxMesh.new()
				var t := 0.015
				if axis == 0:
					em.size = Vector3(sz.x * 1.01, t, t)
					edge.position = Vector3(0, i * sz.y * 0.5, j * sz.z * 0.5)
				elif axis == 1:
					em.size = Vector3(t, sz.y * 1.01, t)
					edge.position = Vector3(i * sz.x * 0.5, 0, j * sz.z * 0.5)
				else:
					em.size = Vector3(t, t, sz.z * 1.01)
					edge.position = Vector3(i * sz.x * 0.5, j * sz.y * 0.5, 0)
				edge.mesh = em
				edge.set_surface_override_material(0, edge_mat)
				body.add_child(edge)

	add_child(body)
	team_blocks[player_team].append(body)

	# Haptic feedback
	var p := get_node_or_null("/root/Main/VRPlayer")
	if p:
		for hn in ["XROrigin3D/LeftHand", "XROrigin3D/RightHand"]:
			var h := p.get_node_or_null(hn) as XRController3D
			if h:
				var haptic_name := "haptic_left" if "Left" in hn else "haptic_right"
				h.trigger_haptic_pulse(haptic_name, 0.0, 0.6, 0.1, 0.0)

	_update_status()


func _undo_last() -> void:
	if team_blocks[player_team].is_empty():
		return
	var last = team_blocks[player_team].pop_back()
	if is_instance_valid(last):
		last.queue_free()
	_update_status()


func _clear_team_blocks() -> void:
	for block in team_blocks[player_team]:
		if is_instance_valid(block):
			block.queue_free()
	team_blocks[player_team].clear()
	_update_status()


func _update_status() -> void:
	if not hud_kiosk:
		return
	var block_name: String = BLOCK_TYPES[current_block_type]["name"]
	var team_name := "A" if player_team == 0 else "B"
	var count: int = team_blocks[player_team].size()
	var time_left := match_duration - match_timer
	var mins := int(time_left) / 60
	var secs := int(time_left) % 60
	var time_str := "%d:%02d" % [mins, secs]

	var status := "BLOCK: %s  |  TEAM: %s  |  %d/%d  |  %s" % [block_name, team_name, count, MAX_BLOCKS_PER_TEAM, time_str]
	if not match_active:
		var a_count: int = team_blocks[0].size()
		var b_count: int = team_blocks[1].size()
		if a_count > b_count:
			status = "TIME! TEAM A WINS  |  A:%d  B:%d" % [a_count, b_count]
		elif b_count > a_count:
			status = "TIME! TEAM B WINS  |  A:%d  B:%d" % [a_count, b_count]
		else:
			status = "TIME! TIE  |  A:%d  B:%d" % [a_count, b_count]
	hud_kiosk.set_status(status)


func _on_kiosk_action(action: String, _params: Dictionary) -> void:
	if action.begins_with("block_"):
		var idx := int(action.substr(6))
		if idx >= 0 and idx < BLOCK_TYPES.size():
			current_block_type = idx
			_update_status()
	elif action == "undo":
		_undo_last()
	elif action == "clear_team":
		_clear_team_blocks()
	elif action == "rotate":
		block_rotation = fmod(block_rotation + 45.0, 360.0)
	elif action == "team_a":
		player_team = 0
		_update_status()
	elif action == "team_b":
		player_team = 1
		_update_status()
	elif action == "spawn_ball":
		if ball_game:
			ball_game._reset_ball()
	elif action == "reset_score":
		if ball_game:
			ball_game.reset_game()
	elif action == "reset":
		for t in range(2):
			for block in team_blocks[t]:
				if is_instance_valid(block):
					block.queue_free()
		team_blocks = [[], []]
		match_timer = 0.0
		match_active = true
		if ball_game:
			ball_game.reset_game()
		_update_status()
	elif action == "return":
		compbuild_action.emit("return_facility")
