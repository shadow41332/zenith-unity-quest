extends Node3D

## OG Scrap Run: Deathrun obstacle course. Fly through sections, avoid kill zones.
## Made by @g.u.tt

signal scraprun_action(action: String)

const CYAN := Color(0.212, 0.859, 0.98)
const VIOLET := Color(0.788, 0.471, 1.0)
const ORANGE_ACC := Color(0.95, 0.55, 0.08)
const HULL_DARK := Color(0.18, 0.2, 0.24)
const HULL_MID := Color(0.28, 0.3, 0.34)
const HULL_LIGHT := Color(0.38, 0.4, 0.44)
const KILL_RED := Color(0.9, 0.1, 0.1)
const KILL_GREEN := Color(0.1, 0.9, 0.2)
const KILL_PURPLE := Color(0.6, 0.1, 0.8)
const SECTION_BLUE := Color(0.15, 0.25, 0.7)
const SECTION_YELLOW := Color(0.75, 0.7, 0.15)
const SECTION_WHITE := Color(0.75, 0.76, 0.8)
const HEX_FLOOR := Color(0.4, 0.7, 0.75)
const CHECKPOINT_GOLD := Color(1.0, 0.85, 0.2)

const S: float = 2.5  # arena scale factor

var death_count: int = 0
var current_checkpoint: int = 0
var checkpoint_positions: Array = []
var run_active: bool = false
var run_timer: float = 0.0
var best_time: float = -1.0
var finished: bool = false

var kill_zones: Array = []
var moving_obstacles: Array = []
var rotating_obstacles: Array = []

var status_label: Label3D
var kiosk_node: Node3D

var player_ref: CharacterBody3D


func _ready() -> void:
	_build_course()
	_build_kiosk()
	call_deferred("_find_player")


func _find_player() -> void:
	var root = get_tree().root
	var main = root.get_child(root.get_child_count() - 1)
	if main.has_node("VRPlayer"):
		player_ref = main.get_node("VRPlayer")


func _process(delta: float) -> void:
	if run_active and not finished:
		run_timer += delta
	_update_moving_obstacles(delta)
	_check_kill_zones()
	_check_checkpoints()
	_update_status()


func _make_mat(color: Color) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.6
	mat.metallic = 0.35
	mat.metallic_specular = 0.5
	return mat


func _make_emissive_mat(color: Color, strength: float) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = strength
	return mat


func _box(parent: Node3D, pos: Vector3, sz: Vector3, mat: StandardMaterial3D) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz * S
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos * S
	parent.add_child(mi)
	return mi


func _add_kill_zone(parent: Node3D, pos: Vector3, sz: Vector3, color: Color) -> void:
	_box(parent, pos, sz, _make_emissive_mat(color, 1.5))
	var kz_data = {"pos": pos * S + parent.position, "half": sz * S * 0.5}
	kill_zones.append(kz_data)


func _add_checkpoint(pos: Vector3) -> void:
	var sp: Vector3 = pos * S
	checkpoint_positions.append(sp)
	var cp_root := Node3D.new()
	cp_root.position = sp
	add_child(cp_root)
	var ring_mat = _make_emissive_mat(CHECKPOINT_GOLD, 2.0)
	var cps: float = 1.5
	var cph: float = 3.0
	var frame_pts = [
		Vector3(-cps, -0.05, 0), Vector3(cps, -0.05, 0),
		Vector3(-cps, cph + 0.05, 0), Vector3(cps, cph + 0.05, 0),
		Vector3(-cps, 0, 0), Vector3(-cps, cph, 0),
		Vector3(cps, 0, 0), Vector3(cps, cph, 0),
	]
	var frame_szs = [
		Vector3(cps * 2, 0.1, 0.1), Vector3(cps * 2, 0.1, 0.1),
		Vector3(cps * 2, 0.1, 0.1), Vector3(cps * 2, 0.1, 0.1),
		Vector3(0.1, cph, 0.1), Vector3(0.1, cph, 0.1),
		Vector3(0.1, cph, 0.1), Vector3(0.1, cph, 0.1),
	]
	for idx in range(4):
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = frame_szs[idx * 2]
		mi.mesh = bm
		mi.material_override = ring_mat
		mi.position = frame_pts[idx * 2]
		cp_root.add_child(mi)


