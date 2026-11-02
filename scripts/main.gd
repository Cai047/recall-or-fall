extends Node3D
## Composition only. Future game logic can live beside Arena, Player and HUD.

@onready var player: RecallPlayer = $Player
@onready var hud: CanvasLayer = $HUD


func _ready() -> void:
	player.mouse_capture_changed.connect(hud.update_capture_hint)
	player.sprint_unlock_changed.connect(hud.update_sprint_hint)
	hud.update_capture_hint(player.mouse_captured)
	hud.update_sprint_hint(player.sprint_unlocked)
