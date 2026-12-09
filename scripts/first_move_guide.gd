@tool
class_name FirstMoveGuide
extends Control

signal exit_requested
signal next_requested
signal dialogue_completed(dialogue_id: StringName)

const ART := preload("res://scripts/art_catalog.gd")
const GREEN := Color("469d65")
const YELLOW := Color("fadf3c")
const INK := Color("1b2d22")
const PANEL_PADDING := 16.0
const TARGET_GAP := 12.0
const UI_FONT: Font = preload(ART.UI_FONT)
const ENGLISH_FONT := preload("res://assets/fonts/PatrickHand-Regular.ttf")

@export var editor_preview := true

@onready var bubble_root: Control = %GuideBubbleRoot
@onready var character_rig: Control = %GuideCharacterRig
@onready var mascot: TextureRect = %GuideMascot
@onready var claw: TextureRect = %GuideClaw
@onready var title_label: Label = %GuideTitle
@onready var action_label: Label = %GuideAction
@onready var hint_label: Label = %GuideHint
@onready var next_button_artwork: TextureRect = %NextButtonArtwork
@onready var exit_button_artwork: TextureRect = %ExitButtonArtwork
@onready var next_button: Button = %TutorialNextButton
@onready var exit_button: Button = %TutorialExitButton

var target_cell_index := -1
var _target_cell: Control
var _keyboard_mode := false
var _animation_time := 0.0
var _title_text := ""
var _action_text := ""
var _hint_text := ""
var _show_next_button := false
var _action_blank := false
var _hint_blank := false
var _hint_layout_y := 89.0
var _action_layout_y := 62.0
var _dialogue_mode := false
var _dialogue_requires_action := false
var _dialogue_id := &""
var _dialogue_pages: Array[Dictionary] = []
var _dialogue_page_index := 0
var _dialogue_button_key := ""
var _dialogue_target_global_position := Vector2(INF, INF)
var _has_dialogue_target := false
var _pointer_vertices := PackedVector2Array([Vector2.ZERO, Vector2.ZERO, Vector2.ZERO])
var _pointer_outline := PackedVector2Array([
	Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO
])
var _board_demo_id: StringName = &""
var _board_demo_theme: StringName = &"land"
var _board_demo_context: Dictionary = {}
var _highlight_cells: Array[Control] = []
var _demo_tex_cache: Dictionary = {}


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	focus_mode = Control.FOCUS_NONE
	# The guide manages its own bilingual fonts and sizes; keep the
	# shell-wide localization pass from rescaling this subtree.
	set_meta(&"localization_style_skip", true)
	_apply_text_styles()
	_apply_button_styles()
	_apply_locale_layout()
	next_button.pressed.connect(_on_next_pressed)
	exit_button.pressed.connect(_on_exit_pressed)
	resized.connect(_on_resized)
	if Engine.is_editor_hint():
		_title_text = "TXT_0241"
		_action_text = "TXT_0244"
		_hint_text = "TXT_0246"
		visible = editor_preview
		_refresh_copy()
		call_deferred("_update_bubble_position")
		return
	visible = false


func _apply_text_styles() -> void:
	var english := TranslationServer.get_locale().begins_with("en")
	_apply_locale_fonts(english)
	title_label.add_theme_color_override("font_color", GREEN)
	title_label.add_theme_font_size_override(
		"font_size", 18 if english else 17
	)
	action_label.add_theme_color_override("font_color", INK)
	action_label.add_theme_font_size_override(
		"font_size", 15 if english else 14
	)
	hint_label.add_theme_color_override("font_color", Color(INK, 0.68))
	hint_label.add_theme_font_size_override(
		"font_size", 12 if english else 11
	)


func _apply_locale_fonts(english: bool) -> void:
	for label in [title_label, action_label, hint_label]:
		if english:
			label.add_theme_font_override("font", ENGLISH_FONT)
			label.add_theme_constant_override("line_spacing", 4)
		else:
			label.remove_theme_font_override("font")
			label.remove_theme_constant_override("line_spacing")


func _apply_button_styles() -> void:
	var empty_style := StyleBoxEmpty.new()
	var english := TranslationServer.get_locale().begins_with("en")
	for button in [next_button, exit_button]:
		button.mouse_filter = Control.MOUSE_FILTER_STOP
		button.focus_mode = Control.FOCUS_NONE
		button.add_theme_font_size_override(
			"font_size", 15 if english else 14
		)
		if english:
			button.add_theme_font_override("font", ENGLISH_FONT)
		else:
			button.remove_theme_font_override("font")
		button.add_theme_stylebox_override("normal", empty_style)
		button.add_theme_stylebox_override("hover", empty_style)
		button.add_theme_stylebox_override("pressed", empty_style)
		button.add_theme_stylebox_override("disabled", empty_style)
		button.add_theme_stylebox_override("focus", empty_style)
	next_button.add_theme_color_override("font_color", Color("315f36"))
	next_button.add_theme_color_override("font_hover_color", Color("315f36"))
	next_button.add_theme_color_override("font_pressed_color", Color("315f36"))
	exit_button.add_theme_color_override("font_color", Color("5b4935"))
	exit_button.add_theme_color_override("font_hover_color", Color("5b4935"))
	exit_button.add_theme_color_override("font_pressed_color", Color("5b4935"))


func _apply_locale_layout() -> void:
	var english := TranslationServer.get_locale().begins_with("en")
	if english:
		bubble_root.size = Vector2(560.0, 212.0)
		character_rig.position = Vector2(22.0, 60.0)
		character_rig.size = Vector2(100.0, 72.0)
		mascot.size = Vector2(64.0, 64.0)
		claw.size = Vector2(32.0, 32.0)
		title_label.position = Vector2(116.0, 28.0)
		title_label.size = Vector2(418.0, 30.0)
		title_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		action_label.position = Vector2(116.0, 64.0)
		action_label.size = Vector2(418.0, 62.0)
		action_label.vertical_alignment = VERTICAL_ALIGNMENT_TOP
		action_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		hint_label.position = Vector2(116.0, 132.0)
		_hint_layout_y = 132.0
		_action_layout_y = 64.0
		hint_label.size = Vector2(418.0, 36.0)
		hint_label.vertical_alignment = VERTICAL_ALIGNMENT_TOP
		hint_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		next_button_artwork.position = Vector2(220.0, 146.0)
		next_button_artwork.size = Vector2(132.0, 34.0)
		next_button.position = next_button_artwork.position
		next_button.size = next_button_artwork.size
		exit_button_artwork.position = Vector2(372.0, 146.0)
		exit_button_artwork.size = Vector2(132.0, 34.0)
		exit_button.position = exit_button_artwork.position
		exit_button.size = exit_button_artwork.size
		_apply_text_styles()
		_apply_button_styles()
		return
	bubble_root.size = Vector2(484.0, 175.853)
	character_rig.position = Vector2(24.0, 43.0)
	character_rig.size = Vector2(100.0, 72.0)
	mascot.size = Vector2(64.0, 64.0)
	claw.size = Vector2(32.0, 32.0)
	title_label.position = Vector2(116.0, 31.0)
	title_label.size = Vector2(340.0, 26.0)
	action_label.position = Vector2(116.0, 62.0)
	action_label.size = Vector2(340.0, 22.0)
	action_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	hint_label.position = Vector2(116.0, 89.0)
	_hint_layout_y = 89.0
	_action_layout_y = 62.0
	hint_label.size = Vector2(340.0, 34.0)
	hint_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	next_button_artwork.position = Vector2(220.0, 119.5)
	next_button_artwork.size = Vector2(108.0, 32.0)
	next_button.position = next_button_artwork.position
	next_button.size = next_button_artwork.size
	exit_button_artwork.position = Vector2(332.0, 122.92651)
	exit_button_artwork.size = Vector2(108.0, 27.0)
	exit_button.position = Vector2(332.0, 115.5)
	exit_button.size = Vector2(108.0, 40.0)
	action_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hint_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_apply_text_styles()
	_apply_button_styles()