func _add_moving_wall(parent: Node3D, pos: Vector3, sz: Vector3, color: Color, axis: Vector3, dist: float, spd: float) -> void:
	var wall_node := Node3D.new()
	wall_node.position = pos * S
	parent.add_child(wall_node)
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz * S
	mi.mesh = bm
	mi.material_override = _make_emissive_mat(color, 1.2)
	wall_node.add_child(mi)
	var body := StaticBody3D.new()
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = sz * S
	col.shape = shape
	body.add_child(col)
	wall_node.add_child(body)
	moving_obstacles.append({
		"node": wall_node,
		"origin": pos * S,
		"axis": axis,
		"dist": dist * S,
		"speed": spd,
		"time": randf() * TAU,
		"parent_pos": parent.position,
	})


func _add_rotating_bar(parent: Node3D, pos: Vector3, bar_length: float, color: Color, spd: float) -> void:
	var pivot := Node3D.new()
	pivot.position = pos * S
	parent.add_child(pivot)
	var bl: float = bar_length * S
	var bw: float = 0.3 * S
	var bar_mat = _make_emissive_mat(color, 1.2)
	var mi1 := MeshInstance3D.new()
	var bm1 := BoxMesh.new()
	bm1.size = Vector3(bl, bw, bw)
	mi1.mesh = bm1
	mi1.material_override = bar_mat
	mi1.position = Vector3(bl * 0.5, 0, 0)
	pivot.add_child(mi1)
	var mi2 := MeshInstance3D.new()
	var bm2 := BoxMesh.new()
	bm2.size = Vector3(bl, bw, bw)
	mi2.mesh = bm2
	mi2.material_override = bar_mat
	mi2.position = Vector3(-bl * 0.5, 0, 0)
	pivot.add_child(mi2)
	var body := StaticBody3D.new()
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(bl * 2, bw, bw)
	col.shape = shape
	body.add_child(col)
	pivot.add_child(body)
	rotating_obstacles.append({"node": pivot, "speed": spd, "axis": "y"})


