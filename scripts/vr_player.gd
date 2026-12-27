extends CharacterBody3D

## VR Player: articulated robot body visible in first person.
## Robot hands with forearms, wrist joints, palm, finger segments.
## Made by @g.u.tt

@onready var xr_origin: XROrigin3D = $XROrigin3D
@onready var xr_camera: XRCamera3D = $XROrigin3D/XRCamera3D
@onready var left_hand: XRController3D = $XROrigin3D/LeftHand
@onready var right_hand: XRController3D = $XROrigin3D/RightHand
@onready var left_ray: RayCast3D = $XROrigin3D/LeftHand/GrabRay
@onready var right_ray: RayCast3D = $XROrigin3D/RightHand/GrabRay
@onready var body_collider: CollisionShape3D = $BodyCollider

var vel: Vector3 = Vector3.ZERO
var energy: float = 1.0
var grip_stamina: float = 1.0
var is_gripping_left: bool = false
var is_gripping_right: bool = false
var is_boosting: bool = false
var is_braking: bool = false

var grip_point_left: Vector3 = Vector3.ZERO
var grip_normal_left: Vector3 = Vector3.ZERO
var grip_point_right: Vector3 = Vector3.ZERO
var grip_normal_right: Vector3 = Vector3.ZERO
var grip_active_left: bool = false
var grip_active_right: bool = false

var prev_left_pos: Vector3 = Vector3.ZERO
var prev_right_pos: Vector3 = Vector3.ZERO
var left_hand_vel: Vector3 = Vector3.ZERO
var right_hand_vel: Vector3 = Vector3.ZERO

var torso_mesh: MeshInstance3D
var chest_accent_l: MeshInstance3D
var chest_accent_r: MeshInstance3D

const GRAVITY: float = 14.0
const AIR_DRAG: float = 0.15
const GROUND_DRAG: float = 1.8
const BRAKE_DRAG: float = 8.0
const GROUND_ACCEL: float = 18.0
const BOOST_ACCEL: float = 24.0
const BOOST_DRAIN: float = 0.22
const ENERGY_REGEN: float = 0.14
const ENERGY_REGEN_GRIP: float = 0.28
const ENERGY_REGEN_BRAKE: float = 0.20
const GRIP_DRAIN: float = 0.35
const GRIP_REGEN: float = 0.45
const LAUNCH_POWER: float = 11.5
const HAND_PULL_MULT: float = 8.0
const MAX_SPEED: float = 24.0
const MAX_GROUND_SPEED: float = 12.0
const WALL_RUN_PRESERVE: float = 0.92
const BOOST_LIFT: float = 10.0
const CARVE_PRESERVE: float = 0.95

const CYAN := Color(0.212, 0.859, 0.98)
const VIOLET := Color(0.788, 0.471, 1.0)
const BODY_DARK := Color(0.04, 0.06, 0.1)
const BODY_MID := Color(0.08, 0.12, 0.18)
const ACCENT_GLOW := Color(0.15, 0.6, 0.85)


func _ready() -> void:
	_build_robot_hand(left_hand, CYAN, true)
	_build_robot_hand(right_hand, VIOLET, false)
	_build_torso()

	if left_ray:
		left_ray.collision_mask = 1 | 2 | 4
		left_ray.target_position = Vector3(0, 0, -2.0)
	if right_ray:
		right_ray.collision_mask = 1 | 2 | 4
		right_ray.target_position = Vector3(0, 0, -2.0)


func _make_mat(color: Color) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return mat