func _process(delta: float) -> void:
	if not visible:
		return
	if Engine.is_editor_hint():
		_update_bubble_position()
		return
	if _dialogue_mode:
		_animation_time += delta
		_update_bubble_position()
		queue_redraw()
		return
	if not is_instance_valid(_target_cell):
		hide_guide()
		return
	_animation_time += delta
	_update_bubble_position()
	queue_redraw()


func show_for_cell(
	cell: Control,
	cell_index: int,
	keyboard_mode: bool,
	title_text: String = "",
	action_text: String = "",
	hint_text: String = "",
	show_next_button: bool = false,
	demo_id: StringName = &"",
	demo_theme: StringName = &"land"
) -> void:
	_dialogue_requires_action = false
	if not is_instance_valid(cell):
		hide_guide()
		return
	_target_cell = cell
	target_cell_index = cell_index
	_dialogue_mode = false
	_dialogue_id = &""
	_dialogue_pages.clear()
	_dialogue_page_index = 0
	_highlight_cells.clear()
	_clear_dialogue_target()
	_keyboard_mode = keyboard_mode
	_title_text = title_text
	_action_text = action_text
	_hint_text = hint_text
	_action_blank = action_text.strip_edges().is_empty()
	_hint_blank = hint_text.strip_edges().is_empty()
	_show_next_button = show_next_button
	_board_demo_id = demo_id
	_board_demo_theme = demo_theme
	_board_demo_context.clear()
	_animation_time = 0.0
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = true
	_refresh_copy()
	_update_bubble_position()
	queue_redraw()


func show_dialogue(
	dialogue_id: StringName,
	pages: Array,
	keyboard_mode: bool = false,
	target: Variant = null,
	demo_context: Dictionary = {}
) -> void:
	_dialogue_requires_action = false
	if dialogue_id.is_empty() or pages.is_empty():
		return
	_dialogue_pages.clear()
	for page in pages:
		if page is Dictionary:
			_dialogue_pages.append((page as Dictionary).duplicate(true))
	if _dialogue_pages.is_empty():
		return
	_target_cell = null
	target_cell_index = -1
	_dialogue_mode = true
	_dialogue_id = dialogue_id
	_dialogue_page_index = 0
	_highlight_cells.clear()
	_board_demo_context = demo_context.duplicate()
	_assign_dialogue_target(target)
	_keyboard_mode = keyboard_mode
	_animation_time = 0.0
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = true
	_update_dialogue_page()
	_update_bubble_position()
	queue_redraw()


func is_dialogue_mode() -> bool:
	return _dialogue_mode


func set_dialogue_requires_action(required: bool) -> void:
	_dialogue_requires_action = required
	if _dialogue_mode:
		_refresh_copy()


func set_dialogue_target(target: Variant) -> void:
	if not _dialogue_mode:
		return
	_assign_dialogue_target(target)
	_update_bubble_position()
	queue_redraw()


func set_dialogue_demo_context(demo_context: Dictionary) -> void:
	if not _dialogue_mode:
		return
	_board_demo_context = demo_context.duplicate()
	queue_redraw()


func _clear_dialogue_target() -> void:
	_dialogue_target_global_position = Vector2(INF, INF)
	_has_dialogue_target = false


func _assign_dialogue_target(target: Variant) -> void:
	_target_cell = null
	_clear_dialogue_target()
	if target is Control and is_instance_valid(target):
		_target_cell = target
	elif target is Vector2 and is_finite(target.x) and is_finite(target.y):
		_dialogue_target_global_position = target
		_has_dialogue_target = true


func _has_target() -> bool:
	return is_instance_valid(_target_cell) or (_dialogue_mode and _has_dialogue_target)


func _target_rect_in_guide() -> Rect2:
	if is_instance_valid(_target_cell):
		return _control_rect_in_guide(_target_cell)
	return Rect2(
		get_global_transform().affine_inverse() * _dialogue_target_global_position,
		Vector2.ZERO
	)


func complete_dialogue() -> void:
	if _dialogue_mode:
		_complete_dialogue()


func hide_guide() -> void:
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_target_cell = null
	target_cell_index = -1
	_dialogue_mode = false
	_dialogue_requires_action = false
	_dialogue_id = &""
	_dialogue_pages.clear()
	_dialogue_page_index = 0
	_highlight_cells.clear()
	_board_demo_id = &""
	_board_demo_context.clear()
	_clear_dialogue_target()
	queue_redraw()


func set_board_demo(demo_id: StringName, context: Dictionary = {}, theme_name: StringName = &"land") -> void:
	_board_demo_id = demo_id
	_board_demo_theme = theme_name
	_board_demo_context = context.duplicate()
	queue_redraw()


func get_board_demo_id() -> StringName:
	return _board_demo_id


func has_board_demo() -> bool:
	return not _board_demo_id.is_empty()


func set_highlight_cells(cells: Array) -> void:
	_highlight_cells.clear()
	for cell_val in cells:
		if cell_val is Control and is_instance_valid(cell_val):
			_highlight_cells.append(cell_val as Control)
	queue_redraw()


func set_keyboard_mode(enabled: bool) -> void:
	if _keyboard_mode == enabled:
		return
	_keyboard_mode = enabled
	if _dialogue_mode:
		_update_dialogue_page()
	else:
		_refresh_copy()
	queue_redraw()


func is_keyboard_mode() -> bool:
	return _keyboard_mode


func get_action_text() -> String:
	if not _action_text.is_empty():
		return tr(_action_text)
	if _action_blank:
		return ""
	return tr("TXT_0245") if _keyboard_mode else tr("TXT_0244")


func refresh_localized_text() -> void:
	_apply_locale_layout()
	_refresh_copy()
	_update_bubble_position()
	queue_redraw()


func get_stable_bubble_rect() -> Rect2:
	if not is_instance_valid(bubble_root) or size.x <= 1.0 or size.y <= 1.0:
		return Rect2()
	var bubble_size := bubble_root.size
	if Engine.is_editor_hint():
		return Rect2((size - bubble_size) * 0.5, bubble_size)
	if not _has_target():
		if not _dialogue_mode:
			return Rect2()
		return Rect2(
			Vector2(maxf(PANEL_PADDING, (size.x - bubble_size.x) * 0.5), PANEL_PADDING),
			bubble_size
		)
	return _bubble_rect_near_target(_target_rect_in_guide(), bubble_size)


func _bubble_rect_near_target(target_rect: Rect2, bubble_size: Vector2) -> Rect2:
	var center := target_rect.get_center()
	var minimum := Vector2(PANEL_PADDING, PANEL_PADDING)
	var maximum := (size - bubble_size - minimum).max(minimum)
	var best_rect := Rect2()
	var best_overlap := INF
	var best_shift := INF
	# Prefer above, then below, with side placements when vertical space is tight.
	for side in range(4):
		var candidate := center - bubble_size * 0.5
		match side:
			0:
				candidate.y = target_rect.position.y - bubble_size.y - TARGET_GAP
			1:
				candidate.y = target_rect.end.y + TARGET_GAP
			2:
				candidate.x = target_rect.end.x + TARGET_GAP
			3:
				candidate.x = target_rect.position.x - bubble_size.x - TARGET_GAP
		var clamped := candidate.clamp(minimum, maximum)
		var candidate_rect := Rect2(clamped, bubble_size)
		var overlap := candidate_rect.intersection(target_rect.grow(TARGET_GAP)).get_area()
		var shift := candidate.distance_squared_to(clamped)
		if overlap < best_overlap or (is_equal_approx(overlap, best_overlap) and shift < best_shift):
			best_rect = candidate_rect
			best_overlap = overlap
			best_shift = shift
	return best_rect


