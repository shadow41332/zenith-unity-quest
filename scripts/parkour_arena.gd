extends Node3D

## Parkour: Movement skill course. Platforms, wall launches, speed tunnels, rings.
## Made by @g.u.tt

signal parkour_action(action: String)

const CYAN := Color(0.212, 0.859, 0.98)
const VIOLET := Color(0.788, 0.471, 1.0)
const ORANGE_ACC := Color(0.95, 0.55, 0.08)
const HULL_DARK := Color(0.18, 0.2, 0.24)
const HULL_MID := Color(0.28, 0.3, 0.34)
const HULL_LIGHT := Color(0.38, 0.4, 0.44)
const FLOOR_LIGHT := Color(0.6, 0.62, 0.65)
const CHECKPOINT_GOLD := Color(1.0, 0.85, 0.2)
const RING_CYAN := Color(0.1, 0.85, 0.95)
const LAUNCH_BLUE := Color(0.2, 0.4, 0.9)
const SPEED_GREEN := Color(0.15, 0.85, 0.3)

const S: float = 2.5

var death_count: int = 0
var current_checkpoint: int = 0
var checkpoint_positions: Array = []
var rings_collected: int = 0
var total_rings: int = 0
var ring_areas: Array = []
var run_active: bool = false
var run_timer: float = 0.0
var best_time: float = -1.0
var finished: bool = false

var status_label: Label3D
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


func _process(_delta: float) -> void:
	if run_active and not finished:
		run_timer += _delta
	_check_rings()
	_check_checkpoints()
	_check_fall()
	_update_status()


func _make_mat(color: Color) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.6
	mat.metallic = 0.35
	mat.metallic_specular = 0.5
	return mat


func _emissive(color: Color, strength: float) -> StandardMaterial3D:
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


func _platform(parent: Node3D, pos: Vector3, sz: Vector3, mat: StandardMaterial3D) -> void:
	_box(parent, pos, sz, mat)
	var body := StaticBody3D.new()
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = sz * S
	col.shape = shape
	body.position = pos * S
	body.add_child(col)
	parent.add_child(body)


func _add_ring(parent: Node3D, pos: Vector3, ring_radius: float, face_axis: String) -> void:
	var ring_root := Node3D.new()
	ring_root.position = pos * S
	parent.add_child(ring_root)

	var ring_mat = _emissive(RING_CYAN, 2.5)
	var rr: float = ring_radius * S
	var seg_count: int = 16
	for i in range(seg_count):
		var angle: float = float(i) / float(seg_count) * TAU
		var next_angle: float = float(i + 1) / float(seg_count) * TAU
		var mid_angle: float = (angle + next_angle) * 0.5
		var seg_len: float = rr * TAU / float(seg_count) * 1.1
		var sx: float = cos(mid_angle) * rr
		var sy: float = sin(mid_angle) * rr
		var seg_mi := MeshInstance3D.new()
		var seg_bm := BoxMesh.new()
		if face_axis == "z":
			seg_mi.position = Vector3(sx, sy, 0)
			seg_bm.size = Vector3(0.15, seg_len, 0.15)
		elif face_axis == "x":
			seg_mi.position = Vector3(0, sy, sx)
			seg_bm.size = Vector3(0.15, seg_len, 0.15)
		else:
			seg_mi.position = Vector3(sx, 0, sy)
			seg_bm.size = Vector3(0.15, 0.15, seg_len)
		seg_mi.mesh = seg_bm
		seg_mi.material_override = ring_mat
		ring_root.add_child(seg_mi)

	ring_areas.append({"pos": pos * S + parent.position, "radius": rr * 0.8, "collected": false})
	total_rings += 1


