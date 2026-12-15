extends Control

signal level_started(level_number: int)
signal level_completed(level_number: int, elapsed_ms: int)
signal level_select_requested
signal chapter_advance_requested
signal main_menu_requested
signal settings_requested
signal help_requested
signal badge_book_requested(level_number: int)
signal exit_game_requested
signal pause_changed(is_paused: bool)
signal scan_energy_changed(energy: int)
signal mechanic_guide_completed(guide_id: StringName)

const SKY_SPHERE_BOARD_SCRIPT := preload("res://scripts/sky_sphere_board.gd")
const BADGE_CELEBRATION_SCENE := preload("res://scenes/badge_celebration.tscn")
const LEVELS := preload("res://scripts/level_data.gd")
const ART := preload("res://scripts/art_catalog.gd")
const TOP_SCAN_EMBLEM_SCRIPT := preload("res://scripts/top_scan_emblem.gd")
const SKY_INTERFACE_DESIGN_SIZE := Vector2(1280.0, 720.0)

const SKY_MECHANIC_GUIDES := {
	15: {
		"id": &"sky_sphere",
		"pages": [
			{"title": "TXT_0299", "text": "TXT_0300", "hint": "TXT_0301", "demo": &"sky_sphere", "demo_theme": &"sky"},
			{"title": "TXT_0302", "text": "TXT_0303", "keyboard_text": "TXT_0957", "hint": "TXT_0304", "demo": &"reading_numbers", "demo_theme": &"sky"},
		],
	},
	17: {
		"id": &"sky_breeze",
		"pages": [
			{"title": "TXT_0305", "text": "TXT_0306", "hint": "TXT_0307", "demo": &"sky_breeze", "demo_theme": &"sky"},
			{"title": "TXT_0308", "text": "TXT_0309", "hint": "TXT_0310", "demo": &"sky_breeze", "demo_theme": &"sky"},
		],
	},
	19: {
		"id": &"storm_shield",
		"pages": [
			{"title": "TXT_0311", "text": "TXT_0312", "hint": "TXT_0313", "demo": &"sky_shield", "demo_theme": &"sky"},
			{"title": "TXT_0314", "text": "TXT_0315", "hint": "TXT_0316", "demo": &"sky_shield", "demo_theme": &"sky"},
		],
	},
	20: {
		"id": &"storm_eyes",
		"pages": [
			{"title": "TXT_0317", "text": "TXT_0318", "hint": "TXT_0319", "demo": &"sky_storm_eye", "demo_theme": &"sky"},
			{"title": "TXT_0320", "text": "TXT_0321", "hint": "TXT_0322", "demo": &"sky_storm_eye", "demo_theme": &"sky"},
		],
	},
}


enum ScanPhase {
	LOCKED_FIRST_REVEAL,
	CHARGING,
	READY,
	TARGETING,
	RESOLVING,
	FINISHED,
}

@export var auto_start := true

@onready var board_center := find_child("BoardCenter", true, false) as CenterContainer
@onready var board_host := find_child("Board", true, false) as Control
@onready var sky_stage := find_child("SkyStage", true, false) as Control
@onready var page_margin := find_child("PageMargin", true, false) as Control
@onready var subtitle_label := find_child("SubtitleLabel", true, false) as Label
@onready var level_summary_label: Label = _optional_label("%LevelSummaryLabel")
@onready var objective_label := find_child("ObjectiveLabel", true, false) as Label
@onready var instructions_label := find_child("InstructionsLabel", true, false) as Label
@onready var flags_label: Label = _optional_label("%FlagsLabel")
@onready var status_label := find_child("StatusLabel", true, false) as Label
@onready var timer_label: Label = _optional_label("%TimerLabel")
@onready var sky_mine_counter_label: Label = %SkyMineCounterLabel
@onready var sky_timer_counter_label: Label = %SkyTimerCounterLabel
@onready var sky_robot_layout: TextureRect = %SkyRobot
@onready var sky_scan_dot_preview: Control = %SkyScanDotPreview
@onready var sky_craft_layout: TextureRect = %SkyCraft
@onready var sky_ecology_layout: TextureRect = %SkyEcology
@onready var sky_monster_layout: TextureRect = %SkyMonster
@onready var pause_button := find_child("PauseButton", true, false) as TextureButton
@onready var restart_button := find_child("RestartButton", true, false) as TextureButton
@onready var pause_overlay := find_child("PauseOverlay", true, false) as Control
@onready var resume_button := find_child("ResumeButton", true, false) as Button
@onready var pause_restart_button := find_child("PauseRestartButton", true, false) as Button
@onready var exit_game_button := find_child("ExitGameButton", true, false) as Button
@onready var level_select_button := find_child("LevelSelectButton", true, false) as Button
@onready var pause_settings_button := find_child("PauseSettingsButton", true, false) as Button
@onready var pause_help_button := find_child("PauseHelpButton", true, false) as Button
@onready var main_menu_button := find_child("MainMenuButton", true, false) as Button
@onready var restart_button_label := find_child("RestartButtonLabel", true, false) as Label
@onready var tabletop_actors := find_child("LandTabletopActors", true, false) as Control
@onready var first_move_guide := find_child("FirstMoveGuide", true, false) as FirstMoveGuide

