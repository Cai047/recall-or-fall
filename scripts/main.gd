extends Node3D
## Composition only. Future game logic can live beside Arena, Player and HUD.

const Controller = preload("res://scripts/round_controller.gd")
const RoundReveal = preload("res://scripts/round_reveal.gd")

@onready var arena: SkyArena = $Arena
@onready var player: RecallPlayer = $Player
@onready var hud: CanvasLayer = $HUD
@onready var round_controller: Controller = $RoundController
@onready var round_reveal: RoundReveal = $RoundReveal


func _ready() -> void:
	player.mouse_capture_changed.connect(hud.update_capture_hint)
	player.sprint_unlock_changed.connect(hud.update_sprint_hint)
	hud.update_capture_hint(player.mouse_captured)
	hud.update_sprint_hint(player.sprint_unlocked)
	round_controller.initialize(arena, player, hud)
	round_controller.restart_countdown_changed.connect(round_reveal.darken_before_restart)
	player.respawned.connect(round_reveal.reveal_board)