func _add_checkpoint(pos: Vector3) -> void:
	var sp: Vector3 = pos * S
	checkpoint_positions.append(sp)
	var cp := Node3D.new()
	cp.position = sp
	add_child(cp)
	var gmat = _emissive(CHECKPOINT_GOLD, 2.0)
	_box(cp, Vector3(-2, -0.05, 0), Vector3(4, 0.1, 0.1), gmat)
	_box(cp, Vector3(2, -0.05, 0), Vector3(0.1, 0.1, 4), gmat)
	_box(cp, Vector3(-2, -0.05, 0), Vector3(0.1, 0.1, 4), gmat)
	_box(cp, Vector3(0, -0.05, -2), Vector3(4, 0.1, 0.1), gmat)


func _build_course() -> void:
	var dk = _make_mat(HULL_DARK)
	var md = _make_mat(HULL_MID)
	var lt = _make_mat(HULL_LIGHT)
	var fl = _make_mat(FLOOR_LIGHT)
	var cyan_m = _emissive(CYAN, 2.0)
	var violet_m = _emissive(VIOLET, 1.5)
	var launch_m = _emissive(LAUNCH_BLUE, 1.5)
	var speed_m = _emissive(SPEED_GREEN, 1.5)

	# === SECTION 0: Start platform ===
	var s0 := Node3D.new()
	s0.name = "Start"
	add_child(s0)

	_platform(s0, Vector3(0, -0.25, 0), Vector3(8, 0.5, 8), fl)
	_box(s0, Vector3(0, 0.02, 0), Vector3(6, 0.04, 0.04), cyan_m)
	_box(s0, Vector3(0, 0.02, 0), Vector3(0.04, 0.04, 6), cyan_m)
	# Side rails
	_box(s0, Vector3(-4, 0.5, 0), Vector3(0.1, 1.0, 8), dk)
	_box(s0, Vector3(4, 0.5, 0), Vector3(0.1, 1.0, 8), dk)

	checkpoint_positions.append(Vector3(0, 1.5, 0) * S)

	# === SECTION 1: Gap jumps (increasing gaps, same height) ===
	var s1 := Node3D.new()
	s1.name = "GapJumps"
	s1.position = Vector3(0, 0, -10) * S
	add_child(s1)

	var gap_positions = [
		Vector3(0, 0, 0), Vector3(0, 0, -4), Vector3(0, 0, -9),
		Vector3(0, 0, -15), Vector3(0, 0, -22), Vector3(0, 0, -30),
	]
	var gap_sizes = [
		Vector3(4, 0.5, 3), Vector3(3.5, 0.5, 2.5), Vector3(3, 0.5, 2),
		Vector3(2.5, 0.5, 2), Vector3(2.5, 0.5, 1.5), Vector3(3, 0.5, 2),
	]
	for i in range(gap_positions.size()):
		var gp: Vector3 = gap_positions[i]
		var gs: Vector3 = gap_sizes[i]
		_platform(s1, gp + Vector3(0, -0.25, 0), gs, fl)
		_box(s1, gp + Vector3(0, 0.02, 0), Vector3(gs.x - 0.5, 0.04, 0.04), cyan_m)

	_add_ring(s1, Vector3(0, 1.5, -6.5), 1.5, "z")
	_add_ring(s1, Vector3(0, 1.5, -12), 1.5, "z")
	_add_ring(s1, Vector3(0, 1.5, -18.5), 1.3, "z")
	_add_ring(s1, Vector3(0, 1.5, -26), 1.2, "z")

	_add_checkpoint(Vector3(0, 1.5, -40))

	# === SECTION 2: Vertical climb (ascending platforms, staircase style) ===
	var s2 := Node3D.new()
	s2.name = "VerticalClimb"
	s2.position = Vector3(0, 0, -50) * S
	add_child(s2)

	var climb_steps = [
		Vector3(-2, 1, 0), Vector3(2, 2.5, -3), Vector3(-1, 4, -6),
		Vector3(2, 5.5, -8), Vector3(-2, 7, -5), Vector3(0, 8.5, -2),
		Vector3(2, 10, -4), Vector3(-1, 12, -7), Vector3(1, 14, -10),
	]
	for i in range(climb_steps.size()):
		var cs: Vector3 = climb_steps[i]
		var plat_sz = Vector3(2.5, 0.4, 2.5) if i < 5 else Vector3(2, 0.35, 2)
		_platform(s2, cs, plat_sz, fl)
		# Wall launch panels on alternating sides
		if i % 2 == 0 and i < 7:
			_platform(s2, cs + Vector3(-3.5, 1.5, 0), Vector3(0.5, 3, 2), launch_m)
		elif i < 7:
			_platform(s2, cs + Vector3(3.5, 1.5, 0), Vector3(0.5, 3, 2), launch_m)

	# Rings along the climb
	_add_ring(s2, Vector3(0, 3, -1.5), 1.2, "z")
	_add_ring(s2, Vector3(0, 6.5, -6.5), 1.2, "z")
	_add_ring(s2, Vector3(0, 11, -5), 1.0, "z")

	# Top platform
	_platform(s2, Vector3(0, 15.5, -10), Vector3(5, 0.5, 5), fl)
	_box(s2, Vector3(0, 15.78, -10), Vector3(3, 0.04, 0.04), cyan_m)

	_add_checkpoint(Vector3(0, 17, -60))

	# === SECTION 3: Speed tunnel (enclosed corridor, boost through) ===
	var s3 := Node3D.new()
	s3.name = "SpeedTunnel"
	s3.position = Vector3(0, 15.5, -60) * S
	add_child(s3)

	# Ramp down from climb height back to ground level
	_platform(s3, Vector3(0, -0.25, 2), Vector3(4, 0.5, 4), fl)

	# Long enclosed tunnel
	var tunnel_len: float = 40.0
	var tunnel_mid: float = -tunnel_len * 0.5
	_platform(s3, Vector3(0, -0.25 - 15.5, tunnel_mid - 2), Vector3(5, 0.5, tunnel_len), fl)
	_box(s3, Vector3(-2.75, 2 - 15.5, tunnel_mid - 2), Vector3(0.5, 4, tunnel_len), dk)
	_box(s3, Vector3(2.75, 2 - 15.5, tunnel_mid - 2), Vector3(0.5, 4, tunnel_len), dk)
	_box(s3, Vector3(0, 4.25 - 15.5, tunnel_mid - 2), Vector3(5, 0.5, tunnel_len), dk)

	# Speed boost lines on floor
	for i in range(20):
		var z_val: float = float(i) * 2.0 - 20.0 + tunnel_mid
		_box(s3, Vector3(0, 0.02 - 15.5, z_val), Vector3(4, 0.04, 0.08), speed_m)

	# Tunnel obstacles (narrow gaps, must weave)
	_box(s3, Vector3(-1.5, 1.5 - 15.5, tunnel_mid + 8), Vector3(2, 3, 0.4), md)
	_platform(s3, Vector3(-1.5, 1.5 - 15.5, tunnel_mid + 8), Vector3(2, 3, 0.4), md)
	_box(s3, Vector3(1.5, 1.5 - 15.5, tunnel_mid + 2), Vector3(2, 3, 0.4), md)
	_platform(s3, Vector3(1.5, 1.5 - 15.5, tunnel_mid + 2), Vector3(2, 3, 0.4), md)
	_box(s3, Vector3(0, 3 - 15.5, tunnel_mid - 4), Vector3(4, 1.5, 0.4), md)
	_platform(s3, Vector3(0, 3 - 15.5, tunnel_mid - 4), Vector3(4, 1.5, 0.4), md)
	_box(s3, Vector3(-1, 1.5 - 15.5, tunnel_mid - 10), Vector3(1.5, 3, 0.4), md)
	_platform(s3, Vector3(-1, 1.5 - 15.5, tunnel_mid - 10), Vector3(1.5, 3, 0.4), md)
	_box(s3, Vector3(1.5, 1.5 - 15.5, tunnel_mid - 16), Vector3(2.5, 3, 0.4), md)
	_platform(s3, Vector3(1.5, 1.5 - 15.5, tunnel_mid - 16), Vector3(2.5, 3, 0.4), md)

	# Rings in tunnel
	_add_ring(s3, Vector3(1, 1.5 - 15.5, tunnel_mid + 5), 1.0, "z")
	_add_ring(s3, Vector3(-1, 1.5 - 15.5, tunnel_mid - 1), 1.0, "z")
	_add_ring(s3, Vector3(0, 1.5 - 15.5, tunnel_mid - 7), 1.0, "z")
	_add_ring(s3, Vector3(1, 1.5 - 15.5, tunnel_mid - 13), 1.0, "z")

	# Ramp back down at end
	_platform(s3, Vector3(0, -0.25 - 15.5, tunnel_mid - tunnel_len * 0.5 - 2), Vector3(5, 0.5, 4), fl)

	_add_checkpoint(Vector3(0, 1.5, -60 - tunnel_len - 4))

	# === SECTION 4: Precision platforms (small targets, big gaps, varying heights) ===
	var s4 := Node3D.new()
	s4.name = "Precision"
	s4.position = Vector3(0, 0, -108) * S
	add_child(s4)

	var prec_plats = [
		{"pos": Vector3(0, 0, 0), "sz": Vector3(3, 0.4, 3)},
		{"pos": Vector3(3, 1, -5), "sz": Vector3(1.5, 0.35, 1.5)},
		{"pos": Vector3(-2, 2, -10), "sz": Vector3(1.5, 0.35, 1.5)},
		{"pos": Vector3(4, 0.5, -14), "sz": Vector3(1.2, 0.3, 1.2)},
		{"pos": Vector3(0, 3, -18), "sz": Vector3(1.2, 0.3, 1.2)},
		{"pos": Vector3(-3, 1.5, -22), "sz": Vector3(1.0, 0.3, 1.0)},
		{"pos": Vector3(2, 4, -25), "sz": Vector3(1.0, 0.3, 1.0)},
		{"pos": Vector3(-1, 2, -29), "sz": Vector3(1.0, 0.3, 1.0)},
		{"pos": Vector3(0, 0.5, -33), "sz": Vector3(1.5, 0.35, 1.5)},
		{"pos": Vector3(0, 0, -37), "sz": Vector3(3, 0.4, 3)},
	]
	for pp in prec_plats:
		_platform(s4, pp["pos"], pp["sz"], fl)
		var edge_sz: Vector3 = pp["sz"]
		_box(s4, pp["pos"] + Vector3(0, 0.02, 0), Vector3(edge_sz.x - 0.2, 0.04, 0.04), violet_m)

	# Rings between precision platforms
	_add_ring(s4, Vector3(1.5, 1.5, -7.5), 0.9, "z")
	_add_ring(s4, Vector3(1, 1.5, -16), 0.9, "z")
	_add_ring(s4, Vector3(-0.5, 3, -23.5), 0.8, "z")
	_add_ring(s4, Vector3(0, 1.5, -31), 0.8, "z")

	_add_checkpoint(Vector3(0, 1.5, -145))

	# === SECTION 5: Ring flythrough (open space, rings at angles) ===
	var s5 := Node3D.new()
	s5.name = "RingFlythrough"
	s5.position = Vector3(0, 0, -155) * S
	add_child(s5)

	# Start and end platforms
	_platform(s5, Vector3(0, -0.25, 0), Vector3(5, 0.5, 5), fl)
	_platform(s5, Vector3(0, -0.25, -50), Vector3(6, 0.5, 6), fl)

	# Large boundary walls (open air arena)
	_box(s5, Vector3(-15, 5, -25), Vector3(0.3, 12, 55), dk)
	_box(s5, Vector3(15, 5, -25), Vector3(0.3, 12, 55), dk)
	_box(s5, Vector3(0, 11, -25), Vector3(30, 0.3, 55), dk)

	# Rings at various positions and orientations in the open air
	var ring_configs = [
		{"pos": Vector3(0, 3, -6), "r": 2.0, "ax": "z"},
		{"pos": Vector3(3, 5, -12), "r": 1.8, "ax": "z"},
		{"pos": Vector3(-2, 2, -17), "r": 1.8, "ax": "z"},
		{"pos": Vector3(0, 7, -22), "r": 1.5, "ax": "z"},
		{"pos": Vector3(4, 4, -27), "r": 1.5, "ax": "x"},
		{"pos": Vector3(-3, 6, -32), "r": 1.5, "ax": "z"},
		{"pos": Vector3(0, 3, -37), "r": 1.3, "ax": "z"},
		{"pos": Vector3(2, 8, -41), "r": 1.3, "ax": "x"},
		{"pos": Vector3(-1, 5, -45), "r": 1.2, "ax": "z"},
	]
	for rc in ring_configs:
		_add_ring(s5, rc["pos"], rc["r"], rc["ax"])

	# Scattered floating platforms as rest points
	_platform(s5, Vector3(-4, 2, -15), Vector3(2, 0.3, 2), lt)
	_platform(s5, Vector3(5, 4, -25), Vector3(2, 0.3, 2), lt)
	_platform(s5, Vector3(-3, 6, -35), Vector3(2, 0.3, 2), lt)

	# Finish checkpoint
	_add_checkpoint(Vector3(0, 1.5, -205))

	# === FINISH ROOM ===
	var fin := Node3D.new()
	fin.name = "Finish"
	fin.position = Vector3(0, 0, -210) * S
	add_child(fin)

	_platform(fin, Vector3(0, -0.25, 0), Vector3(10, 0.5, 8), fl)
	_box(fin, Vector3(-5.25, 3, 0), Vector3(0.5, 6, 8), _make_mat(LAUNCH_BLUE))
	_box(fin, Vector3(5.25, 3, 0), Vector3(0.5, 6, 8), _make_mat(LAUNCH_BLUE))
	_box(fin, Vector3(0, 6.25, 0), Vector3(10, 0.5, 8), dk)
	_box(fin, Vector3(0, 3, 4.25), Vector3(10, 6, 0.5), dk)
	_box(fin, Vector3(0, 3, -4.25), Vector3(10, 6, 0.5), dk)

	var finish_label := Label3D.new()
	finish_label.text = "FINISH"
	finish_label.font_size = 72
	finish_label.position = Vector3(0, 4.5, 3.9) * S
	finish_label.modulate = CHECKPOINT_GOLD
	fin.add_child(finish_label)
	_box(fin, Vector3(0, 0.05, 0), Vector3(8, 0.1, 6), _emissive(CHECKPOINT_GOLD, 3.0))


