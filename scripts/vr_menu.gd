extends Node3D

## Echo VR style 3D menu: large cards with banners, geometric icons, clean layout.
## Made by @g.u.tt

signal menu_action(action: String)

@onready var title_label: Label3D = $TitleLabel
@onready var subtitle_label: Label3D = $SubtitleLabel
@onready var credit_label: Label3D = $CreditLabel
@onready var version_label: Label3D = $VersionLabel

var cards: Array[Dictionary] = []
var hovered_idx: int = -1
var ray_tick: int = 0
var trigger_cooldown: float = 0.0

const CARD_DATA := [
	{"name": "PLAY", "action": "play", "col": 0, "row": 0,
	 "color": Color(0.212, 0.859, 0.98), "accent": Color(0.1, 0.5, 0.7)},
	{"name": "PRACTICE", "action": "practice", "col": 1, "row": 0,
	 "color": Color(0.788, 0.471, 1.0), "accent": Color(0.5, 0.2, 0.7)},
	{"name": "TUTORIAL", "action": "tutorial", "col": 2, "row": 0,
	 "color": Color(0.95, 0.65, 0.2), "accent": Color(0.7, 0.4, 0.1)},
	{"name": "FACILITY", "action": "facility", "col": 0, "row": 1,
	 "color": Color(0.3, 0.85, 0.5), "accent": Color(0.15, 0.5, 0.25)},
	{"name": "COSMETICS", "action": "cosmetics", "col": 1, "row": 1,
	 "color": Color(0.95, 0.35, 0.5), "accent": Color(0.6, 0.15, 0.25)},
	{"name": "DEV TOOLS", "action": "dev_tools", "col": 2, "row": 1,
	 "color": Color(0.5, 0.75, 0.95), "accent": Color(0.25, 0.4, 0.6)},
]

var mat_unshaded: StandardMaterial3D


func _ready() -> void:
	if title_label:
		title_label.text = "ZENITH"
	if subtitle_label:
		subtitle_label.text = "COMPETITIVE VR ARENA"
	if credit_label:
		credit_label.text = "made by @g.u.tt"
	if version_label:
		version_label.text = "v" + GameManager.VERSION + " DEV"

	mat_unshaded = StandardMaterial3D.new()
	mat_unshaded.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	_build_menu_frame()
	_build_cards()


func _build_menu_frame() -> void:
	# Dark panel behind everything
	var bg := MeshInstance3D.new()
	var bgm := BoxMesh.new()
	bgm.size = Vector3(1.6, 1.2, 0.008)
	bg.mesh = bgm
	bg.position = Vector3(0, 0.05, -0.015)
	var bgmat := StandardMaterial3D.new()
	bgmat.albedo_color = Color(0.025, 0.04, 0.08, 0.9)
	bgmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bgmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bg.set_surface_override_material(0, bgmat)
	add_child(bg)

	# Top bar (cyan)
	_add_bar(Vector3(0, 0.65, 0), Vector3(1.6, 0.005, 0.01), Color(0.212, 0.859, 0.98))
	# Bottom bar (violet)
	_add_bar(Vector3(0, -0.55, 0), Vector3(1.6, 0.005, 0.01), Color(0.788, 0.471, 1.0))
	# "MAIN MENU" label above cards
	var mm := Label3D.new()
	mm.text = "MAIN MENU"
	mm.font_size = 16
	mm.pixel_size = 0.001
	mm.position = Vector3(-0.65, 0.58, 0.005)
	mm.modulate = Color(0.6, 0.75, 0.85, 0.7)
	mm.outline_size = 0
	mm.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	add_child(mm)


func _build_cards() -> void:
	var card_w := 0.46
	var card_h := 0.42
	var gap := 0.06
	var start_x := -(card_w + gap)
	var start_y := 0.3

	for data in CARD_DATA:
		var cx: float = start_x + data["col"] * (card_w + gap)
		var cy: float = start_y - data["row"] * (card_h + gap)
		var card := _make_card(data["name"], data["action"], data["color"], data["accent"],
							   Vector3(cx, cy, 0), Vector2(card_w, card_h))
		cards.append(card)