const FIRST_CLICK_MINE_STREAK_THRESHOLD := 2

var difficulty: int = LEVELS.Difficulty.HARD:
	set(value):
		difficulty = value
		_scan_energy = mini(
			_scan_energy,
			LEVELS.scan_capacity_for_level(value, current_level_index + 1)
		)
var demo_mode := false
var _round_difficulty: int = LEVELS.Difficulty.HARD
var _scan_threshold: int:
	get:
		return LEVELS.scan_capacity_for_level(difficulty, current_level_index + 1)
var current_level_index := 14
var _first_click_mine_streaks: Dictionary = {}
var _pending_first_click_safe := false
var _sky_board: Control
var _elapsed_before_segment_ms := 0
var _segment_started_ms := 0
var _timer_running := false
var _paused := false
var _round_finished := false
var _round_started := false
var _gameplay_state := 0
var _scan_phase: int = ScanPhase.LOCKED_FIRST_REVEAL
var _scan_energy := 0
var _scan_target_global_position := Vector2.ZERO
var _used_flags := 0
var _maximum_flags := 0
var _operation_mode := 0
var _cleared_boss_eyes := 0
var _total_boss_eyes := 0
var _seen_mechanic_guides: Dictionary = {}
var _active_mechanic_guide_id := &""
var _pause_menu_buttons: Array[Button] = []
var _pause_menu_index := 0
var _pause_menu_primary_style: StyleBox
var _pause_menu_secondary_style: StyleBox
var _badge_celebration: BadgeCelebration
var _sky_top_scan_emblem: Control


func _optional_label(path: NodePath) -> Label:
	var existing := get_node_or_null(path) as Label
	return existing if existing != null else Label.new()


func _ready() -> void:
	_prepare_copied_interface()
	_badge_celebration = BADGE_CELEBRATION_SCENE.instantiate() as BadgeCelebration
	add_child(_badge_celebration)
	_badge_celebration.book_requested.connect(
		func(level_number: int) -> void:
			badge_book_requested.emit(level_number)
	)
	_configure_pause_menu_keyboard_focus()
	resized.connect(_on_interface_resized)
	call_deferred("_apply_interface_transform")
	_mount_sky_sphere()
	tabletop_actors.call(
		"configure_sky_layout",
		Rect2(sky_robot_layout.position, sky_robot_layout.size),
		Rect2(sky_craft_layout.position, sky_craft_layout.size),
		Rect2(sky_ecology_layout.position, sky_ecology_layout.size),
		Rect2(sky_monster_layout.position, sky_monster_layout.size)
	)
	for layout_preview in [
		sky_robot_layout,
		sky_scan_dot_preview,
		sky_craft_layout,
		sky_ecology_layout,
		sky_monster_layout,
	]:
		layout_preview.visible = false
	tabletop_actors.visible = true
	tabletop_actors.call("configure_for_sky")
	tabletop_actors.connect("scan_activation_requested", _request_scan_mode)
	_setup_sky_top_scan_emblem()
	first_move_guide.dialogue_completed.connect(_on_mechanic_dialogue_completed)
	_initialize_scan_ability()
	pause_button.pressed.connect(_set_paused.bind(true))
	restart_button.pressed.connect(_on_primary_button_pressed)
	resume_button.pressed.connect(_set_paused.bind(false))
	pause_restart_button.pressed.connect(_restart_from_pause)
	level_select_button.pressed.connect(_on_level_select_pressed)
	pause_settings_button.pressed.connect(func() -> void: settings_requested.emit())
	pause_help_button.pressed.connect(func() -> void: help_requested.emit())
	main_menu_button.pressed.connect(_on_main_menu_pressed)
	exit_game_button.pressed.connect(func() -> void: exit_game_requested.emit())
	set_process(true)
	if auto_start:
		start_level(14, 0)


func _configure_pause_menu_keyboard_focus() -> void:
	_pause_menu_buttons = [
		resume_button,
		pause_restart_button,
		level_select_button,
		pause_settings_button,
		pause_help_button,
		main_menu_button,
		exit_game_button,
	]
	_pause_menu_primary_style = resume_button.get_theme_stylebox("normal")
	_pause_menu_secondary_style = pause_restart_button.get_theme_stylebox("normal")
	for button_index in _pause_menu_buttons.size():
		var button := _pause_menu_buttons[button_index]
		button.focus_mode = Control.FOCUS_NONE
		button.mouse_entered.connect(_set_pause_menu_index.bind(button_index))
	_refresh_pause_menu_button_styles()


func _set_pause_menu_index(button_index: int) -> void:
	if button_index < 0 or button_index >= _pause_menu_buttons.size():
		return
	_pause_menu_index = button_index
	_focus_pause_menu_button()


func _move_pause_menu_focus(step: int) -> void:
	if _pause_menu_buttons.is_empty():
		return
	_pause_menu_index = wrapi(
		_pause_menu_index + step,
		0,
		_pause_menu_buttons.size()
	)
	_focus_pause_menu_button()


