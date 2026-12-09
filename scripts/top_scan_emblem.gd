@tool
class_name TopScanEmblem
extends Control

signal scan_activation_requested
signal scan_cancel_requested

const ART := preload("res://scripts/art_catalog.gd")
const UI_FONT: Font = preload(ART.UI_FONT)
const ENGLISH_FONT: Font = preload("res://assets/fonts/PatrickHand-Regular.ttf")

const RING_CENTER := Vector2(62.0, 56.0)
const EMBLEM_HALF_SIZE := 44.0
const RING_RADIUS := 46.5
const RING_WIDTH := 6.0
const PILL_RECT := Rect2(8.0, 102.0, 108.0, 26.0)
const HESITATION_IDLE_SECONDS := 10.0
const HESITATION_PULSE_DURATION := 1.15
const DESIGN_SIZE := Vector2(124.0, 132.0)

var _theme_name: StringName = &"land"
var _emblem_texture: Texture2D
var _energy := 0
var _threshold := 1
var _display_ratio := 0.0
var _locked := true
var _ready_state := false
var _targeting := false
var _finished := false
var _paused := false
var _tutorial_focus := false
var _hesitation_eligible := false
var _idle_seconds := 0.0
var _hesitation_pulse_time := 0.0
var _anim_time := 0.0
var _hovered := false


func _ready() -> void:
	custom_minimum_size = DESIGN_SIZE
	size = DESIGN_SIZE
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_NONE
	z_index = 2
	mouse_entered.connect(_on_mouse_entered)
	mouse_exited.connect(_on_mouse_exited)
	visibility_changed.connect(_refresh_processing)
	_refresh_processing()


func configure_theme(theme_name: StringName, emblem_texture: Texture2D) -> void:
	_theme_name = theme_name
	_emblem_texture = emblem_texture
	queue_redraw()


func attach_over_emblem(source_emblem: Control) -> void:
	if not is_instance_valid(source_emblem):
		return
	var parent_node := source_emblem.get_parent()
	if parent_node != null and get_parent() != parent_node:
		parent_node.add_child(self)
	var center := source_emblem.position + source_emblem.size * 0.5
	position = center - RING_CENTER
	size = DESIGN_SIZE
	if source_emblem is TextureRect:
		var tex_rect := source_emblem as TextureRect
		if tex_rect.texture != null:
			_emblem_texture = tex_rect.texture
	source_emblem.visible = false
	queue_redraw()


func set_scan_state(
	energy: int,
	threshold: int,
	locked: bool,
	ready: bool,
	targeting: bool,
	finished: bool
) -> void:
	_threshold = maxi(1, threshold)
	_energy = clampi(energy, 0, _threshold)
	_locked = locked
	_ready_state = ready
	_targeting = targeting
	_finished = finished
	if not (_ready_state and not _paused):
		_hovered = false
	_update_cursor_and_tooltip()
	_refresh_processing()
	queue_redraw()


func set_tooltip_copy(text: String) -> void:
	tooltip_text = "" if _paused else text


func set_tutorial_focus(enabled: bool) -> void:
	if _tutorial_focus == enabled:
		return
	_tutorial_focus = enabled
	_refresh_processing()
	queue_redraw()


func set_paused(paused: bool) -> void:
	if _paused == paused:
		return
	_paused = paused
	if paused:
		tooltip_text = ""
	_update_cursor_and_tooltip()
	_refresh_processing()
	queue_redraw()


func set_hesitation_eligible(eligible: bool) -> void:
	if _hesitation_eligible == eligible:
		return
	_hesitation_eligible = eligible
	if not eligible:
		_idle_seconds = 0.0
	_refresh_processing()


func notify_player_activity() -> void:
	_idle_seconds = 0.0


func trigger_hesitation_pulse() -> void:
	_hesitation_pulse_time = HESITATION_PULSE_DURATION
	_refresh_processing()
	queue_redraw()


func get_idle_seconds() -> float:
	return _idle_seconds


func is_hesitation_pulsing() -> bool:
	return _hesitation_pulse_time > 0.0


func refresh_localized_text() -> void:
	queue_redraw()


func _update_cursor_and_tooltip() -> void:
	var clickable := (_ready_state or _targeting) and not _paused and not _finished
	mouse_default_cursor_shape = (
		Control.CURSOR_POINTING_HAND if clickable else Control.CURSOR_ARROW
	)


func _refresh_processing() -> void:
	var target_ratio := clampf(float(_energy) / float(_threshold), 0.0, 1.0)
	var ratio_settling := absf(_display_ratio - target_ratio) > 0.002
	var needs_anim := (
		is_visible_in_tree()
		and not _paused
		and (
			_ready_state
			or _targeting
			or _tutorial_focus
			or _hesitation_pulse_time > 0.0
			or _hesitation_eligible
			or ratio_settling
		)
	)
	set_process(needs_anim)