func get_target_center() -> Vector2:
	if not _has_target():
		return Vector2(-1.0, -1.0)
	return _target_rect_in_guide().get_center()


func _flow_english_lines() -> void:
	# English bubbles stack title/body/hint with real text metrics so a
	# short body hugs the hint instead of floating in a fixed 62px band.
	var body_top := action_label.position.y
	if _action_blank:
		hint_label.position.y = body_top - 2.0
		return
	var body_height := 0.0
	for line_index in range(action_label.get_line_count()):
		body_height += action_label.get_line_height(line_index)
	hint_label.position.y = minf(
		body_top + body_height + 8.0, 110.0
	)


func _update_bubble_position() -> void:
	var bubble_rect := get_stable_bubble_rect()
	if bubble_rect.size == Vector2.ZERO:
		return
	bubble_root.position = bubble_rect.position


func _refresh_copy() -> void:
	var title := _title_text
	if title.is_empty():
		title = "TXT_0241" if _keyboard_mode else "TXT_0242"
	title_label.text = tr(title)
	action_label.text = get_action_text()
	action_label.visible = not _action_blank
	hint_label.position.y = (_action_layout_y if _action_blank else _hint_layout_y) - 2.0
	if _hint_blank:
		hint_label.text = ""
	else:
		hint_label.text = (
			tr(_hint_text)
			if not _hint_text.is_empty()
			else tr("TXT_0246")
		)
	if TranslationServer.get_locale().begins_with("en"):
		_flow_english_lines()
	if _dialogue_mode:
		var show_next := not _dialogue_requires_action \
			or _dialogue_page_index < _dialogue_pages.size() - 1
		next_button.visible = show_next
		next_button.disabled = not show_next
		if not _dialogue_button_key.is_empty():
			next_button.text = tr(_dialogue_button_key)
		else:
			next_button.text = (
				tr("TXT_0247")
				if _dialogue_page_index >= _dialogue_pages.size() - 1
				else tr("TXT_0248")
			)
		exit_button.text = tr("TXT_0249")
		next_button_artwork.visible = show_next
		exit_button_artwork.visible = not _dialogue_requires_action
		exit_button.visible = not _dialogue_requires_action
		return
	next_button.text = tr("TXT_0250")
	exit_button.text = tr("TXT_0251")
	next_button.visible = _show_next_button
	next_button.disabled = not _show_next_button
	exit_button.visible = true
	next_button_artwork.visible = _show_next_button
	exit_button_artwork.visible = true


func _draw() -> void:
	if Engine.is_editor_hint() or not visible:
		return
	if not _highlight_cells.is_empty():
		var pulse := 0.5 + 0.5 * sin(_animation_time * 4.5)
		for cell in _highlight_cells:
			if not is_instance_valid(cell) or not cell.is_visible_in_tree():
				continue
			var cell_rect := _control_rect_in_guide(cell)
			draw_rect(cell_rect.grow(1.0), Color(0.98, 0.88, 0.30, 0.14 + pulse * 0.12), true)
			draw_rect(cell_rect.grow(1.5), Color(0.98, 0.84, 0.22, 0.78 + pulse * 0.20), false, 2.5)
	if not _board_demo_id.is_empty():
		_draw_board_demo()
	var bubble_rect := Rect2(bubble_root.position, bubble_root.size)
	if _has_target():
		_draw_pointer(bubble_rect, _target_rect_in_guide())


func _rect_edge_toward(rect: Rect2, point: Vector2) -> Vector2:
	var center := rect.get_center()
	var offset := point - center
	if rect.size == Vector2.ZERO or offset.is_zero_approx():
		return center
	var half_size := rect.size * 0.5
	var ratio_x := absf(offset.x) / half_size.x if half_size.x > 0.0 else INF
	var ratio_y := absf(offset.y) / half_size.y if half_size.y > 0.0 else INF
	return center + offset / maxf(ratio_x, ratio_y)


func _draw_pointer(bubble_rect: Rect2, target_rect: Rect2) -> void:
	var target_center := target_rect.get_center()
	var anchor: Vector2
	if bubble_rect.end.y <= target_rect.position.y \
			or bubble_rect.position.y >= target_rect.end.y:
		anchor = Vector2(
			clampf(target_center.x, bubble_rect.position.x + 28.0, bubble_rect.end.x - 28.0),
			bubble_rect.end.y if bubble_rect.end.y <= target_rect.position.y else bubble_rect.position.y
		)
	else:
		anchor = Vector2(
			bubble_rect.end.x if bubble_rect.end.x <= target_rect.position.x else bubble_rect.position.x,
			clampf(target_center.y, bubble_rect.position.y + 28.0, bubble_rect.end.y - 28.0)
		)
	var target_edge := _rect_edge_toward(target_rect, anchor)
	var to_target := target_edge - anchor
	var distance := to_target.length()
	# Keep the tip close to the actual target, not to a possibly clamped bubble.
	var gap := 3.0 + (sin(_animation_time * 4.2) * 0.5 + 0.5) * 1.5
	var length := minf(24.0 if _dialogue_mode else 11.0, distance - gap)
	if length <= 0.0 or bubble_rect.has_point(target_rect.get_center()):
		return
	var direction := to_target / distance
	var tip := target_edge - direction * gap
	var base := tip - direction * length
	var perpendicular := Vector2(-direction.y, direction.x)
	var half_width := minf(13.0 if _dialogue_mode else 6.0, length * 0.7)
	_pointer_vertices[0] = tip
	_pointer_vertices[1] = base + perpendicular * half_width
	_pointer_vertices[2] = base - perpendicular * half_width
	draw_colored_polygon(_pointer_vertices, YELLOW)
	_pointer_outline[0] = _pointer_vertices[0]
	_pointer_outline[1] = _pointer_vertices[1]
	_pointer_outline[2] = _pointer_vertices[2]
	_pointer_outline[3] = _pointer_vertices[0]
	draw_polyline(_pointer_outline, GREEN, 3.0 if _dialogue_mode else 2.0, true)


func _on_resized() -> void:
	_update_bubble_position()
	queue_redraw()


func _on_next_pressed() -> void:
	if _dialogue_mode:
		if _dialogue_page_index < _dialogue_pages.size() - 1:
			_dialogue_page_index += 1
			_update_dialogue_page()
		else:
			_complete_dialogue()
		return
	next_requested.emit()


func _on_exit_pressed() -> void:
	if _dialogue_mode:
		_complete_dialogue()
		return
	exit_requested.emit()


func _update_dialogue_page() -> void:
	if not _dialogue_mode or _dialogue_page_index < 0 \
			or _dialogue_page_index >= _dialogue_pages.size():
		return
	var page := _dialogue_pages[_dialogue_page_index]
	_title_text = str(page.get("title", "TXT_0243"))
	var action_key := "keyboard_text" if _keyboard_mode and page.has("keyboard_text") else "text"
	_action_text = str(page.get(action_key, "TXT_0244"))
	_hint_text = str(page.get("hint", "TXT_0246"))
	_action_blank = page.has(action_key) and _action_text.is_empty()
	_hint_blank = page.has("hint") and _hint_text.is_empty()
	_dialogue_button_key = str(page.get("button", ""))
	_board_demo_id = StringName(str(page.get("demo", "")))
	_board_demo_theme = StringName(str(page.get("demo_theme", "land")))
	_refresh_copy()
	_update_bubble_position()
	queue_redraw()