func _refresh_pause_menu_button_styles() -> void:
	if _pause_menu_primary_style == null or _pause_menu_secondary_style == null:
		return
	for button_index in _pause_menu_buttons.size():
		var button := _pause_menu_buttons[button_index]
		var selected := _paused and button_index == _pause_menu_index
		button.add_theme_stylebox_override(
			"normal",
			_pause_menu_primary_style if selected else _pause_menu_secondary_style
		)
		button.add_theme_stylebox_override("hover", _pause_menu_primary_style)
		button.add_theme_stylebox_override("pressed", _pause_menu_primary_style)
		button.add_theme_stylebox_override("focus", _pause_menu_primary_style)


func _focus_pause_menu_button() -> void:
	if not _paused or _pause_menu_buttons.is_empty():
		return
	_refresh_pause_menu_button_styles()


func _activate_pause_menu_focus() -> void:
	if _pause_menu_buttons.is_empty():
		return
	_pause_menu_buttons[_pause_menu_index].emit_signal("pressed")


func _on_interface_resized() -> void:
	call_deferred("_apply_interface_transform")


func _apply_interface_transform() -> void:
	if not is_instance_valid(sky_stage) or not is_instance_valid(page_margin):
		return
	page_margin.anchor_left = 0.0
	page_margin.anchor_top = 0.0
	page_margin.anchor_right = 0.0
	page_margin.anchor_bottom = 0.0
	page_margin.offset_left = 0.0
	page_margin.offset_top = 0.0
	page_margin.offset_right = SKY_INTERFACE_DESIGN_SIZE.x
	page_margin.offset_bottom = SKY_INTERFACE_DESIGN_SIZE.y
	var interface_scale := maxf(
		size.x / SKY_INTERFACE_DESIGN_SIZE.x,
		size.y / SKY_INTERFACE_DESIGN_SIZE.y
	)
	var interface_offset := (
		size - SKY_INTERFACE_DESIGN_SIZE * interface_scale
	) * 0.5
	for stage_control in [sky_stage, page_margin]:
		stage_control.scale = Vector2.ONE * interface_scale
		stage_control.position = interface_offset


func _setup_sky_top_scan_emblem() -> void:
	var top_hud := find_child("SkyTopHud", true, false) as Control
	var emblem_node := top_hud.get_node_or_null("RobotEmblem") as Control if top_hud != null else null
	_sky_top_scan_emblem = TOP_SCAN_EMBLEM_SCRIPT.new() as Control
	_sky_top_scan_emblem.name = "SkyTopScanEmblem"
	_sky_top_scan_emblem.configure_theme(&"sky", load(ART.SKY_V2_ROBOT_EMBLEM) as Texture2D)
	if emblem_node != null:
		_sky_top_scan_emblem.attach_over_emblem(emblem_node)
	elif top_hud != null:
		top_hud.add_child(_sky_top_scan_emblem)
	var board_area := find_child("SkyBoardArea", true, false)
	if top_hud != null and board_area != null and top_hud.get_parent() == board_area.get_parent():
		top_hud.get_parent().move_child(top_hud, board_area.get_index() + 1)
	_sky_top_scan_emblem.scan_activation_requested.connect(_request_scan_mode)
	_sky_top_scan_emblem.scan_cancel_requested.connect(_cancel_scan_targeting)


func _prepare_copied_interface() -> void:
	var sky_background := find_child("SkyDeskBackground", true, false) as TextureRect
	var latest_background := _load_source_texture(ART.SKY_V2_BACKGROUND)
	if sky_background != null and latest_background != null:
		sky_background.texture = latest_background
	var sky_frame := find_child("SkyBoardFrame", true, false) as TextureRect
	var latest_frame := _load_source_texture(ART.SKY_V2_STAGE_BODY)
	if sky_frame != null and latest_frame != null:
		sky_frame.texture = latest_frame
	for node_name in [
		"SkyStage",
	]:
		(find_child(node_name, true, false) as CanvasItem).visible = true
	for node_name in [
		"OceanBoardPaper",
		"LandDeskBackground",
		"LevelOneBackground",
		"LandUnifiedShadow",
		"EcoShowcase",
		"FirstMoveGuide",
		"ScanFallbackRow",
	]:
		(find_child(node_name, true, false) as CanvasItem).visible = false
	for node_name in [
		"LeftDecorativeSprout",
		"LeftSproutVictoryDots",
		"LeftSproutGuardianLeftShadow",
		"LeftSproutGuardianRightShadow",
		"LeftSproutGuardianLeft",
		"LeftSproutGuardianRight",
		"BudSproutDecorationA",
		"RightGuardianAShadow",
		"RightGuardianBShadow",
		"RightGuardianA",
		"RightGuardianB",
	]:
		var node := find_child(node_name, true, false) as CanvasItem
		if node != null:
			node.visible = false
	_apply_sky_button_art()
	_refresh_instructions()
	status_label.text = tr("TXT_0228")
	pause_overlay.visible = false
	_update_timer_label()


