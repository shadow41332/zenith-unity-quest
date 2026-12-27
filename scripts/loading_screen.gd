extends Node3D

## Echo-style loading screen: centered logo, clean bar, ambient particles.
## Made by @g.u.tt

@onready var title_label: Label3D = $TitleLabel
@onready var subtitle_label: Label3D = $SubtitleLabel
@onready var progress_bar: MeshInstance3D = $ProgressBar
@onready var progress_bg: MeshInstance3D = $ProgressBG
@onready var status_label: Label3D = $StatusLabel

var anim_time: float = 0.0
var target_progress: float = 0.0
var accent_rings: Array[MeshInstance3D] = []


func _ready() -> void:
	if title_label:
		title_label.text = "ZENITH"
	if subtitle_label:
		subtitle_label.text = "COMPETITIVE VR ARENA"
	if status_label:
		status_label.text = "INITIALIZING..."

	_build_accent_geometry()


func _build_accent_geometry() -> void:
	var ring_mat := StandardMaterial3D.new()
	ring_mat.albedo_color = Color(0.05, 0.22, 0.28)
	ring_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	for i in range(2):
		var ring := MeshInstance3D.new()
		var torus := CylinderMesh.new()
		torus.top_radius = 0.5 + i * 0.3
		torus.bottom_radius = 0.5 + i * 0.3
		torus.height = 0.005
		torus.radial_segments = 8
		ring.mesh = torus
		ring.position = Vector3(0, 0.5, -0.05)
		ring.set_surface_override_material(0, ring_mat)
		add_child(ring)
		accent_rings.append(ring)

	var line_mat := StandardMaterial3D.new()
	line_mat.albedo_color = Color(0.06, 0.25, 0.3)
	line_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	for yoff in [0.14, 0.06]:
		var line := MeshInstance3D.new()
		var lm := BoxMesh.new()
		lm.size = Vector3(0.7, 0.001, 0.001)
		line.mesh = lm
		line.position = Vector3(0, yoff, 0.001)
		line.set_surface_override_material(0, line_mat)
		add_child(line)


func _process(delta: float) -> void:
	anim_time += delta

	if title_label:
		title_label.position.y = 0.5 + sin(anim_time * 0.6) * 0.015

	if subtitle_label:
		var pulse := 0.6 + 0.4 * sin(anim_time * 1.2)
		subtitle_label.modulate = Color(0.212 * pulse, 0.859 * pulse, 0.98 * pulse)

	if progress_bar:
		progress_bar.scale.x = lerpf(progress_bar.scale.x, target_progress, delta * 4.0)

	for i in range(accent_rings.size()):
		var ring := accent_rings[i]
		ring.rotation.y += delta * (0.15 + i * 0.1)
		ring.rotation.x = sin(anim_time * 0.3 + i * 0.8) * 0.1


func set_progress(value: float, status_text: String = "") -> void:
	target_progress = clampf(value, 0.0, 1.0)
	if status_label and status_text != "":
		status_label.text = status_text