func _build_kiosk() -> void:
	var kiosk_root := Node3D.new()
	kiosk_root.name = "ParkourKiosk"
	kiosk_root.position = Vector3(4.5, 0, 0) * S
	add_child(kiosk_root)

	var InteractiveKiosk = load("res://scripts/interactive_kiosk.gd")
	var kiosk = Node3D.new()
	kiosk.set_script(InteractiveKiosk)
	kiosk_root.add_child(kiosk)
	kiosk.setup("PARKOUR", VIOLET, 0.8, 0.6)

	kiosk.add_button("START", "start_run", 0, 0, 2, 0.35, 0.08)
	kiosk.add_button("RESET", "reset_run", 0, 1, 2, 0.35, 0.08)
	kiosk.add_button("RESPAWN", "respawn_start", 1, 0, 2, 0.35, 0.08)
	kiosk.add_button("FACILITY", "return_facility", 1, 1, 2, 0.35, 0.08)

	if kiosk.has_signal("kiosk_action"):
		kiosk.kiosk_action.connect(_on_kiosk_action)

	status_label = Label3D.new()
	status_label.font_size = 28
	status_label.position = Vector3(4.5, 2.8, -0.5) * S
	status_label.rotation_degrees = Vector3(0, 25, 0)
	status_label.modulate = CYAN
	status_label.text = "PARKOUR\nMovement Skill Course\n\nPress START to begin"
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
			parkour_action.emit("return_facility")