func _build_course() -> void:
	# SECTION 0: Start area (blue walls, purple ladders)
	var s0 := Node3D.new()
	s0.name = "Section0_Start"
	add_child(s0)

	var dark_mat = _make_mat(HULL_DARK)
	var mid_mat = _make_mat(HULL_MID)
	var blue_mat = _make_mat(SECTION_BLUE)
	var floor_mat = _make_mat(HULL_LIGHT)

	# Start room: 12x6x8
	_box(s0, Vector3(0, -0.25, 0), Vector3(12, 0.5, 8), floor_mat)
	_box(s0, Vector3(0, 6.25, 0), Vector3(12, 0.5, 8), dark_mat)
	_box(s0, Vector3(-6.25, 3, 0), Vector3(0.5, 6, 8), blue_mat)
	_box(s0, Vector3(6.25, 3, 0), Vector3(0.5, 6, 8), blue_mat)
	_box(s0, Vector3(0, 3, 4.25), Vector3(12, 6, 0.5), dark_mat)
	# Front wall with opening
	_box(s0, Vector3(-4, 3, -4.25), Vector3(4, 6, 0.5), dark_mat)
	_box(s0, Vector3(4, 3, -4.25), Vector3(4, 6, 0.5), dark_mat)
	_box(s0, Vector3(0, 5.5, -4.25), Vector3(4, 1, 0.5), dark_mat)

	# Purple ladder decorations
	var ladder_mat = _make_emissive_mat(VIOLET, 1.0)
	for i in range(6):
		var y_val: float = float(i) * 0.8 + 0.5
		_box(s0, Vector3(5.0, y_val, -2.0), Vector3(1.5, 0.12, 0.12), ladder_mat)
		_box(s0, Vector3(-5.0, y_val, -2.0), Vector3(1.5, 0.12, 0.12), ladder_mat)

	# Cyan accent lines
	var cyan_mat = _make_emissive_mat(CYAN, 2.0)
	_box(s0, Vector3(0, 0.02, -4.0), Vector3(12, 0.04, 0.04), cyan_mat)
	_box(s0, Vector3(0, 6.0, -4.0), Vector3(12, 0.04, 0.04), cyan_mat)

	checkpoint_positions.append(Vector3(0, 1.5, 2) * S)

	# Collision for start room
	_add_static_room_collision(s0, Vector3(0, -0.25, 0), Vector3(12, 0.5, 8))

	# SECTION 1: Corridor with kill floor patches (yellow/olive theme)
	var s1 := Node3D.new()
	s1.name = "Section1_KillFloor"
	s1.position = Vector3(0, 0, -12) * S
	add_child(s1)

	var yellow_mat = _make_mat(SECTION_YELLOW)

	# Long corridor 6x5x20
	_box(s1, Vector3(0, -0.25, 0), Vector3(6, 0.5, 20), yellow_mat)
	_box(s1, Vector3(0, 5.25, 0), Vector3(6, 0.5, 20), dark_mat)
	_box(s1, Vector3(-3.25, 2.5, 0), Vector3(0.5, 5, 20), dark_mat)
	_box(s1, Vector3(3.25, 2.5, 0), Vector3(0.5, 5, 20), dark_mat)

	# Red accent strip on top walls
	var red_strip_mat = _make_emissive_mat(KILL_RED, 0.8)
	_box(s1, Vector3(-3.0, 4.8, 0), Vector3(0.08, 0.4, 20), red_strip_mat)
	_box(s1, Vector3(3.0, 4.8, 0), Vector3(0.08, 0.4, 20), red_strip_mat)

	# Kill zones on the floor (green patches to dodge)
	_add_kill_zone(s1, Vector3(-1.0, 0.1, -6.0), Vector3(2.0, 0.2, 2.0), KILL_GREEN)
	_add_kill_zone(s1, Vector3(1.0, 0.1, -2.0), Vector3(2.0, 0.2, 2.0), KILL_GREEN)
	_add_kill_zone(s1, Vector3(-0.5, 0.1, 2.0), Vector3(3.0, 0.2, 1.5), KILL_GREEN)
	_add_kill_zone(s1, Vector3(1.0, 0.1, 6.0), Vector3(2.5, 0.2, 2.0), KILL_GREEN)

	# Safe platforms to land on (elevated slightly)
	_box(s1, Vector3(1.5, 0.15, -6.0), Vector3(1.5, 0.3, 2.0), floor_mat)
	_box(s1, Vector3(-1.5, 0.15, -2.0), Vector3(1.5, 0.3, 2.0), floor_mat)
	_box(s1, Vector3(2.0, 0.15, 3.0), Vector3(1.0, 0.3, 1.5), floor_mat)
	_box(s1, Vector3(-2.0, 0.15, 6.0), Vector3(1.0, 0.3, 2.0), floor_mat)

	_add_static_room_collision(s1, Vector3(0, -0.25, 0), Vector3(6, 0.5, 20))

	_add_checkpoint(Vector3(0, 1.5, -22))

	# SECTION 2: Rotating bars room
	var s2 := Node3D.new()
	s2.name = "Section2_Spinners"
	s2.position = Vector3(0, 0, -32) * S
	add_child(s2)

	# Room 10x8x10
	_box(s2, Vector3(0, -0.25, 0), Vector3(10, 0.5, 10), floor_mat)
	_box(s2, Vector3(0, 8.25, 0), Vector3(10, 0.5, 10), dark_mat)
	_box(s2, Vector3(-5.25, 4, 0), Vector3(0.5, 8, 10), mid_mat)
	_box(s2, Vector3(5.25, 4, 0), Vector3(0.5, 8, 10), mid_mat)
	_box(s2, Vector3(0, 4, 5.25), Vector3(10, 8, 0.5), dark_mat)
	# Front wall with opening
	_box(s2, Vector3(-3.5, 4, -5.25), Vector3(3, 8, 0.5), dark_mat)
	_box(s2, Vector3(3.5, 4, -5.25), Vector3(3, 8, 0.5), dark_mat)
	_box(s2, Vector3(0, 7, -5.25), Vector3(4, 2, 0.5), dark_mat)

	# Central pillar platforms (white circular look with orange bars)
	_box(s2, Vector3(0, 0.5, 0), Vector3(2.5, 1.0, 2.5), _make_mat(SECTION_WHITE))
	_box(s2, Vector3(0, 1.0, 0), Vector3(0.4, 4.0, 0.4), dark_mat)

	# Rotating orange bars at different heights
	_add_rotating_bar(s2, Vector3(0, 2.0, 0), 3.5, ORANGE_ACC, 1.2)
	_add_rotating_bar(s2, Vector3(0, 4.0, 0), 3.0, ORANGE_ACC, -0.9)
	_add_rotating_bar(s2, Vector3(0, 6.0, 0), 4.0, ORANGE_ACC, 1.5)

	# Kill floor around the platform
	_add_kill_zone(s2, Vector3(-3.5, 0.1, -3.5), Vector3(2.0, 0.2, 2.0), KILL_RED)
	_add_kill_zone(s2, Vector3(3.5, 0.1, -3.5), Vector3(2.0, 0.2, 2.0), KILL_RED)
	_add_kill_zone(s2, Vector3(-3.5, 0.1, 3.5), Vector3(2.0, 0.2, 2.0), KILL_RED)
	_add_kill_zone(s2, Vector3(3.5, 0.1, 3.5), Vector3(2.0, 0.2, 2.0), KILL_RED)

	_add_static_room_collision(s2, Vector3(0, -0.25, 0), Vector3(10, 0.5, 10))

	_add_checkpoint(Vector3(0, 1.5, -37))

	# SECTION 3: Hex floor open corridor (cyan hex floor, wide passage)
	var s3 := Node3D.new()
	s3.name = "Section3_HexCorridor"
	s3.position = Vector3(0, 0, -47) * S
	add_child(s3)

	var hex_mat = _make_mat(HEX_FLOOR)

	# Wide corridor 8x5x24
	_box(s3, Vector3(0, -0.25, 0), Vector3(8, 0.5, 24), hex_mat)
	_box(s3, Vector3(0, 5.25, 0), Vector3(8, 0.5, 24), dark_mat)
	_box(s3, Vector3(-4.25, 2.5, 0), Vector3(0.5, 5, 24), _make_mat(Color(0.5, 0.15, 0.15)))
	_box(s3, Vector3(4.25, 2.5, 0), Vector3(0.5, 5, 24), _make_mat(Color(0.5, 0.15, 0.15)))

	# Hex floor grid pattern (decorative lines)
	var hex_line_mat = _make_mat(Color(0.3, 0.55, 0.6))
	for i in range(12):
		var z_val: float = float(i) * 2.0 - 11.0
		_box(s3, Vector3(0, 0.02, z_val), Vector3(8, 0.04, 0.06), hex_line_mat)
	for i in range(4):
		var x_val: float = float(i) * 2.0 - 3.0
		_box(s3, Vector3(x_val, 0.02, 0), Vector3(0.06, 0.04, 24), hex_line_mat)

	# Moving walls that sweep across (must fly over/under)
	_add_moving_wall(s3, Vector3(0, 1.5, -8.0), Vector3(6, 2.0, 0.5), KILL_RED, Vector3(0, 1, 0), 2.0, 0.8)
	_add_moving_wall(s3, Vector3(0, 3.5, -2.0), Vector3(6, 2.0, 0.5), KILL_PURPLE, Vector3(0, -1, 0), 2.0, 1.0)
	_add_moving_wall(s3, Vector3(0, 1.5, 4.0), Vector3(6, 2.0, 0.5), KILL_RED, Vector3(0, 1, 0), 2.5, 0.7)
	_add_moving_wall(s3, Vector3(0, 2.5, 8.0), Vector3(3, 4.0, 0.5), KILL_GREEN, Vector3(1, 0, 0), 2.0, 1.2)

	_add_static_room_collision(s3, Vector3(0, -0.25, 0), Vector3(8, 0.5, 24))

	_add_checkpoint(Vector3(0, 1.5, -59))

	# SECTION 4: Dark narrow squeeze (tight corridors)
	var s4 := Node3D.new()
	s4.name = "Section4_Squeeze"
	s4.position = Vector3(0, 0, -71) * S
	add_child(s4)

	var tile_mat = _make_mat(SECTION_WHITE)

	# Narrow corridor system: main hallway with side walls creating tight gaps
	_box(s4, Vector3(0, -0.25, 0), Vector3(8, 0.5, 16), tile_mat)
	_box(s4, Vector3(0, 4.25, 0), Vector3(8, 0.5, 16), dark_mat)
	_box(s4, Vector3(-4.25, 2, 0), Vector3(0.5, 4, 16), tile_mat)
	_box(s4, Vector3(4.25, 2, 0), Vector3(0.5, 4, 16), tile_mat)

	# Internal walls creating narrow passages (must weave through)
	_box(s4, Vector3(-2, 2, -5.0), Vector3(0.5, 4, 3), dark_mat)
	_box(s4, Vector3(2, 2, -1.0), Vector3(0.5, 4, 3), dark_mat)
	_box(s4, Vector3(-1, 2, 3.0), Vector3(0.5, 4, 3), dark_mat)
	_box(s4, Vector3(2.5, 2, 6.0), Vector3(0.5, 4, 2), dark_mat)

	# Kill walls at dead ends
	_add_kill_zone(s4, Vector3(-3.5, 2, -6.5), Vector3(1, 4, 1), KILL_PURPLE)
	_add_kill_zone(s4, Vector3(3.5, 2, -0.5), Vector3(1, 3, 1), KILL_PURPLE)
	_add_kill_zone(s4, Vector3(-3.0, 2, 5.0), Vector3(2, 3, 1), KILL_PURPLE)

	# Cyan accent lines on floor
	_box(s4, Vector3(0, 0.02, 0), Vector3(0.04, 0.04, 16), cyan_mat)

	_add_static_room_collision(s4, Vector3(0, -0.25, 0), Vector3(8, 0.5, 16))

	_add_checkpoint(Vector3(0, 1.5, -79))

	# SECTION 5: Platforming over void (gaps with kill floor below)
	var s5 := Node3D.new()
	s5.name = "Section5_Platforms"
	s5.position = Vector3(0, 0, -87) * S
	add_child(s5)

	# Large room with no continuous floor
	_box(s5, Vector3(0, -2.25, 0), Vector3(14, 0.5, 20), _make_emissive_mat(KILL_RED, 0.8))
	kill_zones.append({"pos": s5.position + Vector3(0, -2.25, 0) * S, "half": Vector3(7, 0.25, 10) * S})
	_box(s5, Vector3(0, 8.25, 0), Vector3(14, 0.5, 20), dark_mat)
	_box(s5, Vector3(-7.25, 3, 0), Vector3(0.5, 10, 20), dark_mat)
	_box(s5, Vector3(7.25, 3, 0), Vector3(0.5, 10, 20), dark_mat)
	_box(s5, Vector3(0, 3, 10.25), Vector3(14, 10, 0.5), dark_mat)
	_box(s5, Vector3(-5, 3, -10.25), Vector3(4, 10, 0.5), dark_mat)
	_box(s5, Vector3(5, 3, -10.25), Vector3(4, 10, 0.5), dark_mat)
	_box(s5, Vector3(0, 7, -10.25), Vector3(6, 2, 0.5), dark_mat)

	# Floating platforms to hop across
	var plat_mat = _make_mat(HULL_LIGHT)
	var plat_positions = [
		Vector3(-3, 0, 7), Vector3(2, 0.5, 5), Vector3(-1, 1.0, 2),
		Vector3(3, 0.5, 0), Vector3(-2, 1.5, -2), Vector3(1, 1.0, -4),
		Vector3(-3, 0.5, -6), Vector3(2, 1.5, -8),
	]
	for pp in plat_positions:
		_box(s5, pp, Vector3(2, 0.4, 2), plat_mat)
		_add_static_room_collision(s5, pp, Vector3(2, 0.4, 2))

	_add_checkpoint(Vector3(0, 1.5, -97))

	# SECTION 6: Tall pillar room (dark, must navigate between pillars)
	var s6 := Node3D.new()
	s6.name = "Section6_Pillars"
	s6.position = Vector3(0, 0, -107) * S
	add_child(s6)

	# Room 12x10x14
	_box(s6, Vector3(0, -0.25, 0), Vector3(12, 0.5, 14), dark_mat)
	_box(s6, Vector3(0, 10.25, 0), Vector3(12, 0.5, 14), dark_mat)
	_box(s6, Vector3(-6.25, 5, 0), Vector3(0.5, 10, 14), dark_mat)
	_box(s6, Vector3(6.25, 5, 0), Vector3(0.5, 10, 14), dark_mat)
	_box(s6, Vector3(0, 5, 7.25), Vector3(12, 10, 0.5), dark_mat)
	_box(s6, Vector3(-4.5, 5, -7.25), Vector3(3, 10, 0.5), dark_mat)
	_box(s6, Vector3(4.5, 5, -7.25), Vector3(3, 10, 0.5), dark_mat)
	_box(s6, Vector3(0, 9, -7.25), Vector3(6, 2, 0.5), dark_mat)

	# Tall pillars with gaps
	var pillar_mat = _make_mat(HULL_MID)
	var pillar_positions = [
		Vector3(-3, 5, 4), Vector3(3, 5, 4),
		Vector3(0, 5, 1), Vector3(-4, 5, -1),
		Vector3(2, 5, -2), Vector3(-1, 5, -4),
		Vector3(4, 5, -5),
	]
	for pp in pillar_positions:
		_box(s6, pp, Vector3(1.5, 10, 1.5), pillar_mat)
		_add_static_room_collision(s6, pp, Vector3(1.5, 10, 1.5))

	# Kill zones between some pillars
	_add_kill_zone(s6, Vector3(-1.5, 0.1, 4), Vector3(3, 0.2, 2), KILL_GREEN)
	_add_kill_zone(s6, Vector3(1, 0.1, -1), Vector3(2, 0.2, 2), KILL_RED)

	# Cyan glow lines on edges
	_box(s6, Vector3(0, 0.02, 7.0), Vector3(12, 0.04, 0.04), cyan_mat)
	_box(s6, Vector3(0, 0.02, -7.0), Vector3(12, 0.04, 0.04), cyan_mat)

	_add_static_room_collision(s6, Vector3(0, -0.25, 0), Vector3(12, 0.5, 14))

	_add_checkpoint(Vector3(0, 1.5, -114))

	# SECTION 7: Final gauntlet (everything combined, tight, moving, kill zones)
	var s7 := Node3D.new()
	s7.name = "Section7_Gauntlet"
	s7.position = Vector3(0, 0, -121) * S
	add_child(s7)

	# Long final corridor 6x6x28
	_box(s7, Vector3(0, -0.25, 0), Vector3(6, 0.5, 28), dark_mat)
	_box(s7, Vector3(0, 6.25, 0), Vector3(6, 0.5, 28), dark_mat)
	_box(s7, Vector3(-3.25, 3, 0), Vector3(0.5, 6, 28), mid_mat)
	_box(s7, Vector3(3.25, 3, 0), Vector3(0.5, 6, 28), mid_mat)
	_box(s7, Vector3(0, 3, 14.25), Vector3(6, 6, 0.5), dark_mat)

	# Red accent walls
	_box(s7, Vector3(-3.0, 5.5, 0), Vector3(0.08, 0.5, 28), red_strip_mat)
	_box(s7, Vector3(3.0, 5.5, 0), Vector3(0.08, 0.5, 28), red_strip_mat)

	# Alternating kill floor and safe spots
	for i in range(7):
		var z_val: float = float(i) * 4.0 - 12.0
		if i % 2 == 0:
			_add_kill_zone(s7, Vector3(0, 0.1, z_val), Vector3(4, 0.2, 2), KILL_RED)
		else:
			_box(s7, Vector3(0, 0.15, z_val), Vector3(4, 0.3, 2), floor_mat)

	# Moving walls at different points
	_add_moving_wall(s7, Vector3(0, 3, -10), Vector3(2, 5, 0.5), KILL_PURPLE, Vector3(1, 0, 0), 2.0, 1.5)
	_add_moving_wall(s7, Vector3(0, 3, -4), Vector3(2, 5, 0.5), KILL_GREEN, Vector3(-1, 0, 0), 2.0, 1.2)
	_add_moving_wall(s7, Vector3(0, 3, 2), Vector3(2, 5, 0.5), KILL_RED, Vector3(1, 0, 0), 1.5, 1.8)
	_add_moving_wall(s7, Vector3(0, 3, 8), Vector3(5, 2, 0.5), KILL_PURPLE, Vector3(0, 1, 0), 2.0, 1.0)

	_add_static_room_collision(s7, Vector3(0, -0.25, 0), Vector3(6, 0.5, 28))

	# FINISH LINE
	_add_checkpoint(Vector3(0, 0, -149))

	var fin := Node3D.new()
	fin.name = "FinishRoom"
	fin.position = Vector3(0, 0, -155) * S
	add_child(fin)

	_box(fin, Vector3(0, -0.25, 0), Vector3(10, 0.5, 8), floor_mat)
	_box(fin, Vector3(0, 6.25, 0), Vector3(10, 0.5, 8), dark_mat)
	_box(fin, Vector3(-5.25, 3, 0), Vector3(0.5, 6, 8), blue_mat)
	_box(fin, Vector3(5.25, 3, 0), Vector3(0.5, 6, 8), blue_mat)
	_box(fin, Vector3(0, 3, 4.25), Vector3(10, 6, 0.5), dark_mat)
	_box(fin, Vector3(0, 3, -4.25), Vector3(10, 6, 0.5), dark_mat)

	var finish_mat = _make_emissive_mat(CHECKPOINT_GOLD, 3.0)
	var finish_label := Label3D.new()
	finish_label.text = "FINISH"
	finish_label.font_size = 72
	finish_label.position = Vector3(0, 4.5, 4.0) * S
	finish_label.modulate = CHECKPOINT_GOLD
	fin.add_child(finish_label)
	_box(fin, Vector3(0, 0.05, 0), Vector3(8, 0.1, 6), finish_mat)

	# Transition corridors between sections
	_build_transitions()