func _process(delta: float) -> void:
	if not is_visible_in_tree() or _paused:
		set_process(false)
		return
	var step := maxf(0.0, delta)
	_anim_time += step
	var target_ratio := clampf(float(_energy) / float(_threshold), 0.0, 1.0)
	if absf(_display_ratio - target_ratio) > 0.002:
		_display_ratio = lerpf(_display_ratio, target_ratio, minf(1.0, step * 10.0))
	else:
		_display_ratio = target_ratio
	if _hesitation_pulse_time > 0.0:
		_hesitation_pulse_time = maxf(0.0, _hesitation_pulse_time - step)
	if _hesitation_eligible:
		_idle_seconds += step
		if _idle_seconds >= HESITATION_IDLE_SECONDS:
			_idle_seconds = 0.0
			_hesitation_pulse_time = HESITATION_PULSE_DURATION
	queue_redraw()
	_refresh_processing()


func _gui_input(event: InputEvent) -> void:
	if _paused or _finished:
		return
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed:
			if _targeting:
				notify_player_activity()
				scan_cancel_requested.emit()
				accept_event()
			elif _ready_state:
				notify_player_activity()
				scan_activation_requested.emit()
				accept_event()


func _on_mouse_entered() -> void:
	_hovered = true
	queue_redraw()


func _on_mouse_exited() -> void:
	_hovered = false
	queue_redraw()


func _theme_palette() -> Dictionary:
	match _theme_name:
		&"ocean":
			return {
				"track": Color(0.05, 0.22, 0.30, 0.56),
				"fill": Color(0.24, 0.80, 0.92, 0.95),
				"pill_bg": Color(0.88, 0.97, 0.99, 0.94),
				"pill_border": Color(0.16, 0.52, 0.64, 0.72),
				"pill_ink": Color(0.06, 0.25, 0.36, 1.0),
			}
		&"sky":
			return {
				"track": Color(0.14, 0.22, 0.38, 0.54),
				"fill": Color(0.36, 0.76, 0.98, 0.95),
				"pill_bg": Color(0.92, 0.96, 1.0, 0.94),
				"pill_border": Color(0.26, 0.48, 0.74, 0.72),
				"pill_ink": Color(0.09, 0.24, 0.40, 1.0),
			}
	return {
		"track": Color(0.16, 0.22, 0.14, 0.54),
		"fill": Color(0.30, 0.78, 0.42, 0.95),
		"pill_bg": Color(0.97, 0.94, 0.83, 0.94),
		"pill_border": Color(0.30, 0.52, 0.30, 0.72),
		"pill_ink": Color(0.11, 0.29, 0.16, 1.0),
	}


