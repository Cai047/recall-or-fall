extends "res://scripts/round_audio.gd"

const Tutorial = preload("res://scripts/tutorial/tutorial_controller.gd")


func on_step_changed(step: Tutorial.Step) -> void:
	match step:
		Tutorial.Step.MOVEMENT, Tutorial.Step.MEMORIZE:
			_sync_phase(RoundController.Phase.READY)
		Tutorial.Step.RECALL:
			_sync_phase(RoundController.Phase.MOVE)
		Tutorial.Step.COMPLETE, Tutorial.Step.FAILED:
			_sync_phase(RoundController.Phase.RESULT)
			play_result(step == Tutorial.Step.COMPLETE)