func _complete_dialogue() -> void:
	if _dialogue_requires_action:
		return
	var completed_id := _dialogue_id
	hide_guide()
	dialogue_completed.emit(completed_id)


func _control_rect_in_guide(control: Control) -> Rect2:
	var into_guide := get_global_transform().affine_inverse() * control.get_global_transform()
	return into_guide * Rect2(Vector2.ZERO, control.size)


func _board_point_in_guide(local_pt: Vector2) -> Vector2:
	var board_ctrl := _board_demo_context.get("board_control", null) as Control
	if not is_instance_valid(board_ctrl):
		return local_pt
	var into_guide := get_global_transform().affine_inverse() * board_ctrl.get_global_transform()
	return into_guide * local_pt


func _context_cell_rects(key: String) -> Array[Rect2]:
	var rects: Array[Rect2] = []
	var arr: Array = _board_demo_context.get(key, []) as Array
	for val in arr:
		if val is Control and is_instance_valid(val) and (val as Control).is_visible_in_tree():
			rects.append(_control_rect_in_guide(val as Control))
	return rects


func _demo_tex(path: String) -> Texture2D:
	if _demo_tex_cache.has(path):
		return _demo_tex_cache[path] as Texture2D
	var tex := load(path) as Texture2D
	_demo_tex_cache[path] = tex
	return tex


func _demo_font() -> Font:
	return ENGLISH_FONT if TranslationServer.get_locale().begins_with("en") else UI_FONT


func _loop_t(period: float) -> float:
	return fmod(_animation_time, period) / period


func _press_pulse(t: float, trigger_t: float, span: float = 0.14) -> float:
	if t < trigger_t or t > trigger_t + span:
		return 0.0
	return 1.0 - (t - trigger_t) / span


func _draw_diegetic_cursor(pos: Vector2, press_01: float, badge_key: String = "") -> void:
	if press_01 > 0.02:
		var r := 6.0 + (1.0 - press_01) * 20.0
		draw_arc(pos, r, 0.0, TAU, 24, Color(0.98, 0.84, 0.24, press_01 * 0.92), 2.6, true)
	var arrow := PackedVector2Array([
		pos,
		pos + Vector2(0.0, 17.0),
		pos + Vector2(5.0, 13.0),
		pos + Vector2(9.5, 21.0),
		pos + Vector2(12.5, 19.0),
		pos + Vector2(7.8, 11.5),
		pos + Vector2(13.5, 10.5),
	])
	draw_colored_polygon(arrow, Color.WHITE)
	var outline := arrow.duplicate()
	outline.append(pos)
	draw_polyline(outline, Color(0.08, 0.14, 0.10, 0.92), 1.8, true)
	if not badge_key.is_empty():
		var text := tr(badge_key)
		var pill := Rect2(pos + Vector2(14.0, -4.0), Vector2(44.0, 19.0))
		draw_rect(pill, Color(0.10, 0.20, 0.15, 0.88), true)
		draw_rect(pill, Color(0.98, 0.88, 0.36, 0.95), false, 1.4)
		draw_string(_demo_font(), pill.position + Vector2(2.0, 14.0), text, HORIZONTAL_ALIGNMENT_CENTER, pill.size.x - 4.0, 11, Color(1.0, 0.96, 0.84))


func _draw_diegetic_keycap(key: String, origin: Vector2, pressed: bool) -> void:
	var w := 46.0 if key.length() > 2 else 28.0
	var clamped := origin.clamp(Vector2(8.0, 8.0), size - Vector2(w + 8.0, 34.0))
	var r := Rect2(clamped + Vector2(0.0, 2.0 if pressed else 0.0), Vector2(w, 25.0))
	draw_rect(r, Color(0.98, 0.90, 0.36, 0.96) if pressed else Color(0.97, 0.95, 0.90, 0.92), true)
	draw_rect(r, Color(0.16, 0.58, 0.36, 0.95) if pressed else Color(0.28, 0.36, 0.30, 0.72), false, 2.0 if pressed else 1.5)
	draw_string(_demo_font(), r.position + Vector2(2.0, 18.0), key, HORIZONTAL_ALIGNMENT_CENTER, w - 4.0, 13, Color(0.08, 0.18, 0.12))


func _draw_flag_hologram(rect: Rect2, alpha: float) -> void:
	var path := ART.OCEAN_V2_MARKER if _board_demo_theme == &"ocean" else (ART.SKY_V2_MARKER if _board_demo_theme == &"sky" else ART.LAND_V2_MARKER_HEALTHY)
	var tex := _demo_tex(path)
	if tex != null:
		draw_texture_rect(tex, rect.grow(-rect.size.x * 0.16), false, Color(1.0, 1.0, 1.0, alpha))


func _draw_x_mark(center: Vector2, radius: float, alpha: float) -> void:
	var c := Color(0.95, 0.24, 0.24, alpha)
	draw_line(center - Vector2(radius, radius), center + Vector2(radius, radius), c, 3.2, true)
	draw_line(center + Vector2(-radius, radius), center + Vector2(radius, -radius), c, 3.2, true)


func _draw_board_demo() -> void:
	match _board_demo_id:
		&"first_reveal":
			_draw_board_first_reveal()
		&"mark_core":
			_draw_board_mark_core()
		&"reading_numbers":
			_draw_board_reading_numbers()
		&"chording":
			_draw_board_chording()
		&"probe_charge":
			_draw_board_probe_charge()
		&"probe_use":
			_draw_board_probe_use()
		&"land_obstacle":
			_draw_board_land_obstacle()
		&"land_nodule":
			_draw_board_land_nodule()
		&"land_regrowth":
			_draw_board_land_regrowth()
		&"ancient_root":
			_draw_board_ancient_root()
		&"ocean_reef":
			_draw_board_ocean_reef()
		&"ocean_buoy":
			_draw_board_ocean_buoy()
		&"ocean_tide":
			_draw_board_ocean_tide()
		&"sky_sphere":
			_draw_board_sky_sphere()
		&"sky_breeze":
			_draw_board_sky_breeze()
		&"sky_shield":
			_draw_board_sky_shield()
		&"sky_storm_eye":
			_draw_board_sky_storm_eye()
		&"universe_links":
			_draw_board_universe_links()
		&"universe_wormhole":
			_draw_board_universe_wormhole()
		&"universe_shield":
			_draw_board_universe_shield()


func _draw_board_first_reveal() -> void:
	if not is_instance_valid(_target_cell):
		return
	var r := _control_rect_in_guide(_target_cell)
	var t := _loop_t(1.8)
	var pulse := _press_pulse(t, 0.45, 0.25)
	draw_rect(r.grow(2.0), Color(0.32, 0.90, 0.56, 0.35 + pulse * 0.45), false, 3.0)
	if _keyboard_mode:
		_draw_diegetic_keycap("J", r.position + Vector2(r.size.x + 6.0, 2.0), pulse > 0.05)
	else:
		var start_p := r.get_center() + Vector2(18.0, 16.0)
		var cur := start_p.lerp(r.get_center(), clampf(t / 0.40, 0.0, 1.0))
		_draw_diegetic_cursor(cur, pulse, "TXT_0999" if pulse > 0.02 else "")


