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
var hand_model_left: Node3D
var hand_model_right: Node3D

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

	var loaded := false
	# Try loading real 3D hand model
	var model_path := "res://assets/Tracked_Hand_Cyan.glb" if is_left else "res://assets/Tracked_Hand_Violet.glb"
	var hand_scene = load(model_path)
	if hand_scene:
		var model: Node3D = hand_scene.instantiate()
		model.scale = Vector3(0.59, 0.59, 0.59)
		model.rotation.y = PI
		hand.add_child(model)
		if is_left:
			hand_model_left = model
		else:
			hand_model_right = model
		loaded = true

	if not loaded:
		# Visible fallback: glowing capsule hand with accent color
		_build_fallback_hand(hand, accent, is_left)

	# Pointer beam for UI interaction
	var line := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.002
	cyl.bottom_radius = 0.002
	cyl.height = 3.0
	cyl.radial_segments = 4
	line.mesh = cyl
	line.position = Vector3(0, 0, -1.5)
	line.rotation_degrees.x = 90.0
	var lmat := _make_mat(Color(accent.r * 0.5, accent.g * 0.5, accent.b * 0.5, 0.6))
	line.set_surface_override_material(0, lmat)
	hand.add_child(line)


func _build_fallback_hand(hand: XRController3D, accent: Color, is_left: bool) -> void:
	var glow_mat := StandardMaterial3D.new()
	glow_mat.albedo_color = accent
	glow_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow_mat.emission_enabled = true
	glow_mat.emission = accent
	glow_mat.emission_energy_multiplier = 2.0

	var dark_mat := StandardMaterial3D.new()
	dark_mat.albedo_color = BODY_DARK
	dark_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	# Forearm
	var forearm := MeshInstance3D.new()
	var fa := CylinderMesh.new()
	fa.top_radius = 0.025
	fa.bottom_radius = 0.032
	fa.height = 0.2
	fa.radial_segments = 8
	forearm.mesh = fa
	forearm.position = Vector3(0, 0, 0.11)
	forearm.rotation_degrees.x = 90.0
	forearm.set_surface_override_material(0, dark_mat)
	hand.add_child(forearm)

	# Forearm accent strip
	var strip := MeshInstance3D.new()
	var sm := BoxMesh.new()
	sm.size = Vector3(0.006, 0.19, 0.005)
	strip.mesh = sm
	strip.position = Vector3(0, 0.03, 0.11)
	strip.rotation_degrees.x = 90.0
	strip.set_surface_override_material(0, glow_mat)
	hand.add_child(strip)

	# Palm
	var palm := MeshInstance3D.new()
	var pm := BoxMesh.new()
	pm.size = Vector3(0.07, 0.025, 0.08)
	palm.mesh = pm
	palm.position = Vector3(0, -0.005, -0.04)
	palm.set_surface_override_material(0, dark_mat)
	hand.add_child(palm)

	# Palm glow plate
	var plate := MeshInstance3D.new()
	var plm := BoxMesh.new()
	plm.size = Vector3(0.065, 0.004, 0.075)
	plate.mesh = plm
	plate.position = Vector3(0, 0.01, -0.04)
	plate.set_surface_override_material(0, glow_mat)
	hand.add_child(plate)

	# Knuckle bar
	var knuckle := MeshInstance3D.new()
	var km := BoxMesh.new()
	km.size = Vector3(0.075, 0.018, 0.016)
	knuckle.mesh = km
	knuckle.position = Vector3(0, 0, -0.085)
	knuckle.set_surface_override_material(0, dark_mat)
	hand.add_child(knuckle)

	# Four fingers
	for fi in range(4):
		var xoff := (fi - 1.5) * 0.016
		var finger := MeshInstance3D.new()
		var fm := BoxMesh.new()
		fm.size = Vector3(0.013, 0.013, 0.04)
		finger.mesh = fm
		finger.position = Vector3(xoff, 0.0, -0.11)
		finger.set_surface_override_material(0, dark_mat)
		hand.add_child(finger)
		var tip := MeshInstance3D.new()
		var tm := SphereMesh.new()
		tm.radius = 0.007
		tm.height = 0.014
		tm.radial_segments = 6
		tm.rings = 3
		tip.mesh = tm
		tip.position = Vector3(xoff, 0.0, -0.133)
		tip.set_surface_override_material(0, glow_mat)
		hand.add_child(tip)

	# Thumb
	var tx := -0.04 if is_left else 0.04
	var thumb := MeshInstance3D.new()
	var thm := BoxMesh.new()
	thm.size = Vector3(0.015, 0.015, 0.035)
	thumb.mesh = thm
	thumb.position = Vector3(tx, -0.005, -0.04)
	thumb.rotation_degrees.y = 30.0 if is_left else -30.0
	thumb.set_surface_override_material(0, dark_mat)
	hand.add_child(thumb)

	# Carving orb (Orion Drift style palm sphere)
	var orb := MeshInstance3D.new()
	var om := SphereMesh.new()
	om.radius = 0.035
	om.height = 0.07
	om.radial_segments = 12
	om.rings = 6
	orb.mesh = om
	orb.position = Vector3(0, -0.015, -0.04)
	orb.set_surface_override_material(0, glow_mat)
	orb.name = "CarvingOrb"
	hand.add_child(orb)