func _build_robot_hand(hand: XRController3D, accent: Color, is_left: bool) -> void:
	if not hand:
		return

	var dark_mat := _make_mat(BODY_DARK)
	var mid_mat := _make_mat(BODY_MID)
	var accent_mat := _make_mat(accent)

	# Forearm cylinder
	var forearm := MeshInstance3D.new()
	var fa_mesh := CylinderMesh.new()
	fa_mesh.top_radius = 0.025
	fa_mesh.bottom_radius = 0.03
	fa_mesh.height = 0.18
	fa_mesh.radial_segments = 8
	forearm.mesh = fa_mesh
	forearm.position = Vector3(0, 0, 0.1)
	forearm.rotation_degrees.x = 90.0
	forearm.set_surface_override_material(0, mid_mat)
	hand.add_child(forearm)

	# Forearm accent strip
	var fa_strip := MeshInstance3D.new()
	var fas_mesh := BoxMesh.new()
	fas_mesh.size = Vector3(0.006, 0.17, 0.004)
	fa_strip.mesh = fas_mesh
	fa_strip.position = Vector3(0, 0.028, 0.1)
	fa_strip.rotation_degrees.x = 90.0
	fa_strip.set_surface_override_material(0, accent_mat)
	hand.add_child(fa_strip)

	# Wrist joint sphere
	var wrist := MeshInstance3D.new()
	var ws_mesh := SphereMesh.new()
	ws_mesh.radius = 0.028
	ws_mesh.height = 0.056
	ws_mesh.radial_segments = 8
	ws_mesh.rings = 4
	wrist.mesh = ws_mesh
	wrist.set_surface_override_material(0, dark_mat)
	hand.add_child(wrist)

	# Palm box
	var palm := MeshInstance3D.new()
	var pm := BoxMesh.new()
	pm.size = Vector3(0.065, 0.025, 0.07)
	palm.mesh = pm
	palm.position = Vector3(0, -0.005, -0.04)
	palm.set_surface_override_material(0, mid_mat)
	hand.add_child(palm)

	# Palm accent line
	var palm_line := MeshInstance3D.new()
	var plm := BoxMesh.new()
	plm.size = Vector3(0.06, 0.004, 0.065)
	palm_line.mesh = plm
	palm_line.position = Vector3(0, 0.01, -0.04)
	palm_line.set_surface_override_material(0, accent_mat)
	hand.add_child(palm_line)

	# Knuckle bar
	var knuckle := MeshInstance3D.new()
	var km := BoxMesh.new()
	km.size = Vector3(0.07, 0.018, 0.015)
	knuckle.mesh = km
	knuckle.position = Vector3(0, 0, -0.08)
	knuckle.set_surface_override_material(0, dark_mat)
	hand.add_child(knuckle)

	# Fingers: 4 segments + thumb
	var finger_positions := [
		Vector3(-0.022, 0.0, -0.095),
		Vector3(-0.007, 0.0, -0.098),
		Vector3(0.007, 0.0, -0.098),
		Vector3(0.022, 0.0, -0.095),
	]
	for fp in finger_positions:
		# Finger segment
		var finger := MeshInstance3D.new()
		var fm := BoxMesh.new()
		fm.size = Vector3(0.012, 0.012, 0.035)
		finger.mesh = fm
		finger.position = fp
		finger.set_surface_override_material(0, mid_mat)
		hand.add_child(finger)
		# Fingertip
		var tip := MeshInstance3D.new()
		var tm := SphereMesh.new()
		tm.radius = 0.006
		tm.height = 0.012
		tm.radial_segments = 4
		tm.rings = 2
		tip.mesh = tm
		tip.position = fp + Vector3(0, 0, -0.02)
		tip.set_surface_override_material(0, accent_mat)
		hand.add_child(tip)

	# Thumb
	var thumb_x := -0.038 if is_left else 0.038
	var thumb := MeshInstance3D.new()
	var thm := BoxMesh.new()
	thm.size = Vector3(0.014, 0.014, 0.03)
	thumb.mesh = thm
	thumb.position = Vector3(thumb_x, -0.005, -0.035)
	thumb.rotation_degrees.y = 30.0 if is_left else -30.0
	thumb.set_surface_override_material(0, mid_mat)
	hand.add_child(thumb)

	var thumb_tip := MeshInstance3D.new()
	var ttm := SphereMesh.new()
	ttm.radius = 0.007
	ttm.height = 0.014
	ttm.radial_segments = 4
	ttm.rings = 2
	thumb_tip.mesh = ttm
	thumb_tip.position = Vector3(thumb_x, -0.005, -0.055)
	thumb_tip.set_surface_override_material(0, accent_mat)
	hand.add_child(thumb_tip)

	# Carving orb (glowing sphere on the palm, Orion Drift style)
	var orb := MeshInstance3D.new()
	var orb_mesh := SphereMesh.new()
	orb_mesh.radius = 0.035
	orb_mesh.height = 0.07
	orb_mesh.radial_segments = 12
	orb_mesh.rings = 6
	orb.mesh = orb_mesh
	orb.position = Vector3(0, -0.01, -0.04)
	var orb_mat := StandardMaterial3D.new()
	orb_mat.albedo_color = accent
	orb_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	orb_mat.emission_enabled = true
	orb_mat.emission = accent
	orb_mat.emission_energy_multiplier = 2.5
	orb.set_surface_override_material(0, orb_mat)
	orb.name = "CarvingOrb"
	hand.add_child(orb)

	# Orb ring (torus around the orb)
	var orb_ring := MeshInstance3D.new()
	var oring := TorusMesh.new()
	oring.inner_radius = 0.03
	oring.outer_radius = 0.042
	oring.rings = 12
	oring.ring_segments = 8
	orb_ring.mesh = oring
	orb_ring.position = Vector3(0, -0.01, -0.04)
	orb_ring.rotation_degrees.x = 90.0
	var ring_mat := StandardMaterial3D.new()
	ring_mat.albedo_color = Color(accent.r * 0.6, accent.g * 0.6, accent.b * 0.6)
	ring_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ring_mat.emission_enabled = true
	ring_mat.emission = accent
	ring_mat.emission_energy_multiplier = 1.0
	orb_ring.set_surface_override_material(0, ring_mat)
	hand.add_child(orb_ring)

	# Pointer line (thinner, starts from palm)
	var line := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.0015
	cyl.bottom_radius = 0.0015
	cyl.height = 3.0
	cyl.radial_segments = 4
	line.mesh = cyl
	line.position = Vector3(0, 0, -1.5)
	line.rotation_degrees.x = 90.0
	var lmat := _make_mat(Color(accent.r * 0.5, accent.g * 0.5, accent.b * 0.5))
	line.set_surface_override_material(0, lmat)
	hand.add_child(line)