func _draw_board_mark_core() -> void:
	if not is_instance_valid(_target_cell):
		return
	var r := _control_rect_in_guide(_target_cell)
	var t := _loop_t(2.2)
	var pulse := _press_pulse(t, 0.42, 0.22)
	var flag_alpha := clampf((t - 0.42) / 0.18, 0.0, 0.72) if t < 0.85 else maxf(0.0, 1.0 - (t - 0.85) / 0.15) * 0.72
	if flag_alpha > 0.02:
		_draw_flag_hologram(r, flag_alpha)
	draw_rect(r.grow(2.0), Color(0.98, 0.84, 0.24, 0.65), false, 2.6)
	if _keyboard_mode:
		_draw_diegetic_keycap("K", r.position + Vector2(r.size.x + 6.0, 2.0), pulse > 0.05)
	else:
		var start_p := r.get_center() + Vector2(18.0, 16.0)
		var cur := start_p.lerp(r.get_center(), clampf(t / 0.38, 0.0, 1.0))
		_draw_diegetic_cursor(cur, pulse, "TXT_1000" if pulse > 0.02 else "")


func _draw_board_reading_numbers() -> void:
	var focus_rect := Rect2()
	var focus_ctrl := _board_demo_context.get("focus_cell", _target_cell) as Control
	if is_instance_valid(focus_ctrl):
		focus_rect = _control_rect_in_guide(focus_ctrl)
	var n_rects: Array[Rect2] = _context_cell_rects("neighbor_cells")
	if n_rects.is_empty() and not _highlight_cells.is_empty():
		for c in _highlight_cells:
			if is_instance_valid(c):
				n_rects.append(_control_rect_in_guide(c))
	if n_rects.is_empty():
		return
	var t := _loop_t(3.2)
	var active_idx := int(floor((t / 0.72) * float(n_rects.size()))) if t < 0.72 else -1
	if focus_rect.size != Vector2.ZERO:
		draw_rect(focus_rect.grow(2.5), Color(0.24, 0.88, 0.96, 0.90), false, 3.0)
	for i in range(n_rects.size()):
		var nr := n_rects[i]
		if i == active_idx or t >= 0.72:
			var a := 0.88 if i == active_idx else (0.55 + 0.35 * sin(t * 18.0))
			draw_rect(nr.grow(1.0), Color(0.26, 0.90, 0.56, a * 0.22), true)
			draw_rect(nr.grow(1.5), Color(0.22, 0.86, 0.52, a), false, 2.8)
			if focus_rect.size != Vector2.ZERO and i == active_idx:
				draw_line(focus_rect.get_center(), nr.get_center(), Color(0.26, 0.90, 0.62, 0.75), 2.2, true)


func _draw_board_chording() -> void:
	if not is_instance_valid(_target_cell):
		return
	var focus_r := _control_rect_in_guide(_target_cell)
	var n_rects: Array[Rect2] = []
	for c in _highlight_cells:
		if is_instance_valid(c):
			n_rects.append(_control_rect_in_guide(c))
	var t := _loop_t(2.6)
	var pulse := _press_pulse(t, 0.36, 0.20)
	draw_rect(focus_r.grow(2.0), Color(0.28, 0.90, 0.56, 0.88), false, 3.0)
	if t >= 0.38:
		var wp := clampf((t - 0.38) / 0.42, 0.0, 1.0)
		draw_arc(focus_r.get_center(), 10.0 + wp * focus_r.size.x * 1.4, 0.0, TAU, 32, Color(0.24, 0.92, 0.58, 1.0 - wp), 3.0, true)
		for nr in n_rects:
			draw_rect(nr.grow(1.0), Color(0.24, 0.90, 0.56, (1.0 - wp) * 0.35), true)
			draw_rect(nr.grow(1.0), Color(0.24, 0.90, 0.56, (1.0 - wp * 0.6) * 0.85), false, 2.2)
	if _keyboard_mode:
		_draw_diegetic_keycap("J", focus_r.position + Vector2(focus_r.size.x + 6.0, 2.0), pulse > 0.05)
	else:
		_draw_diegetic_cursor(focus_r.get_center(), pulse, "TXT_1001" if pulse > 0.02 else "")


func _draw_board_probe_charge() -> void:
	var emblem_ctrl := _board_demo_context.get("emblem", _target_cell) as Control
	var samples := _context_cell_rects("sample_cells")
	if not is_instance_valid(emblem_ctrl):
		return
	var e_rect := _control_rect_in_guide(emblem_ctrl)
	var e_center := Vector2(e_rect.get_center().x, e_rect.position.y + e_rect.size.x * 0.45)
	var t := _loop_t(2.8)
	var glow := 0.5 + 0.5 * sin(_animation_time * 5.0)
	draw_arc(e_center, e_rect.size.x * 0.42, -PI * 0.5, -PI * 0.5 + TAU * clampf(t * 1.15, 0.0, 1.0), 32, Color(0.24, 0.94, 0.78, 0.92), 4.0, true)
	draw_circle(e_center, e_rect.size.x * 0.48, Color(1.0, 0.92, 0.42, 0.14 + glow * 0.12))
	for i in range(samples.size()):
		var sr := samples[i]
		var orb_t := clampf((t - float(i) * 0.22) / 0.34, 0.0, 1.0)
		draw_rect(sr.grow(1.5), Color(0.26, 0.92, 0.78, 0.75), false, 2.4)
		if orb_t > 0.0 and orb_t < 1.0:
			var p := sr.get_center().lerp(e_center, orb_t)
			draw_circle(p, 7.0, Color(0.26, 0.96, 0.78, 0.95))
			draw_circle(p, 3.5, Color(1.0, 0.96, 0.65, 1.0))


func _draw_board_probe_use() -> void:
	var emblem_ctrl := _board_demo_context.get("emblem", _target_cell) as Control
	var samples := _context_cell_rects("sample_cells")
	if not is_instance_valid(emblem_ctrl) or samples.is_empty():
		return
	var e_rect := _control_rect_in_guide(emblem_ctrl)
	var e_center := Vector2(e_rect.get_center().x, e_rect.position.y + e_rect.size.x * 0.45)
	var target_r := samples[0]
	var t := _loop_t(3.6)

	var click_emblem := _press_pulse(t, 0.16, 0.16)
	var click_cell := _press_pulse(t, 0.58, 0.16)
	if t >= 0.16 and t < 0.72:
		for sr in samples:
			draw_rect(sr.grow(1.5), Color(0.20, 0.90, 1.0, 0.80), false, 2.6)
			draw_rect(sr, Color(0.20, 0.90, 1.0, 0.18), true)
	if t >= 0.58 and t < 0.88:
		var bp := clampf((t - 0.58) / 0.14, 0.0, 1.0)
		draw_line(e_center, e_center.lerp(target_r.get_center(), bp), Color(0.24, 0.95, 1.0, 0.95), 4.2, true)
		if bp >= 0.95:
			_draw_flag_hologram(target_r, 0.82)
			draw_arc(target_r.get_center(), target_r.size.x * 0.44, 0.0, TAU, 24, Color(1.0, 0.88, 0.36, 0.92), 2.8, true)

	if _keyboard_mode:
		_draw_diegetic_keycap("C", e_rect.position + Vector2(e_rect.size.x + 6.0, 8.0), t >= 0.14 and t < 0.30)
		if t >= 0.32:
			_draw_diegetic_keycap("J", target_r.position + Vector2(target_r.size.x + 6.0, 2.0), t >= 0.56 and t < 0.72)
	else:
		var cur := e_center if t < 0.32 else e_center.lerp(target_r.get_center(), clampf((t - 0.32) / 0.24, 0.0, 1.0))
		_draw_diegetic_cursor(cur, maxf(click_emblem, click_cell), "TXT_0999" if maxf(click_emblem, click_cell) > 0.02 else "")