func _load_source_texture(path: String) -> Texture2D:
	if ResourceLoader.exists(path):
		var imported_texture := load(path) as Texture2D
		if imported_texture != null:
			return imported_texture
	var image := Image.load_from_file(ProjectSettings.globalize_path(path))
	if image == null or image.is_empty():
		return null
	return ImageTexture.create_from_image(image)


func _apply_sky_button_art() -> void:
	var settings_texture := load(ART.SKY_V2_SETTINGS_BUTTON) as Texture2D
	var restart_texture := load(ART.SKY_V2_RESTART_BUTTON) as Texture2D
	pause_button.texture_normal = settings_texture
	pause_button.texture_hover = settings_texture
	pause_button.texture_focused = settings_texture
	pause_button.texture_pressed = settings_texture
	restart_button.texture_normal = restart_texture
	restart_button.texture_hover = restart_texture
	restart_button.texture_focused = restart_texture
	restart_button.texture_pressed = restart_texture
	(find_child("PauseButtonLabel", true, false) as Label).add_theme_color_override(
		"font_color",
		Color("123f5e")
	)
	(find_child("RestartButtonLabel", true, false) as Label).add_theme_color_override(
		"font_color",
		Color("123f5e")
	)


func _mount_sky_sphere() -> void:
	_sky_board = SKY_SPHERE_BOARD_SCRIPT.new() as Control
	_sky_board.custom_minimum_size = board_host.custom_minimum_size
	_sky_board.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_sky_board.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	board_center.add_child(_sky_board)
	_sky_board.call("set_operation_mode", _operation_mode)
	_sky_board.connect(
		"flags_changed",
		func(used_flags: int, max_flags: int) -> void:
			_used_flags = used_flags
			_maximum_flags = max_flags
			flags_label.text = "%d/%d" % [used_flags, max_flags]
			sky_mine_counter_label.text = "%d/%d" % [used_flags, max_flags]
	)
	_sky_board.connect(
		"status_changed",
		func(text: String) -> void:
			status_label.text = text
	)
	_sky_board.connect("first_reveal", _on_first_reveal)
	_sky_board.connect("board_interacted", _on_board_interacted)
	_sky_board.connect("face_revealed", AudioManager.play_sky_reveal)
	_sky_board.connect("breeze_effect_started", AudioManager.play_sky_breeze)
	_sky_board.connect("scan_energy_earned", _award_scan_energy)
	_sky_board.connect("scan_target_requested", _on_scan_target_requested)
	_sky_board.connect("scan_cancel_requested", _cancel_scan_targeting)
	_sky_board.connect("scan_completed", _on_scan_completed)
	_sky_board.connect("gameplay_state_changed", _on_gameplay_state_changed)
	_sky_board.connect("boss_eye_hit", _on_boss_eye_hit)
	board_host.queue_free()


func start_level(level_index: int, initial_scan_energy: int = -1) -> void:
	if is_instance_valid(_badge_celebration):
		_badge_celebration.hide_award()
	_active_mechanic_guide_id = &""
	first_move_guide.hide_guide()
	current_level_index = clampi(
		level_index,
		14,
		LEVELS.PLAYABLE_LEVELS.size() - 1
	)
	_round_difficulty = difficulty
	var level := LEVELS.get_level_by_number(current_level_index + 1, difficulty)
	var level_number := int(level["number"])
	var core_count := int(level["core_count"])
	var face_count := int(level.get("face_count", 32))
	var structure_name := str(
		level.get("structure_name", tr("TXT_0111") % face_count)
	)
	var boss_eye_count := int(level.get("boss_eye_count", 0))
	_cleared_boss_eyes = 0
	_total_boss_eyes = boss_eye_count
	_round_finished = false
	_round_started = false
	_gameplay_state = 0
	tabletop_actors.call("configure_for_sky", level_number)
	tabletop_actors.call("play_reaction", false, false)
	_set_paused(false)
	_reset_timer()
	if initial_scan_energy >= 0:
		_scan_energy = clampi(initial_scan_energy, 0, _scan_threshold)
	else:
		_scan_energy = clampi(_scan_energy, 0, _scan_threshold)
	_configure_board(level)
	subtitle_label.text = tr("TXT_0095") % [level_number, tr(str(level["name"]))]
	level_summary_label.text = tr("TXT_0100") % [
		tr(structure_name),
		face_count,
		core_count,
	]
	objective_label.text = tr("TXT_0123")
	if boss_eye_count > 0:
		objective_label.text = (
			tr("TXT_0125")
			% boss_eye_count
		)
	elif int(level.get("storm_guard_assists", 0)) != 0:
		objective_label.text = tr("TXT_0127")
	elif int(level.get("breeze_assists", 0)) != 0:
		objective_label.text = tr("TXT_0128")
	_used_flags = 0
	_maximum_flags = core_count
	flags_label.text = "0/%d" % core_count
	sky_mine_counter_label.text = "0/%d" % core_count
	status_label.text = tr("TXT_0228")
	restart_button_label.text = tr("TXT_0142")
	_initialize_scan_ability()
	visible = true
	level_started.emit(level_number)
	call_deferred("_show_level_mechanic_guide")


