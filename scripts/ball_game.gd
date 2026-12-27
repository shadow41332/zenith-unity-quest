extends Node3D

## Ball strike game system: free-moving ball, hand strikes, goals, bots, scoring.
## No grab-to-hold. Players strike/deflect with tracked hand velocity.
## Made by @g.u.tt

signal ball_scored(team: int)

const CYAN := Color(0.212, 0.859, 0.98)
const VIOLET := Color(0.788, 0.471, 1.0)
const ORANGE := Color(0.95, 0.55, 0.08)
const BALL_WHITE := Color(0.95, 0.95, 1.0)
const GOAL_GREEN := Color(0.15, 0.85, 0.3)

const BALL_RADIUS: float = 0.22
const BALL_MASS: float = 0.8
const BALL_DRAG: float = 0.3
const BALL_BOUNCE: float = 0.7
const STRIKE_MULT: float = 14.0
const STRIKE_MIN_SPEED: float = 0.8
const STRIKE_RANGE: float = 0.55
const STRIKE_COOLDOWN: float = 0.25
const GOAL_WIDTH: float = 6.0
const GOAL_HEIGHT: float = 4.0
const ARENA_HALF: float = 50.0

const MAX_BALL_SPEED: float = 20.0
const MAX_PLAYER_SPEED: float = 30.0
const MAX_HAND_SPEED: float = 25.0
const AC_CHECK_INTERVAL: float = 0.5
const MAX_TELEPORT_DIST: float = 8.0
const MAX_SCORE_PER_TEAM: int = 99

var ball: RigidBody3D
var ball_mesh: MeshInstance3D
var ball_trail: MeshInstance3D

var score := [0, 0]
var _auth_score := [0, 0]
var score_labels: Array[Label3D] = []
var center_score: Label3D

var left_hand_prev: Vector3 = Vector3.ZERO
var right_hand_prev: Vector3 = Vector3.ZERO
var left_cooldown: float = 0.0
var right_cooldown: float = 0.0

var bots: Array = []
var bot_meshes: Array = []
const BOT_COUNT: int = 3
const BOT_SPEED: float = 8.0
const BOT_STRIKE_RANGE: float = 1.2
const BOT_STRIKE_COOLDOWN: float = 1.0
const BOT_STRIKE_FORCE: float = 10.0

var player_ref: CharacterBody3D
var goal_areas: Array = []
var respawn_timer: float = 0.0
var ball_frozen: bool = false

var _ac_timer: float = 0.0
var _player_prev_pos: Vector3 = Vector3.ZERO
var _violations: int = 0
var _last_strike_frame: int = 0


func _ready() -> void:
	call_deferred("_find_player")
	_spawn_ball()
	_build_goals()
	_build_score_display()
	_spawn_bots()


func _find_player() -> void:
	var root = get_tree().root
	var main = root.get_child(root.get_child_count() - 1)
	if main.has_node("VRPlayer"):
		player_ref = main.get_node("VRPlayer")


func _mat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return m


