extends Node

## Global game manager (autoload). Tracks game state, settings, cosmetics.
## Made by @g.u.tt

enum GameState { LOADING, MENU, FACILITY, ARENA, SCRAP_RUN, SPECTATOR, TUTORIAL }
enum GameMode { TRAINING, ARCADE, OG_COMP, SCRAP_RUN, INFECTION, PRACTICE, TUTORIAL }
enum ArenaType { APEX, OG, NEBULA, FORGE, SCRAPYARD, PRACTICE_COURT, TRAINING_COURSE }

const VERSION := "0.1.0"
const BUILD_NAME := "ZENITH Developer Offline Edition"
const CREATOR := "@g.u.tt"

var state: GameState = GameState.LOADING
var current_mode: GameMode = GameMode.TRAINING
var current_arena: ArenaType = ArenaType.APEX

# Player settings (saved locally)
var player_name: String = "DEVELOPER"
var player_skin: int = 0
var player_helmet: int = 0
var player_trail: int = 0
var player_goal_fx: int = 0
var player_title: String = "OWNER"

# Graphics
var quality_preset: int = 1  # 0=Performance, 1=Balanced, 2=High
var target_fps: int = 72
var msaa_level: int = 2

# Movement
var smooth_turn_speed: float = 2.0
var snap_turn_angle: float = 45.0
var use_snap_turn: bool = false
var movement_sensitivity: float = 1.0

# Audio
var master_volume: float = 1.0
var sfx_volume: float = 1.0
var music_volume: float = 0.7
var ambient_volume: float = 0.5

# Match state
var scores: Array[int] = [0, 0]
var match_time: float = 0.0
var match_duration: float = 300.0
var is_match_active: bool = false

# Developer flags
var dev_mode: bool = true
var show_fps: bool = true
var show_collision: bool = false
var bot_difficulty: int = 1  # 0=Easy, 1=Normal, 2=Hard, 3=Competitive

# Save file path
const SAVE_PATH := "user://zenith_save.cfg"

func _ready() -> void:
	load_settings()

func save_settings() -> void:
	var config := ConfigFile.new()
	config.set_value("player", "name", player_name)
	config.set_value("player", "skin", player_skin)
	config.set_value("player", "helmet", player_helmet)
	config.set_value("player", "trail", player_trail)
	config.set_value("player", "goal_fx", player_goal_fx)
	config.set_value("player", "title", player_title)
	config.set_value("graphics", "quality", quality_preset)
	config.set_value("graphics", "target_fps", target_fps)
	config.set_value("movement", "smooth_turn_speed", smooth_turn_speed)
	config.set_value("movement", "snap_turn_angle", snap_turn_angle)
	config.set_value("movement", "use_snap_turn", use_snap_turn)
	config.set_value("movement", "sensitivity", movement_sensitivity)
	config.set_value("audio", "master", master_volume)
	config.set_value("audio", "sfx", sfx_volume)
	config.set_value("audio", "music", music_volume)
	config.set_value("audio", "ambient", ambient_volume)
	config.set_value("dev", "show_fps", show_fps)
	config.set_value("dev", "bot_difficulty", bot_difficulty)
	config.save(SAVE_PATH)

func load_settings() -> void:
	var config := ConfigFile.new()
	if config.load(SAVE_PATH) != OK:
		return
	player_name = config.get_value("player", "name", "DEVELOPER")
	player_skin = config.get_value("player", "skin", 0)
	player_helmet = config.get_value("player", "helmet", 0)
	player_trail = config.get_value("player", "trail", 0)
	player_goal_fx = config.get_value("player", "goal_fx", 0)
	player_title = config.get_value("player", "title", "OWNER")
	quality_preset = config.get_value("graphics", "quality", 1)
	target_fps = config.get_value("graphics", "target_fps", 72)
	smooth_turn_speed = config.get_value("movement", "smooth_turn_speed", 2.0)
	snap_turn_angle = config.get_value("movement", "snap_turn_angle", 45.0)
	use_snap_turn = config.get_value("movement", "use_snap_turn", false)
	movement_sensitivity = config.get_value("movement", "sensitivity", 1.0)
	master_volume = config.get_value("audio", "master", 1.0)
	sfx_volume = config.get_value("audio", "sfx", 1.0)
	music_volume = config.get_value("audio", "music", 0.7)
	ambient_volume = config.get_value("audio", "ambient", 0.5)
	show_fps = config.get_value("dev", "show_fps", true)
	bot_difficulty = config.get_value("dev", "bot_difficulty", 1)

func start_match(mode: GameMode, arena: ArenaType) -> void:
	current_mode = mode
	current_arena = arena
	scores = [0, 0]
	match_time = 0.0
	is_match_active = true
	match_duration = 300.0 if mode == GameMode.OG_COMP else 180.0
	state = GameState.ARENA if mode != GameMode.SCRAP_RUN else GameState.SCRAP_RUN

func score_goal(team: int) -> void:
	if team >= 0 and team < 2:
		scores[team] += 1

func is_match_over() -> bool:
	if current_mode == GameMode.OG_COMP:
		return scores[0] >= 4 or scores[1] >= 4
	return match_time >= match_duration

func reset_match() -> void:
	scores = [0, 0]
	match_time = 0.0
	is_match_active = true