func _build_torso() -> void:
	var cam := xr_camera if xr_camera else $XROrigin3D/XRCamera3D
	if not cam:
		return

	# Always build visible torso (GLB load can fail silently on Quest)
	var torso_dark := StandardMaterial3D.new()
	torso_dark.albedo_color = BODY_DARK
	torso_dark.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	var torso_glow := StandardMaterial3D.new()
	torso_glow.albedo_color = CYAN
	torso_glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	torso_glow.emission_enabled = true
	torso_glow.emission = CYAN
	torso_glow.emission_energy_multiplier = 1.5

	# Main chest
	torso_mesh = MeshInstance3D.new()
	var chest := BoxMesh.new()
	chest.size = Vector3(0.3, 0.38, 0.18)
	torso_mesh.mesh = chest
	torso_mesh.position = Vector3(0, -0.38, 0.02)
	torso_mesh.set_surface_override_material(0, torso_dark)
	cam.add_child(torso_mesh)

	# Shoulder plates
	for side in [-1.0, 1.0]:
		var shoulder := MeshInstance3D.new()
		var sm := BoxMesh.new()
		sm.size = Vector3(0.08, 0.06, 0.14)
		shoulder.mesh = sm
		shoulder.position = Vector3(side * 0.19, -0.22, 0.02)
		shoulder.set_surface_override_material(0, torso_dark)
		cam.add_child(shoulder)

	# Chest accent lines (cyan/violet)
	var stripe_l := MeshInstance3D.new()
	var sl := BoxMesh.new()
	sl.size = Vector3(0.005, 0.32, 0.005)
	stripe_l.mesh = sl
	stripe_l.position = Vector3(-0.07, -0.38, -0.085)
	stripe_l.set_surface_override_material(0, torso_glow)
	cam.add_child(stripe_l)

	var v_glow := StandardMaterial3D.new()
	v_glow.albedo_color = VIOLET
	v_glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	v_glow.emission_enabled = true
	v_glow.emission = VIOLET
	v_glow.emission_energy_multiplier = 1.5

	var stripe_r := MeshInstance3D.new()
	var sr := BoxMesh.new()
	sr.size = Vector3(0.005, 0.32, 0.005)
	stripe_r.mesh = sr
	stripe_r.position = Vector3(0.07, -0.38, -0.085)
	stripe_r.set_surface_override_material(0, v_glow)
	cam.add_child(stripe_r)

	# Collar ring
	var collar := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.085
	cm.bottom_radius = 0.085
	cm.height = 0.025
	cm.radial_segments = 10
	collar.mesh = cm
	collar.position = Vector3(0, -0.19, 0.02)
	collar.set_surface_override_material(0, torso_dark)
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