func _take_first_click_safe(level_index: int) -> bool:
	if difficulty == LEVELS.Difficulty.NORMAL:
		return true
	return (
		int(_first_click_mine_streaks.get(level_index, 0))
		>= FIRST_CLICK_MINE_STREAK_THRESHOLD
	)


func _record_first_click_attempt_result(state: int) -> void:
	if state == 1:
		if _pending_first_click_safe and difficulty != LEVELS.Difficulty.NORMAL:
			_first_click_mine_streaks[current_level_index] = 0
		_pending_first_click_safe = false
		return
	if state == 2:
		_first_click_mine_streaks[current_level_index] = 0
		_pending_first_click_safe = false
		return
	if state != 3:
		return
	_pending_first_click_safe = false
	if difficulty == LEVELS.Difficulty.NORMAL:
		return
	var lost_on_first_reveal := (
		is_instance_valid(_sky_board)
		and int(_sky_board.call("get_reveal_action_count")) == 1
	)
	if lost_on_first_reveal:
		_first_click_mine_streaks[current_level_index] = int(
			_first_click_mine_streaks.get(current_level_index, 0)
		) + 1
	else:
		_first_click_mine_streaks[current_level_index] = 0


func _configure_board(level: Dictionary) -> void:
	_pending_first_click_safe = _take_first_click_safe(current_level_index)
	_sky_board.call(
		"configure_level",
		int(level["core_count"]),
		int(level.get("face_count", 32)),
		int(level.get("breeze_assists", 0)),
		float(level.get("breeze_trigger_chance", 0.0)),
		int(level.get("storm_guard_assists", 0)),
		float(level.get("storm_guard_trigger_chance", 0.0)),
		int(level.get("boss_eye_count", 0)),
		_pending_first_click_safe,
		float(level.get("boss_eye_start_progress", 0.0)),
		float(level.get("boss_eye_end_progress", 0.0))
	)


func set_operation_mode(mode: int) -> void:
	_operation_mode = 1 if mode == 1 else 0
	if is_instance_valid(_sky_board):
		_sky_board.call("set_operation_mode", _operation_mode)
	if is_node_ready():
		first_move_guide.set_keyboard_mode(_operation_mode == 1)
		_refresh_scan_ui()


func refresh_localized_interface() -> void:
	var level := LEVELS.get_level_by_number(current_level_index + 1, _round_difficulty)
	var level_number := int(level["number"])
	var core_count := int(level["core_count"])
	var face_count := int(level.get("face_count", 32))
	var structure_name := str(level.get("structure_name", tr("TXT_0111") % face_count))
	subtitle_label.text = tr("TXT_0095") % [
		level_number,
		tr(str(level["name"])),
	]
	level_summary_label.text = tr("TXT_0100") % [
		tr(structure_name),
		face_count,
		core_count,
	]
	_refresh_instructions()
	if _total_boss_eyes > 0:
		objective_label.text = (
			tr("TXT_0126")
			% [_cleared_boss_eyes, _total_boss_eyes]
		)
	elif int(level.get("storm_guard_assists", 0)) != 0:
		objective_label.text = tr("TXT_0127")
	elif int(level.get("breeze_assists", 0)) != 0:
		objective_label.text = tr("TXT_0128")
	else:
		objective_label.text = tr("TXT_0123")
	flags_label.text = "%d/%d" % [_used_flags, _maximum_flags]
	sky_mine_counter_label.text = "%d/%d" % [_used_flags, _maximum_flags]
	if _round_finished:
		if _gameplay_state == 2:
			if demo_mode:
				status_label.text = tr("TXT_1022")
				restart_button_label.text = tr("TXT_1006")
			else:
				restart_button_label.text = (
					tr("TXT_0052")
					if current_level_index < LEVELS.PLAYABLE_LEVELS.size() - 1
					else tr("TXT_0041")
				)
		else:
			restart_button_label.text = tr("TXT_0142")
	elif not _round_started:
		status_label.text = tr("TXT_0228")
		restart_button_label.text = tr("TXT_0142")
	else:
		status_label.text = tr("TXT_0131")
	_refresh_scan_ui()
	if is_instance_valid(_badge_celebration):
		_badge_celebration.refresh_language()
	if is_instance_valid(_sky_top_scan_emblem):
		_sky_top_scan_emblem.refresh_localized_text()
	first_move_guide.refresh_localized_text()
	if is_instance_valid(_sky_board) \
			and _sky_board.has_method("refresh_localized_text"):
		_sky_board.call("refresh_localized_text")


func set_seen_mechanic_guides(guide_ids: Array) -> void:
	_seen_mechanic_guides.clear()
	for guide_id in guide_ids:
		var normalized_id := StringName(str(guide_id))
		if not normalized_id.is_empty():
			_seen_mechanic_guides[normalized_id] = true


func set_first_move_guide_enabled(_enabled: bool) -> void:
	pass


