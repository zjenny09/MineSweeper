extends Control

const DASH_COUNT := 16
const DASH_FILL := 0.58
const RING_COLOR := Color("f3e7a1")

var _button: BaseButton


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_button = get_parent() as BaseButton
	resized.connect(queue_redraw)
	set_process(false)
	if _button != null:
		_button.mouse_entered.connect(_update_visibility)
		_button.mouse_exited.connect(_update_visibility)
		_button.focus_entered.connect(_update_visibility)
		_button.focus_exited.connect(_update_visibility)
		_button.button_down.connect(_update_visibility)
		_button.button_up.connect(_update_visibility)
		_button.draw.connect(_update_visibility)
	_update_visibility()


func _draw() -> void:
	if _button == null:
		return
	var unit := minf(size.x, size.y)
	var center := Vector2(size.x * 0.5, size.y * 0.465)
	var radius := unit * 0.365
	var line_width := maxf(2.0, unit * 0.026)
	var segment_angle := TAU / float(DASH_COUNT)
	for dash_index in range(DASH_COUNT):
		var start_angle := float(dash_index) * segment_angle
		var end_angle := start_angle + segment_angle * DASH_FILL
		draw_arc(
			center,
			radius,
			start_angle,
			end_angle,
			6,
			RING_COLOR,
			line_width,
			true
		)


func _update_visibility() -> void:
	if _button == null:
		visible = false
		return
	var should_show := (
		not _button.disabled
		and (_button.is_hovered() or _button.has_focus() or _button.button_pressed)
	)
	if visible == should_show:
		return
	visible = should_show
	if visible:
		queue_redraw()
