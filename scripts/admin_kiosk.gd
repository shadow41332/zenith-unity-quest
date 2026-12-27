extends Node3D

## Admin/Developer Kiosk: raycast-based, unshaded materials for 90fps.
## Made by @g.u.tt

signal kiosk_action(action: String, params: Dictionary)

var buttons: Array[Dictionary] = []
var active_panel: String = "main"
var hovered_idx: int = -1
var trigger_cooldown: float = 0.0
var ray_tick: int = 0

const PANELS := {
	"main": {
		"title": "ZENITH ADMIN TERMINAL",
		"buttons": [
			{"label": "MATCH CONTROL", "action": "panel_match"},
			{"label": "ARENA SELECT", "action": "panel_arena"},
			{"label": "COSMETICS", "action": "panel_cosmetics"},
			{"label": "BOT CONFIG", "action": "panel_bots"},
			{"label": "MOVEMENT", "action": "panel_movement"},
			{"label": "GRAPHICS", "action": "panel_graphics"},
			{"label": "DEVELOPER", "action": "panel_dev"},
			{"label": "CLOSE", "action": "close"},
		]
	},
	"match": {
		"title": "MATCH CONTROL",
		"buttons": [
			{"label": "START OG COMP", "action": "start_og_comp"},
			{"label": "START SCRAP RUN", "action": "start_scrap_run"},
			{"label": "START CASUAL", "action": "start_casual"},
			{"label": "RESET MATCH", "action": "reset_match"},
			{"label": "GIVE ME BALL", "action": "give_ball"},
			{"label": "TRIGGER GOAL FX", "action": "test_goal_fx"},
			{"label": "SPAWN BOTS", "action": "spawn_bots"},
			{"label": "BACK", "action": "panel_main"},
		]
	},
	"arena": {
		"title": "ARENA SELECT",
		"buttons": [
			{"label": "APEX CIRCUIT", "action": "arena_apex"},
			{"label": "OG COMP", "action": "arena_og"},
			{"label": "NEBULA RIFT", "action": "arena_nebula"},
			{"label": "FORGE STATION", "action": "arena_forge"},
			{"label": "SCRAPYARD", "action": "arena_scrapyard"},
			{"label": "PRACTICE", "action": "arena_practice"},
			{"label": "TRAINING", "action": "arena_training"},
			{"label": "BACK", "action": "panel_main"},
		]
	},
	"bots": {
		"title": "BOT CONFIGURATION",
		"buttons": [
			{"label": "EASY BOTS", "action": "bot_easy"},
			{"label": "NORMAL BOTS", "action": "bot_normal"},
			{"label": "HARD BOTS", "action": "bot_hard"},
			{"label": "COMPETITIVE", "action": "bot_competitive"},
			{"label": "ADD BOT", "action": "add_bot"},
			{"label": "REMOVE BOT", "action": "remove_bot"},
			{"label": "CLEAR BOTS", "action": "clear_bots"},
			{"label": "BACK", "action": "panel_main"},
		]
	},
	"dev": {
		"title": "DEVELOPER TOOLS",
		"buttons": [
			{"label": "TELEPORT HUB", "action": "tp_hub"},
			{"label": "TELEPORT ARENA", "action": "tp_arena"},
			{"label": "TOGGLE FPS", "action": "toggle_fps"},
			{"label": "TOGGLE COLLISION", "action": "toggle_collision"},
			{"label": "RESET POSITION", "action": "respawn"},
			{"label": "RESET SAVE", "action": "reset_save"},
			{"label": "EXPORT LOG", "action": "export_log"},
			{"label": "BACK", "action": "panel_main"},
		]
	},
	"cosmetics": {
		"title": "COSMETICS PREVIEW",
		"buttons": [
			{"label": "FROST SKIN", "action": "skin_0"},
			{"label": "AMETHYST SKIN", "action": "skin_1"},
			{"label": "SOLAR SKIN", "action": "skin_2"},
			{"label": "DRAGON FX", "action": "goalfx_0"},
			{"label": "GALAXY FX", "action": "goalfx_1"},
			{"label": "LIGHTNING FX", "action": "goalfx_2"},
			{"label": "NOVA FX", "action": "goalfx_3"},
			{"label": "BACK", "action": "panel_main"},
		]
	},
	"movement": {
		"title": "MOVEMENT TUNING",
		"buttons": [
			{"label": "SENSITIVITY +", "action": "sens_up"},
			{"label": "SENSITIVITY -", "action": "sens_down"},
			{"label": "SNAP TURN", "action": "toggle_snap"},
			{"label": "SMOOTH TURN", "action": "toggle_smooth"},
			{"label": "TURN SPEED +", "action": "turn_up"},
			{"label": "TURN SPEED -", "action": "turn_down"},
			{"label": "RESET DEFAULTS", "action": "reset_movement"},
			{"label": "BACK", "action": "panel_main"},
		]
	},
	"graphics": {
		"title": "GRAPHICS",
		"buttons": [
			{"label": "PERFORMANCE", "action": "quality_0"},
			{"label": "BALANCED", "action": "quality_1"},
			{"label": "HIGH", "action": "quality_2"},
			{"label": "72 FPS", "action": "fps_72"},
			{"label": "90 FPS", "action": "fps_90"},
			{"label": "TOGGLE MSAA", "action": "toggle_msaa"},
			{"label": "APPLY", "action": "apply_graphics"},
			{"label": "BACK", "action": "panel_main"},
		]
	},
}

