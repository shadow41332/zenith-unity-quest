extends Node3D

## Reusable interactive kiosk base: raycast hover/click on collision layer 4.
## Point VR controller, trigger to select. Haptic feedback on hover and press.
## Made by @g.u.tt

signal kiosk_action(action: String, params: Dictionary)

var buttons: Array[Dictionary] = []
var hovered_idx: int = -1
var trigger_cooldown: float = 0.0
var ray_tick: int = 0
var kiosk_title: String = "KIOSK"
var kiosk_accent: Color = Color(0.212, 0.859, 0.98)
var anim_time: float = 0.0
var screen_node: MeshInstance3D
var title_label: Label3D
var status_label: Label3D

const TEXT_PRIMARY := Color(0.945, 0.969, 1.0)
const TEXT_DIM := Color(0.6, 0.65, 0.72)
const DARK_BG := Color(0.03, 0.04, 0.07)
const FRAME_COL := Color(0.06, 0.08, 0.13)

var btn_mat_normal: StandardMaterial3D
var btn_mat_hover: StandardMaterial3D
var btn_mat_pressed: StandardMaterial3D


func _make_mat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return m


func _box(parent: Node3D, pos: Vector3, sz: Vector3, mat: StandardMaterial3D) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.position = pos
	mi.set_surface_override_material(0, mat)
	parent.add_child(mi)
	return mi


func setup(title: String, accent: Color, screen_w: float = 1.4, screen_h: float = 1.2) -> void:
	kiosk_title = title
	kiosk_accent = accent

	btn_mat_normal = _make_mat(Color(0.06, 0.1, 0.18))
	btn_mat_hover = _make_mat(Color(accent.r * 0.4, accent.g * 0.4, accent.b * 0.4))
	btn_mat_pressed = _make_mat(Color(accent.r * 0.6, accent.g * 0.6, accent.b * 0.6))

	_build_housing(screen_w, screen_h)


func _build_housing(sw: float, sh: float) -> void:
	var frame := _make_mat(FRAME_COL)
	var accent := _make_mat(kiosk_accent)
	var dk := _make_mat(Color(0.04, 0.05, 0.08))

	# Pedestal base (wider, more detailed)
	_box(self, Vector3(0, 0.15, 0), Vector3(sw * 0.8, 0.3, 0.6), frame)
	_box(self, Vector3(0, 0.32, 0), Vector3(sw * 0.7, 0.04, 0.5), dk)
	# Pedestal accent ring
	_box(self, Vector3(0, 0.3, -0.2), Vector3(sw * 0.72, 0.02, 0.02), accent)

	# Support column
	_box(self, Vector3(0, 0.6, 0.05), Vector3(0.15, 0.6, 0.15), frame)
	_box(self, Vector3(0.09, 0.6, 0.05), Vector3(0.02, 0.5, 0.12), dk)
	_box(self, Vector3(-0.09, 0.6, 0.05), Vector3(0.02, 0.5, 0.12), dk)

	# Screen frame (angled)
	var screen_root := Node3D.new()
	screen_root.position = Vector3(0, 1.3, -0.1)
	screen_root.rotation_degrees.x = -12.0
	add_child(screen_root)

	_box(screen_root, Vector3(0, 0, 0), Vector3(sw + 0.1, sh + 0.1, 0.06), frame)
	# Screen surface
	screen_node = _box(screen_root, Vector3(0, 0, -0.025), Vector3(sw, sh, 0.01), _make_mat(DARK_BG))

	# Accent frame edges
	_box(screen_root, Vector3(0, sh * 0.5 + 0.04, -0.02), Vector3(sw + 0.12, 0.02, 0.03), accent)
	_box(screen_root, Vector3(0, -sh * 0.5 - 0.04, -0.02), Vector3(sw + 0.12, 0.02, 0.03), accent)
	_box(screen_root, Vector3(-sw * 0.5 - 0.04, 0, -0.02), Vector3(0.02, sh + 0.1, 0.03), accent)
	_box(screen_root, Vector3(sw * 0.5 + 0.04, 0, -0.02), Vector3(0.02, sh + 0.1, 0.03), accent)

	# Corner accents (small squares at corners)
	for cx in [-1.0, 1.0]:
		for cy in [-1.0, 1.0]:
			_box(screen_root, Vector3(cx * (sw * 0.5 + 0.04), cy * (sh * 0.5 + 0.04), -0.03), Vector3(0.04, 0.04, 0.02), accent)

	# Title
	title_label = Label3D.new()
	title_label.text = kiosk_title
	title_label.font_size = 28
	title_label.pixel_size = 0.001
	title_label.position = Vector3(0, sh * 0.5 - 0.06, -0.04)
	title_label.modulate = kiosk_accent
	title_label.outline_size = 0
	screen_root.add_child(title_label)

	# Status line
	status_label = Label3D.new()
	status_label.text = ""
	status_label.font_size = 14
	status_label.pixel_size = 0.001
	status_label.position = Vector3(0, -sh * 0.5 + 0.04, -0.04)
	status_label.modulate = TEXT_DIM
	status_label.outline_size = 0
	screen_root.add_child(status_label)

	# Collision for the housing
	var body := StaticBody3D.new()
	body.position = Vector3(0, 0.6, 0)
	var shape := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(sw, 1.8, 0.6)
	shape.shape = bs
	body.add_child(shape)
	add_child(body)