func _draw_board_land_obstacle() -> void:
	var focus_ctrl := _board_demo_context.get("focus_cell", _target_cell) as Control
	var neighbors := _context_cell_rects("neighbor_cells")
	if not is_instance_valid(focus_ctrl):
		return
	var r := _control_rect_in_guide(focus_ctrl)
	var t := _loop_t(3.0)
	if t < 0.45:
		draw_rect(r.grow(1.5), Color(0.94, 0.28, 0.28, 0.82), false, 2.8)
		_draw_x_mark(r.get_center(), r.size.x * 0.28, 0.92)
		if not _keyboard_mode:
			_draw_diegetic_cursor(r.get_center(), _press_pulse(t, 0.16, 0.18))
	else:
		for nr in neighbors:
			draw_rect(nr.grow(1.0), Color(0.28, 0.88, 0.54, 0.20), true)
			draw_rect(nr.grow(1.5), Color(0.28, 0.88, 0.54, 0.85), false, 2.4)
		if not neighbors.is_empty():
			draw_arc(r.get_center(), r.size.x * 0.78, -PI * 0.9, 0.1, 24, Color(0.28, 0.92, 0.56, 0.92), 3.0, true)


func _draw_cleansed_root_or_nodule(cell_ctrl: Control, rect: Rect2, alpha: float) -> void:
	if alpha <= 0.01:
		return
	if is_instance_valid(cell_ctrl) and bool(cell_ctrl.get("_is_boss_root_segment")):
		var conn: int = int(cell_ctrl.get("_boss_root_connections"))
		var north_south := 1 | 4
		var east_west := 2 | 8
		var is_straight := (conn & north_south) == north_south or (conn & east_west) == east_west
		var tex_path: String = ART.LAND_V2_ROOT_CLEANSED_STRAIGHT if is_straight else ART.LAND_V2_ROOT_CLEANSED_CORNER
		var rot := 0.0
		if is_straight:
			if (conn & north_south) == north_south:
				rot = PI * 0.5
		else:
			if conn == (1 | 8):
				rot = PI * 0.5
			elif conn == (1 | 2):
				rot = PI
			elif conn == (2 | 4):
				rot = -PI * 0.5
		var tex := _demo_tex(tex_path)
		if tex != null:
			draw_set_transform(rect.get_center(), rot, Vector2.ONE)
			draw_texture_rect(tex, Rect2(-rect.size * 0.5, rect.size), false, Color(1.0, 1.0, 1.0, alpha))
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		return
	var node_tex := _demo_tex(ART.LAND_V2_POLLUTION_NODE_CLEANSED)
	if node_tex != null:
		draw_texture_rect(node_tex, rect, false, Color(1.0, 1.0, 1.0, alpha))


func _draw_purify_sparkles(center: Vector2, radius: float, progress: float, alpha: float) -> void:
	if alpha <= 0.01:
		return
	var p := clampf(progress, 0.0, 1.0)
	var ring_r := radius * (0.65 + p * 0.85)
	var ring_a := (1.0 - p * 0.72) * alpha
	draw_arc(center, ring_r, 0.0, TAU, 32, Color(0.32, 0.96, 0.54, ring_a), 3.4, true)
	for i in range(6):
		var ang := float(i) * TAU / 6.0 + p * 0.6
		var sp := center + Vector2(cos(ang), sin(ang)) * (radius * (0.45 + p * 0.95))
		draw_circle(sp, 3.2 * (1.0 - p * 0.45), Color(0.98, 0.94, 0.48, ring_a))
	var check_scale := minf(radius * 0.34, 9.0)
	var chk_col := Color(0.94, 1.0, 0.90, 0.92 * alpha)
	draw_line(center + Vector2(-check_scale * 0.7, 0.0), center + Vector2(-check_scale * 0.15, check_scale * 0.55), chk_col, 2.6, true)
	draw_line(center + Vector2(-check_scale * 0.15, check_scale * 0.55), center + Vector2(check_scale * 0.8, -check_scale * 0.55), chk_col, 2.6, true)


func _draw_board_land_nodule() -> void:
	var focus_ctrl := _board_demo_context.get("focus_cell", _target_cell) as Control
	var neighbors := _context_cell_rects("neighbor_cells")
	if not is_instance_valid(focus_ctrl):
		return
	var r := _control_rect_in_guide(focus_ctrl)
	var t := _loop_t(3.8)
	var revealed_tex := _demo_tex(ART.LAND_V2_CELL_REVEALED)
	if t < 0.22:
		draw_rect(r.grow(1.5), Color(0.94, 0.28, 0.28, 0.86), false, 2.8)
		_draw_x_mark(r.get_center(), r.size.x * 0.28, 0.92)
		return

	var active_count: int = neighbors.size()
	if t < 0.62:
		active_count = mini(neighbors.size(), int(floor(((t - 0.22) / 0.40) * float(neighbors.size()))) + 1)
	var hold_fade := 1.0 if t < 0.94 else clampf((1.0 - t) / 0.06, 0.0, 1.0)
	var show_flag_slot := neighbors.size() >= 3
	for i in range(active_count):
		var nr := neighbors[i]
		if show_flag_slot and i == 0:
			draw_rect(nr.grow(1.0), Color(0.98, 0.84, 0.24, 0.20 * hold_fade), true)
			draw_rect(nr.grow(1.5), Color(0.98, 0.84, 0.24, 0.90 * hold_fade), false, 2.5)
			_draw_flag_hologram(nr, 0.82 * hold_fade)
		else:
			if revealed_tex != null:
				draw_texture_rect(revealed_tex, nr, false, Color(1.0, 1.0, 1.0, 0.36 * hold_fade))
			draw_rect(nr.grow(1.0), Color(0.28, 0.90, 0.56, 0.20 * hold_fade), true)
			draw_rect(nr.grow(1.5), Color(0.28, 0.90, 0.56, 0.86 * hold_fade), false, 2.4)

	if t >= 0.62:
		var clean_p := clampf((t - 0.62) / 0.10, 0.0, 1.0)
		var clean_alpha := clean_p * hold_fade
		_draw_cleansed_root_or_nodule(focus_ctrl, r, clean_alpha)
		draw_rect(r.grow(2.0), Color(0.28, 0.94, 0.52, clean_alpha), false, 3.0)
		_draw_purify_sparkles(r.get_center(), r.size.x * 0.55, clampf((t - 0.62) / 0.28, 0.0, 1.0), hold_fade)


func _draw_board_land_regrowth() -> void:
	var focus_ctrl := _board_demo_context.get("focus_cell", _target_cell) as Control
	var ring1 := _context_cell_rects("neighbor_cells")
	var ring2 := _context_cell_rects("outer_cells")
	if not is_instance_valid(focus_ctrl):
		return
	var r := _control_rect_in_guide(focus_ctrl)
	var t := _loop_t(3.8)
	if t < 0.36:
		var remain := 1.0 - t / 0.36
		draw_arc(r.get_center(), r.size.x * 0.54, -PI * 0.5, -PI * 0.5 + TAU * remain, 28, Color(0.78, 0.36, 0.88, 0.95), 3.8, true)
	elif t < 0.76:
		var wp := (t - 0.36) / 0.40
		draw_arc(r.get_center(), r.size.x * (0.5 + wp * 2.2), 0.0, TAU, 36, Color(0.74, 0.28, 0.86, 1.0 - wp), 4.0, true)
		for nr in ring1:
			draw_rect(nr, Color(0.72, 0.30, 0.82, 0.28), true)
			draw_string(_demo_font(), nr.position + Vector2(0, nr.size.y * 0.72), "?", HORIZONTAL_ALIGNMENT_CENTER, nr.size.x, 18, Color(0.55, 0.16, 0.66, 0.95))
		if wp >= 0.35:
			for or_rect in ring2:
				draw_rect(or_rect, Color(0.72, 0.30, 0.82, 0.22), true)
				draw_string(_demo_font(), or_rect.position + Vector2(0, or_rect.size.y * 0.72), "?", HORIZONTAL_ALIGNMENT_CENTER, or_rect.size.x, 16, Color(0.55, 0.16, 0.66, 0.85))
	else:
		var reset_fade := 1.0 if t < 0.94 else clampf((1.0 - t) / 0.06, 0.0, 1.0)
		var clean_p := clampf((t - 0.76) / 0.08, 0.0, 1.0) * reset_fade
		_draw_cleansed_root_or_nodule(focus_ctrl, r, clean_p)
		draw_rect(r.grow(2.0), Color(0.28, 0.92, 0.50, clean_p), false, 3.0)
		draw_arc(r.get_center(), r.size.x * 0.56, 0.0, TAU, 28, Color(0.28, 0.90, 0.48, 0.95 * reset_fade), 3.6, true)
		_draw_purify_sparkles(r.get_center(), r.size.x * 0.52, clampf((t - 0.76) / 0.20, 0.0, 1.0), reset_fade)