func _build_transitions() -> void:
	var dark_mat = _make_mat(HULL_DARK)
	var floor_mat = _make_mat(HULL_LIGHT)
	var cyan_mat = _make_emissive_mat(CYAN, 1.5)

	# Corridors connecting each section to the next (z-aligned)
	var transitions = [
		{"from_z": -4.0, "to_z": -12.0 + 10.0, "y": 0, "w": 4},
		{"from_z": -12.0 - 10.0, "to_z": -32.0 + 5.0, "y": 0, "w": 4},
		{"from_z": -32.0 - 5.0, "to_z": -47.0 + 12.0, "y": 0, "w": 4},
		{"from_z": -47.0 - 12.0, "to_z": -71.0 + 8.0, "y": 0, "w": 4},
		{"from_z": -71.0 - 8.0, "to_z": -87.0 + 10.0, "y": 0, "w": 4},
		{"from_z": -87.0 - 10.0, "to_z": -107.0 + 7.0, "y": 0, "w": 4},
		{"from_z": -107.0 - 7.0, "to_z": -121.0 + 14.0, "y": 0, "w": 4},
		{"from_z": -121.0 - 14.0, "to_z": -155.0 + 4.0, "y": 0, "w": 4},
	]

	for t in transitions:
		var fz: float = t["from_z"]
		var tz: float = t["to_z"]
		var mid_z: float = (fz + tz) * 0.5
		var length: float = abs(fz - tz)
		var w: float = t["w"]
		if length < 0.5:
			continue
		_box(self, Vector3(0, -0.25, mid_z), Vector3(w, 0.5, length), floor_mat)
		_box(self, Vector3(0, 4.25, mid_z), Vector3(w, 0.5, length), dark_mat)
		_box(self, Vector3(-(w * 0.5 + 0.25), 2, mid_z), Vector3(0.5, 4, length), dark_mat)
		_box(self, Vector3((w * 0.5 + 0.25), 2, mid_z), Vector3(0.5, 4, length), dark_mat)
		_box(self, Vector3(0, 0.02, mid_z), Vector3(0.04, 0.04, length), cyan_mat)

		var body := StaticBody3D.new()
		var col := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = Vector3(w, 0.5, length) * S
		col.shape = shape
		body.position = Vector3(0, -0.25, mid_z) * S
		body.add_child(col)
		add_child(body)