func _process(_delta: float) -> void:
	if _paused and pause_overlay.visible and is_visible_in_tree():
		if Input.is_action_just_pressed("ui_up") \
				or Input.is_action_just_pressed("ui_left"):
			_move_pause_menu_focus(-1)
		elif Input.is_action_just_pressed("ui_down") \
				or Input.is_action_just_pressed("ui_right"):
			_move_pause_menu_focus(1)
		elif Input.is_action_just_pressed("ui_accept"):
			_activate_pause_menu_focus()
		_focus_pause_menu_button()
		return
	if _timer_running:
		_update_timer_label()


func _show_level_mechanic_guide() -> void:
	var level_number := current_level_index + 1
	var guide_data = SKY_MECHANIC_GUIDES.get(level_number)
	if not guide_data is Dictionary:
		return
	var guide_id := StringName(str(guide_data.get("id", "")))
	if guide_id == &"storm_shield":
		var level := LEVELS.get_level_by_number(level_number, _round_difficulty)
		if int(level.get("storm_guard_assists", 0)) == 0:
			return
	var pages = guide_data.get("pages", [])
	if guide_id.is_empty() or not pages is Array or pages.is_empty() \
			or _seen_mechanic_guides.has(guide_id):
		return
	_active_mechanic_guide_id = guide_id
	tabletop_actors.call("set_scan_paused", true)
	if is_instance_valid(_sky_top_scan_emblem):
		_sky_top_scan_emblem.set_hesitation_eligible(false)
	pause_button.disabled = false
	restart_button.disabled = false
	pause_restart_button.disabled = false
	var demo_ctx: Dictionary = {}
	if is_instance_valid(_sky_board) and _sky_board.has_method("get_mechanic_demo_context"):
		demo_ctx = _sky_board.call("get_mechanic_demo_context", guide_id) as Dictionary
	first_move_guide.show_dialogue(
		guide_id,
		pages,
		_operation_mode == 1,
		_sky_guide_target_global_position(guide_id),
		demo_ctx
	)


func _sky_guide_target_global_position(guide_id: StringName) -> Vector2:
	var board_rect := _sky_board.get_global_rect()
	var target_ratio := Vector2(0.72, 0.34)
	match guide_id:
		&"sky_breeze":
			target_ratio = Vector2(0.72, 0.44)
		&"storm_shield":
			target_ratio = Vector2(0.70, 0.58)
		&"storm_eyes":
			target_ratio = Vector2(0.68, 0.30)
	return board_rect.position + board_rect.size * target_ratio


func _on_board_interacted() -> void:
	if is_instance_valid(_sky_top_scan_emblem):
		_sky_top_scan_emblem.notify_player_activity()
	if _active_mechanic_guide_id.is_empty() \
			or not first_move_guide.is_dialogue_mode():
		return
	first_move_guide.complete_dialogue()


func _on_mechanic_dialogue_completed(guide_id: StringName) -> void:
	if guide_id.is_empty():
		return
	_seen_mechanic_guides[guide_id] = true
	mechanic_guide_completed.emit(guide_id)
	if _active_mechanic_guide_id == guide_id:
		_active_mechanic_guide_id = &""
	pause_button.disabled = false
	restart_button.disabled = false
	pause_restart_button.disabled = false
	if not _paused and not _round_finished:
		_sky_board.call("set_interaction_enabled", true)
		_sky_board.process_mode = Node.PROCESS_MODE_INHERIT
		_sky_board.call_deferred("_restore_keyboard_focus")
		tabletop_actors.call("set_scan_paused", false)
		_resume_timer()
	_refresh_scan_ui()


func _unhandled_input(event: InputEvent) -> void:
	if not _active_mechanic_guide_id.is_empty() \
			and event.is_action_pressed("ui_cancel"):
		_set_paused(not _paused)
		get_viewport().set_input_as_handled()
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var key_event := event as InputEventKey
		var keycode := key_event.physical_keycode
		if keycode == 0:
			keycode = key_event.keycode
		if keycode == KEY_C:
			if _scan_phase == ScanPhase.TARGETING:
				_cancel_scan_targeting()
			else:
				_request_scan_mode()
			get_viewport().set_input_as_handled()
			return
	if event.is_action_pressed("ui_cancel"):
		if _scan_phase == ScanPhase.TARGETING:
			_cancel_scan_targeting()
		else:
			_set_paused(not _paused)
		get_viewport().set_input_as_handled()


func _on_boss_eye_hit(
	_face_index: int,
	cleared_eyes: int,
	total_eyes: int
) -> void:
	_cleared_boss_eyes = cleared_eyes
	_total_boss_eyes = total_eyes
	objective_label.text = (
		tr("TXT_0126")
		% [cleared_eyes, total_eyes]
	)