func _start_run() -> void:
	death_count = 0
	current_checkpoint = 0
	run_timer = 0.0
	run_active = true
	finished = false
	rings_collected = 0
	for i in range(ring_areas.size()):
		ring_areas[i]["collected"] = false
	_respawn_at_checkpoint(0)
	_haptic(0.5, 0.15)


func _reset_run() -> void:
	death_count = 0
	current_checkpoint = 0
	run_timer = 0.0
	run_active = false
	finished = false
	rings_collected = 0
	for i in range(ring_areas.size()):
		ring_areas[i]["collected"] = false
	_respawn_at_checkpoint(0)


func _respawn_at_checkpoint(idx: int) -> void:
	if idx < 0 or idx >= checkpoint_positions.size():
		return
	current_checkpoint = idx
	if player_ref:
		player_ref.respawn(checkpoint_positions[idx])
	_haptic(0.3, 0.1)


func _check_fall() -> void:
	if not player_ref or not run_active or finished:
		return
	if player_ref.global_position.y < -10 * S:
		death_count += 1
		_haptic(0.8, 0.2)
		_respawn_at_checkpoint(current_checkpoint)


func _check_rings() -> void:
	if not player_ref or not run_active or finished:
		return
	var ppos: Vector3 = player_ref.global_position
	for i in range(ring_areas.size()):
		if ring_areas[i]["collected"]:
			continue
		var rp: Vector3 = ring_areas[i]["pos"]
		var rr: float = ring_areas[i]["radius"]
		if ppos.distance_to(rp) < rr + 1.0:
			ring_areas[i]["collected"] = true
			rings_collected += 1
			_haptic(0.4, 0.1)