func _add_static_room_collision(parent: Node3D, pos: Vector3, sz: Vector3) -> void:
	var body := StaticBody3D.new()
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = sz * S
	col.shape = shape
	body.position = pos * S
	body.add_child(col)
	parent.add_child(body)


func _build_kiosk() -> void:
	kiosk_node = Node3D.new()
	kiosk_node.name = "ScrapRunKiosk"
	kiosk_node.position = Vector3(4.5, 0, 2) * S
	add_child(kiosk_node)

	var InteractiveKiosk = load("res://scripts/interactive_kiosk.gd")
	var kiosk = Node3D.new()
	kiosk.set_script(InteractiveKiosk)
	kiosk_node.add_child(kiosk)
	kiosk.setup("OG SCRAP RUN", ORANGE_ACC, 0.8, 0.6)

	kiosk.add_button("START RUN", "start_run", 0, 0, 2, 0.35, 0.08)
	kiosk.add_button("RESET", "reset_run", 0, 1, 2, 0.35, 0.08)
	kiosk.add_button("RESPAWN", "respawn_start", 1, 0, 2, 0.35, 0.08)
	kiosk.add_button("FACILITY", "return_facility", 1, 1, 2, 0.35, 0.08)

	if kiosk.has_signal("kiosk_action"):
		kiosk.kiosk_action.connect(_on_kiosk_action)

	# Status label
	status_label = Label3D.new()
	status_label.font_size = 28
	status_label.position = Vector3(4.5, 2.8, 1.5) * S
	status_label.rotation_degrees = Vector3(0, 25, 0)
	status_label.modulate = CYAN
	status_label.text = "OG SCRAP RUN\nDeathrun Obstacle Course\n\nPress START RUN to begin"
	add_child(status_label)