func _draw_board_ancient_root() -> void:
	var groups: Array = _board_demo_context.get("root_groups", []) as Array
	var tree_ctrl := _board_demo_context.get("tree_cell", null) as Control
	var tree_rects := _context_cell_rects("tree_cells")
	var t := _loop_t(4.0)
	if groups.is_empty():
		_draw_board_land_nodule()
		return
	var done_groups := int(floor(t * float(groups.size() + 1)))
	var tree_rect := Rect2()
	for tr_item in tree_rects:
		tree_rect = tr_item if tree_rect.size == Vector2.ZERO else tree_rect.merge(tr_item)
	if tree_rect.size == Vector2.ZERO and is_instance_valid(tree_ctrl):
		tree_rect = _control_rect_in_guide(tree_ctrl)
	var has_tree := tree_rect.size != Vector2.ZERO
	var tree_c := tree_rect.get_center()
	var fade_out := 1.0 if t < 0.94 else clampf((1.0 - t) / 0.06, 0.0, 1.0)
	for g_idx in range(groups.size()):
		var g_cells: Array = groups[g_idx] as Array
		var clean := g_idx < done_groups
		var active := g_idx == done_groups
		var col := Color(0.28, 0.92, 0.52, 0.92 * fade_out) if clean else (Color(0.98, 0.86, 0.26, 0.92) if active else Color(0.68, 0.30, 0.78, 0.75))
		for cell_val in g_cells:
			if cell_val is Control and is_instance_valid(cell_val):
				var cell_ctrl := cell_val as Control
				var cr := _control_rect_in_guide(cell_ctrl)
				if clean:
					_draw_cleansed_root_or_nodule(cell_ctrl, cr, 0.96 * fade_out)
				draw_rect(cr.grow(1.5), col, false, 2.8)
				if has_tree and (clean or active):
					draw_line(cr.get_center(), tree_c, col, 2.8, true)
	if has_tree:
		if done_groups >= groups.size():
			var tree_tex := _demo_tex(ART.LAND_V2_BOSS_TREE_CLEANSED)
			if tree_tex != null:
				draw_texture_rect(tree_tex, tree_rect, false, Color(1.0, 1.0, 1.0, 0.96 * fade_out))
			draw_rect(tree_rect.grow(3.0), Color(0.28, 0.94, 0.54, 0.95 * fade_out), false, 3.2)
			var clean_phase := clampf((t - float(groups.size()) / float(groups.size() + 1)) * float(groups.size() + 1), 0.0, 1.0)
			_draw_purify_sparkles(tree_c, tree_rect.size.x * 0.52, clean_phase, fade_out)
		else:
			draw_rect(tree_rect.grow(3.0), Color(0.70, 0.34, 0.78, 0.75), false, 3.2)


func _draw_board_ocean_reef() -> void:
	var pairs: Array = _board_demo_context.get("reef_pairs", []) as Array
	var neighbors := _context_cell_rects("neighbor_cells")
	var t := _loop_t(3.2)
	var pulse := 0.5 + 0.5 * sin(t * TAU * 2.0)
	for pair_val in pairs:
		var pair: Array = pair_val as Array
		if pair.size() == 2 and pair[0] is Control and pair[1] is Control:
			var ca := _control_rect_in_guide(pair[0] as Control).get_center()
			var cb := _control_rect_in_guide(pair[1] as Control).get_center()
			draw_line(ca, cb, Color(0.95, 0.26, 0.26, 0.65 + pulse * 0.30), 2.4, true)
			_draw_x_mark((ca + cb) * 0.5, 9.0, 0.95)
	for nr in neighbors:
		draw_rect(nr.grow(1.0), Color(0.22, 0.88, 0.62, 0.16 + pulse * 0.12), true)
		draw_rect(nr.grow(1.5), Color(0.22, 0.88, 0.62, 0.85), false, 2.2)


func _draw_board_ocean_buoy() -> void:
	var buoys := _context_cell_rects("buoy_cells")
	var bound_ctrl := _board_demo_context.get("boundary_control", null) as Control
	if buoys.is_empty():
		return
	var t := _loop_t(3.4)
	var arrow_shift := fmod(t * 2.0, 1.0) * 16.0
	for i in range(buoys.size()):
		var br := buoys[i]
		draw_rect(br.grow(1.5), Color(0.24, 0.90, 1.0, 0.92), false, 2.8)
		var bc := br.get_center()
		var p1 := bc + Vector2(arrow_shift - 4.0, 0.0)
		var p2 := p1 + Vector2(14.0, 0.0)
		draw_line(p1, p2, Color(0.24, 0.92, 1.0, 0.92), 2.6, true)
		draw_colored_polygon(PackedVector2Array([p2 + Vector2(5, 0), p2 + Vector2(-4, -5), p2 + Vector2(-4, 5)]), Color(0.24, 0.92, 1.0, 0.92))
		if t >= 0.45 and i % 2 == 1:
			_draw_flag_hologram(br, 0.78)
	if is_instance_valid(bound_ctrl):
		var bound_r := _control_rect_in_guide(bound_ctrl)
		var a := 0.5 + 0.5 * sin(t * TAU * 3.0)
		draw_line(Vector2(bound_r.get_center().x, bound_r.position.y), Vector2(bound_r.get_center().x, bound_r.end.y), Color(0.96, 0.30, 0.28, 0.55 + a * 0.40), 4.0, true)


func _draw_board_ocean_tide() -> void:
	var actives := _context_cell_rects("border_active_cells")
	var lockeds := _context_cell_rects("border_locked_cells")
	var t := _loop_t(3.4)
	if t < 0.42:
		for ar in actives:
			draw_rect(ar.grow(1.0), Color(0.22, 0.88, 0.62, 0.22), true)
			draw_rect(ar.grow(1.5), Color(0.22, 0.88, 0.62, 0.88), false, 2.4)
		for lr in lockeds:
			draw_rect(lr, Color(0.18, 0.58, 0.86, 0.32), true)
	else:
		var wp := clampf((t - 0.42) / 0.25, 0.0, 1.0)
		for lr in lockeds:
			draw_rect(lr, Color(0.45, 0.90, 1.0, 0.25 * (1.0 - wp)), true)
			draw_rect(lr.grow(1.5), Color(0.42, 0.90, 1.0, 0.85), false, 2.2)
		for ar in actives:
			draw_rect(ar.grow(2.0), Color(0.98, 0.86, 0.24, 0.94), false, 2.8)
			draw_string(_demo_font(), ar.position + Vector2(0.0, -4.0), "+?", HORIZONTAL_ALIGNMENT_CENTER, ar.size.x, 14, Color(0.98, 0.86, 0.24))


