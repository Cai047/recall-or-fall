extends CanvasLayer

const Controller = preload("res://scripts/round_controller.gd")
const View = preload("res://scenes/hud_view.tscn")
const Result = Controller.Result

var intro: Control
var round_title: Label
var status: VBoxContainer
var phase_label: Label
var target_row: HBoxContainer
var target_swatch: ColorRect
var target_name: Label
var countdown: Label
var feedback: Label
var _intro_countdown: Label
var _sprint_hint: Label
var _round_mode := false
var _sprint_unlocked := false


func _ready() -> void:
	layer = 10
	var view := View.instantiate()
	add_child(view)
	intro = view.get_node("Intro")
	round_title = intro.get_node("Center/Content/RoundTitle")
	_intro_countdown = intro.get_node("Center/Content/Countdown")
	_sprint_hint = intro.get_node("Center/Content/SprintHint")
	status = view.get_node("Status")
	phase_label = status.get_node("Phase")
	target_row = status.get_node("Target")
	target_swatch = target_row.get_node("Swatch")
	target_name = target_row.get_node("Name")
	countdown = status.get_node("Countdown")
	feedback = status.get_node("Feedback")
	set_round_mode(_round_mode)
	update_sprint_hint(_sprint_unlocked)


func set_round_mode(enabled: bool) -> void:
	_round_mode = enabled
	if is_instance_valid(intro):
		intro.hide()
		status.hide()


func update_round(controller: Controller, target_color: Color, color_name: String) -> void:
	intro.visible = _round_mode and controller.phase == Controller.Phase.READY
	status.visible = _round_mode and controller.phase in [Controller.Phase.MEMORIZE, Controller.Phase.MOVE, Controller.Phase.RESULT]
	round_title.text = "ROUND %02d" % controller.level
	_intro_countdown.text = "Memorize begins in %d" % ceili(controller.seconds_remaining)
	update_sprint_hint(_sprint_unlocked)
	target_row.visible = controller.phase == Controller.Phase.MOVE and controller.target_color_id >= 0
	target_swatch.color = target_color
	target_name.text = color_name.to_upper()
	phase_label.text = "MEMORIZE THE BOARD" if controller.phase == Controller.Phase.MEMORIZE else "FIND THIS COLOR"
	phase_label.visible = controller.phase != Controller.Phase.RESULT
	countdown.visible = controller.phase in [Controller.Phase.MEMORIZE, Controller.Phase.MOVE]
	countdown.text = "%02d" % ceili(controller.seconds_remaining)
	countdown.modulate = Color("ffbc9c") if controller.phase == Controller.Phase.MOVE and controller.seconds_remaining <= 3.0 else Color.WHITE
	feedback.visible = controller.phase == Controller.Phase.RESULT and controller.result != null
	if feedback.visible:
		var messages := {
			Result.Reason.CORRECT: "CORRECT",
			Result.Reason.WRONG_COLOR: "WRONG COLOR",
			Result.Reason.NO_TILE: "NO TILE UNDERFOOT",
			Result.Reason.AIRBORNE: "LAND ON THE TILE",
			Result.Reason.FELL: "TRY AGAIN",
		}
		feedback.text = messages.get(controller.result.reason, "TRY AGAIN")
		feedback.modulate = Color("bce9d0") if controller.result.passed else Color("ffd0bb")


func update_sprint_hint(unlocked: bool) -> void:
	_sprint_unlocked = unlocked
	if not is_instance_valid(_sprint_hint):
		return
	_sprint_hint.visible = unlocked
	for event in InputMap.action_get_events("sprint"):
		if event is InputEventKey:
			var code: int = event.physical_keycode if event.physical_keycode != 0 else event.keycode
			_sprint_hint.text = "Hold %s to sprint" % OS.get_keycode_string(code)
			break


func update_capture_hint(_captured: bool) -> void:
	pass
