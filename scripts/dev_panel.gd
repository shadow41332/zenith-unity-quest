extends Node3D

## Wrist-mounted in-game developer tools panel.
## Attaches to left controller, interacts via right hand raycast.
## Made by @g.u.tt

signal dev_action(action: String)

var buttons: Array[Dictionary] = []
var hovered_idx: int = -1
var trigger_cooldown: float = 0.0
var ray_tick: int = 0
var panel_root: Node3D
var player_ref: Node3D
var right_hand: XRController3D
var is_open: bool = false

var btn_mat_normal: StandardMaterial3D
var btn_mat_hover: StandardMaterial3D

const CYAN := Color(0.212, 0.859, 0.98)
const VIOLET := Color(0.788, 0.471, 1.0)
const BG_COLOR := Color(0.03, 0.04, 0.08)
const BTN_NORMAL := Color(0.08, 0.14, 0.22)
const BTN_HOVER := Color(0.15, 0.3, 0.45)

const BUTTON_DEFS := [
	{"label": "SPAWN BOT", "action": "spawn_bot"},
	{"label": "TELEPORT HUB", "action": "tp_hub"},
	{"label": "TELEPORT ARENA", "action": "tp_arena"},
	{"label": "RESET POS", "action": "reset_pos"},
	{"label": "GOD MODE", "action": "god_mode"},
	{"label": "SPEED BOOST", "action": "speed_boost"},
	{"label": "TOGGLE FPS", "action": "toggle_fps"},
	{"label": "RETURN MENU", "action": "return_menu"},
]


func _make_mat(color: Color) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return mat


func setup(player: Node3D) -> void:
	player_ref = player
	right_hand = player.get_node_or_null("XROrigin3D/RightHand") as XRController3D
	_build_panel()
	visible = false
	is_open = false


func toggle_panel() -> void:
	is_open = not is_open
	visible = is_open


func _build_panel() -> void:
	btn_mat_normal = _make_mat(BTN_NORMAL)
	btn_mat_hover = _make_mat(BTN_HOVER)

	panel_root = Node3D.new()
	panel_root.name = "PanelRoot"
	panel_root.position = Vector3(0.12, 0.08, -0.05)
	panel_root.rotation_degrees = Vector3(-30, 0, 0)
	add_child(panel_root)

	# Background panel
	var bg := MeshInstance3D.new()
	var bgm := BoxMesh.new()
	bgm.size = Vector3(0.25, 0.30, 0.004)
	bg.mesh = bgm
	bg.set_surface_override_material(0, _make_mat(BG_COLOR))
	panel_root.add_child(bg)

	# Cyan accent line at top
	var top_line := MeshInstance3D.new()
	var tlm := BoxMesh.new()
	tlm.size = Vector3(0.24, 0.004, 0.005)
	top_line.mesh = tlm
	top_line.position = Vector3(0, 0.145, 0.003)
	top_line.set_surface_override_material(0, _make_mat(CYAN))
	panel_root.add_child(top_line)

	# Violet accent line at bottom
	var bot_line := MeshInstance3D.new()
	var blm := BoxMesh.new()
	blm.size = Vector3(0.24, 0.004, 0.005)
	bot_line.mesh = blm
	bot_line.position = Vector3(0, -0.145, 0.003)
	bot_line.set_surface_override_material(0, _make_mat(VIOLET))
	panel_root.add_child(bot_line)

	# Title label
	var title := Label3D.new()
	title.text = "DEV TOOLS"
	title.font_size = 28
	title.pixel_size = 0.001
	title.position = Vector3(0, 0.125, 0.004)
	title.modulate = Color(0.9, 0.92, 0.95)
	title.outline_size = 0
	panel_root.add_child(title)

	# Build 8 buttons: 2 columns x 4 rows
	var col_x := [-0.063, 0.063]
	var start_y := 0.085
	var step_y := 0.055
	var btn_w := 0.11
	var btn_h := 0.045

	for i in range(BUTTON_DEFS.size()):
		var col: int = i / 4
		var row: int = i % 4
		var bx: float = col_x[col]
		var by: float = start_y - row * step_y

		var def = BUTTON_DEFS[i]

		# Button body (StaticBody3D for raycast)
		var body := StaticBody3D.new()
		body.collision_layer = 8
		body.collision_mask = 0
		body.position = Vector3(bx, by, 0.003)
		panel_root.add_child(body)

		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(btn_w, btn_h, 0.006)
		shape.shape = box
		body.add_child(shape)

		# Button visual
		var btn_mesh := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(btn_w, btn_h, 0.003)
		btn_mesh.mesh = bm
		btn_mesh.set_surface_override_material(0, btn_mat_normal)
		body.add_child(btn_mesh)

		# Button label
		var lbl := Label3D.new()
		lbl.text = def["label"]
		lbl.font_size = 14
		lbl.pixel_size = 0.001
		lbl.position = Vector3(0, 0, 0.003)
		lbl.modulate = Color(0.85, 0.88, 0.92)
		lbl.outline_size = 0
		body.add_child(lbl)

		buttons.append({
			"body": body,
			"mesh": btn_mesh,
			"label": lbl,
			"action": def["action"],
		})


func _process(delta: float) -> void:
	if not is_open or not right_hand:
		return

	if trigger_cooldown > 0.0:
		trigger_cooldown -= delta

	ray_tick += 1
	if ray_tick < 3:
		return
	ray_tick = 0

	_do_raycast()


func _do_raycast() -> void:
	var space = get_world_3d().direct_space_state
	if not space:
		return

	var from := right_hand.global_position
	var forward := -right_hand.global_basis.z
	var to := from + forward * 3.0
	var query := PhysicsRayQueryParameters3D.create(from, to, 8)
	var result := space.intersect_ray(query)

	var best_idx := -1

	if not result.is_empty():
		var hit_body = result["collider"]
		for i in range(buttons.size()):
			if buttons[i]["body"] == hit_body:
				best_idx = i
				break

	if best_idx != hovered_idx:
		if hovered_idx >= 0 and hovered_idx < buttons.size():
			_set_hover(hovered_idx, false)
		if best_idx >= 0:
			_set_hover(best_idx, true)
		hovered_idx = best_idx

	if best_idx >= 0 and trigger_cooldown <= 0.0:
		var trig := right_hand.get_float("trigger_right") if right_hand else 0.0
		if trig > 0.8:
			trigger_cooldown = 0.5
			var action = buttons[best_idx]["action"]
			dev_action.emit(action as String)


func _set_hover(idx: int, hovering: bool) -> void:
	var btn = buttons[idx]
	var mesh_node = btn["mesh"] as MeshInstance3D
	if mesh_node:
		mesh_node.set_surface_override_material(0, btn_mat_hover if hovering else btn_mat_normal)