func _build_torso() -> void:
	# Torso visible when player looks down
	torso_mesh = MeshInstance3D.new()
	var tm := BoxMesh.new()
	tm.size = Vector3(0.28, 0.35, 0.16)
	torso_mesh.mesh = tm
	torso_mesh.position = Vector3(0, -0.35, 0.02)
	torso_mesh.set_surface_override_material(0, _make_mat(BODY_DARK))

	var cam := xr_camera if xr_camera else $XROrigin3D/XRCamera3D
	if cam:
		cam.add_child(torso_mesh)

	# Chest accent lines (cyan stripes down front)
	chest_accent_l = MeshInstance3D.new()
	var cal := BoxMesh.new()
	cal.size = Vector3(0.005, 0.3, 0.005)
	chest_accent_l.mesh = cal
	chest_accent_l.position = Vector3(-0.06, -0.35, -0.075)
	chest_accent_l.set_surface_override_material(0, _make_mat(CYAN))
	if cam:
		cam.add_child(chest_accent_l)

	chest_accent_r = MeshInstance3D.new()
	var car := BoxMesh.new()
	car.size = Vector3(0.005, 0.3, 0.005)
	chest_accent_r.mesh = car
	chest_accent_r.position = Vector3(0.06, -0.35, -0.075)
	chest_accent_r.set_surface_override_material(0, _make_mat(VIOLET))
	if cam:
		cam.add_child(chest_accent_r)

	# Collar ring
	var collar := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.08
	cm.bottom_radius = 0.08
	cm.height = 0.02
	cm.radial_segments = 10
	collar.mesh = cm
	collar.position = Vector3(0, -0.17, 0.02)
	collar.set_surface_override_material(0, _make_mat(BODY_MID))
	if cam:
		cam.add_child(collar)


func _physics_process(delta: float) -> void:
	_track_hand_velocities(delta)
	_process_grip(delta)
	_process_movement(delta)
	_process_turning(delta)
	move_and_slide()
	vel = velocity
	if is_on_floor():
		vel.y = maxf(vel.y, 0.0)