const CYAN := Color(0.212, 0.859, 0.98)
const VIOLET := Color(0.788, 0.471, 1.0)
const TEXT_PRIMARY := Color(0.945, 0.969, 1.0)
const TEXT_DIM := Color(0.5, 0.65, 0.75)

var btn_mat_normal: StandardMaterial3D
var btn_mat_hover: StandardMaterial3D


func _ready() -> void:
	btn_mat_normal = StandardMaterial3D.new()
	btn_mat_normal.albedo_color = Color(0.08, 0.14, 0.22)
	btn_mat_normal.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	btn_mat_hover = StandardMaterial3D.new()
	btn_mat_hover.albedo_color = Color(0.15, 0.3, 0.45)
	btn_mat_hover.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	_build_kiosk_structure()
	_build_panel("main")


func _make_mat(color: Color) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	if color.a < 1.0:
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return mat


func _build_kiosk_structure() -> void:
	var frame_col := Color(0.06, 0.09, 0.15)

	# Pedestal
	var base := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(1.2, 0.8, 0.5)
	base.mesh = bm
	base.position = Vector3(0, 0.4, 0)
	base.set_surface_override_material(0, _make_mat(frame_col))
	add_child(base)
	_add_collider(Vector3(0, 0.4, 0), Vector3(1.2, 0.8, 0.5))

	# Frame
	var frame := MeshInstance3D.new()
	var fm := BoxMesh.new()
	fm.size = Vector3(1.1, 0.9, 0.08)
	frame.mesh = fm
	frame.position = Vector3(0, 1.3, -0.05)
	frame.rotation_degrees.x = -15.0
	frame.set_surface_override_material(0, _make_mat(frame_col))
	add_child(frame)

	# Screen
	var screen := MeshInstance3D.new()
	var sm := BoxMesh.new()
	sm.size = Vector3(1.0, 0.82, 0.01)
	screen.mesh = sm
	screen.position = Vector3(0, 1.3, -0.01)
	screen.rotation_degrees.x = -15.0
	screen.set_surface_override_material(0, _make_mat(Color(0.02, 0.04, 0.08)))
	add_child(screen)

	# Accent bars
	var top_bar := MeshInstance3D.new()
	var tbm := BoxMesh.new()
	tbm.size = Vector3(1.0, 0.015, 0.02)
	top_bar.mesh = tbm
	top_bar.position = Vector3(0, 1.74, -0.08)
	top_bar.rotation_degrees.x = -15.0
	top_bar.set_surface_override_material(0, _make_mat(CYAN))
	add_child(top_bar)

	var bot_bar := MeshInstance3D.new()
	var bbm := BoxMesh.new()
	bbm.size = Vector3(1.0, 0.015, 0.02)
	bot_bar.mesh = bbm
	bot_bar.position = Vector3(0, 0.86, 0.02)
	bot_bar.rotation_degrees.x = -15.0
	bot_bar.set_surface_override_material(0, _make_mat(VIOLET))
	add_child(bot_bar)

	# Side strips
	for side in [-1.0, 1.0]:
		var strip := MeshInstance3D.new()
		var stm := BoxMesh.new()
		stm.size = Vector3(0.015, 0.82, 0.02)
		strip.mesh = stm
		strip.position = Vector3(side * 0.505, 1.3, -0.03)
		strip.rotation_degrees.x = -15.0
		strip.set_surface_override_material(0, _make_mat(CYAN))
		add_child(strip)