func _make_card(text: String, action: String, color: Color, accent: Color,
				pos: Vector3, size: Vector2) -> Dictionary:
	var root := Node3D.new()
	root.position = pos
	add_child(root)

	# Card body (collision)
	var body := StaticBody3D.new()
	body.name = "Card_" + action
	body.collision_layer = 2
	body.collision_mask = 0
	root.add_child(body)

	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(size.x, size.y, 0.03)
	shape.shape = box
	body.add_child(shape)

	# Card background
	var bg := MeshInstance3D.new()
	var bgm := BoxMesh.new()
	bgm.size = Vector3(size.x, size.y, 0.012)
	bg.mesh = bgm
	var bg_mat := StandardMaterial3D.new()
	bg_mat.albedo_color = Color(0.06, 0.09, 0.15)
	bg_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bg.set_surface_override_material(0, bg_mat)
	root.add_child(bg)

	# Top banner (colored area like Echo's card artwork)
	var banner := MeshInstance3D.new()
	var bm := BoxMesh.new()
	var banner_h := size.y * 0.6
	bm.size = Vector3(size.x - 0.02, banner_h, 0.014)
	banner.mesh = bm
	banner.position = Vector3(0, (size.y - banner_h) * 0.5 - 0.01, 0.002)
	var banner_mat := StandardMaterial3D.new()
	banner_mat.albedo_color = accent
	banner_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	banner.set_surface_override_material(0, banner_mat)
	root.add_child(banner)

	# Geometric icon in the banner center
	var icon := _make_icon(action, color)
	icon.position = Vector3(0, (size.y - banner_h) * 0.5 - 0.01, 0.02)
	root.add_child(icon)

	# Bottom edge accent line
	var edge := MeshInstance3D.new()
	var em := BoxMesh.new()
	em.size = Vector3(size.x, 0.006, 0.014)
	edge.mesh = em
	edge.position = Vector3(0, -size.y * 0.5 + 0.003, 0.002)
	var emat := StandardMaterial3D.new()
	emat.albedo_color = color
	emat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	edge.set_surface_override_material(0, emat)
	root.add_child(edge)

	# Card label
	var label := Label3D.new()
	label.text = text
	label.font_size = 28
	label.pixel_size = 0.001
	label.position = Vector3(0, -size.y * 0.5 + 0.055, 0.02)
	label.modulate = Color(0.95, 0.97, 1.0)
	label.outline_size = 0
	root.add_child(label)

	return {
		"body": body,
		"bg": bg,
		"bg_mat": bg_mat,
		"banner_mat": banner_mat,
		"edge": edge,
		"label": label,
		"action": action,
		"color": color,
		"accent": accent,
		"root": root,
	}