func _draw_board_sky_sphere() -> void:
	var center := _board_point_in_guide(_board_demo_context.get("sphere_center_local", Vector2(240, 240)) as Vector2)
	var board_ctrl := _board_demo_context.get("board_control", null) as Control
	var radius := 140.0
	if is_instance_valid(board_ctrl):
		var into_guide := get_global_transform().affine_inverse() * board_ctrl.get_global_transform()
		radius = into_guide.basis_xform(Vector2(float(_board_demo_context.get("sphere_radius_local", 140.0)), 0.0)).length()
	var t := _loop_t(2.8)
	draw_arc(center, radius + 12.0, -0.45 + t * 0.4, 0.65 + t * 0.4, 24, Color(0.24, 0.88, 1.0, 0.88), 3.5, true)
	draw_arc(center, radius + 12.0, PI - 0.45 + t * 0.4, PI + 0.65 + t * 0.4, 24, Color(0.24, 0.88, 1.0, 0.88), 3.5, true)
	if _keyboard_mode:
		_draw_diegetic_keycap("WASD", center + Vector2(radius - 20.0, -radius * 0.55), int(t * 4.0) % 2 == 0)
	else:
		var cur := center + Vector2(sin(t * TAU) * radius * 0.45, -radius * 0.15)
		_draw_diegetic_cursor(cur, 0.35, "TXT_0999")


func _draw_board_sky_breeze() -> void:
	var center := _board_point_in_guide(_board_demo_context.get("sphere_center_local", Vector2(240, 240)) as Vector2)
	var board_ctrl := _board_demo_context.get("board_control", null) as Control
	var radius := 140.0
	if is_instance_valid(board_ctrl):
		var into_guide := get_global_transform().affine_inverse() * board_ctrl.get_global_transform()
		radius = into_guide.basis_xform(Vector2(float(_board_demo_context.get("sphere_radius_local", 140.0)), 0.0)).length()
	var t := _loop_t(2.6)
	var sweep := lerpf(-radius, radius, t)
	for lane in range(4):
		var y_off := float(lane - 1) * 28.0 - 12.0
		var x1 := center.x + sweep - 64.0
		var x2 := center.x + sweep
		draw_line(Vector2(x1, center.y + y_off), Vector2(x2, center.y + y_off + sin(t * 10.0 + float(lane)) * 7.0), Color(0.42, 0.92, 1.0, 0.88), 3.2, true)
	if t >= 0.55:
		var bp := (t - 0.55) / 0.45
		draw_arc(center + Vector2(radius * 0.25, -10.0), 14.0 + bp * 34.0, 0.0, TAU, 24, Color(0.32, 0.95, 0.65, 1.0 - bp), 3.2, true)


func _draw_board_sky_shield() -> void:
	var center := _board_point_in_guide(_board_demo_context.get("sphere_center_local", Vector2(240, 240)) as Vector2)
	var t := _loop_t(2.6)
	var dome_r := 42.0 * clampf(t / 0.45, 0.25, 1.0)
	draw_circle(center, dome_r, Color(0.45, 0.90, 1.0, 0.20))
	draw_arc(center, dome_r, 0.0, TAU, 36, Color(0.38, 0.92, 1.0, 0.92), 3.4, true)
	if t >= 0.48:
		_draw_flag_hologram(Rect2(center - Vector2(20, 20), Vector2(40, 40)), 0.88)


func _draw_board_sky_storm_eye() -> void:
	var center := _board_point_in_guide(_board_demo_context.get("sphere_center_local", Vector2(240, 240)) as Vector2)
	var board_ctrl := _board_demo_context.get("board_control", null) as Control
	var radius := 140.0
	if is_instance_valid(board_ctrl):
		var into_guide := get_global_transform().affine_inverse() * board_ctrl.get_global_transform()
		radius = into_guide.basis_xform(Vector2(float(_board_demo_context.get("sphere_radius_local", 140.0)), 0.0)).length()
	var t := _loop_t(3.0)
	var edge_pt := center + Vector2(radius + 14.0, 0.0) + Vector2(sin(t * 18.0) * 4.0, 0.0)
	draw_colored_polygon(PackedVector2Array([edge_pt + Vector2(12, 0), edge_pt + Vector2(-8, -9), edge_pt + Vector2(-8, 9)]), Color(0.30, 0.88, 0.98, 0.95))
	draw_arc(center, 26.0, t * TAU, t * TAU + TAU * 0.78, 28, Color(0.68, 0.42, 0.98, 0.92), 3.4, true)
	if t >= 0.65:
		var ep := (t - 0.65) / 0.35
		draw_arc(center, 26.0 + ep * 42.0, 0.0, TAU, 32, Color(0.30, 0.95, 0.74, 1.0 - ep), 3.4, true)


func _draw_board_universe_links() -> void:
	var center_raw: Variant = _board_demo_context.get("center_screen", null)
	if not (center_raw is Vector2):
		return
	var c := _board_point_in_guide(center_raw as Vector2)
	var linked: Array = _board_demo_context.get("linked_screens", []) as Array
	var t := _loop_t(2.6)
	draw_arc(c, 22.0, 0.0, TAU, 28, Color(0.98, 0.88, 0.34, 0.92), 2.8, true)
	for n_val in linked:
		if n_val is Vector2:
			var np := _board_point_in_guide(n_val as Vector2)
			var pulse_p := c.lerp(np, t)
			draw_line(c, np, Color(0.45, 0.88, 1.0, 0.62), 2.5, true)
			draw_circle(pulse_p, 5.5, Color(0.95, 0.92, 0.45, 0.96))
			draw_arc(np, 19.0, 0.0, TAU, 24, Color(0.45, 0.88, 1.0, 0.85), 2.2, true)
	var unlinked_raw: Variant = _board_demo_context.get("unlinked_screen", null)
	if unlinked_raw is Vector2:
		var up := _board_point_in_guide(unlinked_raw as Vector2)
		_draw_x_mark((c + up) * 0.5, 7.0, 0.55)


func _draw_board_universe_wormhole() -> void:
	var a_raw: Variant = _board_demo_context.get("wormhole_a", null)
	var b_raw: Variant = _board_demo_context.get("wormhole_b", null)
	if not (a_raw is Vector2 and b_raw is Vector2):
		return
	var a := _board_point_in_guide(a_raw as Vector2)
	var b := _board_point_in_guide(b_raw as Vector2)
	var t := _loop_t(2.4)
	draw_arc(a, 24.0 + sin(t * TAU) * 3.0, 0.0, TAU, 28, Color(0.78, 0.44, 1.0, 0.92), 3.0, true)
	draw_arc(b, 24.0 + sin(t * TAU) * 3.0, 0.0, TAU, 28, Color(0.78, 0.44, 1.0, 0.92), 3.0, true)
	var warp_pos := a.lerp(b, t)
	draw_line(a, b, Color(0.74, 0.40, 0.98, 0.55), 2.8, true)
	draw_circle(warp_pos, 7.0, Color(0.96, 0.82, 1.0, 0.98))


func _draw_board_universe_shield() -> void:
	var center_raw: Variant = _board_demo_context.get("center_screen", null)
	if not (center_raw is Vector2):
		return
	var c := _board_point_in_guide(center_raw as Vector2)
	var t := _loop_t(2.4)
	draw_arc(c, 22.0 + t * 18.0, 0.0, TAU, 28, Color(0.45, 0.84, 1.0, 1.0 - t * 0.65), 3.2, true)