func _emissive(c: Color, e: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.emission_enabled = true
	m.emission = c
	m.emission_energy_multiplier = e
	return m


func _spawn_ball() -> void:
	ball = RigidBody3D.new()
	ball.name = "StrikeBall"
	ball.mass = BALL_MASS
	ball.linear_damp = BALL_DRAG
	ball.angular_damp = 1.0
	ball.gravity_scale = 0.4
	ball.continuous_cd = true
	ball.collision_layer = 8
	ball.collision_mask = 1 | 8

	var col := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = BALL_RADIUS
	cyl.height = 0.08
	col.shape = cyl
	ball.add_child(col)

	var phys_mat := PhysicsMaterial.new()
	phys_mat.bounce = BALL_BOUNCE
	phys_mat.friction = 0.3
	ball.physics_material_override = phys_mat

	# Disc mesh (flat cylinder, like Orion Drift)
	ball_mesh = MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = BALL_RADIUS
	disc.bottom_radius = BALL_RADIUS
	disc.height = 0.08
	disc.radial_segments = 24
	disc.rings = 1
	ball_mesh.mesh = disc
	ball_mesh.material_override = _emissive(BALL_WHITE, 2.0)
	ball.add_child(ball_mesh)

	# Glowing center ring on the disc face
	var ring := MeshInstance3D.new()
	var ring_mesh := TorusMesh.new()
	ring_mesh.inner_radius = BALL_RADIUS * 0.4
	ring_mesh.outer_radius = BALL_RADIUS * 0.65
	ring_mesh.rings = 16
	ring_mesh.ring_segments = 12
	ring.mesh = ring_mesh
	ring.material_override = _emissive(CYAN, 3.0)
	ring.rotation_degrees.x = 90.0
	ball.add_child(ring)

	# Center dot
	var dot := MeshInstance3D.new()
	var dot_mesh := CylinderMesh.new()
	dot_mesh.top_radius = 0.04
	dot_mesh.bottom_radius = 0.04
	dot_mesh.height = 0.09
	dot_mesh.radial_segments = 8
	dot.mesh = dot_mesh
	dot.material_override = _emissive(ORANGE, 4.0)
	ball.add_child(dot)

	# Outer edge rim
	var rim := MeshInstance3D.new()
	var rim_mesh := TorusMesh.new()
	rim_mesh.inner_radius = BALL_RADIUS - 0.015
	rim_mesh.outer_radius = BALL_RADIUS + 0.005
	rim_mesh.rings = 24
	rim_mesh.ring_segments = 8
	rim.mesh = rim_mesh
	rim.material_override = _emissive(CYAN, 2.0)
	rim.rotation_degrees.x = 90.0
	ball.add_child(rim)

	# Trail indicator
	ball_trail = MeshInstance3D.new()
	var tbm := BoxMesh.new()
	tbm.size = Vector3(0.06, 0.06, 0.4)
	ball_trail.mesh = tbm
	ball_trail.material_override = _emissive(CYAN, 1.5)
	ball_trail.visible = false
	ball.add_child(ball_trail)

	ball.position = Vector3(0, 2.0, 0)
	add_child(ball)


func _build_goals() -> void:
	# Team A goal (cyan, negative X side)
	_build_one_goal(Vector3(-ARENA_HALF + 1.0, GOAL_HEIGHT * 0.5 + 0.5, 0), 0, CYAN)
	# Team B goal (violet, positive X side)
	_build_one_goal(Vector3(ARENA_HALF - 1.0, GOAL_HEIGHT * 0.5 + 0.5, 0), 1, VIOLET)


func _build_one_goal(pos: Vector3, team: int, color: Color) -> void:
	var goal_root := Node3D.new()
	goal_root.name = "Goal_%d" % team
	goal_root.position = pos
	add_child(goal_root)

	var frame_mat = _emissive(color, 2.0)
	var back_mat = _emissive(color.darkened(0.6), 0.5)
	var beam: float = 0.15

	# Goal frame (U-shape: two posts + crossbar)
	var hw: float = GOAL_WIDTH * 0.5
	var hh: float = GOAL_HEIGHT * 0.5

	# Left post
	var lp := MeshInstance3D.new()
	var lpm := BoxMesh.new()
	lpm.size = Vector3(beam, GOAL_HEIGHT, beam)
	lp.mesh = lpm
	lp.material_override = frame_mat
	lp.position = Vector3(0, 0, -hw)
	goal_root.add_child(lp)

	# Right post
	var rp := MeshInstance3D.new()
	var rpm := BoxMesh.new()
	rpm.size = Vector3(beam, GOAL_HEIGHT, beam)
	rp.mesh = rpm
	rp.material_override = frame_mat
	rp.position = Vector3(0, 0, hw)
	goal_root.add_child(rp)

	# Crossbar
	var cb := MeshInstance3D.new()
	var cbm := BoxMesh.new()
	cbm.size = Vector3(beam, beam, GOAL_WIDTH)
	cb.mesh = cbm
	cb.material_override = frame_mat
	cb.position = Vector3(0, hh, 0)
	goal_root.add_child(cb)

	# Bottom bar
	var bb := MeshInstance3D.new()
	var bbm := BoxMesh.new()
	bbm.size = Vector3(beam, beam, GOAL_WIDTH)
	bb.mesh = bbm
	bb.material_override = frame_mat
	bb.position = Vector3(0, -hh, 0)
	goal_root.add_child(bb)

	# Back net (semi-transparent panel)
	var net := MeshInstance3D.new()
	var nm := BoxMesh.new()
	nm.size = Vector3(0.05, GOAL_HEIGHT, GOAL_WIDTH)
	net.mesh = nm
	net.material_override = back_mat
	var net_x: float = -0.5 if team == 0 else 0.5
	net.position = Vector3(net_x, 0, 0)
	goal_root.add_child(net)

	# Store goal data for scoring checks
	goal_areas.append({
		"pos": pos,
		"team": team,
		"half_w": GOAL_WIDTH * 0.5,
		"half_h": GOAL_HEIGHT * 0.5,
	})


func _build_score_display() -> void:
	# Center scoreboard above the arena
	center_score = Label3D.new()
	center_score.font_size = 64
	center_score.pixel_size = 0.002
	center_score.position = Vector3(0, 12.0, -ARENA_HALF + 2)
	center_score.modulate = ORANGE
	center_score.text = "0 - 0"
	center_score.outline_size = 0
	add_child(center_score)

	# Team A score
	var sa := Label3D.new()
	sa.font_size = 48
	sa.pixel_size = 0.002
	sa.position = Vector3(-6, 12.0, -ARENA_HALF + 2)
	sa.modulate = CYAN
	sa.text = "TEAM A: 0"
	sa.outline_size = 0
	add_child(sa)
	score_labels.append(sa)

	# Team B score
	var sb := Label3D.new()
	sb.font_size = 48
	sb.pixel_size = 0.002
	sb.position = Vector3(6, 12.0, -ARENA_HALF + 2)
	sb.modulate = VIOLET
	sb.text = "TEAM B: 0"
	sb.outline_size = 0
	add_child(sb)
	score_labels.append(sb)


func _spawn_bots() -> void:
	var bot_colors = [CYAN, VIOLET, CYAN, VIOLET, CYAN, VIOLET]
	var bot_teams = [0, 1, 0, 1, 0, 1]
	var bot_positions = [
		Vector3(-20, 1.5, -10),
		Vector3(20, 1.5, -10),
		Vector3(-20, 1.5, 10),
		Vector3(20, 1.5, 10),
		Vector3(-30, 1.5, 0),
		Vector3(30, 1.5, 0),
	]

	for i in range(BOT_COUNT * 2):
		var bot_data = {
			"team": bot_teams[i],
			"pos": bot_positions[i],
			"target": Vector3.ZERO,
			"cooldown": randf() * BOT_STRIKE_COOLDOWN,
			"role": "chase" if i % 2 == 0 else "defend",
			"wander_timer": randf() * 3.0,
		}
		bots.append(bot_data)

		# Bot visual: torso + head (legless like player)
		var bot_root := Node3D.new()
		bot_root.name = "Bot_%d" % i
		bot_root.position = bot_positions[i]
		add_child(bot_root)

		var body_mi := MeshInstance3D.new()
		var body_bm := BoxMesh.new()
		body_bm.size = Vector3(0.4, 0.6, 0.3)
		body_mi.mesh = body_bm
		body_mi.material_override = _mat(bot_colors[i].darkened(0.3))
		body_mi.position = Vector3(0, 0, 0)
		bot_root.add_child(body_mi)

		# Head
		var head_mi := MeshInstance3D.new()
		var head_sm := SphereMesh.new()
		head_sm.radius = 0.15
		head_sm.height = 0.3
		head_sm.radial_segments = 8
		head_sm.rings = 4
		head_mi.mesh = head_sm
		head_mi.material_override = _mat(bot_colors[i])
		head_mi.position = Vector3(0, 0.45, 0)
		bot_root.add_child(head_mi)

		# Arms (for striking visual)
		for side in [-1.0, 1.0]:
			var arm := MeshInstance3D.new()
			var arm_bm := BoxMesh.new()
			arm_bm.size = Vector3(0.12, 0.4, 0.12)
			arm.mesh = arm_bm
			arm.material_override = _mat(bot_colors[i].darkened(0.2))
			arm.position = Vector3(side * 0.3, -0.1, 0)
			bot_root.add_child(arm)

		# Nametag
		var tag := Label3D.new()
		tag.text = "BOT-%d" % (i + 1)
		tag.font_size = 18
		tag.pixel_size = 0.001
		tag.position = Vector3(0, 0.75, 0)
		tag.modulate = bot_colors[i]
		tag.outline_size = 0
		tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		bot_root.add_child(tag)

		bot_meshes.append(bot_root)


func _process(delta: float) -> void:
	left_cooldown = maxf(0.0, left_cooldown - delta)
	right_cooldown = maxf(0.0, right_cooldown - delta)

	if ball_frozen:
		respawn_timer -= delta
		if respawn_timer <= 0:
			_reset_ball()
		return

	_enforce_ball_speed_cap()
	_check_hand_strikes(delta)
	_update_bots(delta)
	_check_goals()
	_update_ball_trail()
	_clamp_ball()
	_ac_timer += delta
	if _ac_timer >= AC_CHECK_INTERVAL:
		_ac_timer = 0.0
		_anticheat_tick()


func _check_hand_strikes(delta: float) -> void:
	if not player_ref:
		return

	var left_hand = player_ref.get_node_or_null("XROrigin3D/LeftHand")
	var right_hand = player_ref.get_node_or_null("XROrigin3D/RightHand")

	if left_hand and left_cooldown <= 0.0:
		var lp: Vector3 = left_hand.global_position
		var lv: Vector3 = (lp - left_hand_prev) / maxf(delta, 0.001)
		left_hand_prev = lp
		if lv.length() > STRIKE_MIN_SPEED and lp.distance_to(ball.global_position) < STRIKE_RANGE:
			_strike_ball(lv)
			left_cooldown = STRIKE_COOLDOWN
			_haptic_strike(left_hand)

	if right_hand and right_cooldown <= 0.0:
		var rp: Vector3 = right_hand.global_position
		var rv: Vector3 = (rp - right_hand_prev) / maxf(delta, 0.001)
		right_hand_prev = rp
		if rv.length() > STRIKE_MIN_SPEED and rp.distance_to(ball.global_position) < STRIKE_RANGE:
			_strike_ball(rv)
			right_cooldown = STRIKE_COOLDOWN
			_haptic_strike(right_hand)


func _strike_ball(hand_vel: Vector3) -> void:
	var frame := Engine.get_process_frames()
	if frame - _last_strike_frame < 3:
		return
	_last_strike_frame = frame

	var clamped_vel := hand_vel
	if clamped_vel.length() > MAX_HAND_SPEED:
		clamped_vel = clamped_vel.normalized() * MAX_HAND_SPEED

	var dir: Vector3 = clamped_vel.normalized()
	var power: float = clampf(clamped_vel.length(), 1.0, 12.0)
	var impulse: Vector3 = dir * power * STRIKE_MULT

	ball.apply_central_impulse(impulse)
	_enforce_ball_speed_cap()

	ball_mesh.material_override = _emissive(ORANGE, 4.0)
	get_tree().create_timer(0.1).timeout.connect(func():
		if is_instance_valid(ball_mesh):
			ball_mesh.material_override = _emissive(BALL_WHITE, 2.0)
	)


func _haptic_strike(hand: Node3D) -> void:
	if hand is XRController3D:
		var haptic_name: String = "haptic_left" if "Left" in hand.name else "haptic_right"
		hand.trigger_haptic_pulse(haptic_name, 0.0, 0.8, 0.15, 0.0)


func _update_bots(delta: float) -> void:
	var ball_pos: Vector3 = ball.global_position
	var ball_vel: Vector3 = ball.linear_velocity

	for i in range(bots.size()):
		var bot = bots[i]
		var bot_node = bot_meshes[i]
		bot["cooldown"] = maxf(0.0, bot["cooldown"] - delta)
		bot["wander_timer"] -= delta

		var current_pos: Vector3 = bot_node.global_position
		var target: Vector3

		if bot["role"] == "chase":
			# Chasers go toward the ball but offset slightly to not all stack
			var offset := Vector3(sin(float(i) * 1.5) * 3.0, 0, cos(float(i) * 1.5) * 3.0)
			target = ball_pos + offset
			target.y = clampf(ball_pos.y, 0.5, 8.0)
		else:
			# Defenders stay near their own goal, intercept
			var goal_x: float = -35.0 if bot["team"] == 0 else 35.0
			target = Vector3(goal_x, 1.5, clampf(ball_pos.z, -15.0, 15.0))
			# Rush toward ball if it's in their half
			var ball_in_half: bool = (bot["team"] == 0 and ball_pos.x < 0) or (bot["team"] == 1 and ball_pos.x > 0)
			if ball_in_half and ball_pos.distance_to(current_pos) < 20.0:
				target = ball_pos

		# Wander variation
		if bot["wander_timer"] <= 0:
			bot["wander_timer"] = randf_range(1.5, 4.0)
			target += Vector3(randf_range(-3, 3), 0, randf_range(-3, 3))

		# Move toward target
		var move_dir: Vector3 = (target - current_pos)
		move_dir.y *= 0.3
		if move_dir.length() > 0.5:
			var step: Vector3 = move_dir.normalized() * BOT_SPEED * delta
			bot_node.position += step
			# Face movement direction
			if move_dir.length() > 1.0:
				bot_node.look_at(bot_node.position + Vector3(move_dir.x, 0, move_dir.z).normalized(), Vector3.UP)

		# Clamp to arena
		bot_node.position.x = clampf(bot_node.position.x, -ARENA_HALF + 2, ARENA_HALF - 2)
		bot_node.position.z = clampf(bot_node.position.z, -ARENA_HALF + 2, ARENA_HALF - 2)
		bot_node.position.y = clampf(bot_node.position.y, 0.5, 10.0)

		# Strike the ball if close enough
		if bot["cooldown"] <= 0 and current_pos.distance_to(ball_pos) < BOT_STRIKE_RANGE:
			# Aim toward opponent's goal with some randomness
			var goal_target: Vector3
			if bot["team"] == 0:
				goal_target = Vector3(ARENA_HALF - 1, randf_range(1.5, GOAL_HEIGHT), randf_range(-GOAL_WIDTH * 0.3, GOAL_WIDTH * 0.3))
			else:
				goal_target = Vector3(-ARENA_HALF + 1, randf_range(1.5, GOAL_HEIGHT), randf_range(-GOAL_WIDTH * 0.3, GOAL_WIDTH * 0.3))

			var strike_dir: Vector3 = (goal_target - ball_pos).normalized()
			# Add some inaccuracy
			strike_dir += Vector3(randf_range(-0.15, 0.15), randf_range(-0.1, 0.1), randf_range(-0.15, 0.15))
			strike_dir = strike_dir.normalized()

			ball.apply_central_impulse(strike_dir * BOT_STRIKE_FORCE)
			bot["cooldown"] = BOT_STRIKE_COOLDOWN + randf_range(0, 0.5)

			# Flash ball
			ball_mesh.material_override = _emissive(VIOLET if bot["team"] == 1 else CYAN, 4.0)
			get_tree().create_timer(0.1).timeout.connect(func():
				if is_instance_valid(ball_mesh):
					ball_mesh.material_override = _emissive(BALL_WHITE, 2.0)
			)


func _check_goals() -> void:
	var bp: Vector3 = ball.global_position
	for ga in goal_areas:
		var gp: Vector3 = ga["pos"]
		var hw: float = ga["half_w"]
		var hh: float = ga["half_h"]
		var team: int = ga["team"]

		# Check if ball is inside goal volume
		var x_check: bool = false
		if team == 0:
			x_check = bp.x < gp.x + 1.0
		else:
			x_check = bp.x > gp.x - 1.0

		if x_check and abs(bp.z - gp.z) < hw and abs(bp.y - gp.y) < hh:
			# Score for the OTHER team
			var scoring_team: int = 1 if team == 0 else 0
			_on_score(scoring_team)
			return


func _on_score(team: int) -> void:
	_auth_score[team] += 1
	score[team] = _auth_score[team]
	ball_scored.emit(team)
	_update_score_display()
	_freeze_ball()
	_haptic_goal()


func _freeze_ball() -> void:
	ball_frozen = true
	respawn_timer = 2.0
	ball.linear_velocity = Vector3.ZERO
	ball.angular_velocity = Vector3.ZERO
	ball.freeze = true
	# Flash ball gold
	ball_mesh.material_override = _emissive(Color(1, 0.85, 0.2), 5.0)


func _reset_ball() -> void:
	ball_frozen = false
	ball.freeze = false
	ball.global_position = Vector3(0, 3.0, 0)
	ball.linear_velocity = Vector3.ZERO
	ball.angular_velocity = Vector3.ZERO
	ball_mesh.material_override = _emissive(BALL_WHITE, 2.0)


func _update_score_display() -> void:
	center_score.text = "%d - %d" % [score[0], score[1]]
	if score_labels.size() >= 2:
		score_labels[0].text = "TEAM A: %d" % score[0]
		score_labels[1].text = "TEAM B: %d" % score[1]


func _update_ball_trail() -> void:
	var vel: Vector3 = ball.linear_velocity
	var speed: float = vel.length()
	if speed > 2.0:
		ball_trail.visible = true
		ball_trail.look_at(ball.global_position + vel.normalized(), Vector3.UP)
		var trail_len: float = clampf(speed * 0.05, 0.1, 1.0)
		var tbm = ball_trail.mesh as BoxMesh
		if tbm:
			tbm.size.z = trail_len
		ball_trail.position = -vel.normalized() * (BALL_RADIUS + trail_len * 0.5)
	else:
		ball_trail.visible = false


func _clamp_ball() -> void:
	var bp: Vector3 = ball.global_position
	var clamped := false
	if abs(bp.x) > ARENA_HALF - BALL_RADIUS:
		bp.x = sign(bp.x) * (ARENA_HALF - BALL_RADIUS)
		ball.linear_velocity.x *= -BALL_BOUNCE
		clamped = true
	if abs(bp.z) > ARENA_HALF - BALL_RADIUS:
		bp.z = sign(bp.z) * (ARENA_HALF - BALL_RADIUS)
		ball.linear_velocity.z *= -BALL_BOUNCE
		clamped = true
	if bp.y > 20.0:
		bp.y = 20.0
		ball.linear_velocity.y *= -BALL_BOUNCE
		clamped = true
	if clamped:
		ball.global_position = bp


func _haptic_goal() -> void:
	if not player_ref:
		return
	for hn in ["XROrigin3D/LeftHand", "XROrigin3D/RightHand"]:
		var h = player_ref.get_node_or_null(hn)
		if h and h is XRController3D:
			var haptic_name: String = "haptic_left" if "Left" in hn else "haptic_right"
			h.trigger_haptic_pulse(haptic_name, 0.0, 1.0, 0.3, 0.0)


func reset_game() -> void:
	score = [0, 0]
	_auth_score = [0, 0]
	_violations = 0
	_update_score_display()
	_reset_ball()


func get_score() -> Array:
	return _auth_score


func _enforce_ball_speed_cap() -> void:
	if not is_instance_valid(ball):
		return
	var vel: Vector3 = ball.linear_velocity
	var speed: float = vel.length()
	if speed > MAX_BALL_SPEED:
		ball.linear_velocity = vel.normalized() * MAX_BALL_SPEED


func _anticheat_tick() -> void:
	_ac_validate_score()
	_ac_validate_ball()
	_ac_validate_player()


func _ac_validate_score() -> void:
	if score[0] != _auth_score[0] or score[1] != _auth_score[1]:
		score[0] = _auth_score[0]
		score[1] = _auth_score[1]
		_update_score_display()
		_violations += 1

	for i in range(2):
		if _auth_score[i] < 0:
			_auth_score[i] = 0
		if _auth_score[i] > MAX_SCORE_PER_TEAM:
			_auth_score[i] = MAX_SCORE_PER_TEAM


func _ac_validate_ball() -> void:
	if not is_instance_valid(ball):
		return
	_enforce_ball_speed_cap()

	var bp: Vector3 = ball.global_position
	if bp.length() > ARENA_HALF * 3.0 or bp.y < -10.0 or bp.y > 50.0:
		_reset_ball()
		_violations += 1

	if ball.mass != BALL_MASS:
		ball.mass = BALL_MASS
		_violations += 1
	if ball.gravity_scale < 0.0 or ball.gravity_scale > 1.0:
		ball.gravity_scale = 0.4
		_violations += 1


func _ac_validate_player() -> void:
	if not player_ref:
		return

	var pos: Vector3 = player_ref.global_position
	if _player_prev_pos != Vector3.ZERO:
		var dist: float = pos.distance_to(_player_prev_pos)
		var max_dist: float = MAX_PLAYER_SPEED * AC_CHECK_INTERVAL * 1.5
		if dist > max_dist and dist > MAX_TELEPORT_DIST:
			player_ref.global_position = _player_prev_pos
			_violations += 1
	_player_prev_pos = pos

	if pos.length() > ARENA_HALF * 2.5:
		player_ref.global_position = Vector3(0, 2.0, 0)
		_violations += 1
