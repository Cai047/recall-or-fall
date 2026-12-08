extends Node
## Listens to the same round clock as the HUD. Pause/resume follows the
## existing mouse capture control. Volume properties can also be set by UI.

const SoundBank = preload("res://scripts/round_sound_bank.gd")
const SILENT_DB := -80.0
const FADE_SECONDS := 0.30

## Set to 1.0 for an un-ducked listening comparison using the same board.
@export_range(0.0, 1.0, 0.01) var move_music_factor := 0.30

@export_range(0.0, 1.0, 0.01) var music_volume := 0.25:
	set(value):
		music_volume = clampf(value, 0.0, 1.0)
		if is_node_ready():
			_update_music_gain()

@export_range(0.0, 1.0, 0.01) var effects_volume := 0.65:
	set(value):
		effects_volume = clampf(value, 0.0, 1.0)
		if is_node_ready():
			_effects.volume_db = _db(effects_volume)

var _bank: SoundBank
var _music := AudioStreamPlayer.new()
var _effects := AudioStreamPlayer.new()
var _round: RoundController
var _last_phase := -1
var _last_second := -1
var _captured := false
var _ducked := false
var _fade: Tween
var _preview: Tween


func _ready() -> void:
	_music.name = "Music"
	_effects.name = "Effects"
	add_child(_music)
	add_child(_effects)
	_music.volume_db = SILENT_DB
	_effects.volume_db = _db(effects_volume)


func bind(controller: RoundController, player: RecallPlayer) -> void:
	if not controller.rounds_enabled:
		return
	_round = controller
	_round.state_changed.connect(_sync_round)
	_round.round_finished.connect(_on_result)
	_round.sequence_step_completed.connect(_on_sequence_step)
	bind_player(player)


func bind_player(player: RecallPlayer) -> void:
	_bank = SoundBank.new()
	_music.stream = _bank.music
	_music.play()
	player.mouse_capture_changed.connect(_on_capture)
	_on_capture(player.mouse_captured)


func _sync_round() -> void:
	var phase := _round.phase
	_sync_phase(phase)
	# In a color sequence the step chime marks a fresh timer. A tick here
	# would replace it on the same audio player before it could be heard.
	if phase != RoundController.Phase.MOVE or _round.mode_level == RoundController.SEQUENCE_LEVEL:
		return
	play_countdown(_round.seconds_remaining)


func _sync_phase(phase: int) -> void:
	if phase == _last_phase:
		return
	_last_phase = phase
	_last_second = -1
	_ducked = phase == RoundController.Phase.MOVE
	_update_music_gain()
	if phase == RoundController.Phase.READY:
		_effects.stop()
	if _captured and _ducked:
		_play(_bank.move)


func play_countdown(seconds_left: float) -> void:
	var second := ceili(seconds_left)
	if second == _last_second:
		return
	_last_second = second
	if _captured and second >= 1 and second <= _bank.ticks.size():
		_play(_bank.ticks[second - 1])


func _on_sequence_step() -> void:
	if _captured:
		_play(_bank.success)


func _on_result(result: RoundController.Result) -> void:
	play_result(result.passed)


func play_result(passed: bool) -> void:
	if _captured:
		_play(_bank.success if passed else _bank.failure)


func _on_capture(captured: bool) -> void:
	_stop_preview()
	_captured = captured
	if not captured:
		_effects.stop()
	if _round != null:
		_sync_round()
	_update_music_gain()


func _update_music_gain() -> void:
	if _fade:
		_fade.kill()
	var target := music_volume if _captured else 0.0
	if _ducked:
		target *= move_music_factor
	# Fade linear amplitude, so a fade from silence is audible immediately.
	var current_gain := db_to_linear(_music.volume_db)
	_fade = create_tween()
	_fade.tween_method(_set_music_gain, current_gain, target, FADE_SECONDS)


func _set_music_gain(gain: float) -> void:
	_music.volume_db = _db(gain)


func _play(stream: AudioStreamWAV) -> void:
	_effects.stream = stream
	_effects.play()


## Audition the final three cues at game cadence while adjusting effects.
## The preview uses its own tween so the paused round clock stays frozen.
func preview_countdown() -> void:
	if _captured or _bank == null:
		return
	_stop_preview()
	_play(_bank.ticks[2])
	_preview = create_tween()
	_preview.tween_interval(1.0)
	_preview.tween_callback(_play.bind(_bank.ticks[1]))
	_preview.tween_interval(1.0)
	_preview.tween_callback(_play.bind(_bank.ticks[0]))


func _stop_preview() -> void:
	if _preview:
		_preview.kill()
		_preview = null
		_effects.stop()


func _db(gain: float) -> float:
	return maxf(SILENT_DB, linear_to_db(gain)) if gain > 0.0 else SILENT_DB