func _track_hand_velocities(delta: float) -> void:
	if delta <= 0.0:
		return
	var left_pos := left_hand.global_position
	var right_pos := right_hand.global_position
	left_hand_vel = (left_pos - prev_left_pos) / delta
	right_hand_vel = (right_pos - prev_right_pos) / delta
	prev_left_pos = left_pos
	prev_right_pos = right_pos


func _process_grip(delta: float) -> void:
	var gripping := is_gripping_left or is_gripping_right
	grip_stamina = clampf(grip_stamina + (GRIP_REGEN if not gripping else -GRIP_DRAIN) * delta, 0.0, 1.0)

	var left_squeeze := left_hand.get_float("grip_left") if left_hand else 0.0
	if left_squeeze > 0.6 and grip_stamina > 0.01:
		if not grip_active_left and left_ray.is_colliding():
			grip_active_left = true
			grip_point_left = left_ray.get_collision_point()
			grip_normal_left = left_ray.get_collision_normal()
			is_gripping_left = true
			_haptic(left_hand, 0.4, 0.1)
	else:
		if grip_active_left:
			_launch_from_grip(left_hand_vel, grip_normal_left)
		grip_active_left = false
		is_gripping_left = false

	var right_squeeze := right_hand.get_float("grip_right") if right_hand else 0.0
	if right_squeeze > 0.6 and grip_stamina > 0.01:
		if not grip_active_right and right_ray.is_colliding():
			grip_active_right = true
			grip_point_right = right_ray.get_collision_point()
			grip_normal_right = right_ray.get_collision_normal()
			is_gripping_right = true
			_haptic(right_hand, 0.4, 0.1)
	else:
		if grip_active_right:
			_launch_from_grip(right_hand_vel, grip_normal_right)
		grip_active_right = false
		is_gripping_right = false

	if grip_active_left or grip_active_right:
		var pull := Vector3.ZERO
		if grip_active_left:
			pull -= left_hand_vel * HAND_PULL_MULT
		if grip_active_right:
			pull -= right_hand_vel * HAND_PULL_MULT
		if vel.length() > 2.0:
			var surface_normal := grip_normal_left if grip_active_left else grip_normal_right
			var tangent := vel - surface_normal * vel.dot(surface_normal)
			vel = tangent * WALL_RUN_PRESERVE + pull * delta * 60.0
		else:
			vel = pull * delta * 60.0
		vel *= exp(-13.0 * delta)


func _launch_from_grip(hand_vel: Vector3, surface_normal: Vector3) -> void:
	var sp := vel.length()
	var launch_speed := LAUNCH_POWER + clampf(sp * 0.3, 0.0, 5.0)
	var launch_dir := surface_normal
	if hand_vel.length() > 1.0:
		launch_dir = (surface_normal + hand_vel.normalized() * 0.6).normalized()
	vel += launch_dir * launch_speed
	if vel.length() > MAX_SPEED:
		vel = vel.normalized() * MAX_SPEED
	_haptic(left_hand, 0.7, 0.15)
	_haptic(right_hand, 0.7, 0.15)