func add_button(label: String, action: String, row: int, col: int, total_cols: int = 1,
		btn_w: float = 0.55, btn_h: float = 0.08) -> void:
	var screen_root = screen_node.get_parent()
	var sh = 1.2

	var gap := 0.015
	var total_w: float = total_cols * btn_w + (total_cols - 1) * gap
	var start_x: float = -total_w * 0.5 + btn_w * 0.5
	var bx: float = start_x + col * (btn_w + gap)
	var by: float = sh * 0.5 - 0.2 - row * (btn_h + gap)

	var body := StaticBody3D.new()
	body.name = "IBtn_%d_%d" % [row, col]
	body.position = Vector3(bx, by, -0.035)
	body.collision_layer = 4
	body.collision_mask = 0

	var shape := CollisionShape3D.new()
	var box_s := BoxShape3D.new()
	box_s.size = Vector3(btn_w + 0.02, btn_h + 0.01, 0.03)
	shape.shape = box_s
	body.add_child(shape)

	var mesh := MeshInstance3D.new()
	var box_m := BoxMesh.new()
	box_m.size = Vector3(btn_w, btn_h, 0.015)
	mesh.mesh = box_m
	mesh.set_surface_override_material(0, btn_mat_normal)
	body.add_child(mesh)

	screen_root.add_child(body)

	var lbl := Label3D.new()
	lbl.text = label
	lbl.font_size = 16
	lbl.pixel_size = 0.001
	lbl.position = Vector3(bx, by, -0.045)
	lbl.modulate = TEXT_DIM
	lbl.outline_size = 0
	screen_root.add_child(lbl)

	buttons.append({
		"body": body,
		"mesh": mesh,
		"label_node": lbl,
		"action": action,
		"idx": buttons.size(),
	})


func clear_buttons() -> void:
	for btn in buttons:
		if is_instance_valid(btn["body"]):
			btn["body"].queue_free()
		if is_instance_valid(btn["label_node"]):
			btn["label_node"].queue_free()
	buttons.clear()
	hovered_idx = -1


func set_status(text: String) -> void:
	if status_label:
		status_label.text = text


func _process(delta: float) -> void:
	anim_time += delta
	trigger_cooldown = maxf(0.0, trigger_cooldown - delta)
	if visible:
		ray_tick += 1
		if ray_tick >= 3:
			ray_tick = 0
			_do_raycast()


func _do_raycast() -> void:
	var space := get_world_3d().direct_space_state
	if not space:
		return

	var player := get_node_or_null("/root/Main/VRPlayer")
	if not player:
		return

	var best_idx := -1
	var best_dist := 999.0
	var trigger_pressed := false

	for hand_name in ["XROrigin3D/LeftHand", "XROrigin3D/RightHand"]:
		var hand := player.get_node_or_null(hand_name) as XRController3D
		if not hand:
			continue

		var from := hand.global_position
		var forward := -hand.global_basis.z
		var to := from + forward * 5.0

		var query := PhysicsRayQueryParameters3D.create(from, to, 4)
		var result := space.intersect_ray(query)
		if result.is_empty():
			continue

		var hit_body = result["collider"]
		for i in range(buttons.size()):
			if buttons[i]["body"] == hit_body:
				var dist := from.distance_to(result["position"])
				if dist < best_dist:
					best_dist = dist
					best_idx = i
				break

		var trigger_name := "trigger_left" if "Left" in hand_name else "trigger_right"
		if hand.get_float(trigger_name) > 0.7:
			trigger_pressed = true

	# Update hover state
	if best_idx != hovered_idx:
		if hovered_idx >= 0 and hovered_idx < buttons.size():
			buttons[hovered_idx]["mesh"].set_surface_override_material(0, btn_mat_normal)
			buttons[hovered_idx]["label_node"].modulate = TEXT_DIM
		hovered_idx = best_idx
		if hovered_idx >= 0 and hovered_idx < buttons.size():
			buttons[hovered_idx]["mesh"].set_surface_override_material(0, btn_mat_hover)
			buttons[hovered_idx]["label_node"].modulate = TEXT_PRIMARY
			# Haptic on hover
			var p := get_node_or_null("/root/Main/VRPlayer")
			if p:
				for hn in ["XROrigin3D/LeftHand", "XROrigin3D/RightHand"]:
					var h := p.get_node_or_null(hn) as XRController3D
					if h:
						var tn := "haptic_left" if "Left" in hn else "haptic_right"
						h.trigger_haptic_pulse(tn, 0.0, 0.15, 0.05, 0.0)

	# Trigger press
	if trigger_pressed and hovered_idx >= 0 and trigger_cooldown <= 0.0:
		trigger_cooldown = 0.35
		# Press visual
		buttons[hovered_idx]["mesh"].set_surface_override_material(0, btn_mat_pressed)
		# Haptic on press
		var p := get_node_or_null("/root/Main/VRPlayer")
		if p:
			for hn in ["XROrigin3D/LeftHand", "XROrigin3D/RightHand"]:
				var h := p.get_node_or_null(hn) as XRController3D
				if h:
					var tn := "haptic_left" if "Left" in hn else "haptic_right"
					h.trigger_haptic_pulse(tn, 0.0, 0.5, 0.15, 0.0)
		# Emit action
		kiosk_action.emit(buttons[hovered_idx]["action"], {})