func _check_checkpoints() -> void:
	if not player_ref or not run_active or finished:
		return
	var ppos: Vector3 = player_ref.global_position
	for i in range(current_checkpoint + 1, checkpoint_positions.size()):
		var cp: Vector3 = checkpoint_positions[i]
		if ppos.distance_to(cp) < 5.0 * S:
			current_checkpoint = i
			_haptic(0.4, 0.15)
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
	var ring_str: String = "%d / %d" % [rings_collected, total_rings]
	var cp_str: String = "%d / %d" % [current_checkpoint, checkpoint_positions.size() - 1]

	if finished:
		var best_str: String = ""
		if best_time >= 0:
			best_str = "\nBest: %d:%04.1f" % [int(best_time) / 60, fmod(best_time, 60.0)]
		status_label.text = "PARKOUR COMPLETE!\n\nTime: %s\nRings: %s\nFalls: %d%s" % [time_str, ring_str, death_count, best_str]
		status_label.modulate = CHECKPOINT_GOLD
	elif run_active:
		status_label.text = "PARKOUR\n\nTime: %s\nRings: %s\nFalls: [%d]\nCheckpoint: %s" % [time_str, ring_str, death_count, cp_str]
		status_label.modulate = CYAN
	else:
		status_label.text = "PARKOUR\nMovement Skill Course\n\nPress START to begin"
		status_label.modulate = CYAN


func _haptic(amplitude: float, duration: float) -> void:
	var xr = XRServer.primary_interface
	if not xr:
		return
	for tracker in XRServer.get_trackers(XRServer.TRACKER_CONTROLLER).values():
		if tracker is XRControllerTracker:
			xr.trigger_haptic_pulse("haptic", tracker.name, 0, amplitude, duration, 0.0)