func _draw() -> void:
	var palette: Dictionary = _theme_palette()
	var center := RING_CENTER
	var pulse_norm := (
		1.0 - _hesitation_pulse_time / HESITATION_PULSE_DURATION
		if _hesitation_pulse_time > 0.0
		else 0.0
	)
	var hop_offset := 0.0
	var hop_scale := 1.0
	if _hesitation_pulse_time > 0.0:
		var spring := sin(pulse_norm * PI * 2.0) * (1.0 - pulse_norm * 0.55)
		hop_offset = -maxf(0.0, spring) * 9.0
		hop_scale = 1.0 + sin(pulse_norm * PI) * 0.12
	var draw_center := center + Vector2(0.0, hop_offset)

	# 1. Tutorial focus warm backlight
	if _tutorial_focus:
		var glow_pulse := 0.5 + 0.5 * sin(_anim_time * 4.2)
		draw_circle(draw_center, 66.0 + glow_pulse * 6.0, Color(1.0, 0.92, 0.42, 0.22))
		draw_circle(draw_center, 55.0 + glow_pulse * 4.0, Color(1.0, 0.95, 0.56, 0.34))

	# 2. Scheme B hesitation sonar rings (2 staggered waves)
	if _hesitation_pulse_time > 0.0:
		for wave_idx in range(2):
			var wave_t := clampf((pulse_norm - float(wave_idx) * 0.22) / 0.78, 0.0, 1.0)
			if wave_t > 0.0 and wave_t < 1.0:
				var r := RING_RADIUS + wave_t * 56.0
				var a := (1.0 - wave_t) * 0.72
				draw_arc(draw_center, r, 0.0, TAU, 48, Color(0.26, 0.92, 0.78, a), 3.6 - wave_t * 1.6, true)
				draw_arc(draw_center, r - 3.0, 0.0, TAU, 48, Color(1.0, 0.90, 0.40, a * 0.75), 2.0, true)

	# 3. Ready aura halo
	var ready_breath := 0.5 + 0.5 * sin(_anim_time * 3.8)
	if (_ready_state or _targeting) and not _finished:
		var halo_color := (
			Color(0.22, 0.90, 1.0, 0.26 + ready_breath * 0.14)
			if _targeting
			else Color(0.28, 0.94, 0.76, 0.20 + ready_breath * 0.14)
		)
		draw_circle(draw_center, RING_RADIUS + 7.5, halo_color)

	# 4. Circular charge track & progress arc
	var start_angle := -PI * 0.5
	var track_color: Color = palette["track"]
	if _finished:
		track_color.a *= 0.45
	draw_arc(draw_center, RING_RADIUS, 0.0, TAU, 48, track_color, RING_WIDTH, true)

	if not _finished and _display_ratio > 0.004:
		var arc_color: Color = palette["fill"]
		if _locked:
			arc_color = Color(arc_color.r, arc_color.g, arc_color.b, 0.45)
		elif _targeting:
			arc_color = Color(0.20, 0.92, 1.0, 1.0)
		elif _ready_state:
			arc_color = Color(0.28, 0.94, 0.76, 1.0).lerp(Color(1.0, 0.90, 0.38, 1.0), ready_breath * 0.45)
		var end_angle := start_angle + TAU * _display_ratio
		draw_arc(draw_center, RING_RADIUS, start_angle, end_angle, maxi(8, int(round(48.0 * _display_ratio))), arc_color, RING_WIDTH, true)

	# 3 divider notches (1/3, 2/3, 3/3)
	for tick_idx in range(3):
		var a := start_angle + TAU * (float(tick_idx) / 3.0)
		var dir := Vector2(cos(a), sin(a))
		draw_line(
			draw_center + dir * (RING_RADIUS - RING_WIDTH * 0.55),
			draw_center + dir * (RING_RADIUS + RING_WIDTH * 0.55),
			Color(1.0, 1.0, 1.0, 0.38),
			1.5,
			true
		)

	# 5. Emblem artwork inside ring
	var interactive := (_ready_state or _targeting) and not _paused and not _finished
	var hover_boost := 1.07 if (_hovered and interactive) else 1.0
	var ready_scale := (1.0 + ready_breath * 0.035) if (_ready_state and not _finished) else 1.0
	var emblem_half := EMBLEM_HALF_SIZE * hop_scale * hover_boost * ready_scale
	if _emblem_texture != null:
		var tint := Color.WHITE
		if _finished:
			tint = Color(0.82, 0.85, 0.82, 0.62)
		elif _locked:
			tint = Color(0.92, 0.94, 0.92, 0.82)
		draw_texture_rect(
			_emblem_texture,
			Rect2(draw_center - Vector2.ONE * emblem_half, Vector2.ONE * emblem_half * 2.0),
			false,
			tint
		)

	# 6. Top 3 energy pip dots hugging the upper rim
	var filled_dots := mini(3, int(floor(float(_energy) * 3.0 / float(_threshold))))
	for dot_idx in range(3):
		var dot_angle := -PI * 0.5 + float(dot_idx - 1) * 0.30
		var dot_pos := draw_center + Vector2(cos(dot_angle), sin(dot_angle)) * (RING_RADIUS + 6.5)
		var lit := not _finished and dot_idx < filled_dots
		var dot_color := Color(0.42, 0.48, 0.44, 0.38)
		if lit:
			dot_color = (
				Color(0.70, 0.84, 0.74, 0.62)
				if _locked
				else (Color(0.24, 0.94, 1.0, 1.0) if _targeting else Color(0.98, 0.92, 0.42, 1.0))
			)
		draw_circle(dot_pos, 4.4 if lit else 3.5, Color(0.08, 0.14, 0.10, 0.55))
		draw_circle(dot_pos, 3.2 if lit else 2.5, dot_color)

	# 7. Compact status pill below ring
	if _finished:
		return
	var pill_text := "%d/%d" % [_energy, _threshold]
	var pill_bg: Color = palette["pill_bg"]
	var pill_border: Color = palette["pill_border"]
	var pill_ink: Color = palette["pill_ink"]
	if _targeting:
		pill_text = tr("TXT_0965")
		pill_bg = Color(0.20, 0.88, 0.96, 0.98)
		pill_border = Color(0.94, 1.0, 1.0, 0.95)
		pill_ink = Color(0.04, 0.18, 0.24, 1.0)
	elif _ready_state:
		pill_text = tr("TXT_0964")
		pill_bg = Color(0.99, 0.92, 0.42, 0.98)
		pill_border = Color(0.18, 0.72, 0.56, 0.95)
		pill_ink = Color(0.08, 0.24, 0.14, 1.0)
	elif _locked and _energy == 0:
		pill_bg.a = 0.82

	var pill_rect := PILL_RECT
	pill_rect.position.y += hop_offset * 0.35
	_draw_pill(pill_rect, pill_bg, pill_border, pill_text, pill_ink)


func _draw_pill(
	rect: Rect2,
	fill_color: Color,
	border_color: Color,
	text_value: String,
	ink_color: Color
) -> void:
	draw_rect(rect.grow(1.0), Color(0.0, 0.0, 0.0, 0.16), true)
	draw_rect(rect, fill_color, true)
	draw_rect(rect, border_color, false, 1.8)
	var english := TranslationServer.get_locale().begins_with("en")
	var font := ENGLISH_FONT if english else UI_FONT
	var font_size := 15 if english else 14
	var baseline := rect.position.y + rect.size.y * 0.5 + float(font_size) * 0.35
	draw_string(
		font,
		Vector2(rect.position.x + 2.0, baseline),
		text_value,
		HORIZONTAL_ALIGNMENT_CENTER,
		rect.size.x - 4.0,
		font_size,
		ink_color
	)