func _make_icon(action: String, color: Color) -> Node3D:
	var icon := Node3D.new()
	var imat := StandardMaterial3D.new()
	imat.albedo_color = color
	imat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	match action:
		"play":
			# Play triangle
			var tri := MeshInstance3D.new()
			var pm := PrismMesh.new()
			pm.size = Vector3(0.08, 0.1, 0.01)
			tri.mesh = pm
			tri.rotation_degrees.z = -90.0
			tri.set_surface_override_material(0, imat)
			icon.add_child(tri)
		"practice":
			# Target circles
			for r in [0.05, 0.035, 0.02]:
				var ring := MeshInstance3D.new()
				var cm := CylinderMesh.new()
				cm.top_radius = r
				cm.bottom_radius = r
				cm.height = 0.008
				cm.radial_segments = 12
				ring.mesh = cm
				ring.rotation_degrees.x = 90.0
				ring.set_surface_override_material(0, imat)
				icon.add_child(ring)
		"tutorial":
			# Book shape (two rectangles)
			for side in [-1.0, 1.0]:
				var page := MeshInstance3D.new()
				var pgm := BoxMesh.new()
				pgm.size = Vector3(0.04, 0.06, 0.005)
				page.mesh = pgm
				page.position = Vector3(side * 0.025, 0, 0)
				page.rotation_degrees.y = side * 10.0
				page.set_surface_override_material(0, imat)
				icon.add_child(page)
		"facility":
			# Station/building shape
			var base_b := MeshInstance3D.new()
			var bb := BoxMesh.new()
			bb.size = Vector3(0.08, 0.04, 0.008)
			base_b.mesh = bb
			base_b.position.y = -0.02
			base_b.set_surface_override_material(0, imat)
			icon.add_child(base_b)
			var tower := MeshInstance3D.new()
			var tb := BoxMesh.new()
			tb.size = Vector3(0.03, 0.07, 0.008)
			tower.mesh = tb
			tower.position.y = 0.015
			tower.set_surface_override_material(0, imat)
			icon.add_child(tower)
		"cosmetics":
			# Diamond/gem shape
			var gem := MeshInstance3D.new()
			var gm := PrismMesh.new()
			gm.size = Vector3(0.06, 0.07, 0.01)
			gem.mesh = gm
			gem.set_surface_override_material(0, imat)
			icon.add_child(gem)
		"dev_tools":
			# Gear/wrench cross
			var h := MeshInstance3D.new()
			var hm := BoxMesh.new()
			hm.size = Vector3(0.08, 0.02, 0.008)
			h.mesh = hm
			h.set_surface_override_material(0, imat)
			icon.add_child(h)
			var v := MeshInstance3D.new()
			var vm := BoxMesh.new()
			vm.size = Vector3(0.02, 0.08, 0.008)
			v.mesh = vm
			v.set_surface_override_material(0, imat)
			icon.add_child(v)

	return icon


func _add_bar(pos: Vector3, size: Vector3, color: Color) -> void:
	var bar := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	bar.mesh = bm
	bar.position = pos
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bar.set_surface_override_material(0, mat)
	add_child(bar)


func _process(delta: float) -> void:
	trigger_cooldown -= delta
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

	for hand_name in ["XROrigin3D/LeftHand", "XROrigin3D/RightHand"]:
		var hand := player.get_node_or_null(hand_name) as XRController3D
		if not hand:
			continue
		var from := hand.global_position
		var forward := -hand.global_basis.z
		var to := from + forward * 5.0
		var query := PhysicsRayQueryParameters3D.create(from, to, 2)
		var result := space.intersect_ray(query)
		if result.is_empty():
			continue
		var hit_body = result["collider"]
		for i in range(cards.size()):
			if cards[i]["body"] == hit_body:
				var dist := from.distance_to(result["position"])
				if dist < best_dist:
					best_dist = dist
					best_idx = i
				break

	if best_idx != hovered_idx:
		if hovered_idx >= 0 and hovered_idx < cards.size():
			_set_card_hover(hovered_idx, false)
		hovered_idx = best_idx
		if hovered_idx >= 0 and hovered_idx < cards.size():
			_set_card_hover(hovered_idx, true)

	if hovered_idx >= 0 and trigger_cooldown <= 0.0:
		for hand_name in ["XROrigin3D/LeftHand", "XROrigin3D/RightHand"]:
			var hand := player.get_node_or_null(hand_name) as XRController3D
			if not hand:
				continue
			var trigger_name := "trigger_left" if "Left" in hand_name else "trigger_right"
			if hand.get_float(trigger_name) > 0.7:
				trigger_cooldown = 0.5
				menu_action.emit(cards[hovered_idx]["action"])
				hovered_idx = -1
				return


func _set_card_hover(idx: int, hover: bool) -> void:
	var card := cards[idx]
	if hover:
		card["bg_mat"].albedo_color = Color(0.12, 0.18, 0.28)
		card["banner_mat"].albedo_color = card["color"]
		card["root"].position.z = 0.015
	else:
		card["bg_mat"].albedo_color = Color(0.06, 0.09, 0.15)
		card["banner_mat"].albedo_color = card["accent"]
		card["root"].position.z = 0.0