func _build_panel(panel_name: String) -> void:
	active_panel = panel_name

	for btn in buttons:
		if btn.has("body") and is_instance_valid(btn["body"]):
			btn["body"].queue_free()
		if btn.has("label_node") and is_instance_valid(btn["label_node"]):
			btn["label_node"].queue_free()
		if btn.has("title_node") and is_instance_valid(btn["title_node"]):
			btn["title_node"].queue_free()
	buttons.clear()
	hovered_idx = -1

	var panel_key := panel_name
	if panel_name.begins_with("panel_"):
		panel_key = panel_name.substr(6)
	if not PANELS.has(panel_key):
		panel_key = "main"

	var panel: Dictionary = PANELS[panel_key]

	var title_node := Label3D.new()
	title_node.name = "PanelTitle"
	title_node.text = panel["title"]
	title_node.font_size = 28
	title_node.pixel_size = 0.001
	title_node.position = Vector3(0, 1.68, 0.01)
	title_node.rotation_degrees.x = -15.0
	title_node.modulate = TEXT_PRIMARY
	title_node.outline_size = 0
	add_child(title_node)

	var btn_list: Array = panel["buttons"]
	var btn_w := 0.44
	var btn_h := 0.075
	var gap_x := 0.06
	var gap_y := 0.015
	var start_y := 1.55
	var start_x := -(btn_w + gap_x / 2.0) / 2.0

	for i in range(btn_list.size()):
		var col := i % 2
		var row := i / 2
		var bx := start_x + col * (btn_w + gap_x)
		var by := start_y - row * (btn_h + gap_y)

		var btn := _create_button(
			btn_list[i]["label"],
			btn_list[i]["action"],
			Vector3(bx, by, 0.005),
			Vector3(btn_w, btn_h, 0.012),
			i
		)
		btn["title_node"] = title_node
		buttons.append(btn)


func _create_button(text: String, action: String, pos: Vector3, size: Vector3, idx: int) -> Dictionary:
	var body := StaticBody3D.new()
	body.name = "KBtn_" + str(idx)
	body.position = pos
	body.rotation_degrees.x = -15.0
	body.collision_layer = 4
	body.collision_mask = 0

	var shape := CollisionShape3D.new()
	var box_shape := BoxShape3D.new()
	box_shape.size = size + Vector3(0.02, 0.01, 0.02)
	shape.shape = box_shape
	body.add_child(shape)

	var mesh_inst := MeshInstance3D.new()
	var box_mesh := BoxMesh.new()
	box_mesh.size = size
	mesh_inst.mesh = box_mesh
	mesh_inst.set_surface_override_material(0, btn_mat_normal)
	body.add_child(mesh_inst)

	add_child(body)

	var label := Label3D.new()
	label.text = text
	label.font_size = 18
	label.pixel_size = 0.001
	label.position = pos + Vector3(0, 0, 0.008)
	label.rotation_degrees.x = -15.0
	label.modulate = TEXT_DIM
	label.outline_size = 0
	add_child(label)

	return {
		"body": body,
		"mesh": mesh_inst,
		"label_node": label,
		"action": action,
		"idx": idx,
	}


func _process(delta: float) -> void:
	trigger_cooldown = maxf(0.0, trigger_cooldown - delta)
	if visible:
		ray_tick += 1
		if ray_tick >= 3:
			ray_tick = 0
			_do_raycast_hover()


func _do_raycast_hover() -> void:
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
		var to := from + forward * 4.0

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

	if best_idx != hovered_idx:
		if hovered_idx >= 0 and hovered_idx < buttons.size():
			buttons[hovered_idx]["mesh"].set_surface_override_material(0, btn_mat_normal)
			buttons[hovered_idx]["label_node"].modulate = TEXT_DIM
		hovered_idx = best_idx
		if hovered_idx >= 0 and hovered_idx < buttons.size():
			buttons[hovered_idx]["mesh"].set_surface_override_material(0, btn_mat_hover)
			buttons[hovered_idx]["label_node"].modulate = TEXT_PRIMARY

	if trigger_pressed and hovered_idx >= 0 and trigger_cooldown <= 0.0:
		trigger_cooldown = 0.4
		_activate_button(hovered_idx)


func _activate_button(idx: int) -> void:
	if idx < 0 or idx >= buttons.size():
		return
	var action: String = buttons[idx]["action"]

	if action.begins_with("panel_"):
		_build_panel(action)
		return

	if action == "close":
		visible = false
		return

	kiosk_action.emit(action, {})


func _add_collider(pos: Vector3, size: Vector3) -> void:
	var body := StaticBody3D.new()
	body.position = pos
	var shape := CollisionShape3D.new()
	var box_shape := BoxShape3D.new()
	box_shape.size = size
	shape.shape = box_shape
	body.add_child(shape)
	add_child(body)