func _on_kiosk_action(_action: String, _params: Dictionary) -> void:
	match _action:
		"start_run":
			_start_run()
		"reset_run":
			_reset_run()
		"respawn_start":
			_respawn_at_checkpoint(0)
		"return_facility":
			scraprun_action.emit("return_facility")


func _start_run() -> void:
	death_count = 0
	current_checkpoint = 0
	run_timer = 0.0
	run_active = true
	finished = false
	_respawn_at_checkpoint(0)
	_haptic(0.5, 0.15)


func _reset_run() -> void:
	death_count = 0
	current_checkpoint = 0
	run_timer = 0.0
	run_active = false
	finished = false
	_respawn_at_checkpoint(0)


func _respawn_at_checkpoint(idx: int) -> void:
	if idx < 0 or idx >= checkpoint_positions.size():
		return
	current_checkpoint = idx
	if player_ref:
		player_ref.respawn(checkpoint_positions[idx])
	_haptic(0.3, 0.1)


func _kill_player() -> void:
	death_count += 1
	_haptic(0.8, 0.2)
	_respawn_at_checkpoint(current_checkpoint)


func _update_moving_obstacles(delta: float) -> void:
	for obs in moving_obstacles:
		obs["time"] += delta * obs["speed"]
		var offset_val: float = sin(obs["time"]) * obs["dist"]
		var ax: Vector3 = obs["axis"]
		obs["node"].position = obs["origin"] + ax * offset_val


