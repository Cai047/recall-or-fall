extends Node3D
## Composition only. Future game logic can live beside Arena, Player and HUD.

const Controller = preload("res://scripts/round_controller.gd")
const RoundReveal = preload("res://scripts/round_reveal.gd")
const SuccessFeedback = preload("res://scripts/success_feedback.gd")
const SprintUnlockNotice = preload("res://scripts/sprint_unlock_notice.gd")
const AudioSettings = preload("res://scripts/audio_settings.gd")

var ui_managed: bool = false

@onready var arena: SkyArena = $Arena
@onready var player: RecallPlayer = $Player
@onready var hud: CanvasLayer = $HUD
@onready var round_controller: Controller = $RoundController
@onready var round_reveal: RoundReveal = $RoundReveal
@onready var success_feedback: SuccessFeedback = $SuccessFeedback
@onready var sprint_unlock_notice: SprintUnlockNotice = $SprintUnlockNotice


func _ready() -> void:
	player.mouse_capture_changed.connect(hud.update_capture_hint)
	player.sprint_unlock_changed.connect(hud.update_sprint_hint)
	if not ui_managed:
		player.sprint_unlock_changed.connect(sprint_unlock_notice.set_unlocked)
	player.respawned.connect(_update_sprint_availability)
	hud.update_capture_hint(player.mouse_captured)
	hud.update_sprint_hint(player.sprint_unlocked)
	round_controller.initialize(arena, player, hud)
	$RoundAudio.bind(round_controller, player)
	if round_controller.rounds_enabled and not ui_managed:
		var settings := AudioSettings.new()
		hud.add_child(settings)
		settings.bind($RoundAudio, player, round_controller)
	_update_sprint_availability()
	round_controller.restart_countdown_changed.connect(round_reveal.darken_before_restart)
	player.respawned.connect(round_reveal.reveal_board)
	round_controller.round_finished.connect(_show_success_feedback)
	player.respawned.connect(success_feedback.clear)


func _show_success_feedback(result: Controller.Result) -> void:
	if not result.passed:
		return
	var tile := arena.get_tile_body(result.selected_tile)
	if tile == null:
		return
	var feet := player.global_position
	feet.y = tile.global_position.y
	success_feedback.play_at(feet)


func _update_sprint_availability() -> void:
	player.sprint_unlocked = round_controller.rounds_enabled and round_controller.level >= Controller.SPRINT_UNLOCK_LEVEL