func _on_gameplay_state_changed(state: int) -> void:
	_gameplay_state = state
	_record_first_click_attempt_result(state)
	_round_finished = state >= 2
	if not _round_finished:
		return
	_pause_timer()
	_finish_scan_ability()
	tabletop_actors.call("play_reaction", state == 2, state > 2)
	if state == 2:
		AudioManager.play_level_win(current_level_index + 1)
		level_completed.emit(current_level_index + 1, _elapsed_before_segment_ms)
		call_deferred("_show_badge_celebration", current_level_index + 1)
		if demo_mode:
			status_label.text = tr("TXT_1022")
			restart_button_label.text = tr("TXT_1006")
		else:
			restart_button_label.text = (
				tr("TXT_0052")
				if current_level_index < LEVELS.PLAYABLE_LEVELS.size() - 1
				else tr("TXT_0041")
			)
	else:
		AudioManager.play_fail()
		restart_button_label.text = tr("TXT_0142")


func _show_badge_celebration(level_number: int) -> void:
	if (
		is_instance_valid(_badge_celebration)
		and _gameplay_state == 2
		and current_level_index + 1 == level_number
	):
		_badge_celebration.show_award(level_number)


func continue_after_badge_book() -> void:
	if _gameplay_state != 2:
		return
	_on_primary_button_pressed()


func _on_primary_button_pressed() -> void:
	if _gameplay_state == 2:
		if demo_mode:
			chapter_advance_requested.emit()
		elif current_level_index < LEVELS.PLAYABLE_LEVELS.size() - 1:
			start_level(current_level_index + 1, _scan_energy)
		else:
			chapter_advance_requested.emit()
		return
	_restart_sky_board()


func _on_level_select_pressed() -> void:
	_pause_timer()
	level_select_requested.emit()


func _on_main_menu_pressed() -> void:
	_pause_timer()
	main_menu_requested.emit()


func is_round_live() -> bool:
	return not _round_finished


func _restart_sky_board() -> void:
	if _round_difficulty != difficulty:
		start_level(current_level_index, _scan_energy)
		return
	_round_finished = false
	_round_started = false
	_gameplay_state = 0
	tabletop_actors.call("play_reaction", false, false)
	restart_button_label.text = tr("TXT_0142")
	var level := LEVELS.get_level_by_number(current_level_index + 1, difficulty)
	var boss_eye_count := int(level.get("boss_eye_count", 0))
	_cleared_boss_eyes = 0
	_total_boss_eyes = boss_eye_count
	if boss_eye_count > 0:
		objective_label.text = (
			tr("TXT_0125")
			% boss_eye_count
		)
	_reset_timer()
	_configure_board(level)
	_initialize_scan_ability()


func _restart_from_pause() -> void:
	_set_paused(false)
	_restart_sky_board()


func _set_paused(value: bool) -> void:
	_paused = value
	pause_overlay.visible = value
	var guide_active := not _active_mechanic_guide_id.is_empty()
	_sky_board.process_mode = (
		Node.PROCESS_MODE_DISABLED
		if value
		else Node.PROCESS_MODE_INHERIT
	)
	tabletop_actors.call("set_scan_paused", value or guide_active)
	if is_instance_valid(_sky_top_scan_emblem):
		_sky_top_scan_emblem.set_paused(value)
		_sky_top_scan_emblem.set_hesitation_eligible(
			_scan_phase == ScanPhase.READY
			and _round_started
			and not value
			and not _round_finished
			and _active_mechanic_guide_id.is_empty()
		)
	if value:
		_pause_timer()
		_pause_menu_index = 0
		call_deferred("_focus_pause_menu_button")
	else:
		_resume_timer()
		_sky_board.call_deferred("grab_focus")
	_refresh_pause_menu_button_styles()
	pause_changed.emit(value)


func _on_first_reveal() -> void:
	if is_instance_valid(_sky_top_scan_emblem):
		_sky_top_scan_emblem.notify_player_activity()
	_start_timer()
	if _scan_phase == ScanPhase.LOCKED_FIRST_REVEAL:
		_scan_phase = (
			ScanPhase.READY
			if _scan_energy >= _scan_threshold
			else ScanPhase.CHARGING
		)
	_refresh_scan_ui()


func _initialize_scan_ability() -> void:
	_scan_energy = clampi(_scan_energy, 0, _scan_threshold)
	_scan_phase = ScanPhase.LOCKED_FIRST_REVEAL
	_scan_target_global_position = Vector2.ZERO
	if is_instance_valid(_sky_board):
		_sky_board.call("set_scan_target_mode", false)
	tabletop_actors.call("finish_scan_visuals")
	_refresh_scan_ui()


func _award_scan_energy() -> void:
	if is_instance_valid(_sky_top_scan_emblem):
		_sky_top_scan_emblem.notify_player_activity()
	if _scan_phase in [ScanPhase.FINISHED, ScanPhase.RESOLVING]:
		return
	_scan_energy = mini(_scan_threshold, _scan_energy + 1)
	scan_energy_changed.emit(_scan_energy)
	if _round_started:
		_scan_phase = (
			ScanPhase.READY
			if _scan_energy >= _scan_threshold
			else ScanPhase.CHARGING
		)
	_refresh_scan_ui()


func _request_scan_mode() -> void:
	if _scan_phase != ScanPhase.READY or _paused or _round_finished:
		_refresh_scan_ui()
		return
	_scan_phase = ScanPhase.TARGETING
	_sky_board.call("set_scan_target_mode", true)
	tabletop_actors.call("begin_scan_targeting")
	status_label.text = tr("TXT_0204")
	_refresh_scan_ui()