func _check_kill_zones() -> void:
	if not player_ref or not run_active or finished:
		return

	var ppos: Vector3 = player_ref.global_position

	for kz in kill_zones:
		var kp: Vector3 = kz["pos"]
		var kh: Vector3 = kz["half"]
		if abs(ppos.x - kp.x) < kh.x + 0.5 and abs(ppos.y - kp.y) < kh.y + 1.0 and abs(ppos.z - kp.z) < kh.z + 0.5:
			_kill_player()
			return

	# Also check moving obstacles as kill zones
	for obs in moving_obstacles:
		var opos: Vector3 = obs["node"].global_position
		if ppos.distance_to(opos) < 1.5 * S:
			_kill_player()
			return

	# Fall death (below -5)
	if ppos.y < -5 * S:
		_kill_player()


func _check_checkpoints() -> void:
	if not player_ref or not run_active or finished:
		return

	var ppos: Vector3 = player_ref.global_position

	# Check if player reached a checkpoint beyond current
	for i in range(current_checkpoint + 1, checkpoint_positions.size()):
		var cp: Vector3 = checkpoint_positions[i]
		if ppos.distance_to(cp) < 4.0 * S:
			current_checkpoint = i
			_haptic(0.4, 0.15)

			# Check if final checkpoint (finish)
			if i == checkpoint_positions.size() - 1:
				finished = true
				run_active = false
				if best_time < 0 or run_timer < best_time:
					best_time = run_timer
			break