func _process_movement(delta: float) -> void:
	var stick := Vector2.ZERO
	if left_hand:
		stick = left_hand.get_vector2("thumbstick_left")

	var cam_basis := xr_camera.global_basis
	var forward := -cam_basis.z
	forward.y = 0.0
	forward = forward.normalized()
	var right_dir := cam_basis.x
	right_dir.y = 0.0
	right_dir = right_dir.normalized()

	var move_dir := forward * (-stick.y) + right_dir * stick.x

	# Boost = Y (left by_button) or B (right by_button)
	var boost_left: float = left_hand.get_float("by_button") if left_hand else 0.0
	var boost_right: float = right_hand.get_float("by_button") if right_hand else 0.0
	is_boosting = (boost_left > 0.5 or boost_right > 0.5) and energy > 0.0

	var left_trigger := left_hand.get_float("trigger_left") if left_hand else 0.0
	var right_trigger := right_hand.get_float("trigger_right") if right_hand else 0.0
	is_braking = (left_trigger > 0.5 or right_trigger > 0.5) and is_on_floor()

	var on_ground: bool = is_on_floor()

	if is_boosting:
		energy = clampf(energy - BOOST_DRAIN * delta, 0.0, 1.0)
		# Boost gives upward lift plus directional thrust
		vel.y += BOOST_LIFT * delta
		if move_dir.length() > 0.1:
			vel += move_dir * BOOST_ACCEL * speed_mult * delta
		_haptic(left_hand, 0.15, delta)
		_haptic(right_hand, 0.15, delta)
	else:
		var regen_rate := ENERGY_REGEN
		if grip_active_left or grip_active_right:
			regen_rate = ENERGY_REGEN_GRIP
		elif is_braking:
			regen_rate = ENERGY_REGEN_BRAKE
		energy = clampf(energy + regen_rate * delta, 0.0, 1.0)

	if on_ground and not is_boosting:
		# Ground movement: carving style (skating with momentum)
		if move_dir.length() > 0.1:
			var h_vel := Vector2(vel.x, vel.z)
			var target_dir := Vector2(move_dir.x, move_dir.z)
			var h_speed: float = h_vel.length()

			if h_speed < 0.5:
				vel.x += move_dir.x * GROUND_ACCEL * speed_mult * delta
				vel.z += move_dir.z * GROUND_ACCEL * speed_mult * delta
			else:
				# Carve: blend current direction toward input, preserve speed
				var cur_dir := h_vel.normalized()
				var blended := (cur_dir * CARVE_PRESERVE + target_dir * (1.0 - CARVE_PRESERVE)).normalized()
				var new_speed: float = h_speed + GROUND_ACCEL * speed_mult * delta * 0.3
				new_speed = minf(new_speed, MAX_GROUND_SPEED * speed_mult)
				vel.x = blended.x * new_speed
				vel.z = blended.y * new_speed
		# Ground friction
		var h_speed: float = Vector2(vel.x, vel.z).length()
		if h_speed > 0.1:
			var friction: float = GROUND_DRAG if not is_braking else BRAKE_DRAG
			var factor: float = exp(-friction * delta)
			vel.x *= factor
			vel.z *= factor
		vel.y = 0.0
	else:
		# Airborne: lighter drag, gravity pulls down
		if not is_boosting and move_dir.length() > 0.1:
			vel += move_dir * 8.0 * speed_mult * delta

		if not grip_active_left and not grip_active_right and not noclip_active:
			vel.y -= GRAVITY * delta

		var drag := AIR_DRAG
		if is_braking:
			drag = BRAKE_DRAG
		elif grip_active_left or grip_active_right:
			drag = 0.0
		vel.x *= exp(-drag * delta)
		vel.z *= exp(-drag * delta)

	if vel.length() > MAX_SPEED:
		vel = vel.normalized() * MAX_SPEED

	velocity = vel


func _process_turning(delta: float) -> void:
	if not right_hand:
		return
	var turn_stick := right_hand.get_vector2("thumbstick_right")
	if not GameManager.use_snap_turn:
		if absf(turn_stick.x) > 0.15:
			xr_origin.rotate_y(-turn_stick.x * GameManager.smooth_turn_speed * delta)

	# Right stick Y removed: no manual vertical flying. Use Y/B boost to go airborne.


func _haptic(controller: XRController3D, amplitude: float, duration: float) -> void:
	if controller:
		controller.trigger_haptic_pulse("haptic_left" if controller == left_hand else "haptic_right", 0.0, amplitude, duration, 0.0)


func get_speed() -> float:
	return Vector2(vel.x, vel.z).length()


var noclip_active: bool = false
var speed_mult: float = 1.0


func respawn(pos: Vector3) -> void:
	global_position = pos
	vel = Vector3.ZERO
	energy = 1.0
	grip_stamina = 1.0


func toggle_noclip() -> void:
	noclip_active = not noclip_active
	if body_collider:
		body_collider.disabled = noclip_active
	print("ZENITH: Noclip ", "ON" if noclip_active else "OFF")


func boost_speed() -> void:
	speed_mult = 1.0 if speed_mult > 1.5 else 2.0
	print("ZENITH: Speed mult x", speed_mult)