func _on_scan_target_requested(face_index: int) -> void:
	if _scan_phase != ScanPhase.TARGETING:
		return
	_scan_target_global_position = _sky_board.call(
		"get_face_global_position",
		face_index
	)
	_scan_phase = ScanPhase.RESOLVING
	var previous_energy := _scan_energy
	_scan_energy = 0
	scan_energy_changed.emit(_scan_energy)
	_refresh_scan_ui()
	if not bool(_sky_board.call("try_scan_face", face_index)):
		_scan_energy = previous_energy
		scan_energy_changed.emit(_scan_energy)
		_scan_phase = ScanPhase.TARGETING
		_refresh_scan_ui()


func _on_scan_completed(_face_index: int, result: int) -> void:
	_scan_phase = ScanPhase.FINISHED if _round_finished else ScanPhase.CHARGING
	tabletop_actors.call("play_scan_result", result, _scan_target_global_position)
	status_label.text = tr("TXT_0205") if result == 1 else tr("TXT_0206")
	_refresh_scan_ui()
	_sky_board.call_deferred("_restore_keyboard_focus")


func _cancel_scan_targeting() -> void:
	if _scan_phase != ScanPhase.TARGETING:
		return
	_sky_board.call("set_scan_target_mode", false)
	_scan_phase = ScanPhase.READY
	tabletop_actors.call("cancel_scan_targeting")
	status_label.text = tr("TXT_0131")
	_refresh_scan_ui()
	_sky_board.call_deferred("_restore_keyboard_focus")


func _finish_scan_ability() -> void:
	_sky_board.call("set_scan_target_mode", false)
	_scan_phase = ScanPhase.FINISHED
	tabletop_actors.call("finish_scan_visuals")
	_refresh_scan_ui()


func _refresh_instructions() -> void:
	var controls_key := "TXT_0227" if _operation_mode == 1 else "TXT_0226"
	instructions_label.text = tr(controls_key) + "\n" + _scan_status_text()


func _scan_status_text() -> String:
	if _scan_phase == ScanPhase.READY:
		return tr("TXT_0187") if _operation_mode == 1 else tr("TXT_0498")
	return tr("TXT_0497")


func _refresh_scan_ui() -> void:
	var locked := _scan_phase == ScanPhase.LOCKED_FIRST_REVEAL
	var finished := _scan_phase == ScanPhase.FINISHED
	tabletop_actors.call(
		"set_scan_meter",
		_scan_energy,
		_scan_threshold,
		locked,
		finished,
		true
	)
	var enabled := (
		_scan_phase == ScanPhase.READY
		and not _paused
		and not _round_finished
	)
	var tooltip := tr("TXT_0203")
	match _scan_phase:
		ScanPhase.CHARGING, ScanPhase.READY:
			tooltip = _scan_status_text()
		ScanPhase.TARGETING:
			tooltip = tr("TXT_0190")
		ScanPhase.RESOLVING:
			tooltip = tr("TXT_0191")
		ScanPhase.FINISHED:
			tooltip = tr("TXT_0192")
	tabletop_actors.call("set_scan_activation_enabled", enabled, tooltip)
	if is_instance_valid(_sky_top_scan_emblem):
		_sky_top_scan_emblem.set_paused(_paused)
		_sky_top_scan_emblem.set_scan_state(
			_scan_energy,
			_scan_threshold,
			locked,
			enabled,
			_scan_phase == ScanPhase.TARGETING,
			finished
		)
		_sky_top_scan_emblem.set_tooltip_copy(tooltip)
		_sky_top_scan_emblem.set_hesitation_eligible(
			enabled
			and _round_started
			and _active_mechanic_guide_id.is_empty()
		)
	_refresh_instructions()


func _start_timer() -> void:
	if _timer_running or _paused or _round_finished:
		return
	_round_started = true
	_segment_started_ms = int(Time.get_ticks_msec())
	_timer_running = true


func _pause_timer() -> void:
	if not _timer_running:
		return
	_elapsed_before_segment_ms += int(Time.get_ticks_msec()) - _segment_started_ms
	_timer_running = false
	_update_timer_label()


func _resume_timer() -> void:
	if not _round_started or _round_finished:
		return
	_segment_started_ms = int(Time.get_ticks_msec())
	_timer_running = true


func _reset_timer() -> void:
	_elapsed_before_segment_ms = 0
	_segment_started_ms = 0
	_timer_running = false
	_update_timer_label()


func _update_timer_label() -> void:
	var elapsed_ms := _elapsed_before_segment_ms
	if _timer_running:
		elapsed_ms += int(Time.get_ticks_msec()) - _segment_started_ms
	var minutes := int(elapsed_ms / 60000)
	var seconds := int(elapsed_ms / 1000) % 60
	var tenths := int(elapsed_ms / 100) % 10
	var formatted_time := "%02d:%02d.%d" % [minutes, seconds, tenths]
	timer_label.text = formatted_time
	sky_timer_counter_label.text = formatted_time