func _update_status() -> void:
	if not status_label:
		return

	var time_str: String = "%d:%04.1f" % [int(run_timer) / 60, fmod(run_timer, 60.0)]
	var cp_str: String = "%d / %d" % [current_checkpoint, checkpoint_positions.size() - 1]

	if finished:
		var best_str: String = ""
		if best_time >= 0:
			best_str = "\nBest: %d:%04.1f" % [int(best_time) / 60, fmod(best_time, 60.0)]
		status_label.text = "FINISHED!\n\nTime: %s\nDeaths: %d%s\n\nPress RESET to try again" % [time_str, death_count, best_str]
		status_label.modulate = CHECKPOINT_GOLD
	elif run_active:
		status_label.text = "OG SCRAP RUN\n\nTime: %s\nDeaths: [%d]\nCheckpoint: %s" % [time_str, death_count, cp_str]
		status_label.modulate = CYAN
	else:
		status_label.text = "OG SCRAP RUN\nDeathrun Obstacle Course\n\nPress START RUN to begin"
		status_label.modulate = CYAN


func _haptic(amplitude: float, duration: float) -> void:
	var xr = XRServer.primary_interface
	if not xr:
		return
	for tracker in XRServer.get_trackers(XRServer.TRACKER_CONTROLLER).values():
		if tracker is XRControllerTracker:
			xr.trigger_haptic_pulse("haptic", tracker.name, 0, amplitude, duration, 0.0)
