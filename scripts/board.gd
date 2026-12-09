class_name MinesweeperBoard
extends Control

signal state_changed(state: int)
signal board_interacted
signal flags_changed(used_flags: int, max_flags: int)
signal reveal_completed(cell_index: int, newly_revealed_count: int)
signal flag_completed(cell_index: int, is_flagged: bool, is_first_placement: bool)
signal chord_completed(cell_index: int, newly_revealed_count: int)
signal scan_target_requested(cell_index: int)
signal scan_cancel_requested
signal scan_completed(cell_index: int, result: int, newly_revealed_count: int)
signal pollution_nodes_changed(cleansed_count: int, total_count: int)
signal tidal_zone_changed(active_zone_index: int, zone_count: int)
signal current_path_feedback(text: String)
signal mobile_current_state_changed(resolved: bool)
signal drifting_mine_state_changed(resolved: bool)

const ART := preload("res://scripts/art_catalog.gd")
const OCEAN_REEF_STRIP_FULL_PATH := ART.OCEAN_REEF_STRIP_FULL
const OCEAN_MINE_STOP_LINE_PATH := ART.OCEAN_V2_MINE_STOP_LINE
const CELL_SCENE: PackedScene = preload("res://scenes/cell.tscn")
const BOSS_TREE_ACTIVE_PATH := ART.LAND_V2_BOSS_TREE_ACTIVE
const BOSS_TREE_CLEANSED_PATH := ART.LAND_V2_BOSS_TREE_CLEANSED
const LEVEL_ONE_BOARD_SIZE := Vector2(620.0, 587.0)
const LEVEL_ONE_CELL_SLOT_FILL := 0.98
const LAND_BOARD_PAPER_COLOR := Color(0.94, 0.91, 0.80, 1.0)
const LAND_BOARD_PAPER_EDGE := Color(0.25, 0.43, 0.24, 0.38)
const LAND_BOARD_CREASE_LIGHT := Color(1.0, 0.98, 0.90, 0.58)
const LAND_BOARD_CREASE_GREEN := Color(0.18, 0.38, 0.19, 0.42)
const LEVEL_ONE_CELL_ROTATIONS := [
	-0.9, 0.35, -0.45, 0.70, -0.25, 0.40,
	0.45, -0.55, 0.20, -0.75, 0.55, -0.35,
	-0.30, 0.65, -0.15, 0.35, -0.60, 0.25,
	0.70, -0.20, 0.50, -0.40, 0.20, -0.50,
	-0.55, 0.30, -0.70, 0.55, -0.15, 0.45,
	0.35, -0.45, 0.60, -0.25, 0.50, -0.30,
]
const LEVEL_ONE_CELL_OFFSETS := [
	Vector2(-0.010, -0.006), Vector2(0.004, 0.006), Vector2(-0.004, -0.002), Vector2(0.007, 0.004), Vector2(-0.005, -0.006), Vector2(0.005, 0.003),
	Vector2(0.006, 0.002), Vector2(-0.007, 0.005), Vector2(0.003, -0.004), Vector2(-0.006, 0.003), Vector2(0.006, -0.002), Vector2(-0.004, 0.004),
	Vector2(-0.003, 0.005), Vector2(0.006, -0.003), Vector2.ZERO, Vector2(-0.004, 0.004), Vector2(0.005, -0.005), Vector2(-0.005, 0.002),
	Vector2(0.005, -0.003), Vector2(-0.006, 0.002), Vector2(0.004, 0.005), Vector2(-0.005, -0.004), Vector2(0.003, 0.003), Vector2(-0.004, -0.003),
	Vector2(-0.006, 0.004), Vector2(0.004, -0.005), Vector2(-0.003, 0.003), Vector2(0.006, -0.002), Vector2(-0.004, -0.004), Vector2(0.005, 0.004),
	Vector2(0.004, -0.004), Vector2(-0.005, 0.003), Vector2(0.005, 0.002), Vector2(-0.004, -0.005), Vector2(0.003, 0.004), Vector2(-0.005, -0.002),
]
const POLLUTION_STEP_DELAY := 0.22
const POLLUTION_CELL_DURATION := 0.95
const HEX_TOPOLOGY := &"hex_pointy_odd_r"
const HEX_HORIZONTAL_FACTOR := 1.7320508
const HEX_CELL_FILL := 0.94
const OCEAN_REEF_CELL_FILL := 0.84
const OCEAN_REEF_GAP_FACTOR := 0.60
const OCEAN_CURRENT_WASH_COLOR := Color(0.52, 0.78, 0.80, 0.38)
const OCEAN_CURRENT_INK_COLOR := Color(0.16, 0.46, 0.54, 0.62)
const OCEAN_CURRENT_FLOW_WASH_COLOR := Color(0.50, 0.94, 0.96, 0.76)
const OCEAN_CURRENT_FLOW_INK_COLOR := Color(0.12, 0.66, 0.74, 0.98)
const OCEAN_CURRENT_OFFSET_FACTOR := 0.18
const OCEAN_CURRENT_FLOW_DURATION := 0.68
const OCEAN_REEF_BASE_COLOR := Color("8d785d")
const OCEAN_REEF_SAND_COLOR := Color("ead3a2")
const OCEAN_REEF_CORAL_COLOR := Color("d46d63")
const OCEAN_REEF_HIGHLIGHT_COLOR := Color("f2af78")
const OBSTACLE_NORTH := 1
const OBSTACLE_EAST := 2
const OBSTACLE_SOUTH := 4
const OBSTACLE_WEST := 8
const LEVEL_FOUR_OBSTACLE_SHAPES := [
	[Vector2i(0, 0), Vector2i(0, 1), Vector2i(0, 2), Vector2i(1, 2)],
	[Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(2, 1)],
	[Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(0, 2)],
	[Vector2i(0, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(2, 1)],
	[Vector2i(1, 0), Vector2i(1, 1), Vector2i(1, 2), Vector2i(0, 2)],
	[Vector2i(0, 1), Vector2i(1, 1), Vector2i(2, 1), Vector2i(2, 0)],
	[Vector2i(0, 0), Vector2i(0, 1), Vector2i(0, 2), Vector2i(1, 0)],
	[Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(0, 1)],
]
const BOSS_OBSTACLE_SHAPES := [
	[Vector2i(0, 0), Vector2i(0, 1), Vector2i(1, 1)],
	[Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1)],
	[Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1)],
	[Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)],
]
const BOSS_TREE_GRID_SIZE := 3
const OCEAN_BOARD_PAPER_MARGIN := Vector2(10.0, 10.0)
const OCEAN_BOARD_PAPER_COLOR := Color(0.0, 0.0, 0.0, 0.0)
const OCEAN_BOARD_PAPER_EDGE := Color(0.0, 0.0, 0.0, 0.0)
const OCEAN_BOARD_CREASE_COLOR := Color(0.06, 0.36, 0.48, 0.55)
const OCEAN_BOARD_CORNER_CUT := 12.0
const TIDAL_SAFE_PATCH_SIZE := 7
const KEYBOARD_POLLUTION_TIME_SCALE := 1.50
const KEYBOARD_CURRENT_TIME_SCALE := 1.60


enum OperationMode {
	MOUSE,
	KEYBOARD,
}


enum OpeningAssist {
	NONE,
	SAFE_FIRST,
	OPEN_REGION,
}


enum GameState {
	READY,
	PLAYING,
	WON,
	LOST,
}


enum ScanResult {
	SAFE,
	MINE,
}

var level_number := 0
var level_name := ""
var row_count := 0
var column_count := 0
var core_count := 0
var cell_count := 0
var safe_cell_count := 0
var obstacle_count := 0
var pollution_node_count := 0
var pollution_node_cell_count := 0
var cleansed_pollution_node_count := 0
var pollution_reset_seconds := 0.0
var _pollution_reset_timer_active := false
var _pollution_reset_time_remaining := 0.0
var _pollution_reset_last_second := -1
var _obstacle_cluster_count := 0
var _random_pollution_node_count := 0
var _extra_obstacle_count := 0
var boss_level := false
var boss_root_mine_cap := -1
var topology: StringName = &"square"
var first_move_guide_enabled := false
var guide_cell_index := -1

var game_state: int = GameState.READY
var used_flags := 0
var revealed_safe_count := 0
var move_count := 0
var reveal_action_count := 0
var opening_assist_mode: int = OpeningAssist.NONE
var interaction_enabled := true
var operation_mode: int = OperationMode.MOUSE
var keyboard_cell_index := -1
var scan_target_mode := false
var pollution_tint_progress := 0.0
var ocean_hex_bounds := Rect2()
var ocean_paper_rect := Rect2()
var ocean_shared_edge_count := 0
var reef_edge_count := 0
var active_tidal_zone_index := 0
var tidal_zone_count := 0
var tidal_safe_patch_size := TIDAL_SAFE_PATCH_SIZE
var _pollution_animation_active := false
var _pollution_elapsed := 0.0
var _pollution_origin_index := -1

var mines: Array[bool] = []
var obstacles: Array[bool] = []
var boss_tree_cells: Array[bool] = []
var boss_root_segments: Array[bool] = []
var boss_root_connections: Array[int] = []
var pollution_nodes: Array[bool] = []
var pollution_node_groups: Array[int] = []
var pollution_node_group_cleansed: Array[bool] = []
var pollution_nodes_cleansed: Array[bool] = []
var revealed: Array[bool] = []
var flagged: Array[bool] = []
var ever_flagged: Array[bool] = []
var confirmed: Array[bool] = []
var adjacent_counts: Array[int] = []
var number_neighbor_indices: Array[PackedInt32Array] = []
var tidal_zone_indices: Array[int] = []
var cell_nodes: Array[MineCell] = []

var reef_edges: Dictionary = {}
var reef_dividers: Array[int] = []
var reef_segments: Array[Dictionary] = []
var current_paths: Array = []
var current_flow_interval := 0
var current_reveals_until_flow := 0
var _current_flow_started := false
var _hovered_current_path := -1
var _current_drift_active := false
var _current_drift_progress := 0.0
var _current_drift_generation := 0
var _current_drift_tween: Tween
var mobile_current_enabled := false
var mobile_current_shape: Array[Vector2i] = []
var mobile_current_start_position := Vector2i.ZERO
var mobile_current_position := Vector2i.ZERO
var mobile_current_end_column := 0
var mobile_current_core_count := 0
var mobile_current_step_seconds := 0.0
var mobile_current_route_cells: Array[bool] = []
var mobile_current_covered_cells: Array[bool] = []
var mobile_current_mines: Array[bool] = []
var mobile_current_revealed: Array[bool] = []
var mobile_current_flagged: Array[bool] = []
var mobile_current_ever_flagged: Array[bool] = []
var mobile_current_confirmed: Array[bool] = []
var mobile_current_adjacent_counts: Array[int] = []
var mobile_current_group_ids: Array[int] = []
var mobile_current_group_count := 0
var mobile_current_group_start_positions: Array[Vector2i] = []
var mobile_current_group_positions: Array[Vector2i] = []
var mobile_current_group_resolved: Array[bool] = []
var mobile_current_resolved := false
var _mobile_current_cells: Array[MineCell] = []
var _mobile_current_water: Polygon2D
var _mobile_current_boundary: TextureRect
var _mobile_current_boundary_label: Label
var _mobile_current_started := false
var _mobile_current_shifting := false
var _mobile_current_time_remaining := 0.0
var _mobile_current_warning_progress := 0.0
var _mobile_current_last_second := -1
var _mobile_current_next_group := 0
var _mobile_current_shift_group := -1
var _mobile_current_previous_start_positions: Array[Vector2i] = []
var _mobile_current_shift_tween: Tween
var drifting_mine_enabled := false
var drifting_mine_start_position := Vector2i.ZERO
var drifting_mine_position := Vector2i.ZERO
var drifting_mine_end_column := 0
var drifting_mine_step_seconds := 0.0
var drifting_mine_route_cells: Array[bool] = []
var drifting_mine_group_index := -1
var drifting_mine_resolved := false
var drifting_mine_total_locks := 0
var drifting_mine_locks_remaining := 0
var drifting_mine_disarm_ready := false
var _drifting_mine_last_disarm_column := -1
var _drifting_mine_started := false
var _drifting_mine_shifting := false
var _drifting_mine_time_remaining := 0.0
var _drifting_mine_warning_progress := 0.0
var _drifting_mine_last_second := -1
var _drifting_mine_boundary: TextureRect
var _drifting_mine_boundary_label: Label
var _random := RandomNumberGenerator.new()
var _loaded_level_data: Dictionary = {}
var _handmade_surface: Control
var _boss_tree_overlay: TextureRect
var _ocean_reef_texture: Texture2D
var _ocean_mine_stop_texture: Texture2D
var _reef_line_nodes: Array[Line2D] = []
var _current_line_nodes: Array[Dictionary] = []
var _current_arrow_nodes: Array[Polygon2D] = []
var _ocean_shared_edges: Array[PackedVector2Array] = []


func _ready() -> void:
	_random.randomize()
	_ocean_reef_texture = load(OCEAN_REEF_STRIP_FULL_PATH) as Texture2D
	_ocean_mine_stop_texture = load(OCEAN_MINE_STOP_LINE_PATH) as Texture2D
	resized.connect(_layout_cells)
	set_process(false)


func _process(delta: float) -> void:
	if _pollution_animation_active:
		advance_pollution_animation(delta)
	_advance_pollution_reset_timer(delta)
	_advance_mobile_current_timer(delta)
	_advance_drifting_mine_timer(delta)
	_refresh_board_processing()


func advance_pollution_animation(delta: float) -> void:
	if not _pollution_animation_active:
		return
	_pollution_elapsed += maxf(0.0, delta)
	var origin_row := int(_pollution_origin_index / column_count)
	var origin_column := _pollution_origin_index % column_count
	var all_complete := true
	for cell_index in cell_nodes.size():
		var row := int(cell_index / column_count)
		var column := cell_index % column_count
		var distance: int = absi(row - origin_row) + absi(column - origin_column)
		var local_progress := clampf(
			(_pollution_elapsed - float(distance) * POLLUTION_STEP_DELAY)
			/ POLLUTION_CELL_DURATION,
			0.0,
			1.0
		)
		cell_nodes[cell_index].set_pollution_progress(local_progress)
		if local_progress < 1.0:
			all_complete = false
	var max_distance := maxi(row_count - 1, 0) + maxi(column_count - 1, 0)
	var total_duration := float(max_distance) * POLLUTION_STEP_DELAY + POLLUTION_CELL_DURATION
	pollution_tint_progress = clampf(_pollution_elapsed / total_duration, 0.0, 1.0)
	if all_complete:
		_pollution_animation_active = false


func _start_pollution_animation(origin_index: int) -> void:
	pollution_tint_progress = 0.0
	_pollution_elapsed = 0.0
	_pollution_origin_index = origin_index
	_pollution_animation_active = true
	for cell in cell_nodes:
		cell.set_pollution_progress(0.0)
	set_process(true)


func _reset_pollution_animation() -> void:
	pollution_tint_progress = 0.0
	_pollution_elapsed = 0.0
	_pollution_origin_index = -1
	_pollution_animation_active = false
	modulate = Color.WHITE
	for cell in cell_nodes:
		cell.set_pollution_progress(0.0)
	_refresh_board_processing()


func _refresh_board_processing() -> void:
	var pollution_timer_active := (
		_pollution_reset_timer_active
		and game_state == GameState.PLAYING
		and interaction_enabled
	)
	var mobile_timer_active := (
		mobile_current_enabled
		and _mobile_current_started
		and not mobile_current_resolved
		and not _mobile_current_shifting
		and game_state == GameState.PLAYING
		and interaction_enabled
	)
	var drifting_timer_active := (
		drifting_mine_enabled
		and _drifting_mine_started
		and not drifting_mine_resolved
		and not _drifting_mine_shifting
		and game_state == GameState.PLAYING
		and interaction_enabled
	)
	set_process(
		_pollution_animation_active
		or pollution_timer_active
		or mobile_timer_active
		or drifting_timer_active
	)


func _input(event: InputEvent) -> void:
	if operation_mode != OperationMode.KEYBOARD:
		return
	if not is_visible_in_tree() or not interaction_enabled:
		return
	if not event is InputEventKey:
		return
	var key_event := event as InputEventKey
	if not key_event.pressed:
		return
	if key_event.ctrl_pressed or key_event.alt_pressed or key_event.meta_pressed:
		return

	var movement := Vector2i.ZERO
	match key_event.keycode:
		KEY_UP:
			movement = Vector2i(0, -1)
		KEY_DOWN:
			movement = Vector2i(0, 1)
		KEY_LEFT:
			movement = Vector2i(-1, 0)
		KEY_RIGHT:
			movement = Vector2i(1, 0)
	if movement == Vector2i.ZERO:
		var movement_key := key_event.physical_keycode
		if movement_key == 0:
			movement_key = key_event.keycode
		match movement_key:
			KEY_W:
				movement = Vector2i(0, -1)
			KEY_S:
				movement = Vector2i(0, 1)
			KEY_A:
				movement = Vector2i(-1, 0)
			KEY_D:
				movement = Vector2i(1, 0)
	if movement != Vector2i.ZERO:
		_move_keyboard_cursor(movement)
		get_viewport().set_input_as_handled()
		return

	if key_event.echo:
		return
	var action_key := key_event.physical_keycode
	if action_key == 0:
		action_key = key_event.keycode
	if action_key == KEY_J:
		if scan_target_mode:
			scan_target_requested.emit(keyboard_cell_index)
		else:
			_keyboard_primary_action()
		get_viewport().set_input_as_handled()
	elif action_key == KEY_K:
		if scan_target_mode:
			scan_cancel_requested.emit()
		else:
			_keyboard_flag_action()
		get_viewport().set_input_as_handled()


func load_level(level: Dictionary) -> void:
	_loaded_level_data = level.duplicate(true)
	level_number = level.number
	level_name = level.name
	var board_size: Vector2i = level.size
	column_count = board_size.x
	row_count = board_size.y
	cell_count = row_count * column_count
	core_count = level.core_count
	topology = StringName(level.get("topology", &"square"))
	boss_level = bool(level.get("boss", false))
	boss_root_mine_cap = int(level.get("boss_root_mine_cap", -1))
	pollution_reset_seconds = maxf(
		0.0,
		float(level.get("pollution_reset_seconds", 0.0))
	)
	_extra_obstacle_count = int(level.get("extra_obstacle_count", 0))
	_configure_ocean_mechanics(level)
	_configure_pollution_nodes(level)
	_configure_drifting_mine(level.get("drifting_mine", {}))
	_configure_obstacles(level)
	safe_cell_count = (
		cell_count
		- core_count
		- obstacle_count
		- pollution_node_cell_count
		+ (mobile_current_shape.size() if mobile_current_enabled else 0)
	)
	first_move_guide_enabled = level.get("first_move_guide", false)

	_clear_cells()
	_create_cells()
	new_game(false)


func _configure_ocean_mechanics(level: Dictionary) -> void:
	reef_edges.clear()
	reef_dividers.clear()
	reef_segments.clear()
	current_paths.clear()
	current_flow_interval = 0
	current_reveals_until_flow = 0
	_current_flow_started = false
	_hovered_current_path = -1
	reef_edge_count = 0
	active_tidal_zone_index = 0
	tidal_zone_count = 0
	tidal_safe_patch_size = int(level.get("tidal_safe_patch_size", TIDAL_SAFE_PATCH_SIZE))
	_reset_array(tidal_zone_indices, 0)
	var reef_layout := _randomized_reef_segments(level.get("reef_segments", []))
	_configure_reef_segments(reef_layout)
	_append_reef_edges(level.get("reef_edges", []))
	reef_edge_count = reef_edges.size()
	_configure_tidal_zones(level.get("tidal_zones", []))
	_configure_mobile_current(level.get("mobile_current", {}))
	var current_layout := _randomized_current_paths(level.get("current_paths", []))
	_configure_current_paths(current_layout)
	if not current_paths.is_empty():
		current_flow_interval = 5 if level_number == 11 else (4 if level_number == 12 else 3)
		current_reveals_until_flow = current_flow_interval
	_rebuild_number_neighbor_graph()


func _configure_mobile_current(value: Variant) -> void:
	mobile_current_enabled = false
	mobile_current_shape.clear()
	mobile_current_start_position = Vector2i.ZERO
	mobile_current_position = Vector2i.ZERO
	mobile_current_end_column = 0
	mobile_current_core_count = 0
	mobile_current_step_seconds = 0.0
	mobile_current_resolved = false
	_mobile_current_started = false
	_mobile_current_shifting = false
	_mobile_current_time_remaining = 0.0
	_mobile_current_warning_progress = 0.0
	_mobile_current_last_second = -1
	_reset_array(mobile_current_route_cells, false)
	_reset_array(mobile_current_covered_cells, false)
	mobile_current_mines.clear()
	mobile_current_revealed.clear()
	mobile_current_flagged.clear()
	mobile_current_ever_flagged.clear()
	mobile_current_confirmed.clear()
	mobile_current_adjacent_counts.clear()
	mobile_current_group_ids.clear()
	mobile_current_group_count = 0
	mobile_current_group_start_positions.clear()
	mobile_current_group_positions.clear()
	mobile_current_group_resolved.clear()
	_mobile_current_next_group = 0
	_mobile_current_shift_group = -1
	if topology != HEX_TOPOLOGY or not value is Dictionary:
		return
	var config: Dictionary = value
	var shape_value: Variant = config.get("shape", [])
	if not shape_value is Array:
		return
	for offset_value in shape_value:
		if offset_value is Vector2i and not mobile_current_shape.has(offset_value):
			mobile_current_shape.append(offset_value)
	if mobile_current_shape.is_empty():
		return
	var group_ids_value: Variant = config.get("group_ids", [])
	for local_index in mobile_current_shape.size():
		var group_id := 0
		if group_ids_value is Array and local_index < group_ids_value.size():
			group_id = maxi(0, int(group_ids_value[local_index]))
		mobile_current_group_ids.append(group_id)
		mobile_current_group_count = maxi(mobile_current_group_count, group_id + 1)
	var maximum_offset_x := 0
	var maximum_offset_y := 0
	for offset in mobile_current_shape:
		maximum_offset_x = maxi(maximum_offset_x, offset.x)
		maximum_offset_y = maxi(maximum_offset_y, offset.y)
	mobile_current_start_position = config.get("start_position", Vector2i.ZERO)
	mobile_current_start_position.x = clampi(
		mobile_current_start_position.x,
		0,
		maxi(0, column_count - maximum_offset_x - 1)
	)
	mobile_current_start_position.y = clampi(
		mobile_current_start_position.y,
		0,
		maxi(0, row_count - maximum_offset_y - 1)
	)
	mobile_current_position = mobile_current_start_position
	mobile_current_end_column = clampi(
		int(config.get("end_column", column_count - 1)),
		mobile_current_start_position.x + maximum_offset_x,
		column_count - 1
	)
	mobile_current_core_count = maxi(1, int(config.get("core_count", 2)))
	mobile_current_step_seconds = maxf(4.0, float(config.get("step_seconds", 12.0)))
	mobile_current_enabled = mobile_current_core_count < mobile_current_shape.size()
	if not mobile_current_enabled:
		return
	mobile_current_group_start_positions.resize(mobile_current_group_count)
	mobile_current_group_start_positions.fill(mobile_current_start_position)
	mobile_current_group_positions.resize(mobile_current_group_count)
	mobile_current_group_positions.fill(mobile_current_start_position)
	mobile_current_group_resolved.resize(mobile_current_group_count)
	mobile_current_group_resolved.fill(false)
	mobile_current_mines.resize(mobile_current_shape.size())
	mobile_current_mines.fill(false)
	mobile_current_revealed.resize(mobile_current_shape.size())
	mobile_current_revealed.fill(false)
	mobile_current_flagged.resize(mobile_current_shape.size())
	mobile_current_flagged.fill(false)
	mobile_current_ever_flagged.resize(mobile_current_shape.size())
	mobile_current_ever_flagged.fill(false)
	mobile_current_confirmed.resize(mobile_current_shape.size())
	mobile_current_confirmed.fill(false)
	mobile_current_adjacent_counts.resize(mobile_current_shape.size())
	mobile_current_adjacent_counts.fill(0)
	_rebuild_mobile_current_masks()


func _randomize_mobile_current_group_starts() -> void:
	if not mobile_current_enabled or mobile_current_group_count <= 0:
		return
	var minimum_anchor_x := mobile_current_start_position.x - 1
	var maximum_anchor_x := mobile_current_start_position.x + 1
	for group_id in mobile_current_group_count:
		var minimum_offset_x := column_count
		var maximum_offset_x := -1
		for local_index in mobile_current_shape.size():
			if _mobile_current_group_for_local(local_index) != group_id:
				continue
			minimum_offset_x = mini(minimum_offset_x, mobile_current_shape[local_index].x)
			maximum_offset_x = maxi(maximum_offset_x, mobile_current_shape[local_index].x)
		minimum_anchor_x = maxi(minimum_anchor_x, -minimum_offset_x)
		maximum_anchor_x = mini(maximum_anchor_x, mobile_current_end_column - maximum_offset_x)
	var column_anchors: Array[int] = []
	for anchor_x in range(minimum_anchor_x, maximum_anchor_x + 1):
		column_anchors.append(anchor_x)
	for index in range(column_anchors.size() - 1, 0, -1):
		var swap_index := _random.randi_range(0, index)
		var temporary := column_anchors[index]
		column_anchors[index] = column_anchors[swap_index]
		column_anchors[swap_index] = temporary

	var previous_group_max_row := -2
	for group_id in mobile_current_group_count:
		var minimum_offset_y := row_count
		var maximum_offset_y := -1
		for local_index in mobile_current_shape.size():
			if _mobile_current_group_for_local(local_index) != group_id:
				continue
			minimum_offset_y = mini(minimum_offset_y, mobile_current_shape[local_index].y)
			maximum_offset_y = maxi(maximum_offset_y, mobile_current_shape[local_index].y)
		var group_height := maximum_offset_y - minimum_offset_y + 1
		var band_start := int(group_id * row_count / mobile_current_group_count)
		var band_end := int((group_id + 1) * row_count / mobile_current_group_count) - 1
		var earliest_minimum_row := maxi(band_start, previous_group_max_row + 2)
		var latest_minimum_row := band_end - group_height + 1
		if earliest_minimum_row > latest_minimum_row:
			earliest_minimum_row = latest_minimum_row
		var group_minimum_row := _random.randi_range(
			earliest_minimum_row,
			latest_minimum_row
		)
		var anchor_x := (
			column_anchors[group_id]
			if group_id < column_anchors.size()
			else _random.randi_range(minimum_anchor_x, maximum_anchor_x)
		)
		var group_start := Vector2i(
			anchor_x,
			group_minimum_row - minimum_offset_y
		)
		mobile_current_group_start_positions[group_id] = group_start
		mobile_current_group_positions[group_id] = group_start
		previous_group_max_row = group_minimum_row + group_height - 1

	if mobile_current_group_count > 1 \
			and mobile_current_group_start_positions == _mobile_current_previous_start_positions:
		var first_start := mobile_current_group_start_positions[0]
		var second_start := mobile_current_group_start_positions[1]
		var first_x := first_start.x
		first_start.x = second_start.x
		second_start.x = first_x
		mobile_current_group_start_positions[0] = first_start
		mobile_current_group_start_positions[1] = second_start
		mobile_current_group_positions[0] = first_start
		mobile_current_group_positions[1] = second_start
	_mobile_current_previous_start_positions = mobile_current_group_start_positions.duplicate()


func _rebuild_mobile_current_masks() -> void:
	_reset_array(mobile_current_route_cells, false)
	_reset_array(mobile_current_covered_cells, false)
	if not mobile_current_enabled:
		return
	for group_id in mobile_current_group_count:
		if group_id >= mobile_current_group_start_positions.size():
			continue
		var maximum_offset_x := 0
		for local_index in mobile_current_shape.size():
			if _mobile_current_group_for_local(local_index) == group_id:
				maximum_offset_x = maxi(
					maximum_offset_x,
					mobile_current_shape[local_index].x
				)
		var group_start := mobile_current_group_start_positions[group_id]
		var final_anchor_x := mobile_current_end_column - maximum_offset_x
		for anchor_x in range(group_start.x, final_anchor_x + 1):
			for local_index in mobile_current_shape.size():
				if _mobile_current_group_for_local(local_index) != group_id:
					continue
				var route_coordinate := Vector2i(
					anchor_x + mobile_current_shape[local_index].x,
					group_start.y + mobile_current_shape[local_index].y
				)
				if route_coordinate.x >= 0 and route_coordinate.x < column_count \
						and route_coordinate.y >= 0 and route_coordinate.y < row_count:
					var route_index := route_coordinate.y * column_count + route_coordinate.x
					mobile_current_route_cells[route_index] = true
	for local_index in mobile_current_shape.size():
		var board_index := _mobile_current_board_index(local_index)
		if _is_valid_index(board_index) \
				and not mobile_current_group_resolved[_mobile_current_group_for_local(local_index)]:
			mobile_current_covered_cells[board_index] = true


func _mobile_current_group_for_local(local_index: int) -> int:
	if local_index < 0 or local_index >= mobile_current_group_ids.size():
		return -1
	return mobile_current_group_ids[local_index]


func _mobile_current_board_index(local_index: int) -> int:
	if not mobile_current_enabled or local_index < 0 \
			or local_index >= mobile_current_shape.size():
		return -1
	var group_id := _mobile_current_group_for_local(local_index)
	if group_id < 0 or group_id >= mobile_current_group_positions.size():
		return -1
	var coordinate := mobile_current_group_positions[group_id] + mobile_current_shape[local_index]
	if coordinate.x < 0 or coordinate.x >= column_count \
			or coordinate.y < 0 or coordinate.y >= row_count:
		return -1
	return coordinate.y * column_count + coordinate.x


func _mobile_current_local_at_board(cell_index: int) -> int:
	if not mobile_current_enabled or not _is_valid_index(cell_index):
		return -1
	for local_index in mobile_current_shape.size():
		if _mobile_current_board_index(local_index) == cell_index:
			return local_index
	return -1


func _is_mobile_current_cell(cell_index: int) -> bool:
	return (
		mobile_current_enabled
		and not mobile_current_resolved
		and _is_valid_index(cell_index)
		and mobile_current_covered_cells[cell_index]
	)


func _configure_drifting_mine(value: Variant) -> void:
	drifting_mine_enabled = false
	drifting_mine_start_position = Vector2i.ZERO
	drifting_mine_position = Vector2i.ZERO
	drifting_mine_end_column = 0
	drifting_mine_step_seconds = 0.0
	drifting_mine_group_index = -1
	drifting_mine_resolved = false
	drifting_mine_total_locks = 0
	drifting_mine_locks_remaining = 0
	drifting_mine_disarm_ready = false
	_drifting_mine_last_disarm_column = -1
	_drifting_mine_started = false
	_drifting_mine_shifting = false
	_drifting_mine_time_remaining = 0.0
	_drifting_mine_warning_progress = 0.0
	_drifting_mine_last_second = -1
	_reset_array(drifting_mine_route_cells, false)
	if topology != HEX_TOPOLOGY or not value is Dictionary:
		return
	var config: Dictionary = value
	if config.is_empty():
		return
	drifting_mine_start_position = config.get("start_position", Vector2i(1, int(row_count / 2)))
	drifting_mine_start_position.x = clampi(
		drifting_mine_start_position.x,
		0,
		maxi(0, column_count - 1)
	)
	drifting_mine_start_position.y = clampi(
		drifting_mine_start_position.y,
		0,
		maxi(0, row_count - 1)
	)
	drifting_mine_position = drifting_mine_start_position
	drifting_mine_end_column = clampi(
		int(config.get("end_column", column_count - 1)),
		drifting_mine_start_position.x,
		column_count - 1
	)
	drifting_mine_step_seconds = maxf(4.0, float(config.get("step_seconds", 20.0)))
	drifting_mine_enabled = drifting_mine_end_column > drifting_mine_start_position.x
	if not drifting_mine_enabled:
		return
	for column in range(drifting_mine_start_position.x, drifting_mine_end_column + 1):
		var route_index := drifting_mine_start_position.y * column_count + column
		drifting_mine_route_cells[route_index] = true
	drifting_mine_group_index = pollution_node_count
	pollution_node_count += 1
	pollution_node_cell_count += 1
	_set_drifting_mine_node(drifting_mine_position)


func _set_drifting_mine_node(position: Vector2i) -> void:
	if not drifting_mine_enabled:
		return
	var cell_index := position.y * column_count + position.x
	if not _is_valid_index(cell_index):
		return
	pollution_nodes[cell_index] = true
	pollution_node_groups[cell_index] = drifting_mine_group_index
	pollution_nodes_cleansed[cell_index] = drifting_mine_resolved


func _clear_drifting_mine_node(position: Vector2i) -> void:
	if not drifting_mine_enabled:
		return
	var cell_index := position.y * column_count + position.x
	if not _is_valid_index(cell_index):
		return
	if pollution_node_groups[cell_index] != drifting_mine_group_index:
		return
	pollution_nodes[cell_index] = false
	pollution_node_groups[cell_index] = -1
	pollution_nodes_cleansed[cell_index] = false


func _drifting_mine_cell_index() -> int:
	if not drifting_mine_enabled:
		return -1
	return drifting_mine_position.y * column_count + drifting_mine_position.x


func _drifting_mine_field_distance(cell_index: int, center_index: int = -1) -> int:
	if not drifting_mine_enabled or drifting_mine_resolved \
			or not _is_valid_index(cell_index):
		return -1
	var actual_center := center_index
	if not _is_valid_index(actual_center):
		actual_center = _drifting_mine_cell_index()
	if not _is_valid_index(actual_center):
		return -1
	if cell_index == actual_center:
		return 0
	var first_ring := _get_neighbors(actual_center)
	if first_ring.has(cell_index):
		return 1
	for first_neighbor in first_ring:
		if _get_neighbors(first_neighbor).has(cell_index):
			return 2
	return -1


func _reset_drifting_mine_round() -> void:
	if not drifting_mine_enabled:
		return
	_clear_drifting_mine_node(drifting_mine_position)
	drifting_mine_position = drifting_mine_start_position
	drifting_mine_resolved = false
	drifting_mine_locks_remaining = drifting_mine_total_locks
	drifting_mine_disarm_ready = false
	_drifting_mine_last_disarm_column = -1
	_drifting_mine_started = false
	_drifting_mine_shifting = false
	_drifting_mine_time_remaining = drifting_mine_step_seconds
	_drifting_mine_warning_progress = 0.0
	_drifting_mine_last_second = -1
	if drifting_mine_group_index >= 0 \
			and drifting_mine_group_index < pollution_node_group_cleansed.size():
		pollution_node_group_cleansed[drifting_mine_group_index] = false
	_set_drifting_mine_node(drifting_mine_position)
	_refresh_board_processing()


func _randomized_reef_segments(value: Variant) -> Array:
	if topology != HEX_TOPOLOGY or not value is Array:
		return []
	var randomized_segments: Array = []
	for segment_value in value:
		if not segment_value is Dictionary:
			continue
		var segment: Dictionary = segment_value
		var base_start := int(segment.get("start_row", 1))
		var base_end := int(segment.get("end_row", base_start + 2))
		var maximum_length := maxi(2, row_count - 2)
		var segment_length := clampi(
			base_end - base_start + 1 + _random.randi_range(-1, 1),
			2,
			maximum_length
		)
		var maximum_start := maxi(1, row_count - segment_length - 1)
		var start_row := clampi(
			base_start + _random.randi_range(-1, 1),
			1,
			maximum_start
		)
		var minimum_divider := 1 if column_count >= 5 else 0
		var maximum_divider := maxi(minimum_divider, column_count - 3)
		var divider_column := clampi(
			int(segment.get("divider", minimum_divider)) + _random.randi_range(-1, 1),
			minimum_divider,
			maximum_divider
		)
		randomized_segments.append({
			"divider": divider_column,
			"start_row": start_row,
			"end_row": start_row + segment_length - 1,
		})
	return randomized_segments


func _randomized_current_paths(value: Variant) -> Array:
	if topology != HEX_TOPOLOGY or not value is Array:
		return []
	var source_paths: Array = value
	var randomized_paths: Array = []
	var occupied_cells: Dictionary = {}
	var blocked_path_index := -1
	if not reef_segments.is_empty() and not source_paths.is_empty() and _random.randf() < 0.72:
		blocked_path_index = _random.randi_range(0, source_paths.size() - 1)
	for path_index in source_paths.size():
		var source_sequence := _extract_coordinate_sequence(source_paths[path_index])
		if source_sequence.is_empty():
			continue
		var generated_path: Array = []
		for _attempt in 6:
			generated_path = _build_random_current_path(
				source_sequence,
				path_index,
				path_index == blocked_path_index,
				occupied_cells
			)
			if _coordinate_sequence_has_turn(generated_path):
				break
		if not _coordinate_sequence_has_turn(generated_path):
			continue
		randomized_paths.append(generated_path)
		for coordinate_value in generated_path:
			var cell_index := _coordinate_to_index(coordinate_value)
			if cell_index >= 0:
				occupied_cells[cell_index] = true
	return randomized_paths


func _build_random_current_path(
	source_sequence: Array,
	_path_index: int,
	allow_reef_collision: bool,
	occupied_cells: Dictionary
) -> Array:
	var source_start_index := _coordinate_to_index(source_sequence[0])
	var tidal_zone_index := (
		tidal_zone_indices[source_start_index]
		if source_start_index >= 0 and tidal_zone_count > 0
		else 0
	)
	var minimum_row := 0
	var maximum_row := row_count - 1
	if tidal_zone_count > 0:
		minimum_row = row_count - 1
		maximum_row = 0
		for cell_index in cell_count:
			if tidal_zone_indices[cell_index] != tidal_zone_index:
				continue
			var row := int(cell_index / column_count)
			minimum_row = mini(minimum_row, row)
			maximum_row = maxi(maximum_row, row)

	var reachable_reefs: Array[Dictionary] = []
	for segment_value in reef_segments:
		var segment: Dictionary = segment_value
		if (
			int(segment["end_row"]) >= minimum_row
			and int(segment["start_row"]) <= maximum_row
		):
			reachable_reefs.append(segment)
	var collide_with_reef := (
		allow_reef_collision
		and not reachable_reefs.is_empty()
	)
	var direction := 1 if _random.randi_range(0, 1) == 0 else -1
	var start_column := 0 if direction > 0 else column_count - 1
	var target_column := column_count - 1 if direction > 0 else 0
	var target_row := _random.randi_range(minimum_row, maximum_row)

	if collide_with_reef:
		var reef: Dictionary = reachable_reefs[
			_random.randi_range(0, reachable_reefs.size() - 1)
		]
		var divider_column := int(reef["divider"])
		var left_capacity := divider_column + 1
		var right_capacity := column_count - divider_column - 1
		if left_capacity < 3 and right_capacity >= 3:
			direction = -1
		elif right_capacity < 3 and left_capacity >= 3:
			direction = 1
		var available_prefix := left_capacity if direction > 0 else right_capacity
		var prefix_length := _random.randi_range(3, mini(6, available_prefix))
		start_column = (
			divider_column - prefix_length + 1
			if direction > 0
			else divider_column + prefix_length
		)
		target_column = divider_column + 1 if direction > 0 else divider_column
		var reef_minimum_row := maxi(minimum_row, int(reef["start_row"]))
		var reef_maximum_row := mini(maximum_row, int(reef["end_row"]))
		target_row = _random.randi_range(reef_minimum_row, reef_maximum_row)

	var start_row := clampi(
		target_row + _random.randi_range(-1, 1),
		minimum_row,
		maximum_row
	)
	var current_index := start_row * column_count + start_column
	var path: Array = [Vector2i(start_column, start_row)]
	var target_path_length := _random.randi_range(
		4,
		5 if level_number == 11 else 7
	)
	if boss_level:
		target_path_length = _random.randi_range(4, 6)
	var visited_cells: Dictionary = {current_index: true}
	var first_side := -1
	var maximum_steps := column_count * 3
	for step_index in maximum_steps:
		var candidate_records: Array = []
		var best_score := INF
		for record in _get_raw_hex_neighbor_records(current_index):
			var candidate_index := int(record["index"])
			if visited_cells.has(candidate_index) or occupied_cells.has(candidate_index):
				continue
			if tidal_zone_count > 0 and tidal_zone_indices[candidate_index] != tidal_zone_index:
				continue
			var current_column := current_index % column_count
			var current_row := int(current_index / column_count)
			var candidate_column := candidate_index % column_count
			var candidate_row := int(candidate_index / column_count)
			if (candidate_column - current_column) * direction < 0:
				continue
			if step_index == 0 and candidate_row == current_row:
				continue
			if step_index == 1 and int(record["side"]) == first_side:
				continue
			var crosses_reef := _has_reef_edge(current_index, candidate_index)
			if crosses_reef and not collide_with_reef:
				continue
			if crosses_reef and path.size() < 3:
				continue
			var score := (
				absf(float(target_column - candidate_column)) * 3.0
				+ absf(float(target_row - candidate_row)) * 1.7
				+ _random.randf_range(0.0, 1.8)
			)
			if score < best_score - 0.35:
				best_score = score
				candidate_records = [record]
			elif absf(score - best_score) <= 0.35:
				candidate_records.append(record)
		if candidate_records.is_empty():
			break
		var selected_record: Dictionary = candidate_records[
			_random.randi_range(0, candidate_records.size() - 1)
		]
		if step_index == 0:
			first_side = int(selected_record["side"])
		var next_index := int(selected_record["index"])
		path.append(Vector2i(next_index % column_count, int(next_index / column_count)))
		visited_cells[next_index] = true
		if _has_reef_edge(current_index, next_index):
			break
		current_index = next_index
		if path.size() >= target_path_length:
			break
		if current_index % column_count == target_column:
			break
	return path


func _coordinate_sequence_has_turn(sequence: Array) -> bool:
	var connected_run: Array[int] = []
	for coordinate_value in sequence:
		var cell_index := _coordinate_to_index(coordinate_value)
		if cell_index < 0:
			break
		if connected_run.is_empty():
			connected_run.append(cell_index)
			continue
		var previous_index: int = connected_run.back()
		if (
			_get_hex_side_between(previous_index, cell_index) < 0
			or _has_reef_edge(previous_index, cell_index)
		):
			break
		connected_run.append(cell_index)
	return _current_run_has_turn(connected_run)


func _coordinate_to_index(value: Variant) -> int:
	var coordinate := Vector2i(-1, -1)
	match typeof(value):
		TYPE_VECTOR2I:
			coordinate = value
		TYPE_VECTOR2:
			var vector_value: Vector2 = value
			coordinate = Vector2i(roundi(vector_value.x), roundi(vector_value.y))
		TYPE_ARRAY:
			var array_value: Array = value
			if array_value.size() >= 2 and (
				typeof(array_value[0]) in [TYPE_INT, TYPE_FLOAT]
				and typeof(array_value[1]) in [TYPE_INT, TYPE_FLOAT]
			):
				coordinate = Vector2i(int(array_value[0]), int(array_value[1]))
		TYPE_DICTIONARY:
			var dictionary_value: Dictionary = value
			for nested_key in ["position", "coordinate", "coord", "cell"]:
				if dictionary_value.has(nested_key):
					return _coordinate_to_index(dictionary_value[nested_key])
			if dictionary_value.has("x") and dictionary_value.has("y"):
				coordinate = Vector2i(
					int(dictionary_value["x"]),
					int(dictionary_value["y"])
				)
			elif dictionary_value.has("column") and dictionary_value.has("row"):
				coordinate = Vector2i(
					int(dictionary_value["column"]),
					int(dictionary_value["row"])
				)
			elif dictionary_value.has("col") and dictionary_value.has("row"):
				coordinate = Vector2i(
					int(dictionary_value["col"]),
					int(dictionary_value["row"])
				)
	if (
		coordinate.x < 0
		or coordinate.x >= column_count
		or coordinate.y < 0
		or coordinate.y >= row_count
	):
		return -1
	return coordinate.y * column_count + coordinate.x


func _configure_reef_segments(value: Variant) -> void:
	if not value is Array:
		return
	for segment_value in value:
		if not segment_value is Dictionary:
			continue
		var segment: Dictionary = segment_value
		var divider_column := int(segment.get("divider", -1))
		var start_row := clampi(int(segment.get("start_row", 0)), 0, row_count - 1)
		var end_row := clampi(
			int(segment.get("end_row", row_count - 1)),
			0,
			row_count - 1
		)
		if divider_column < 0 or divider_column >= column_count - 1:
			continue
		if start_row > end_row:
			var swap_row := start_row
			start_row = end_row
			end_row = swap_row
		reef_segments.append({
			"divider": divider_column,
			"start_row": start_row,
			"end_row": end_row,
		})
		if not reef_dividers.has(divider_column):
			reef_dividers.append(divider_column)
	reef_dividers.sort()
	for cell_index in cell_count:
		for record in _get_raw_hex_neighbor_records(cell_index):
			var neighbor_index := int(record["index"])
			if neighbor_index <= cell_index:
				continue
			for segment in reef_segments:
				if _edge_crosses_reef_segment(cell_index, neighbor_index, segment):
					reef_edges[_cell_pair_key(cell_index, neighbor_index)] = true
					break


func _edge_crosses_reef_segment(
	first_index: int,
	second_index: int,
	segment: Dictionary
) -> bool:
	var first_column := first_index % column_count
	var second_column := second_index % column_count
	var divider_column := int(segment["divider"])
	var crosses_divider := (
		(first_column <= divider_column and second_column > divider_column)
		or (second_column <= divider_column and first_column > divider_column)
	)
	if not crosses_divider:
		return false
	var first_row := int(first_index / column_count)
	var second_row := int(second_index / column_count)
	var edge_row := (float(first_row) + float(second_row)) * 0.5
	return (
		edge_row >= float(segment["start_row"])
		and edge_row <= float(segment["end_row"])
	)


func _edge_belongs_to_reef_segment(first_index: int, second_index: int) -> bool:
	for segment in reef_segments:
		if _edge_crosses_reef_segment(first_index, second_index, segment):
			return true
	return false


func _reef_segment_endpoint_pair(segment: Dictionary, at_start: bool) -> Array[int]:
	var divider_column := int(segment["divider"])
	var inside_row := int(segment["start_row"] if at_start else segment["end_row"])
	var outside_row := inside_row + (-1 if at_start else 1)
	if outside_row < 0 or outside_row >= row_count:
		return []
	var endpoint_columns: Array[int] = [divider_column, divider_column + 1]
	for outside_column in endpoint_columns:
		var outside_index := outside_row * column_count + outside_column
		for record in _get_raw_hex_neighbor_records(outside_index):
			var inside_index := int(record["index"])
			if int(inside_index / column_count) != inside_row:
				continue
			var inside_column := inside_index % column_count
			var crosses_divider := (
				(outside_column <= divider_column and inside_column > divider_column)
				or (inside_column <= divider_column and outside_column > divider_column)
			)
			if crosses_divider and not _has_reef_edge(outside_index, inside_index):
				return [outside_index, inside_index]
	return []


func _reef_expansion_boundary_pairs() -> Array:
	var boundary_pairs: Array = []
	var seen_pairs: Dictionary = {}
	var endpoint_flags: Array[bool] = [true, false]
	for segment in reef_segments:
		for at_start in endpoint_flags:
			var pair: Array[int] = _reef_segment_endpoint_pair(segment, at_start)
			if pair.is_empty():
				continue
			var pair_key := _cell_pair_key(pair[0], pair[1])
			if seen_pairs.has(pair_key):
				continue
			seen_pairs[pair_key] = true
			boundary_pairs.append(pair)
	return boundary_pairs


func _reef_boundary_pair_for_cell(cell_index: int) -> Array[int]:
	for pair_value in _reef_expansion_boundary_pairs():
		var pair: Array = pair_value
		if pair.has(cell_index):
			return [int(pair[0]), int(pair[1])]
	return []


func _is_near_reef_expansion_boundary(cell_index: int) -> bool:
	for pair_value in _reef_expansion_boundary_pairs():
		var pair: Array = pair_value
		for boundary_cell_value in pair:
			var boundary_cell := int(boundary_cell_value)
			if boundary_cell == cell_index:
				return true
			if _get_hex_neighbors(boundary_cell).has(cell_index):
				return true
	return false


func _append_reef_edges(value: Variant) -> void:
	if value is Dictionary:
		var edge: Dictionary = value
		var endpoints: Array = []
		for pair in [
			["from", "to"],
			["start", "end"],
			["a", "b"],
			["cell_a", "cell_b"],
		]:
			if edge.has(pair[0]) and edge.has(pair[1]):
				endpoints = [edge[pair[0]], edge[pair[1]]]
				break
		if endpoints.is_empty():
			for list_key in ["cells", "edge", "coordinates", "points"]:
				if edge.has(list_key) and edge[list_key] is Array:
					var endpoint_values: Array = edge[list_key]
					if endpoint_values.size() == 2:
						endpoints = endpoint_values
					break
		if not endpoints.is_empty():
			_register_reef_edge(endpoints[0], endpoints[1])
			return
		for key in edge:
			var start_index := _coordinate_to_index(key)
			var target_value: Variant = edge[key]
			if start_index >= 0:
				if _coordinate_to_index(target_value) >= 0:
					_register_reef_edge(key, target_value)
				elif target_value is Array:
					for target in target_value:
						_register_reef_edge(key, target)
			else:
				_append_reef_edges(target_value)
		return
	if not value is Array:
		return
	var entries: Array = value
	if entries.size() == 2 \
			and _coordinate_to_index(entries[0]) >= 0 \
			and _coordinate_to_index(entries[1]) >= 0:
		_register_reef_edge(entries[0], entries[1])
		return
	for entry in entries:
		_append_reef_edges(entry)


func _register_reef_edge(start_value: Variant, end_value: Variant) -> void:
	var start_index := _coordinate_to_index(start_value)
	var end_index := _coordinate_to_index(end_value)
	if (
		start_index < 0
		or end_index < 0
		or start_index == end_index
		or _get_hex_side_between(start_index, end_index) < 0
	):
		return
	reef_edges[_cell_pair_key(start_index, end_index)] = true


func _configure_current_paths(value: Variant) -> void:
	if value is Dictionary:
		var paths_dictionary: Dictionary = value
		for container_key in ["paths", "currents"]:
			if paths_dictionary.has(container_key):
				_configure_current_paths(paths_dictionary[container_key])
				return
		var sequence := _extract_coordinate_sequence(paths_dictionary)
		if not sequence.is_empty():
			_append_current_path(sequence)
			return
		for path_value in paths_dictionary.values():
			_configure_current_paths(path_value)
		return
	if not value is Array:
		return
	var path_values: Array = value
	var is_single_path := not path_values.is_empty()
	for path_value in path_values:
		if _coordinate_to_index(path_value) < 0:
			is_single_path = false
			break
	if is_single_path:
		_append_current_path(path_values)
		return
	for path_value in path_values:
		_append_current_path(_extract_coordinate_sequence(path_value))


func _extract_coordinate_sequence(value: Variant) -> Array:
	if value is Array:
		return value
	if not value is Dictionary:
		return []
	var path: Dictionary = value
	for list_key in ["cells", "path", "points", "coordinates"]:
		if path.has(list_key) and path[list_key] is Array:
			return path[list_key]
	for pair in [["from", "to"], ["start", "end"]]:
		if path.has(pair[0]) and path.has(pair[1]):
			return [path[pair[0]], path[pair[1]]]
	return []


func _append_current_path(sequence: Array) -> void:
	var connected_run: Array[int] = []
	for coordinate_value in sequence:
		var cell_index := _coordinate_to_index(coordinate_value)
		if cell_index < 0:
			_commit_current_run(connected_run)
			connected_run = []
			continue
		if connected_run.is_empty():
			connected_run.append(cell_index)
			continue
		var previous_index: int = connected_run.back()
		if cell_index == previous_index:
			continue
		if _get_hex_side_between(previous_index, cell_index) < 0:
			_commit_current_run(connected_run)
			return
		if _has_reef_edge(previous_index, cell_index):
			_commit_current_run(connected_run)
			return
		connected_run.append(cell_index)
	_commit_current_run(connected_run)


func _commit_current_run(connected_run: Array[int]) -> void:
	if connected_run.size() < 3 or not _current_run_has_turn(connected_run):
		return
	current_paths.append(connected_run.duplicate())


func _current_run_has_turn(connected_run: Array[int]) -> bool:
	if connected_run.size() < 3:
		return false
	var first_side := _get_hex_side_between(connected_run[0], connected_run[1])
	for position in range(2, connected_run.size()):
		var side := _get_hex_side_between(
			connected_run[position - 1],
			connected_run[position]
		)
		if side >= 0 and side != first_side:
			return true
	return false


func _configure_tidal_zones(value: Variant) -> void:
	if value is Dictionary:
		var zones_dictionary: Dictionary = value
		if zones_dictionary.has("zones"):
			_configure_tidal_zones(zones_dictionary["zones"])
			return
		if (
			(zones_dictionary.has("origin") and zones_dictionary.has("size"))
			or zones_dictionary.has("cells")
		):
			_assign_tidal_zone_entries([zones_dictionary])
			return
		var coordinate_map := not zones_dictionary.is_empty()
		var highest_zone := -1
		for key in zones_dictionary:
			var cell_index := _coordinate_to_index(key)
			var zone_value: Variant = zones_dictionary[key]
			if cell_index < 0 or typeof(zone_value) not in [TYPE_INT, TYPE_FLOAT]:
				coordinate_map = false
				break
			highest_zone = maxi(highest_zone, int(zone_value))
		if coordinate_map:
			tidal_zone_count = highest_zone + 1
			for key in zones_dictionary:
				var cell_index := _coordinate_to_index(key)
				tidal_zone_indices[cell_index] = maxi(0, int(zones_dictionary[key]))
			return
		var ordered_keys: Array = zones_dictionary.keys()
		ordered_keys.sort()
		var ordered_zones: Array = []
		for key in ordered_keys:
			ordered_zones.append(zones_dictionary[key])
		_assign_tidal_zone_entries(ordered_zones)
		return
	if not value is Array:
		return
	var zones: Array = value
	var is_single_zone := not zones.is_empty()
	for zone_value in zones:
		if _coordinate_to_index(zone_value) < 0:
			is_single_zone = false
			break
	_assign_tidal_zone_entries([zones] if is_single_zone else zones)


func _assign_tidal_zone_entries(zones: Array) -> void:
	tidal_zone_count = zones.size()
	for zone_index in zones.size():
		var zone_cells := _extract_zone_cells(zones[zone_index])
		for coordinate_value in zone_cells:
			var cell_index := _coordinate_to_index(coordinate_value)
			if cell_index >= 0:
				tidal_zone_indices[cell_index] = zone_index


func _extract_zone_cells(value: Variant) -> Array:
	if value is Array:
		return value
	if not value is Dictionary:
		return []
	var zone: Dictionary = value
	for list_key in ["cells", "coordinates", "points", "area"]:
		if zone.has(list_key) and zone[list_key] is Array:
			return zone[list_key]
	if zone.has("origin") and zone.has("size"):
		var origin_index := _coordinate_to_index(zone["origin"])
		var size_value: Variant = zone["size"]
		var zone_size := Vector2i.ZERO
		if typeof(size_value) == TYPE_VECTOR2I:
			zone_size = size_value
		elif typeof(size_value) == TYPE_VECTOR2:
			var vector_size: Vector2 = size_value
			zone_size = Vector2i(roundi(vector_size.x), roundi(vector_size.y))
		elif size_value is Array and size_value.size() >= 2:
			zone_size = Vector2i(int(size_value[0]), int(size_value[1]))
		elif size_value is Dictionary:
			var size_dictionary: Dictionary = size_value
			if size_dictionary.has("x") and size_dictionary.has("y"):
				zone_size = Vector2i(int(size_dictionary["x"]), int(size_dictionary["y"]))
		if origin_index >= 0 and zone_size.x > 0 and zone_size.y > 0:
			var origin := Vector2i(origin_index % column_count, int(origin_index / column_count))
			var cells: Array[Vector2i] = []
			for row in range(origin.y, mini(row_count, origin.y + zone_size.y)):
				for column in range(origin.x, mini(column_count, origin.x + zone_size.x)):
					cells.append(Vector2i(column, row))
			return cells
	return []


func _cell_pair_key(first_index: int, second_index: int) -> String:
	return "%d:%d" % [
		mini(first_index, second_index),
		maxi(first_index, second_index),
	]


func _has_reef_edge(first_index: int, second_index: int) -> bool:
	return reef_edges.has(_cell_pair_key(first_index, second_index))


func _cell_touches_reef(cell_index: int) -> bool:
	for record in _get_raw_hex_neighbor_records(cell_index):
		if _has_reef_edge(cell_index, int(record["index"])):
			return true
	return false


func _configure_obstacles(level: Dictionary) -> void:
	_reset_array(obstacles, false)
	_reset_array(boss_tree_cells, false)
	obstacle_count = 0
	_obstacle_cluster_count = int(level.get("obstacle_cluster_count", 0))
	if boss_level and topology != HEX_TOPOLOGY:
		_configure_boss_obstacles()
		return
	if _obstacle_cluster_count > 0:
		_randomize_obstacle_clusters()
		return
	var obstacle_values: Array = level.get("obstacles", [])
	if level_number == 3:
		var layout_key := "obstacles_four"
		if OS.get_cmdline_user_args().has("--obstacles=3"):
			layout_key = "obstacles_three"
		obstacle_values = level.get(layout_key, [])
	for value in obstacle_values:
		var obstacle_index := int(value)
		if (
			not _is_valid_index(obstacle_index)
			or pollution_nodes[obstacle_index]
			or obstacles[obstacle_index]
		):
			continue
		obstacles[obstacle_index] = true
		obstacle_count += 1


func _configure_boss_obstacles() -> void:
	_reset_array(obstacles, false)
	_reset_array(boss_tree_cells, false)
	var tree_start_row := int((row_count - BOSS_TREE_GRID_SIZE) / 2)
	var tree_start_column := int((column_count - BOSS_TREE_GRID_SIZE) / 2)
	for row_offset in BOSS_TREE_GRID_SIZE:
		for column_offset in BOSS_TREE_GRID_SIZE:
			var tree_index := (
				(tree_start_row + row_offset) * column_count
				+ tree_start_column
				+ column_offset
			)
			boss_tree_cells[tree_index] = true
			obstacles[tree_index] = true
	for cell_index in cell_count:
		if boss_root_segments[cell_index]:
			obstacles[cell_index] = true

	var placed_cluster_count := 0
	for cluster_index in _obstacle_cluster_count:
		if not _try_place_obstacle_cluster():
			break
		placed_cluster_count += 1
	obstacle_count = obstacles.count(true)
	assert(
		placed_cluster_count == _obstacle_cluster_count,
		"The boss board needs two L-shaped obstacle clusters."
	)


func _touches_boss_tree(cell_index: int) -> bool:
	var row := int(cell_index / column_count)
	var column := cell_index % column_count
	for row_offset in range(-1, 2):
		for column_offset in range(-1, 2):
			var nearby_row := row + row_offset
			var nearby_column := column + column_offset
			if (
				nearby_row < 0
				or nearby_row >= row_count
				or nearby_column < 0
				or nearby_column >= column_count
			):
				continue
			if boss_tree_cells[nearby_row * column_count + nearby_column]:
				return true
	return false


func _touches_pollution_node(cell_index: int) -> bool:
	var row := int(cell_index / column_count)
	var column := cell_index % column_count
	for row_offset in range(-1, 2):
		for column_offset in range(-1, 2):
			var nearby_row := row + row_offset
			var nearby_column := column + column_offset
			if (
				nearby_row < 0
				or nearby_row >= row_count
				or nearby_column < 0
				or nearby_column >= column_count
			):
				continue
			if pollution_nodes[nearby_row * column_count + nearby_column]:
				return true
	return false


func _randomize_obstacle_clusters() -> void:
	for layout_attempt in 96:
		_reset_array(obstacles, false)
		var placed_cluster_count := 0
		for cluster_index in _obstacle_cluster_count:
			if not _try_place_obstacle_cluster():
				break
			placed_cluster_count += 1
		if (
			placed_cluster_count == _obstacle_cluster_count
			and _pollution_nodes_have_space()
		):
			obstacle_count = obstacles.count(true)
			return

	_reset_array(obstacles, false)
	var fallback_clusters := [
		[11, 21, 31, 32],
		[68, 78, 88, 87],
	]
	for cluster_index in mini(_obstacle_cluster_count, fallback_clusters.size()):
		for obstacle_index in fallback_clusters[cluster_index]:
			if not pollution_nodes[obstacle_index]:
				obstacles[obstacle_index] = true
	obstacle_count = obstacles.count(true)


func _try_place_obstacle_cluster() -> bool:
	for placement_attempt in 128:
		var available_shapes: Array = (
			BOSS_OBSTACLE_SHAPES if boss_level else LEVEL_FOUR_OBSTACLE_SHAPES
		)
		var shape: Array = available_shapes[
			_random.randi_range(0, available_shapes.size() - 1)
		]
		var max_column := 0
		var max_row := 0
		for offset_value in shape:
			var offset: Vector2i = offset_value
			max_column = maxi(max_column, offset.x)
			max_row = maxi(max_row, offset.y)
		var origin_column := _random.randi_range(1, column_count - max_column - 2)
		var origin_row := _random.randi_range(1, row_count - max_row - 2)
		var candidate_cells: Array[int] = []
		var valid_candidate := true
		for offset_value in shape:
			var offset: Vector2i = offset_value
			var cell_index := (
				(origin_row + offset.y) * column_count
				+ origin_column
				+ offset.x
			)
			if (
				pollution_nodes[cell_index]
				or obstacles[cell_index]
				or _touches_existing_obstacle(cell_index)
				or (boss_level and _touches_pollution_node(cell_index))
			):
				valid_candidate = false
				break
			candidate_cells.append(cell_index)
		if not valid_candidate:
			continue
		for cell_index in candidate_cells:
			obstacles[cell_index] = true
		if boss_level or _pollution_nodes_have_space():
			return true
		for cell_index in candidate_cells:
			obstacles[cell_index] = false
	return false


func _touches_existing_obstacle(cell_index: int) -> bool:
	var row := int(cell_index / column_count)
	var column := cell_index % column_count
	for row_offset in range(-1, 2):
		for column_offset in range(-1, 2):
			var nearby_row := row + row_offset
			var nearby_column := column + column_offset
			if (
				nearby_row < 0
				or nearby_row >= row_count
				or nearby_column < 0
				or nearby_column >= column_count
			):
				continue
			if obstacles[nearby_row * column_count + nearby_column]:
				return true
	return false


func _pollution_nodes_have_space() -> bool:
	for node_index in cell_count:
		if not pollution_nodes[node_index]:
			continue
		var available_neighbor_count := 0
		for neighbor in _get_neighbors(node_index):
			if not obstacles[neighbor] and not pollution_nodes[neighbor]:
				available_neighbor_count += 1
		if available_neighbor_count < 5:
			return false
	return true


func _randomize_boss_anchor_nodes() -> void:
	var tree_start_row := int((row_count - BOSS_TREE_GRID_SIZE) / 2)
	var tree_start_column := int((column_count - BOSS_TREE_GRID_SIZE) / 2)
	var root_variants := [
		[
			{
				"segments": [
					Vector2i(tree_start_column, tree_start_row - 1),
					Vector2i(tree_start_column - 1, tree_start_row - 2),
					Vector2i(tree_start_column - 2, tree_start_row - 3),
				],
				"nodules": [
					Vector2i(tree_start_column, tree_start_row - 2),
					Vector2i(tree_start_column - 1, tree_start_row - 3),
					Vector2i(tree_start_column - 3, tree_start_row - 3),
				],
			},
			{
				"segments": [
					Vector2i(tree_start_column + 2, tree_start_row - 1),
					Vector2i(tree_start_column + 3, tree_start_row - 2),
					Vector2i(tree_start_column + 4, tree_start_row - 3),
				],
				"nodules": [
					Vector2i(tree_start_column + 2, tree_start_row - 2),
					Vector2i(tree_start_column + 3, tree_start_row - 3),
					Vector2i(tree_start_column + 5, tree_start_row - 3),
				],
			},
		],
		[
			{
				"segments": [
					Vector2i(tree_start_column - 1, tree_start_row + 1),
					Vector2i(tree_start_column - 2, tree_start_row + 2),
					Vector2i(tree_start_column - 3, tree_start_row + 3),
				],
				"nodules": [
					Vector2i(tree_start_column - 2, tree_start_row + 1),
					Vector2i(tree_start_column - 3, tree_start_row + 2),
					Vector2i(tree_start_column - 3, tree_start_row + 4),
				],
			},
			{
				"segments": [
					Vector2i(tree_start_column - 1, tree_start_row + 2),
					Vector2i(tree_start_column - 2, tree_start_row + 3),
					Vector2i(tree_start_column - 3, tree_start_row + 4),
				],
				"nodules": [
					Vector2i(tree_start_column - 2, tree_start_row + 2),
					Vector2i(tree_start_column - 3, tree_start_row + 3),
					Vector2i(tree_start_column - 3, tree_start_row + 5),
				],
			},
		],
		[
			{
				"segments": [
					Vector2i(tree_start_column + 3, tree_start_row + 1),
					Vector2i(tree_start_column + 4, tree_start_row + 2),
					Vector2i(tree_start_column + 5, tree_start_row + 3),
				],
				"nodules": [
					Vector2i(tree_start_column + 4, tree_start_row + 1),
					Vector2i(tree_start_column + 5, tree_start_row + 2),
					Vector2i(tree_start_column + 5, tree_start_row + 4),
				],
			},
			{
				"segments": [
					Vector2i(tree_start_column + 3, tree_start_row + 2),
					Vector2i(tree_start_column + 4, tree_start_row + 3),
					Vector2i(tree_start_column + 5, tree_start_row + 4),
				],
				"nodules": [
					Vector2i(tree_start_column + 4, tree_start_row + 2),
					Vector2i(tree_start_column + 5, tree_start_row + 3),
					Vector2i(tree_start_column + 5, tree_start_row + 5),
				],
			},
		],
		[
			{
				"segments": [
					Vector2i(tree_start_column, tree_start_row + 3),
					Vector2i(tree_start_column + 1, tree_start_row + 4),
					Vector2i(tree_start_column + 2, tree_start_row + 5),
				],
				"nodules": [
					Vector2i(tree_start_column, tree_start_row + 4),
					Vector2i(tree_start_column + 1, tree_start_row + 5),
					Vector2i(tree_start_column + 3, tree_start_row + 5),
				],
			},
			{
				"segments": [
					Vector2i(tree_start_column + 2, tree_start_row + 3),
					Vector2i(tree_start_column + 1, tree_start_row + 4),
					Vector2i(tree_start_column, tree_start_row + 5),
				],
				"nodules": [
					Vector2i(tree_start_column + 2, tree_start_row + 4),
					Vector2i(tree_start_column + 1, tree_start_row + 5),
					Vector2i(tree_start_column - 1, tree_start_row + 5),
				],
			},
		],
	]
	assert(_random_pollution_node_count <= root_variants.size())
	for root_group_index in _random_pollution_node_count:
		var variants: Array = root_variants[root_group_index]
		var root_layout: Dictionary = variants[
			_random.randi_range(0, variants.size() - 1)
		]
		for position_value in root_layout["segments"]:
			var root_position: Vector2i = position_value
			var root_index := root_position.y * column_count + root_position.x
			boss_root_segments[root_index] = true
			pollution_node_groups[root_index] = root_group_index
		for position_value in root_layout["nodules"]:
			var nodule_position: Vector2i = position_value
			var nodule_index := nodule_position.y * column_count + nodule_position.x
			pollution_nodes[nodule_index] = true
			pollution_node_groups[nodule_index] = root_group_index
			pollution_node_cell_count += 1
		pollution_node_count += 1
	_configure_boss_root_connections()
	assert(
		pollution_node_count == _random_pollution_node_count,
		"The boss board needs every configured root system."
	)


func _configure_boss_root_connections() -> void:
	_reset_array(boss_root_connections, 0)
	var directions := [
		[Vector2i.UP, OBSTACLE_NORTH],
		[Vector2i.RIGHT, OBSTACLE_EAST],
		[Vector2i.DOWN, OBSTACLE_SOUTH],
		[Vector2i.LEFT, OBSTACLE_WEST],
	]
	for cell_index in cell_count:
		if not boss_root_segments[cell_index]:
			continue
		var row := int(cell_index / column_count)
		var column := cell_index % column_count
		var group_index := pollution_node_groups[cell_index]
		for direction_value in directions:
			var direction: Vector2i = direction_value[0]
			var neighbor_position := Vector2i(column, row) + direction
			if (
				neighbor_position.x < 0
				or neighbor_position.x >= column_count
				or neighbor_position.y < 0
				or neighbor_position.y >= row_count
			):
				continue
			var neighbor_index := (
				neighbor_position.y * column_count + neighbor_position.x
			)
			if (
				pollution_node_groups[neighbor_index] == group_index
				or _is_boss_tree_position(neighbor_position)
			):
				boss_root_connections[cell_index] |= int(direction_value[1])


func _is_boss_tree_position(position: Vector2i) -> bool:
	var tree_start_row := int((row_count - BOSS_TREE_GRID_SIZE) / 2)
	var tree_start_column := int((column_count - BOSS_TREE_GRID_SIZE) / 2)
	return (
		position.x >= tree_start_column
		and position.x < tree_start_column + BOSS_TREE_GRID_SIZE
		and position.y >= tree_start_row
		and position.y < tree_start_row + BOSS_TREE_GRID_SIZE
	)


func _randomize_pollution_nodes() -> void:
	_reset_array(pollution_nodes, false)
	_reset_array(pollution_node_groups, -1)
	_reset_array(pollution_node_group_cleansed, false)
	_reset_array(pollution_nodes_cleansed, false)
	_reset_array(boss_root_segments, false)
	_reset_array(boss_root_connections, 0)
	pollution_node_count = 0
	pollution_node_cell_count = 0
	cleansed_pollution_node_count = 0
	if boss_level:
		_randomize_boss_anchor_nodes()
		return
	var reserved_obstacle_cells := {
		11: true, 21: true, 31: true, 32: true,
		68: true, 78: true, 88: true, 87: true,
	}
	var candidates: Array[int] = []
	for row in range(1, row_count - 1):
		for column in range(1, column_count - 1):
			var cell_index := row * column_count + column
			if not reserved_obstacle_cells.has(cell_index):
				candidates.append(cell_index)
	for index in range(candidates.size() - 1, 0, -1):
		var swap_index := _random.randi_range(0, index)
		var temporary := candidates[index]
		candidates[index] = candidates[swap_index]
		candidates[swap_index] = temporary
	for candidate_index in candidates:
		var candidate_row := int(candidate_index / column_count)
		var candidate_column := candidate_index % column_count
		var sufficiently_separated := true
		for existing_index in cell_count:
			if not pollution_nodes[existing_index]:
				continue
			var existing_row := int(existing_index / column_count)
			var existing_column := existing_index % column_count
			if (
				absi(candidate_row - existing_row) < 3
				and absi(candidate_column - existing_column) < 3
			):
				sufficiently_separated = false
				break
		if not sufficiently_separated:
			continue
		pollution_nodes[candidate_index] = true
		pollution_node_groups[candidate_index] = pollution_node_count
		pollution_node_count += 1
		pollution_node_cell_count += 1
		if pollution_node_count == _random_pollution_node_count:
			return
	assert(
		pollution_node_count == _random_pollution_node_count,
		"The board needs enough separated pollution-node positions."
	)


func _configure_pollution_nodes(level: Dictionary) -> void:
	_reset_array(pollution_nodes, false)
	_reset_array(pollution_node_groups, -1)
	_reset_array(pollution_node_group_cleansed, false)
	_reset_array(pollution_nodes_cleansed, false)
	_reset_array(boss_root_segments, false)
	_reset_array(boss_root_connections, 0)
	pollution_node_count = 0
	pollution_node_cell_count = 0
	cleansed_pollution_node_count = 0
	_random_pollution_node_count = int(level.get("pollution_node_count", 0))
	if _random_pollution_node_count > 0:
		_randomize_pollution_nodes()
		return
	for value in level.get("pollution_nodes", []):
		var node_index := int(value)
		if not _is_valid_index(node_index) or pollution_nodes[node_index]:
			continue
		pollution_nodes[node_index] = true
		pollution_node_groups[node_index] = pollution_node_count
		pollution_node_count += 1
		pollution_node_cell_count += 1


func new_game(refresh_dynamic_layout: bool = true) -> void:
	_reset_pollution_animation()
	_reset_current_drift()
	var rebuilds_ocean_layout: bool = (
		refresh_dynamic_layout
		and topology == HEX_TOPOLOGY
		and not _loaded_level_data.is_empty()
		and (
			not _loaded_level_data.get("reef_segments", []).is_empty()
			or not _loaded_level_data.get("current_paths", []).is_empty()
			or not _loaded_level_data.get("mobile_current", {}).is_empty()
		)
	)
	_reset_mobile_current_round(not rebuilds_ocean_layout)
	var rebuild_cells := false
	if rebuilds_ocean_layout:
		_configure_ocean_mechanics(_loaded_level_data)
		rebuild_cells = true
	if refresh_dynamic_layout and _random_pollution_node_count > 0:
		_randomize_pollution_nodes()
		rebuild_cells = true
	if refresh_dynamic_layout and boss_level and topology != HEX_TOPOLOGY:
		_configure_boss_obstacles()
		rebuild_cells = true
	elif refresh_dynamic_layout and _obstacle_cluster_count > 0:
		_randomize_obstacle_clusters()
		rebuild_cells = true
	if rebuild_cells:
		safe_cell_count = (
			cell_count
			- core_count
			- obstacle_count
			- pollution_node_cell_count
			+ (mobile_current_shape.size() if mobile_current_enabled else 0)
		)
		_clear_cells()
		_create_cells()
	if rebuilds_ocean_layout:
		_reset_mobile_current_round()
	game_state = GameState.READY
	used_flags = 0
	revealed_safe_count = 0
	move_count = 0
	reveal_action_count = 0
	cleansed_pollution_node_count = 0
	scan_target_mode = false
	guide_cell_index = -1
	active_tidal_zone_index = 0
	_hovered_current_path = -1
	current_reveals_until_flow = current_flow_interval
	_current_flow_started = false
	for cell in cell_nodes:
		cell.reset_transient_visuals()
	_reset_array(mines, false)
	_reset_array(revealed, false)
	_reset_array(flagged, false)
	_reset_array(ever_flagged, false)
	_reset_array(confirmed, false)
	_reset_array(pollution_node_group_cleansed, false)
	_reset_array(pollution_nodes_cleansed, false)
	_reset_pollution_reset_timer()
	_reset_drifting_mine_round()
	_reset_array(adjacent_counts, 0)
	_place_random_cores()
	_calculate_adjacent_counts()
	_calculate_mobile_current_adjacent_counts()
	_advance_tidal_zone_if_complete(false)
	_refresh_current_endpoint_cells()
	if first_move_guide_enabled:
		guide_cell_index = _choose_guide_cell()
	_reset_keyboard_cursor()
	_refresh_all_cells()
	state_changed.emit(game_state)
	flags_changed.emit(used_flags, get_runtime_mine_count())
	pollution_nodes_changed.emit(
		cleansed_pollution_node_count,
		pollution_node_count
	)
	if tidal_zone_count > 0:
		tidal_zone_changed.emit(active_tidal_zone_index, tidal_zone_count)


func set_opening_assist_mode(mode: int) -> void:
	opening_assist_mode = clampi(mode, OpeningAssist.NONE, OpeningAssist.OPEN_REGION)


func reveal_cell(cell_index: int) -> void:
	if (
		not interaction_enabled
		or _current_drift_active
		or _mobile_current_shifting
		or not _is_valid_index(cell_index)
		or _is_mobile_current_cell(cell_index)
		or _is_tidal_cell_locked(cell_index)
		or obstacles[cell_index]
		or pollution_nodes[cell_index]
	):
		return
	_sync_keyboard_cursor(cell_index)
	board_interacted.emit()
	if game_state == GameState.WON or game_state == GameState.LOST:
		return
	if revealed[cell_index] or flagged[cell_index]:
		return

	move_count += 1
	reveal_action_count += 1
	var starts_game := game_state == GameState.READY
	if starts_game:
		if opening_assist_mode != OpeningAssist.NONE:
			_apply_opening_assist(cell_index)
		opening_assist_mode = OpeningAssist.NONE
		guide_cell_index = -1
		game_state = GameState.PLAYING
		state_changed.emit(game_state)
		_refresh_board_processing()

	if mines[cell_index]:
		revealed[cell_index] = true
		game_state = GameState.LOST
		_start_pollution_animation(cell_index)
		_refresh_all_cells()
		state_changed.emit(game_state)
		reveal_completed.emit(cell_index, 0)
		return

	if starts_game:
		_start_pollution_reset_timer()

	var previous_revealed_count := revealed_safe_count
	var previous_tidal_zone := active_tidal_zone_index
	_reveal_area(cell_index)
	_refresh_pollution_nodes()
	_advance_tidal_zone_if_complete()
	var newly_revealed := revealed_safe_count - previous_revealed_count
	if active_tidal_zone_index == previous_tidal_zone:
		_start_mobile_current_timer()
		_start_drifting_mine_timer()
	_check_mobile_current_solved()
	var completed_game := _is_game_complete()
	if completed_game:
		game_state = GameState.WON
	_refresh_all_cells()
	reveal_completed.emit(cell_index, newly_revealed)
	if completed_game:
		state_changed.emit(game_state)


func try_scan_cell(cell_index: int) -> bool:
	if (
		not interaction_enabled
		or _current_drift_active
		or _mobile_current_shifting
		or not scan_target_mode
		or game_state != GameState.PLAYING
		or reveal_action_count <= 0
		or not is_scan_candidate(cell_index)
	):
		return false
	_sync_keyboard_cursor(cell_index)
	board_interacted.emit()
	set_scan_target_mode(false)
	move_count += 1

	if mines[cell_index]:
		_recalculate_used_flags()
		while used_flags >= get_runtime_mine_count():
			var removed_wrong_flag := _remove_one_wrong_flag()
			assert(
				removed_wrong_flag,
				"A full flag budget with an unflagged mine must contain a wrong flag."
			)
			if not removed_wrong_flag:
				return false
		flagged[cell_index] = true
		confirmed[cell_index] = true
		_recalculate_used_flags()
		_refresh_pollution_nodes()
		_advance_tidal_zone_if_complete()
		_check_mobile_current_solved()
		var mine_completed_game := _is_game_complete()
		if mine_completed_game:
			game_state = GameState.WON
		_refresh_all_cells()
		cell_nodes[cell_index].play_scan_result(ScanResult.MINE)
		flags_changed.emit(used_flags, get_runtime_mine_count())
		scan_completed.emit(cell_index, ScanResult.MINE, 0)
		if mine_completed_game:
			state_changed.emit(game_state)
		return true

	var previous_revealed_count := revealed_safe_count
	var previous_tidal_zone := active_tidal_zone_index
	_reveal_area(cell_index)
	_refresh_pollution_nodes()
	_advance_tidal_zone_if_complete()
	var newly_revealed := revealed_safe_count - previous_revealed_count
	if active_tidal_zone_index == previous_tidal_zone:
		_start_mobile_current_timer()
		_start_drifting_mine_timer()
	_check_mobile_current_solved()
	var completed_game := _is_game_complete()
	if completed_game:
		game_state = GameState.WON
	_refresh_all_cells()
	cell_nodes[cell_index].play_scan_result(ScanResult.SAFE)
	scan_completed.emit(
		cell_index,
		ScanResult.SAFE,
		newly_revealed
	)
	if completed_game:
		state_changed.emit(game_state)
	return true


func is_scan_candidate(cell_index: int) -> bool:
	return (
		_is_valid_index(cell_index)
		and not _is_mobile_current_cell(cell_index)
		and not _is_tidal_cell_locked(cell_index)
		and not obstacles[cell_index]
		and not pollution_nodes[cell_index]
		and not revealed[cell_index]
		and not flagged[cell_index]
	)


func set_scan_target_mode(enabled: bool) -> void:
	var next_mode := (
		enabled
		and interaction_enabled
		and game_state == GameState.PLAYING
		and reveal_action_count > 0
	)
	if scan_target_mode == next_mode:
		return
	scan_target_mode = next_mode
	for cell_index in cell_nodes.size():
		cell_nodes[cell_index].set_scan_target_mode(
			scan_target_mode,
			is_scan_candidate(cell_index)
		)
	for mobile_cell in _mobile_current_cells:
		mobile_cell.set_scan_target_mode(scan_target_mode, false)


func toggle_flag(cell_index: int) -> void:
	if (
		not interaction_enabled
		or _current_drift_active
		or _mobile_current_shifting
		or not _is_valid_index(cell_index)
		or _is_mobile_current_cell(cell_index)
		or _is_tidal_cell_locked(cell_index)
		or obstacles[cell_index]
		or pollution_nodes[cell_index]
	):
		return
	_sync_keyboard_cursor(cell_index)
	board_interacted.emit()
	if game_state == GameState.WON or game_state == GameState.LOST:
		return
	if revealed[cell_index] or confirmed[cell_index]:
		return
	if not flagged[cell_index] and mobile_current_enabled \
			and mobile_current_route_cells[cell_index]:
		current_path_feedback.emit(tr("TXT_0429"))
		return
	_recalculate_used_flags()

	var is_first_placement := false
	if flagged[cell_index]:
		flagged[cell_index] = false
		used_flags -= 1
	elif used_flags < get_runtime_mine_count():
		flagged[cell_index] = true
		used_flags += 1
		is_first_placement = not ever_flagged[cell_index]
		ever_flagged[cell_index] = true
	else:
		current_path_feedback.emit(tr("TXT_0416"))
		return

	move_count += 1
	_recalculate_used_flags()
	_refresh_cell(cell_index)
	_refresh_current_endpoint_cells()
	flags_changed.emit(used_flags, get_runtime_mine_count())
	_refresh_pollution_nodes()
	_advance_tidal_zone_if_complete()
	_check_mobile_current_solved()
	var completed_game := game_state == GameState.PLAYING and _is_game_complete()
	if completed_game:
		game_state = GameState.WON
		_refresh_all_cells()
	flag_completed.emit(cell_index, flagged[cell_index], is_first_placement)
	if completed_game:
		state_changed.emit(game_state)


func chord_cell(cell_index: int) -> void:
	if (
		not interaction_enabled
		or _current_drift_active
		or _mobile_current_shifting
		or not _is_valid_index(cell_index)
		or _is_mobile_current_cell(cell_index)
		or _is_tidal_cell_locked(cell_index)
		or obstacles[cell_index]
		or pollution_nodes[cell_index]
		or game_state != GameState.PLAYING
	):
		return
	_sync_keyboard_cursor(cell_index)
	board_interacted.emit()
	# Moving buoys can leave an opened zero beside newly uncovered cells.
	if not revealed[cell_index]:
		return

	if not _has_exact_resolved_hazards(
		cell_index,
		adjacent_counts[cell_index]
	):
		return

	move_count += 1
	var previous_revealed_count := revealed_safe_count
	var previous_tidal_zone := active_tidal_zone_index
	for neighbor in _get_neighbors(cell_index):
		var mobile_neighbor := _mobile_current_local_at_board(neighbor)
		if _is_mobile_current_cell(neighbor) and mobile_neighbor >= 0:
			if not mobile_current_mines[mobile_neighbor] \
					and not mobile_current_flagged[mobile_neighbor]:
				_reveal_mobile_current_area(mobile_neighbor)
			continue
		if (
			not mines[neighbor]
			and not obstacles[neighbor]
			and not pollution_nodes[neighbor]
			and not flagged[neighbor]
			and not revealed[neighbor]
		):
			_reveal_area(neighbor)

	_refresh_pollution_nodes()
	_advance_tidal_zone_if_complete()
	var newly_revealed := revealed_safe_count - previous_revealed_count
	if active_tidal_zone_index == previous_tidal_zone:
		_start_mobile_current_timer()
		_start_drifting_mine_timer()
	_check_mobile_current_solved()
	var completed_game := _is_game_complete()
	if completed_game:
		game_state = GameState.WON
	if newly_revealed > 0:
		_refresh_all_cells()
		chord_completed.emit(cell_index, newly_revealed)
	if completed_game:
		state_changed.emit(game_state)


func _has_exact_resolved_hazards(cell_index: int, expected_count: int) -> bool:
	var resolved_count := 0
	for neighbor in _get_number_neighbors(cell_index):
		var mobile_neighbor := _mobile_current_local_at_board(neighbor)
		# Stopped buoys still contribute their mines and flags to the clue.
		if mobile_neighbor >= 0:
			if not mobile_current_flagged[mobile_neighbor]:
				continue
			if not mobile_current_mines[mobile_neighbor]:
				return false
			resolved_count += 1
			continue
		if pollution_nodes[neighbor]:
			resolved_count += 1
			continue
		if not flagged[neighbor]:
			continue
		if not mines[neighbor]:
			return false
		resolved_count += 1
	return resolved_count == expected_count


func set_interaction_enabled(enabled: bool) -> void:
	for cell in cell_nodes:
		cell.set_tooltips_enabled(enabled)
	for mobile_cell in _mobile_current_cells:
		mobile_cell.set_tooltips_enabled(enabled)
	if interaction_enabled == enabled:
		return
	interaction_enabled = enabled
	_refresh_all_cells()
	_refresh_board_processing()


func set_tooltips_enabled(enabled: bool) -> void:
	for cell in cell_nodes:
		cell.set_tooltips_enabled(enabled)
	for mobile_cell in _mobile_current_cells:
		mobile_cell.set_tooltips_enabled(enabled)


func refresh_localized_text() -> void:
	for cell in cell_nodes:
		cell.refresh_localized_tooltip()
	for mobile_cell in _mobile_current_cells:
		mobile_cell.refresh_localized_tooltip()


func set_operation_mode(mode: int) -> void:
	operation_mode = OperationMode.KEYBOARD if mode == OperationMode.KEYBOARD else OperationMode.MOUSE
	_pollution_reset_last_second = -1
	_mobile_current_last_second = -1
	_reset_keyboard_cursor()


func _pollution_time_scale() -> float:
	return (
		KEYBOARD_POLLUTION_TIME_SCALE
		if operation_mode == OperationMode.KEYBOARD
		else 1.0
	)


func _mobile_current_time_scale() -> float:
	return (
		KEYBOARD_CURRENT_TIME_SCALE
		if operation_mode == OperationMode.KEYBOARD
		else 1.0
	)


func get_operation_mode() -> int:
	return operation_mode


func get_keyboard_cell_index() -> int:
	return keyboard_cell_index


func _reset_keyboard_cursor() -> void:
	if operation_mode != OperationMode.KEYBOARD or cell_count <= 0:
		keyboard_cell_index = -1
	elif _is_keyboard_selectable_cell(guide_cell_index):
		keyboard_cell_index = guide_cell_index
	else:
		keyboard_cell_index = -1
		for cell_index in cell_count:
			if _is_keyboard_selectable_cell(cell_index):
				keyboard_cell_index = cell_index
				break
	_refresh_keyboard_cursor()


func _move_keyboard_cursor(movement: Vector2i) -> void:
	if not _is_valid_index(keyboard_cell_index):
		_reset_keyboard_cursor()
		return
	var row := int(keyboard_cell_index / column_count)
	var column := keyboard_cell_index % column_count
	var next_row := row + movement.y
	var next_column := column + movement.x
	while (
		next_row >= 0
		and next_row < row_count
		and next_column >= 0
		and next_column < column_count
	):
		var next_index := next_row * column_count + next_column
		if _is_keyboard_selectable_cell(next_index):
			_set_keyboard_cursor(next_index)
			return
		next_row += movement.y
		next_column += movement.x


func _keyboard_primary_action() -> void:
	if not _is_valid_index(keyboard_cell_index):
		return
	var mobile_local := _mobile_current_local_at_board(keyboard_cell_index)
	if _is_mobile_current_cell(keyboard_cell_index) and mobile_local >= 0:
		if mobile_current_revealed[mobile_local]:
			_chord_mobile_current_cell(mobile_local)
		else:
			_reveal_mobile_current_cell(mobile_local)
		return
	if revealed[keyboard_cell_index]:
		chord_cell(keyboard_cell_index)
	else:
		reveal_cell(keyboard_cell_index)


func _keyboard_flag_action() -> void:
	if not _is_valid_index(keyboard_cell_index):
		return
	var mobile_local := _mobile_current_local_at_board(keyboard_cell_index)
	if _is_mobile_current_cell(keyboard_cell_index) and mobile_local >= 0:
		_toggle_mobile_current_flag(mobile_local)
	else:
		toggle_flag(keyboard_cell_index)


func _is_keyboard_selectable_cell(cell_index: int) -> bool:
	if not _is_valid_index(cell_index) or _is_tidal_cell_locked(cell_index):
		return false
	if _is_mobile_current_cell(cell_index):
		return _mobile_current_local_at_board(cell_index) >= 0
	return not obstacles[cell_index] and not pollution_nodes[cell_index]


func _sync_keyboard_cursor(cell_index: int) -> void:
	if operation_mode == OperationMode.KEYBOARD:
		_set_keyboard_cursor(cell_index)


func _set_keyboard_cursor(cell_index: int) -> void:
	if not _is_keyboard_selectable_cell(cell_index) \
			or keyboard_cell_index == cell_index:
		return
	keyboard_cell_index = cell_index
	_refresh_keyboard_cursor()


func _refresh_keyboard_cursor() -> void:
	var selected_index := keyboard_cell_index if operation_mode == OperationMode.KEYBOARD else -1
	var selected_mobile_local := (
		_mobile_current_local_at_board(selected_index)
		if _is_mobile_current_cell(selected_index)
		else -1
	)
	for cell_index in cell_nodes.size():
		cell_nodes[cell_index].set_keyboard_selected(
			cell_index == selected_index and selected_mobile_local < 0
		)
	for local_index in _mobile_current_cells.size():
		_mobile_current_cells[local_index].set_keyboard_selected(
			local_index == selected_mobile_local
		)


func get_neighbor_indices(cell_index: int) -> Array[int]:
	if not _is_valid_index(cell_index):
		return []
	return _get_neighbors(cell_index)


func get_land_mechanic_guide_target_cell(guide_id: StringName) -> Control:
	match guide_id:
		&"land_obstacles", &"pollution_nodes":
			pass
		&"ancient_tree_roots":
			if not boss_level:
				return null
		_:
			return null
	if column_count <= 0 or row_count <= 0:
		return null

	var board_center := Vector2(column_count - 1, row_count - 1) * 0.5
	var target_cell: Control = null
	var nearest_distance := INF
	for cell_index in mini(cell_count, cell_nodes.size()):
		if guide_id == &"land_obstacles":
			if cell_index >= obstacles.size() or not obstacles[cell_index]:
				continue
		else:
			if cell_index >= pollution_nodes.size() or not pollution_nodes[cell_index]:
				continue
			if cell_index >= pollution_nodes_cleansed.size() \
					or pollution_nodes_cleansed[cell_index]:
				continue
			if cell_index < pollution_node_groups.size():
				var group_index := pollution_node_groups[cell_index]
				if group_index >= 0 and group_index < pollution_node_group_cleansed.size() \
						and pollution_node_group_cleansed[group_index]:
					continue
				if guide_id == &"ancient_tree_roots" \
						and (group_index < 0 or group_index >= pollution_node_count):
					continue
			elif guide_id == &"ancient_tree_roots":
				continue
		var cell := cell_nodes[cell_index]
		if not is_instance_valid(cell) or cell.is_queued_for_deletion():
			continue
		if not is_ancestor_of(cell) or not cell.is_visible_in_tree():
			continue
		# Prefer an interior example; equal distances keep stable row-major order.
		var cell_position := Vector2(cell_index % column_count, int(cell_index / column_count))
		var distance := cell_position.distance_squared_to(board_center)
		if distance < nearest_distance:
			nearest_distance = distance
			target_cell = cell
	return target_cell


func get_mechanic_guide_target_global_position(
	guide_id: StringName
) -> Vector2:
	var target_index := -1
	match guide_id:
		&"land_obstacles", &"pollution_nodes", &"ancient_tree_roots":
			var target_cell := get_land_mechanic_guide_target_cell(guide_id)
			if is_instance_valid(target_cell):
				return target_cell.get_global_transform() * (target_cell.size * 0.5)
		&"hex_ocean_board":
			var target_row := mini(1, row_count - 1)
			target_index = target_row * column_count + int(column_count / 2)
		&"coral_reefs":
			if not reef_edges.is_empty():
				var edge_parts := str(reef_edges.keys()[0]).split(":")
				if edge_parts.size() == 2:
					var first_index := int(edge_parts[0])
					var second_index := int(edge_parts[1])
					if _is_valid_index(first_index) and _is_valid_index(second_index):
						return (
							_cell_global_center(first_index)
							+ _cell_global_center(second_index)
						) * 0.5
		&"drifting_mines":
			if not _mobile_current_cells.is_empty() \
					and is_instance_valid(_mobile_current_cells[0]):
				return _mobile_current_cells[0].get_global_rect().get_center()
		&"tidal_zones":
			for cell_index in cell_count:
				if tidal_zone_indices[cell_index] > active_tidal_zone_index:
					target_index = cell_index
					break
	if _is_valid_index(target_index):
		return _cell_global_center(target_index)
	return get_global_rect().get_center()


func _cell_global_center(cell_index: int) -> Vector2:
	if not _is_valid_index(cell_index) or cell_index >= cell_nodes.size():
		return get_global_rect().get_center()
	return cell_nodes[cell_index].get_global_rect().get_center()


func get_mechanic_demo_context(guide_id: StringName) -> Dictionary:
	var ctx: Dictionary = {}
	match guide_id:
		&"land_obstacles":
			var focus := get_land_mechanic_guide_target_cell(&"land_obstacles")
			if is_instance_valid(focus):
				ctx["focus_cell"] = focus
				var idx := cell_nodes.find(focus)
				if idx >= 0:
					var neighbors: Array = []
					for n_idx in get_neighbor_indices(idx):
						if _is_valid_index(n_idx) and n_idx < cell_nodes.size() and not obstacles[n_idx]:
							neighbors.append(cell_nodes[n_idx])
					ctx["neighbor_cells"] = neighbors
		&"pollution_nodes":
			var focus := get_land_mechanic_guide_target_cell(&"pollution_nodes")
			if is_instance_valid(focus):
				ctx["focus_cell"] = focus
				var idx := cell_nodes.find(focus)
				if idx >= 0:
					var ring1: Array = []
					var seen: Dictionary = {idx: true}
					for n_idx in get_neighbor_indices(idx):
						if _is_valid_index(n_idx) and n_idx < cell_nodes.size():
							ring1.append(cell_nodes[n_idx])
							seen[n_idx] = true
					ctx["neighbor_cells"] = ring1
					var ring2: Array = []
					for n1_idx in get_neighbor_indices(idx):
						for n2_idx in get_neighbor_indices(n1_idx):
							if _is_valid_index(n2_idx) and n2_idx < cell_nodes.size() and not seen.has(n2_idx):
								seen[n2_idx] = true
								ring2.append(cell_nodes[n2_idx])
					ctx["outer_cells"] = ring2
		&"ancient_tree_roots":
			var focus := get_land_mechanic_guide_target_cell(&"ancient_tree_roots")
			if is_instance_valid(focus):
				ctx["focus_cell"] = focus
				var f_idx := cell_nodes.find(focus)
				if f_idx >= 0:
					var f_ring1: Array = []
					var f_seen: Dictionary = {f_idx: true}
					for n_idx in get_neighbor_indices(f_idx):
						if _is_valid_index(n_idx) and n_idx < cell_nodes.size():
							f_ring1.append(cell_nodes[n_idx])
							f_seen[n_idx] = true
					ctx["neighbor_cells"] = f_ring1
					var f_ring2: Array = []
					for n1_idx in get_neighbor_indices(f_idx):
						for n2_idx in get_neighbor_indices(n1_idx):
							if _is_valid_index(n2_idx) and n2_idx < cell_nodes.size() and not f_seen.has(n2_idx):
								f_seen[n2_idx] = true
								f_ring2.append(cell_nodes[n2_idx])
					ctx["outer_cells"] = f_ring2
			var tree_cells: Array = []
			for i in mini(cell_count, boss_tree_cells.size()):
				if boss_tree_cells[i] and i < cell_nodes.size():
					if not ctx.has("tree_cell"):
						ctx["tree_cell"] = cell_nodes[i]
					tree_cells.append(cell_nodes[i])
			ctx["tree_cells"] = tree_cells
			var groups: Array = []
			for g in range(pollution_node_count):
				var group_cells: Array = []
				for i in mini(cell_count, pollution_node_groups.size()):
					if pollution_node_groups[i] == g and i < cell_nodes.size():
						group_cells.append(cell_nodes[i])
				if not group_cells.is_empty():
					groups.append(group_cells)
			ctx["root_groups"] = groups
		&"hex_ocean_board":
			var target_row := mini(1, row_count - 1)
			var idx := target_row * column_count + int(column_count / 2)
			if _is_valid_index(idx) and idx < cell_nodes.size():
				ctx["focus_cell"] = cell_nodes[idx]
				var neighbors: Array = []
				for n_idx in get_neighbor_indices(idx):
					if _is_valid_index(n_idx) and n_idx < cell_nodes.size():
						neighbors.append(cell_nodes[n_idx])
				ctx["neighbor_cells"] = neighbors
		&"coral_reefs":
			var pairs: Array = []
			var focus_a := -1
			var focus_b := -1
			for edge_key_val in reef_edges.keys():
				var parts := str(edge_key_val).split(":")
				if parts.size() == 2:
					var first_idx := int(parts[0])
					var second_idx := int(parts[1])
					if _is_valid_index(first_idx) and _is_valid_index(second_idx):
						if focus_a < 0:
							focus_a = first_idx
							focus_b = second_idx
						pairs.append([cell_nodes[first_idx], cell_nodes[second_idx]])
						if pairs.size() >= 3:
							break
			if focus_a >= 0 and focus_b >= 0:
				ctx["reef_a"] = cell_nodes[focus_a]
				ctx["reef_b"] = cell_nodes[focus_b]
				ctx["reef_pairs"] = pairs
				var valid_neighbors: Array = []
				for n_idx in get_neighbor_indices(focus_a):
					if _is_valid_index(n_idx) and n_idx < cell_nodes.size():
						valid_neighbors.append(cell_nodes[n_idx])
				ctx["neighbor_cells"] = valid_neighbors
		&"drifting_mines":
			var buoys: Array = []
			for cell in _mobile_current_cells:
				if is_instance_valid(cell):
					buoys.append(cell)
					if buoys.size() >= 4:
						break
			ctx["buoy_cells"] = buoys
			if is_instance_valid(_mobile_current_boundary):
				ctx["boundary_control"] = _mobile_current_boundary
		&"tidal_zones":
			var active_border: Array = []
			var locked_border: Array = []
			var active_seen: Dictionary = {}
			var locked_seen: Dictionary = {}
			for i in mini(cell_count, tidal_zone_indices.size()):
				if tidal_zone_indices[i] != active_tidal_zone_index or i >= cell_nodes.size():
					continue
				var raw_neighbors: Array[int] = _get_hex_neighbors(i) if topology == HEX_TOPOLOGY else _get_square_neighbors(i)
				for n_idx in raw_neighbors:
					if _is_valid_index(n_idx) and n_idx < tidal_zone_indices.size() and n_idx < cell_nodes.size():
						if tidal_zone_indices[n_idx] > active_tidal_zone_index:
							if not active_seen.has(i) and active_border.size() < 4:
								active_seen[i] = true
								active_border.append(cell_nodes[i])
							if not locked_seen.has(n_idx) and locked_border.size() < 6:
								locked_seen[n_idx] = true
								locked_border.append(cell_nodes[n_idx])
			ctx["border_active_cells"] = active_border
			ctx["border_locked_cells"] = locked_border
		&"eco_scan":
			var samples: Array = []
			var board_center := Vector2(column_count - 1, row_count - 1) * 0.5
			var candidates: Array[Dictionary] = []
			for i in mini(cell_count, cell_nodes.size()):
				if not revealed[i] and not flagged[i] and not obstacles[i] and not pollution_nodes[i]:
					var pos := Vector2(i % column_count, int(i / column_count))
					candidates.append({"idx": i, "dist": pos.distance_squared_to(board_center)})
			candidates.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
				return float(a["dist"]) < float(b["dist"])
			)
			for entry in candidates:
				var idx := int(entry["idx"])
				samples.append(cell_nodes[idx])
				if samples.size() >= 3:
					break
			ctx["sample_cells"] = samples
	return ctx


func clear_guide_cell() -> void:
	var previous_index := guide_cell_index
	guide_cell_index = -1
	if _is_valid_index(previous_index):
		_refresh_cell(previous_index)


func _clear_cells() -> void:
	_clear_mobile_current_overlay()
	_clear_drifting_mine_overlay()
	for arrow in _current_arrow_nodes:
		if is_instance_valid(arrow):
			var arrow_parent := arrow.get_parent()
			if arrow_parent != null:
				arrow_parent.remove_child(arrow)
			arrow.free()
	_current_arrow_nodes.clear()
	for line_pair in _current_line_nodes:
		for line_key in ["wash", "ink"]:
			var current_line := line_pair.get(line_key) as Line2D
			if is_instance_valid(current_line):
				var current_parent := current_line.get_parent()
				if current_parent != null:
					current_parent.remove_child(current_line)
				current_line.free()
	_current_line_nodes.clear()
	for reef_line in _reef_line_nodes:
		if is_instance_valid(reef_line):
			var line_parent := reef_line.get_parent()
			if line_parent != null:
				line_parent.remove_child(reef_line)
			reef_line.free()
	_reef_line_nodes.clear()
	for cell in cell_nodes:
		if is_instance_valid(cell):
			var parent := cell.get_parent()
			if parent != null:
				parent.remove_child(cell)
			cell.free()
	cell_nodes.clear()
	ocean_hex_bounds = Rect2()
	ocean_paper_rect = Rect2()
	ocean_shared_edge_count = 0
	_ocean_shared_edges.clear()
	if is_instance_valid(_boss_tree_overlay):
		var overlay_parent := _boss_tree_overlay.get_parent()
		if overlay_parent != null:
			overlay_parent.remove_child(_boss_tree_overlay)
		_boss_tree_overlay.free()
	_boss_tree_overlay = null
	var handmade_surface := get_node_or_null("CellSurfaceHost") as Control
	if is_instance_valid(handmade_surface):
		handmade_surface.visible = false
	_handmade_surface = null


func _create_cells() -> void:
	_create_handmade_cells()


func _create_handmade_cells() -> void:
	_validate_handmade_geometry()
	custom_minimum_size = (
		Vector2.ZERO
		if topology == HEX_TOPOLOGY
		else LEVEL_ONE_BOARD_SIZE
	)

	_handmade_surface = get_node_or_null("CellSurfaceHost") as Control
	assert(
		is_instance_valid(_handmade_surface),
		"The handmade board requires an editable CellSurfaceHost child."
	)
	_handmade_surface.visible = true
	_create_reef_line_nodes()

	for cell_index in cell_count:
		var cell := _make_cell(cell_index)
		cell.custom_minimum_size = Vector2.ZERO
		_handmade_surface.add_child(cell)
	_create_current_line_nodes()
	_create_mobile_current_overlay()
	_create_drifting_mine_overlay()
	_create_boss_tree_overlay()

	_layout_cells()
	call_deferred("_layout_cells")


func _clear_mobile_current_overlay() -> void:
	for cell in _mobile_current_cells:
		if is_instance_valid(cell):
			var parent := cell.get_parent()
			if parent != null:
				parent.remove_child(cell)
			cell.free()
	_mobile_current_cells.clear()
	var overlay_nodes: Array[Node] = [
		_mobile_current_water,
		_mobile_current_boundary,
		_mobile_current_boundary_label,
	]
	for overlay_node in overlay_nodes:
		if not is_instance_valid(overlay_node):
			continue
		var parent: Node = overlay_node.get_parent()
		if parent != null:
			parent.remove_child(overlay_node)
		overlay_node.free()
	_mobile_current_water = null
	_mobile_current_boundary = null
	_mobile_current_boundary_label = null


func _create_mobile_current_overlay() -> void:
	if not mobile_current_enabled or not is_instance_valid(_handmade_surface):
		return
	_mobile_current_water = Polygon2D.new()
	_mobile_current_water.name = "MobileCurrentWater"
	_mobile_current_water.color = Color(0.34, 0.77, 0.88, 0.12)
	_mobile_current_water.z_index = 9
	_handmade_surface.add_child(_mobile_current_water)
	for local_index in mobile_current_shape.size():
		var cell := CELL_SCENE.instantiate() as MineCell
		cell.name = "MobileCurrentCell%02d" % local_index
		cell.focus_mode = Control.FOCUS_NONE
		cell.z_index = 10
		cell.setup(local_index, level_number, topology, false, 0, false, false)
		cell.configure_mobile_current(true, true, 0.0, false)
		cell.reveal_requested.connect(_reveal_mobile_current_cell)
		cell.flag_requested.connect(_toggle_mobile_current_flag)
		cell.chord_requested.connect(_chord_mobile_current_cell)
		cell.scan_cancel_requested.connect(_on_cell_scan_cancel_requested)
		_handmade_surface.add_child(cell)
		_mobile_current_cells.append(cell)
	_mobile_current_boundary = TextureRect.new()
	_mobile_current_boundary.name = "MobileCurrentFilterBoundary"
	_mobile_current_boundary.texture = _ocean_mine_stop_texture
	_mobile_current_boundary.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_mobile_current_boundary.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_mobile_current_boundary.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mobile_current_boundary.z_index = 12
	_handmade_surface.add_child(_mobile_current_boundary)
	_mobile_current_boundary_label = Label.new()
	_mobile_current_boundary_label.name = "MobileCurrentBoundaryLabel"
	_mobile_current_boundary_label.text = tr("TXT_0451")
	_mobile_current_boundary_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_mobile_current_boundary_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mobile_current_boundary_label.z_index = 12
	_mobile_current_boundary_label.add_theme_color_override("font_color", Color("103c52"))
	_mobile_current_boundary_label.add_theme_color_override(
		"font_outline_color",
		Color(0.95, 0.99, 1.0, 0.90)
	)
	_mobile_current_boundary_label.add_theme_constant_override("outline_size", 3)
	_mobile_current_boundary_label.add_theme_font_size_override("font_size", 13)
	_handmade_surface.add_child(_mobile_current_boundary_label)


func _clear_drifting_mine_overlay() -> void:
	var overlay_nodes: Array[Node] = [
		_drifting_mine_boundary,
		_drifting_mine_boundary_label,
	]
	for overlay_node in overlay_nodes:
		if not is_instance_valid(overlay_node):
			continue
		var parent: Node = overlay_node.get_parent()
		if parent != null:
			parent.remove_child(overlay_node)
		overlay_node.free()
	_drifting_mine_boundary = null
	_drifting_mine_boundary_label = null


func _create_drifting_mine_overlay() -> void:
	if not drifting_mine_enabled or not is_instance_valid(_handmade_surface):
		return
	_drifting_mine_boundary = TextureRect.new()
	_drifting_mine_boundary.name = "DriftingMineFilterBoundary"
	_drifting_mine_boundary.texture = _ocean_mine_stop_texture
	_drifting_mine_boundary.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_drifting_mine_boundary.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_drifting_mine_boundary.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_drifting_mine_boundary.z_index = 12
	_handmade_surface.add_child(_drifting_mine_boundary)
	_drifting_mine_boundary_label = Label.new()
	_drifting_mine_boundary_label.name = "DriftingMineBoundaryLabel"
	_drifting_mine_boundary_label.text = tr("TXT_0451")
	_drifting_mine_boundary_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_drifting_mine_boundary_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_drifting_mine_boundary_label.z_index = 12
	_drifting_mine_boundary_label.add_theme_color_override("font_color", Color("103c52"))
	_drifting_mine_boundary_label.add_theme_color_override(
		"font_outline_color",
		Color(0.95, 0.99, 1.0, 0.90)
	)
	_drifting_mine_boundary_label.add_theme_constant_override("outline_size", 3)
	_drifting_mine_boundary_label.add_theme_font_size_override("font_size", 13)
	_handmade_surface.add_child(_drifting_mine_boundary_label)


func _create_reef_line_nodes() -> void:
	_reef_line_nodes.clear()
	if (
		topology != HEX_TOPOLOGY
		or _ocean_reef_texture == null
		or not is_instance_valid(_handmade_surface)
	):
		return
	for segment_index in reef_segments.size():
		var reef_line := Line2D.new()
		reef_line.name = "OceanReefLine%02d" % segment_index
		reef_line.texture = _ocean_reef_texture
		reef_line.texture_mode = Line2D.LINE_TEXTURE_STRETCH
		reef_line.joint_mode = Line2D.LINE_JOINT_ROUND
		reef_line.begin_cap_mode = Line2D.LINE_CAP_NONE
		reef_line.end_cap_mode = Line2D.LINE_CAP_NONE
		reef_line.antialiased = true
		reef_line.default_color = Color.WHITE
		_handmade_surface.add_child(reef_line)
		_reef_line_nodes.append(reef_line)


func _create_current_line_nodes() -> void:
	_current_line_nodes.clear()
	_current_arrow_nodes.clear()
	if topology != HEX_TOPOLOGY or not is_instance_valid(_handmade_surface):
		return
	for path_index in current_paths.size():
		var wash_line := Line2D.new()
		wash_line.name = "OceanCurrentWash%02d" % path_index
		wash_line.joint_mode = Line2D.LINE_JOINT_ROUND
		wash_line.begin_cap_mode = Line2D.LINE_CAP_ROUND
		wash_line.end_cap_mode = Line2D.LINE_CAP_ROUND
		wash_line.antialiased = true
		wash_line.default_color = OCEAN_CURRENT_WASH_COLOR
		wash_line.z_index = 1
		_handmade_surface.add_child(wash_line)

		var ink_line := Line2D.new()
		ink_line.name = "OceanCurrentInk%02d" % path_index
		ink_line.joint_mode = Line2D.LINE_JOINT_ROUND
		ink_line.begin_cap_mode = Line2D.LINE_CAP_ROUND
		ink_line.end_cap_mode = Line2D.LINE_CAP_ROUND
		ink_line.antialiased = true
		ink_line.default_color = OCEAN_CURRENT_INK_COLOR
		ink_line.z_index = 2
		_handmade_surface.add_child(ink_line)
		_current_line_nodes.append({"wash": wash_line, "ink": ink_line})

		var arrow := Polygon2D.new()
		arrow.name = "OceanCurrentArrow%02d" % path_index
		arrow.color = OCEAN_CURRENT_INK_COLOR
		arrow.z_index = 3
		_handmade_surface.add_child(arrow)
		_current_arrow_nodes.append(arrow)


func _create_boss_tree_overlay() -> void:
	if not boss_level or topology == HEX_TOPOLOGY or not is_instance_valid(_handmade_surface):
		return
	_boss_tree_overlay = TextureRect.new()
	_boss_tree_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_boss_tree_overlay.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_boss_tree_overlay.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_boss_tree_overlay.z_index = 4
	_boss_tree_overlay.texture = load(BOSS_TREE_ACTIVE_PATH) as Texture2D
	_handmade_surface.add_child(_boss_tree_overlay)
	_update_boss_tree_visual()


func _layout_boss_tree_overlay() -> void:
	if not is_instance_valid(_boss_tree_overlay) or not is_instance_valid(_handmade_surface):
		return
	var slot_size := _handmade_surface.size / Vector2(column_count, row_count)
	var tree_start_row := int((row_count - BOSS_TREE_GRID_SIZE) / 2)
	var tree_start_column := int((column_count - BOSS_TREE_GRID_SIZE) / 2)
	_boss_tree_overlay.position = Vector2(tree_start_column, tree_start_row) * slot_size
	_boss_tree_overlay.size = slot_size * float(BOSS_TREE_GRID_SIZE)


func _update_boss_tree_visual() -> void:
	if not is_instance_valid(_boss_tree_overlay):
		return
	var roots_cleansed := (
		pollution_node_count > 0
		and cleansed_pollution_node_count >= pollution_node_count
	)
	_boss_tree_overlay.texture = load(
		BOSS_TREE_CLEANSED_PATH if roots_cleansed else BOSS_TREE_ACTIVE_PATH
	) as Texture2D
	_boss_tree_overlay.modulate = Color.WHITE


func _get_obstacle_connections(cell_index: int) -> int:
	if not _is_valid_index(cell_index) or not obstacles[cell_index]:
		return 0
	var row := int(cell_index / column_count)
	var column := cell_index % column_count
	var connections := 0
	if row > 0 and obstacles[cell_index - column_count]:
		connections |= OBSTACLE_NORTH
	if column < column_count - 1 and obstacles[cell_index + 1]:
		connections |= OBSTACLE_EAST
	if row < row_count - 1 and obstacles[cell_index + column_count]:
		connections |= OBSTACLE_SOUTH
	if column > 0 and obstacles[cell_index - 1]:
		connections |= OBSTACLE_WEST
	return connections


func _make_cell(cell_index: int) -> MineCell:
	var cell := CELL_SCENE.instantiate() as MineCell
	cell.focus_mode = Control.FOCUS_NONE
	cell.setup(
		cell_index,
		level_number,
		topology,
		obstacles[cell_index],
		_get_obstacle_connections(cell_index),
		pollution_nodes[cell_index],
		boss_tree_cells[cell_index]
	)
	cell.configure_boss_root_segment(
		boss_root_segments[cell_index],
		boss_root_connections[cell_index]
	)
	_configure_cell_ocean_mechanics(cell, cell_index)
	cell.reveal_requested.connect(reveal_cell)
	cell.flag_requested.connect(toggle_flag)
	cell.chord_requested.connect(chord_cell)
	cell.mouse_entered.connect(_on_current_endpoint_hover.bind(cell_index, true))
	cell.mouse_exited.connect(_on_current_endpoint_hover.bind(cell_index, false))
	cell.scan_requested.connect(_on_cell_scan_requested)
	cell.scan_cancel_requested.connect(_on_cell_scan_cancel_requested)
	cell_nodes.append(cell)
	return cell


func _configure_cell_ocean_mechanics(cell: MineCell, cell_index: int) -> void:
	if topology != HEX_TOPOLOGY:
		return
	var reef_sides: Array[int] = []
	var tide_sides: Array[int] = []
	for neighbor_record in _get_raw_hex_neighbor_records(cell_index):
		var neighbor_index := int(neighbor_record["index"])
		var side := int(neighbor_record["side"])
		if (
			_has_reef_edge(cell_index, neighbor_index)
			and not _edge_belongs_to_reef_segment(cell_index, neighbor_index)
		):
			reef_sides.append(side)
		if (
			tidal_zone_count > 0
			and tidal_zone_indices[cell_index] != tidal_zone_indices[neighbor_index]
		):
			tide_sides.append(side)

	var current_in_sides: Array[int] = []
	var current_out_sides: Array[int] = []
	var endpoint_countdowns: Array[int] = []
	for path_index in current_paths.size():
		var path: Array = current_paths[path_index]
		for position_index in path.size():
			if int(path[position_index]) != cell_index:
				continue
			if position_index > 0:
				var incoming_side := _get_hex_side_between(
					cell_index,
					int(path[position_index - 1])
				)
				if incoming_side >= 0 and not current_in_sides.has(incoming_side):
					current_in_sides.append(incoming_side)
			if position_index < path.size() - 1:
				var outgoing_side := _get_hex_side_between(
					cell_index,
					int(path[position_index + 1])
				)
				if outgoing_side >= 0 and not current_out_sides.has(outgoing_side):
					current_out_sides.append(outgoing_side)
			else:
				endpoint_countdowns.append(current_reveals_until_flow)
	cell.configure_ocean_mechanics(
		reef_sides,
		current_in_sides,
		current_out_sides,
		endpoint_countdowns,
		tide_sides,
		tidal_zone_indices[cell_index],
		_is_tidal_cell_locked(cell_index)
	)


func _refresh_current_endpoint_cells() -> void:
	_refresh_current_line_visibility()
	for cell_index in cell_nodes.size():
		_configure_cell_ocean_mechanics(cell_nodes[cell_index], cell_index)


func _reset_current_drift() -> void:
	_current_drift_generation += 1
	if _current_drift_tween != null and _current_drift_tween.is_valid():
		_current_drift_tween.kill()
	_current_drift_tween = null
	_current_drift_active = false
	_current_drift_progress = 0.0
	for cell in cell_nodes:
		cell.set_current_path_emphasized(false)
	_refresh_current_line_visibility()


func _reset_mobile_current_round(randomize_layout: bool = true) -> void:
	if _mobile_current_shift_tween != null and _mobile_current_shift_tween.is_valid():
		_mobile_current_shift_tween.kill()
	_mobile_current_shift_tween = null
	_mobile_current_started = false
	_mobile_current_shifting = false
	mobile_current_resolved = false
	_mobile_current_time_remaining = mobile_current_step_seconds
	_mobile_current_warning_progress = 0.0
	_mobile_current_last_second = -1
	_mobile_current_next_group = 0
	_mobile_current_shift_group = -1
	if mobile_current_enabled:
		mobile_current_position = mobile_current_start_position
		if randomize_layout:
			_randomize_mobile_current_group_starts()
		else:
			for group_id in mini(
				mobile_current_group_positions.size(),
				mobile_current_group_start_positions.size()
			):
				mobile_current_group_positions[group_id] = (
					mobile_current_group_start_positions[group_id]
				)
		mobile_current_group_resolved.fill(false)
		_rebuild_mobile_current_masks()
	for cell in _mobile_current_cells:
		cell.z_index = 10
	_refresh_mobile_current_cells()
	_refresh_board_processing()


func _refresh_mobile_current_cells() -> void:
	if not mobile_current_enabled \
			or _mobile_current_cells.size() != mobile_current_shape.size():
		return
	for local_index in mobile_current_shape.size():
		var mobile_cell := _mobile_current_cells[local_index]
		var group_id := _mobile_current_group_for_local(local_index)
		var group_resolved := (
			group_id >= 0
			and group_id < mobile_current_group_resolved.size()
			and mobile_current_group_resolved[group_id]
		)
		var group_warning := (
			_mobile_current_warning_progress
			if group_id == _mobile_current_next_group else 0.0
		)
		mobile_cell.visible = true
		mobile_cell.mouse_filter = (
			Control.MOUSE_FILTER_IGNORE
			if group_resolved
			else Control.MOUSE_FILTER_STOP
		)
		mobile_cell.configure_mobile_current(
			true,
			true,
			group_warning,
			group_resolved
		)
		mobile_cell.render_state(
			mobile_current_revealed[local_index],
			mobile_current_flagged[local_index],
			game_state == GameState.LOST and mobile_current_mines[local_index],
			mobile_current_adjacent_counts[local_index],
			_mobile_current_shifting or mobile_current_resolved \
				or game_state in [GameState.WON, GameState.LOST] \
				or not interaction_enabled,
			game_state == GameState.LOST \
				and mobile_current_flagged[local_index] \
				and not mobile_current_mines[local_index],
			game_state == GameState.WON and mobile_current_mines[local_index],
			false,
			mobile_current_confirmed[local_index],
			false,
			false,
			game_state == GameState.WON,
			game_state == GameState.LOST,
			false
		)
		mobile_cell.set_scan_target_mode(scan_target_mode, false)
	_layout_mobile_current_overlay()


func _reveal_mobile_current_cell(local_index: int) -> void:
	if not mobile_current_enabled or mobile_current_resolved \
			or _mobile_current_shifting or not interaction_enabled \
			or local_index < 0 or local_index >= mobile_current_shape.size() \
			or mobile_current_group_resolved[_mobile_current_group_for_local(local_index)] \
			or game_state in [GameState.WON, GameState.LOST] \
			or mobile_current_revealed[local_index] \
			or mobile_current_flagged[local_index]:
		return
	_sync_keyboard_cursor(_mobile_current_board_index(local_index))
	board_interacted.emit()
	move_count += 1
	reveal_action_count += 1
	if game_state == GameState.READY:
		if mobile_current_mines[local_index]:
			var clicked_group := _mobile_current_group_for_local(local_index)
			var destination := -1
			for candidate in mobile_current_shape.size():
				if candidate == local_index or mobile_current_mines[candidate] \
						or mobile_current_revealed[candidate] \
						or _mobile_current_group_for_local(candidate) != clicked_group:
					continue
				if not mobile_current_flagged[candidate]:
					destination = candidate
					break
				if opening_assist_mode != OpeningAssist.NONE:
					destination = candidate
			if destination >= 0:
				mobile_current_mines[local_index] = false
				mobile_current_mines[destination] = true
		opening_assist_mode = OpeningAssist.NONE
		_calculate_adjacent_counts()
		_calculate_mobile_current_adjacent_counts()
		game_state = GameState.PLAYING
		state_changed.emit(game_state)
	if mobile_current_mines[local_index]:
		game_state = GameState.LOST
		_start_pollution_animation(_mobile_current_board_index(local_index))
		_refresh_all_cells()
		state_changed.emit(game_state)
		reveal_completed.emit(_mobile_current_board_index(local_index), 0)
		return
	var previous_revealed_count := revealed_safe_count
	_reveal_mobile_current_area(local_index)
	var newly_revealed := revealed_safe_count - previous_revealed_count
	_start_mobile_current_timer()
	_check_mobile_current_solved()
	var completed_game := _is_game_complete()
	if completed_game:
		game_state = GameState.WON
	_refresh_all_cells()
	reveal_completed.emit(_mobile_current_board_index(local_index), newly_revealed)
	if completed_game:
		state_changed.emit(game_state)


func _reveal_mobile_current_area(start_local_index: int) -> void:
	var pending: Array[int] = [start_local_index]
	var queued: Dictionary = {start_local_index: true}
	while not pending.is_empty():
		var local_index: int = pending.pop_front()
		if mobile_current_revealed[local_index] or mobile_current_flagged[local_index] \
				or mobile_current_mines[local_index]:
			continue
		mobile_current_revealed[local_index] = true
		revealed_safe_count += 1
		if mobile_current_adjacent_counts[local_index] > 0:
			continue
		var board_index := _mobile_current_board_index(local_index)
		for neighbor in _get_neighbors(board_index):
			var neighbor_local := _mobile_current_local_at_board(neighbor)
			if neighbor_local < 0 or queued.has(neighbor_local) \
					or mobile_current_mines[neighbor_local] \
					or mobile_current_flagged[neighbor_local]:
				continue
			queued[neighbor_local] = true
			pending.append(neighbor_local)


func _toggle_mobile_current_flag(local_index: int) -> void:
	if not mobile_current_enabled or mobile_current_resolved \
			or _mobile_current_shifting or not interaction_enabled \
			or local_index < 0 or local_index >= mobile_current_shape.size() \
			or mobile_current_group_resolved[_mobile_current_group_for_local(local_index)] \
			or game_state in [GameState.WON, GameState.LOST] \
			or mobile_current_revealed[local_index] \
			or mobile_current_confirmed[local_index]:
		return
	_sync_keyboard_cursor(_mobile_current_board_index(local_index))
	board_interacted.emit()
	_recalculate_used_flags()
	var is_first_placement := false
	if mobile_current_flagged[local_index]:
		mobile_current_flagged[local_index] = false
		used_flags -= 1
	elif used_flags < get_runtime_mine_count():
		mobile_current_flagged[local_index] = true
		used_flags += 1
		is_first_placement = not mobile_current_ever_flagged[local_index]
		mobile_current_ever_flagged[local_index] = true
	else:
		current_path_feedback.emit(tr("TXT_0416"))
		return
	move_count += 1
	_recalculate_used_flags()
	_refresh_all_cells()
	flags_changed.emit(used_flags, get_runtime_mine_count())
	_check_mobile_current_solved()
	var completed_game := game_state == GameState.PLAYING and _is_game_complete()
	if completed_game:
		game_state = GameState.WON
		_refresh_all_cells()
	flag_completed.emit(
		_mobile_current_board_index(local_index),
		mobile_current_flagged[local_index],
		is_first_placement
	)
	if completed_game:
		state_changed.emit(game_state)


func _chord_mobile_current_cell(local_index: int) -> void:
	if not mobile_current_enabled or mobile_current_resolved \
			or _mobile_current_shifting or not interaction_enabled \
			or game_state != GameState.PLAYING \
			or local_index < 0 or local_index >= mobile_current_shape.size() \
			or mobile_current_group_resolved[_mobile_current_group_for_local(local_index)] \
			or not mobile_current_revealed[local_index] \
			or mobile_current_adjacent_counts[local_index] <= 0:
		return
	var board_index := _mobile_current_board_index(local_index)
	_sync_keyboard_cursor(board_index)
	board_interacted.emit()
	if not _has_exact_resolved_hazards(
		board_index,
		mobile_current_adjacent_counts[local_index]
	):
		return
	move_count += 1
	var previous_revealed_count := revealed_safe_count
	var previous_tidal_zone := active_tidal_zone_index
	for neighbor in _get_neighbors(board_index):
		var neighbor_local := _mobile_current_local_at_board(neighbor)
		if _is_mobile_current_cell(neighbor) and neighbor_local >= 0:
			if not mobile_current_mines[neighbor_local] \
					and not mobile_current_flagged[neighbor_local]:
				_reveal_mobile_current_area(neighbor_local)
			continue
		if not mines[neighbor] and not obstacles[neighbor] \
				and not pollution_nodes[neighbor] and not flagged[neighbor] \
				and not revealed[neighbor]:
			_reveal_area(neighbor)
	_refresh_pollution_nodes()
	_advance_tidal_zone_if_complete()
	var newly_revealed := revealed_safe_count - previous_revealed_count
	if active_tidal_zone_index == previous_tidal_zone:
		_start_mobile_current_timer()
		_start_drifting_mine_timer()
	_check_mobile_current_solved()
	var completed_game := _is_game_complete()
	if completed_game:
		game_state = GameState.WON
	_refresh_all_cells()
	if newly_revealed > 0:
		chord_completed.emit(board_index, newly_revealed)
	if completed_game:
		state_changed.emit(game_state)


func _start_drifting_mine_timer() -> void:
	if not drifting_mine_enabled or drifting_mine_resolved \
			or _drifting_mine_started or game_state != GameState.PLAYING:
		return
	_drifting_mine_started = true
	_drifting_mine_time_remaining = drifting_mine_step_seconds
	_drifting_mine_last_second = ceili(_drifting_mine_time_remaining)
	current_path_feedback.emit(
		tr("TXT_0426")
		% [_drifting_mine_last_second, drifting_mine_end_column - drifting_mine_position.x]
	)
	_refresh_board_processing()


func _advance_drifting_mine_timer(delta: float) -> void:
	if not drifting_mine_enabled or not _drifting_mine_started \
			or drifting_mine_resolved or _drifting_mine_shifting \
			or game_state != GameState.PLAYING or not interaction_enabled:
		return
	_drifting_mine_time_remaining = maxf(
		0.0,
		_drifting_mine_time_remaining - maxf(0.0, delta)
	)
	var next_warning := clampf(
		(3.0 - _drifting_mine_time_remaining) / 3.0,
		0.0,
		1.0
	)
	if not is_equal_approx(next_warning, _drifting_mine_warning_progress):
		_drifting_mine_warning_progress = next_warning
		var mine_index := _drifting_mine_cell_index()
		if _is_valid_index(mine_index):
			_refresh_cell(mine_index)
	var displayed_second := ceili(_drifting_mine_time_remaining)
	if displayed_second != _drifting_mine_last_second and displayed_second <= 3 \
			and displayed_second > 0:
		_drifting_mine_last_second = displayed_second
		current_path_feedback.emit(tr("TXT_0425") % displayed_second)
	if _drifting_mine_time_remaining <= 0.0:
		_shift_drifting_mine()


func _drifting_mine_unresolved_neighbor_count(position: Vector2i) -> int:
	var center_index := position.y * column_count + position.x
	if not _is_valid_index(center_index):
		return -1
	var count := 0
	for cell_index in cell_count:
		var field_distance := _drifting_mine_field_distance(cell_index, center_index)
		if field_distance < 1 or field_distance > 2 \
				or obstacles[cell_index] or pollution_nodes[cell_index]:
			continue
		if mines[cell_index]:
			if not flagged[cell_index]:
				count += 1
		elif not revealed[cell_index]:
			count += 1
	return count


func _choose_drifting_mine_next_position() -> Vector2i:
	var next_column := drifting_mine_position.x + 1
	var best_position := Vector2i(next_column, drifting_mine_position.y)
	var best_score := -1
	var minimum_row := maxi(0, drifting_mine_start_position.y - 1)
	var maximum_row := mini(row_count - 1, drifting_mine_start_position.y + 1)
	for row in range(minimum_row, maximum_row + 1):
		var candidate := Vector2i(next_column, row)
		var candidate_index := candidate.y * column_count + candidate.x
		if not _is_valid_index(candidate_index) or obstacles[candidate_index] \
				or pollution_nodes[candidate_index] or mines[candidate_index]:
			continue
		var score := _drifting_mine_unresolved_neighbor_count(candidate)
		if score > best_score \
				or (score == best_score \
				and absi(row - drifting_mine_position.y) \
				< absi(best_position.y - drifting_mine_position.y)):
			best_score = score
			best_position = candidate
	return best_position


func _shift_drifting_mine() -> void:
	if not drifting_mine_enabled or drifting_mine_resolved \
			or game_state != GameState.PLAYING:
		return
	if drifting_mine_position.x + 1 >= drifting_mine_end_column:
		_fail_drifting_mine()
		return
	_drifting_mine_shifting = true
	drifting_mine_disarm_ready = false
	var previous_counts: Array[int] = adjacent_counts.duplicate()
	var previous_index := _drifting_mine_cell_index()
	_clear_drifting_mine_node(drifting_mine_position)
	drifting_mine_position = _choose_drifting_mine_next_position()
	_set_drifting_mine_node(drifting_mine_position)
	_calculate_adjacent_counts()
	_drifting_mine_shifting = false
	_drifting_mine_time_remaining = drifting_mine_step_seconds
	_drifting_mine_warning_progress = 0.0
	_drifting_mine_last_second = ceili(_drifting_mine_time_remaining)
	_refresh_all_cells()
	for cell_index in cell_count:
		if revealed[cell_index] and previous_counts[cell_index] != adjacent_counts[cell_index]:
			cell_nodes[cell_index].play_current_number_update()
	_refresh_pollution_nodes()
	if not drifting_mine_resolved:
		current_path_feedback.emit(
			tr("TXT_0419")
			% (drifting_mine_end_column - drifting_mine_position.x)
		)
	if _is_valid_index(previous_index):
		_refresh_cell(previous_index)
	_refresh_board_processing()


func _resolve_drifting_mine() -> void:
	if not drifting_mine_enabled or drifting_mine_resolved:
		return
	drifting_mine_resolved = true
	drifting_mine_disarm_ready = false
	drifting_mine_locks_remaining = 0
	_drifting_mine_started = false
	_drifting_mine_warning_progress = 0.0
	if drifting_mine_group_index >= 0 \
			and not pollution_node_group_cleansed[drifting_mine_group_index]:
		pollution_node_group_cleansed[drifting_mine_group_index] = true
		cleansed_pollution_node_count += 1
	var mine_index := _drifting_mine_cell_index()
	if _is_valid_index(mine_index):
		pollution_nodes_cleansed[mine_index] = true
	var previous_counts: Array[int] = adjacent_counts.duplicate()
	_calculate_adjacent_counts()
	var completed_game := _is_game_complete()
	if completed_game:
		game_state = GameState.WON
	_refresh_all_cells()
	for cell_index in cell_count:
		if revealed[cell_index] and previous_counts[cell_index] != adjacent_counts[cell_index]:
			cell_nodes[cell_index].play_current_number_update()
	pollution_nodes_changed.emit(
		cleansed_pollution_node_count,
		pollution_node_count
	)
	drifting_mine_state_changed.emit(true)
	current_path_feedback.emit(tr("TXT_0427"))
	if completed_game:
		state_changed.emit(game_state)
	_refresh_board_processing()


func _fail_drifting_mine() -> void:
	if not drifting_mine_enabled or drifting_mine_resolved:
		return
	_drifting_mine_started = false
	_drifting_mine_warning_progress = 1.0
	game_state = GameState.LOST
	_start_pollution_animation(_drifting_mine_cell_index())
	_refresh_all_cells()
	state_changed.emit(game_state)
	current_path_feedback.emit(tr("TXT_0428"))
	_refresh_board_processing()


func _start_mobile_current_timer() -> void:
	if not mobile_current_enabled or mobile_current_resolved \
			or _mobile_current_started or game_state != GameState.PLAYING:
		return
	_mobile_current_started = true
	_mobile_current_next_group = _next_unresolved_mobile_current_group(_mobile_current_next_group)
	_mobile_current_time_remaining = mobile_current_step_seconds
	_mobile_current_last_second = ceili(_mobile_current_time_remaining)
	current_path_feedback.emit(
		tr("TXT_0439")
		% [
			_mobile_current_next_group + 1,
			_mobile_current_last_second,
		]
	)
	_refresh_board_processing()


func _advance_mobile_current_timer(delta: float) -> void:
	if not mobile_current_enabled or not _mobile_current_started \
			or mobile_current_resolved or _mobile_current_shifting \
			or game_state != GameState.PLAYING or not interaction_enabled:
		return
	var scale := _mobile_current_time_scale()
	_mobile_current_time_remaining = maxf(
		0.0,
		_mobile_current_time_remaining - maxf(0.0, delta) / scale
	)
	var display_remaining := _mobile_current_time_remaining * scale
	var next_warning := clampf(
		(3.0 - display_remaining) / 3.0,
		0.0,
		1.0
	)
	if not is_equal_approx(next_warning, _mobile_current_warning_progress):
		_mobile_current_warning_progress = next_warning
		_refresh_mobile_current_cells()
	var seconds_remaining := ceili(display_remaining)
	if seconds_remaining != _mobile_current_last_second:
		_mobile_current_last_second = seconds_remaining
		current_path_feedback.emit(
			tr("TXT_0439")
			% [
				_mobile_current_next_group + 1,
				seconds_remaining,
			]
		)
	if _mobile_current_time_remaining <= 0.0:
		_begin_mobile_current_shift()


func _next_unresolved_mobile_current_group(start_group: int) -> int:
	if mobile_current_group_count <= 0:
		return -1
	for offset in mobile_current_group_count:
		var group_id := posmod(start_group + offset, mobile_current_group_count)
		if not mobile_current_group_resolved[group_id]:
			return group_id
	return -1


func _begin_mobile_current_shift() -> void:
	if not mobile_current_enabled or _mobile_current_shifting \
			or mobile_current_resolved or game_state != GameState.PLAYING:
		return
	var group_id := _next_unresolved_mobile_current_group(_mobile_current_next_group)
	if group_id < 0:
		_resolve_mobile_current_early()
		return
	_mobile_current_next_group = group_id
	var maximum_offset_x := 0
	for local_index in mobile_current_shape.size():
		if _mobile_current_group_for_local(local_index) == group_id:
			maximum_offset_x = maxi(maximum_offset_x, mobile_current_shape[local_index].x)
	if mobile_current_group_positions[group_id].x + maximum_offset_x >= mobile_current_end_column:
		_resolve_mobile_current_boundary(group_id)
		return
	_mobile_current_shifting = true
	_mobile_current_shift_group = group_id
	_mobile_current_warning_progress = 1.0
	_refresh_mobile_current_cells()
	_refresh_all_cells()
	current_path_feedback.emit(tr("TXT_0440") % (group_id + 1))
	_mobile_current_shift_tween = create_tween().set_parallel(true)
	for local_index in mobile_current_shape.size():
		if _mobile_current_group_for_local(local_index) != group_id:
			continue
		var target_coordinate := (
			mobile_current_group_positions[group_id]
			+ mobile_current_shape[local_index]
			+ Vector2i(1, 0)
		)
		var target_index := target_coordinate.y * column_count + target_coordinate.x
		var mobile_cell := _mobile_current_cells[local_index]
		var target_position := cell_nodes[target_index].position
		_mobile_current_shift_tween.tween_property(
			mobile_cell,
			"position",
			target_position,
			0.82
		).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_mobile_current_shift_tween.chain().tween_callback(_complete_mobile_current_shift)
	_refresh_board_processing()


func _complete_mobile_current_shift() -> void:
	if not mobile_current_enabled or not _mobile_current_shifting \
			or _mobile_current_shift_group < 0:
		return
	var shifted_group := _mobile_current_shift_group
	var previous_counts: Array[int] = adjacent_counts.duplicate()
	var previous_mobile_counts: Array[int] = mobile_current_adjacent_counts.duplicate()
	mobile_current_group_positions[shifted_group].x += 1
	_clear_base_flags_under_mobile_group(shifted_group)
	_rebuild_mobile_current_masks()
	_calculate_adjacent_counts()
	_calculate_mobile_current_adjacent_counts()
	_mobile_current_shifting = false
	_mobile_current_shift_group = -1
	_mobile_current_next_group = _next_unresolved_mobile_current_group(shifted_group + 1)
	_mobile_current_time_remaining = mobile_current_step_seconds
	_mobile_current_warning_progress = 0.0
	_mobile_current_last_second = ceili(_mobile_current_time_remaining)
	_layout_mobile_current_overlay()
	_refresh_all_cells()
	for cell_index in cell_count:
		if revealed[cell_index] and previous_counts[cell_index] != adjacent_counts[cell_index]:
			cell_nodes[cell_index].play_current_number_update()
	for local_index in mobile_current_shape.size():
		if mobile_current_revealed[local_index] \
				and previous_mobile_counts[local_index] != mobile_current_adjacent_counts[local_index]:
			_mobile_current_cells[local_index].play_current_number_update()
	if _is_mobile_current_solved():
		_resolve_mobile_current_early()
	else:
		current_path_feedback.emit(
			tr("TXT_0438") % (shifted_group + 1)
		)
	_refresh_board_processing()


func _settle_mobile_current_group(group_id: int) -> void:
	_clear_base_flags_under_mobile_group(group_id)
	for local_index in mobile_current_shape.size():
		if _mobile_current_group_for_local(local_index) != group_id:
			continue
		var board_index := _mobile_current_board_index(local_index)
		if not _is_valid_index(board_index) or revealed[board_index] \
				or mines[board_index] or obstacles[board_index] \
				or pollution_nodes[board_index]:
			continue
		revealed[board_index] = true
		revealed_safe_count += 1


func _is_mobile_current_group_solved(group_id: int) -> bool:
	if group_id < 0 or group_id >= mobile_current_group_count:
		return false
	if mobile_current_group_resolved[group_id]:
		return true
	for local_index in mobile_current_shape.size():
		if _mobile_current_group_for_local(local_index) != group_id:
			continue
		if mobile_current_mines[local_index]:
			if not mobile_current_flagged[local_index]:
				return false
		elif not mobile_current_revealed[local_index]:
			return false
	return true


func _is_mobile_current_solved() -> bool:
	if not mobile_current_enabled:
		return false
	for group_id in mobile_current_group_count:
		if not _is_mobile_current_group_solved(group_id):
			return false
	return true


func _resolve_mobile_current_group_early(group_id: int) -> void:
	if group_id < 0 or group_id >= mobile_current_group_count \
			or mobile_current_group_resolved[group_id]:
		return
	_settle_mobile_current_group(group_id)
	mobile_current_group_resolved[group_id] = true
	_rebuild_mobile_current_masks()
	_calculate_adjacent_counts()
	if group_id == _mobile_current_next_group \
			or _mobile_current_next_group < 0 \
			or mobile_current_group_resolved[_mobile_current_next_group]:
		_mobile_current_next_group = _next_unresolved_mobile_current_group(group_id + 1)
		_mobile_current_time_remaining = mobile_current_step_seconds
		_mobile_current_warning_progress = 0.0
		_mobile_current_last_second = ceili(_mobile_current_time_remaining)
	_refresh_mobile_current_cells()
	_refresh_all_cells()
	current_path_feedback.emit(
		tr("TXT_0441") % (group_id + 1)
	)


func _check_mobile_current_solved() -> void:
	if not mobile_current_enabled or not _mobile_current_started \
			or mobile_current_resolved or _mobile_current_shifting:
		return
	for group_id in mobile_current_group_count:
		if not mobile_current_group_resolved[group_id] \
				and _is_mobile_current_group_solved(group_id):
			_resolve_mobile_current_group_early(group_id)
	if _is_mobile_current_solved():
		_resolve_mobile_current_early()


func _resolve_mobile_current_early() -> void:
	mobile_current_resolved = true
	_mobile_current_started = false
	_mobile_current_warning_progress = 0.0
	for group_id in mobile_current_group_count:
		mobile_current_group_resolved[group_id] = true
	_rebuild_mobile_current_masks()
	_calculate_adjacent_counts()
	_refresh_mobile_current_cells()
	_refresh_all_cells()
	mobile_current_state_changed.emit(true)
	current_path_feedback.emit(
		tr("TXT_0385")
	)
	_refresh_board_processing()


func _resolve_mobile_current_boundary(group_id: int) -> void:
	if group_id < 0 or group_id >= mobile_current_group_count \
			or mobile_current_group_resolved[group_id]:
		return
	var escaped_local := -1
	for local_index in mobile_current_shape.size():
		if _mobile_current_group_for_local(local_index) != group_id:
			continue
		if escaped_local < 0 \
				or mobile_current_shape[local_index].x > mobile_current_shape[escaped_local].x:
			escaped_local = local_index
	if escaped_local < 0:
		return
	var escaped_coordinate := (
		mobile_current_group_positions[group_id] + mobile_current_shape[escaped_local]
	)
	var pollution_origin := (
		clampi(escaped_coordinate.y, 0, row_count - 1) * column_count
		+ clampi(escaped_coordinate.x, 0, column_count - 1)
	)
	if _mobile_current_shift_tween != null and _mobile_current_shift_tween.is_valid():
		_mobile_current_shift_tween.kill()
	_mobile_current_shift_tween = null
	_mobile_current_started = false
	_mobile_current_shifting = false
	_mobile_current_shift_group = -1
	_mobile_current_time_remaining = 0.0
	_mobile_current_warning_progress = 0.0
	game_state = GameState.LOST
	if _is_valid_index(pollution_origin):
		_start_pollution_animation(pollution_origin)
	_refresh_all_cells()
	_refresh_board_processing()
	current_path_feedback.emit(
		tr("TXT_0442") % (group_id + 1)
	)
	state_changed.emit(game_state)


func _register_current_reveals(newly_revealed: int) -> void:
	if newly_revealed <= 0 or current_flow_interval <= 0 \
			or current_paths.is_empty() or game_state != GameState.PLAYING:
		return
	if not _current_flow_started:
		_current_flow_started = true
		current_reveals_until_flow = current_flow_interval
		current_path_feedback.emit(
			tr("TXT_0422")
			% current_reveals_until_flow
		)
		_refresh_current_endpoint_cells()
		return
	current_reveals_until_flow -= newly_revealed
	if current_reveals_until_flow <= 0:
		while current_reveals_until_flow <= 0:
			current_reveals_until_flow += current_flow_interval
		_start_current_drift()
	else:
		current_path_feedback.emit(
			tr("TXT_0420")
			% current_reveals_until_flow
		)
	_refresh_current_endpoint_cells()


func _start_current_drift() -> void:
	if _current_drift_active or game_state != GameState.PLAYING:
		return
	var moves := _build_current_drift_moves()
	_current_drift_active = true
	_current_drift_progress = 0.0
	_current_drift_generation += 1
	var generation := _current_drift_generation
	for path_value in current_paths:
		for cell_value in path_value:
			var cell_index := int(cell_value)
			if _is_valid_index(cell_index) and not _is_tidal_cell_locked(cell_index):
				cell_nodes[cell_index].set_current_path_emphasized(true)
	_refresh_all_cells()
	_refresh_current_line_visibility()
	current_path_feedback.emit(tr("TXT_0423"))
	_current_drift_tween = create_tween()
	_current_drift_tween.tween_method(
		_set_current_drift_progress,
		0.0,
		1.0,
		OCEAN_CURRENT_FLOW_DURATION
	).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_current_drift_tween.tween_callback(_apply_current_drift.bind(moves, generation))


func _build_current_drift_moves() -> Array[Vector2i]:
	var moves: Array[Vector2i] = []
	var working_mines: Array[bool] = mines.duplicate()
	var handled_cells: Dictionary = {}
	for path_value in current_paths:
		var segment: Array[int] = []
		for cell_value in path_value:
			var cell_index := int(cell_value)
			if not _is_valid_index(cell_index) or handled_cells.has(cell_index):
				_append_current_segment_moves(segment, working_mines, moves)
				segment.clear()
				continue
			handled_cells[cell_index] = true
			if _is_tidal_cell_locked(cell_index) or flagged[cell_index] \
					or obstacles[cell_index] or pollution_nodes[cell_index]:
				_append_current_segment_moves(segment, working_mines, moves)
				segment.clear()
				continue
			if not revealed[cell_index]:
				segment.append(cell_index)
		_append_current_segment_moves(segment, working_mines, moves)
	return moves


func _append_current_segment_moves(
	segment: Array[int],
	working_mines: Array[bool],
	moves: Array[Vector2i]
) -> void:
	if segment.size() < 2:
		return
	for position_index in range(segment.size() - 2, -1, -1):
		var source := segment[position_index]
		var target := segment[position_index + 1]
		if not working_mines[source] or working_mines[target]:
			continue
		working_mines[source] = false
		working_mines[target] = true
		moves.append(Vector2i(source, target))


func _set_current_drift_progress(value: float) -> void:
	_current_drift_progress = clampf(value, 0.0, 1.0)
	_refresh_current_line_visibility()


func _apply_current_drift(moves: Array[Vector2i], generation: int) -> void:
	if generation != _current_drift_generation or not _current_drift_active:
		return
	var previous_counts: Array[int] = adjacent_counts.duplicate()
	var moved_count := 0
	for move in moves:
		var source := move.x
		var target := move.y
		if not mines[source] or mines[target] or revealed[target] or flagged[target]:
			continue
		mines[source] = false
		mines[target] = true
		moved_count += 1
	_calculate_adjacent_counts()
	_refresh_pollution_nodes()
	_advance_tidal_zone_if_complete()
	for cell_index in cell_count:
		if revealed[cell_index] and previous_counts[cell_index] != adjacent_counts[cell_index]:
			cell_nodes[cell_index].play_current_number_update()
	_refresh_all_cells()
	_refresh_current_endpoint_cells()
	if moved_count > 0:
		current_path_feedback.emit(
			tr("TXT_0421")
			% [moved_count, current_reveals_until_flow]
		)
	else:
		current_path_feedback.emit(
			tr("TXT_0424")
			% current_reveals_until_flow
		)
	_current_drift_tween = create_tween()
	_current_drift_tween.tween_interval(0.46)
	_current_drift_tween.tween_callback(_finish_current_drift.bind(generation))


func _finish_current_drift(generation: int) -> void:
	if generation != _current_drift_generation:
		return
	_current_drift_active = false
	_current_drift_progress = 0.0
	for cell in cell_nodes:
		cell.set_current_path_emphasized(false)
	if _hovered_current_path >= 0 and _hovered_current_path < current_paths.size():
		for cell_value in current_paths[_hovered_current_path]:
			cell_nodes[int(cell_value)].set_current_path_emphasized(true)
	_refresh_current_line_visibility()
	_refresh_all_cells()


func _on_current_endpoint_hover(cell_index: int, hovered: bool) -> void:
	if _current_drift_active:
		return
	var next_path := -1
	if hovered:
		for path_index in range(current_paths.size()):
			var path: Array = current_paths[path_index]
			if not path.is_empty() and int(path.back()) == cell_index:
				next_path = path_index
				break
	_hovered_current_path = next_path
	for cell in cell_nodes:
		cell.set_current_path_emphasized(false)
	if _hovered_current_path >= 0:
		for cell_value in current_paths[_hovered_current_path]:
			cell_nodes[int(cell_value)].set_current_path_emphasized(true)
	_refresh_current_line_visibility()


func _on_cell_scan_requested(cell_index: int) -> void:
	if scan_target_mode:
		scan_target_requested.emit(cell_index)


func _on_cell_scan_cancel_requested() -> void:
	if scan_target_mode:
		scan_cancel_requested.emit()


func _validate_handmade_geometry() -> void:
	assert(row_count > 0 and column_count > 0, "The handmade board requires a non-empty grid.")
	if level_number == 1:
		assert(
			not LEVEL_ONE_CELL_ROTATIONS.is_empty()
			and LEVEL_ONE_CELL_OFFSETS.size() == LEVEL_ONE_CELL_ROTATIONS.size(),
			"Level 1 opening board needs consistent placement variations."
		)
	var surface := get_node_or_null("CellSurfaceHost") as Control
	assert(is_instance_valid(surface), "The handmade board requires CellSurfaceHost.")
	assert(
		surface.size.x > 0.0 and surface.size.y > 0.0,
		"CellSurfaceHost requires a positive editable size."
	)


func _layout_cells() -> void:
	if topology == HEX_TOPOLOGY:
		_layout_hex_cells()
	else:
		_layout_handmade_cells()


func _layout_handmade_cells() -> void:
	if not is_instance_valid(_handmade_surface):
		return
	if cell_nodes.size() != row_count * column_count or size.x <= 0.0 or size.y <= 0.0:
		return

	var play_rect := Rect2(Vector2.ZERO, _handmade_surface.size)
	var slot_size := play_rect.size / Vector2(column_count, row_count)
	for cell_index in cell_nodes.size():
		var row := int(cell_index / column_count)
		var column := cell_index % column_count
		var slot_rect := Rect2(
			play_rect.position + Vector2(column, row) * slot_size,
			slot_size
		)
		var fill_ratio := 1.0 if obstacles[cell_index] else LEVEL_ONE_CELL_SLOT_FILL
		var side := minf(slot_rect.size.x, slot_rect.size.y) * fill_ratio
		var cell_size := Vector2(side, side)
		var placement_offset := Vector2.ZERO
		var rotation_degrees := 0.0
		if level_number == 1 and not LEVEL_ONE_CELL_OFFSETS.is_empty():
			var variation_index := cell_index % LEVEL_ONE_CELL_OFFSETS.size()
			placement_offset = LEVEL_ONE_CELL_OFFSETS[variation_index] * slot_size
			rotation_degrees = LEVEL_ONE_CELL_ROTATIONS[variation_index]
		var cell := cell_nodes[cell_index]
		cell.position = slot_rect.position + (slot_rect.size - cell_size) * 0.5 + placement_offset
		cell.size = cell_size
		cell.pivot_offset = cell_size * 0.5
		cell.rotation = deg_to_rad(rotation_degrees)
		cell.add_theme_font_size_override("font_size", clampi(roundi(side * 0.42), 10, 30))
		cell.add_theme_constant_override("outline_size", clampi(roundi(side * 0.04), 1, 3))
	var grid_overlay := get_node_or_null("HandmadeGridOverlay") as Control
	if grid_overlay != null and grid_overlay.has_method("configure_grid"):
		grid_overlay.call("configure_grid", column_count, row_count)
	_layout_boss_tree_overlay()
	queue_redraw()


func _layout_hex_cells() -> void:
	if not is_instance_valid(_handmade_surface):
		return
	if cell_nodes.size() != row_count * column_count:
		return
	var surface_size := _handmade_surface.size
	if surface_size.x <= 0.0 or surface_size.y <= 0.0:
		return

	var width_factor := HEX_HORIZONTAL_FACTOR * (
		float(column_count) + (0.5 if row_count > 1 else 0.0)
	)
	var height_factor := 2.0 + 1.5 * float(maxi(row_count - 1, 0))
	var radius := minf(surface_size.x / width_factor, surface_size.y / height_factor)
	var hex_size := Vector2(HEX_HORIZONTAL_FACTOR * radius, 2.0 * radius)
	var used_size := Vector2(
		width_factor * radius,
		height_factor * radius
	)
	var origin := (surface_size - used_size) * 0.5

	for cell_index in cell_nodes.size():
		var row := int(cell_index / column_count)
		var column := cell_index % column_count
		var row_shift := hex_size.x * 0.5 if row % 2 == 1 else 0.0
		var cell := cell_nodes[cell_index]
		cell.position = origin + Vector2(
			float(column) * hex_size.x + row_shift,
			float(row) * radius * 1.5
		)
		cell.size = hex_size
		cell.pivot_offset = hex_size * 0.5
		cell.rotation = 0.0
		cell.set_hex_fill_ratio(
			OCEAN_REEF_CELL_FILL
			if _cell_touches_reef(cell_index)
			else HEX_CELL_FILL
		)
		cell.add_theme_font_size_override(
			"font_size",
			clampi(roundi(radius * 0.72), 11, 30)
		)
		cell.add_theme_constant_override("outline_size", 2)
	_layout_reef_line_nodes(radius)
	_layout_current_line_nodes(radius)
	_layout_mobile_current_overlay()
	_layout_drifting_mine_overlay()
	_update_ocean_paper_geometry()
	queue_redraw()


func _layout_mobile_current_overlay() -> void:
	if not mobile_current_enabled or _mobile_current_cells.size() != mobile_current_shape.size() \
			or not is_instance_valid(_handmade_surface):
		return
	var water_points := PackedVector2Array()
	for local_index in mobile_current_shape.size():
		var board_index := _mobile_current_board_index(local_index)
		if not _is_valid_index(board_index):
			continue
		var base_cell := cell_nodes[board_index]
		var mobile_cell := _mobile_current_cells[local_index]
		mobile_cell.position = base_cell.position
		mobile_cell.size = base_cell.size
		mobile_cell.rotation = base_cell.rotation
		mobile_cell.pivot_offset = base_cell.pivot_offset
		var group_id := _mobile_current_group_for_local(local_index)
		mobile_cell.visible = group_id >= 0
		var center := mobile_cell.position + mobile_cell.size * 0.5
		var cell_radius := minf(
			mobile_cell.size.y * 0.51,
			mobile_cell.size.x / HEX_HORIZONTAL_FACTOR * 1.01
		)
		for point_index in 6:
			var angle := deg_to_rad(-90.0 + float(point_index) * 60.0)
			water_points.append(center + Vector2(cos(angle), sin(angle)) * cell_radius)
	if is_instance_valid(_mobile_current_water):
		_mobile_current_water.visible = false
	var minimum_row := row_count - 1
	var maximum_row := 0
	for offset in mobile_current_shape:
		minimum_row = mini(minimum_row, mobile_current_start_position.y + offset.y)
		maximum_row = maxi(maximum_row, mobile_current_start_position.y + offset.y)
	var top_index := minimum_row * column_count + mobile_current_end_column
	var bottom_index := maximum_row * column_count + mobile_current_end_column
	if is_instance_valid(_mobile_current_boundary) and _is_valid_index(top_index) \
			and _is_valid_index(bottom_index):
		var top_cell := cell_nodes[top_index]
		var bottom_cell := cell_nodes[bottom_index]
		var boundary_x := top_cell.position.x + top_cell.size.x * 0.90
		var boundary_top := top_cell.position.y - top_cell.size.y * 0.12
		var boundary_bottom := bottom_cell.position.y + bottom_cell.size.y * 1.12
		_layout_mine_stop_line(
			_mobile_current_boundary,
			boundary_x,
			boundary_top,
			boundary_bottom,
			top_cell.size.x
		)
		_mobile_current_boundary.visible = not mobile_current_resolved
		if is_instance_valid(_mobile_current_boundary_label):
			_mobile_current_boundary_label.position = Vector2(
				boundary_x - 34.0,
				top_cell.position.y - 28.0
			)
			_mobile_current_boundary_label.size = Vector2(68.0, 24.0)
			_mobile_current_boundary_label.visible = not mobile_current_resolved


func _layout_mine_stop_line(
	line_art: TextureRect,
	center_x: float,
	top_y: float,
	bottom_y: float,
	_cell_width: float
) -> void:
	var line_height := maxf(1.0, bottom_y - top_y)
	var texture_aspect := 0.12
	if line_art.texture != null and line_art.texture.get_height() > 0:
		texture_aspect = (
			float(line_art.texture.get_width())
			/ float(line_art.texture.get_height())
		)
	var line_width := line_height * texture_aspect
	line_art.position = Vector2(center_x - line_width * 0.5, top_y)
	line_art.size = Vector2(line_width, line_height)


func _layout_drifting_mine_overlay() -> void:
	if not drifting_mine_enabled or cell_nodes.size() != cell_count:
		return
	var boundary_index := drifting_mine_position.y * column_count + drifting_mine_end_column
	if not _is_valid_index(boundary_index):
		return
	var boundary_cell := cell_nodes[boundary_index]
	var boundary_x := boundary_cell.position.x + boundary_cell.size.x * 0.90
	if is_instance_valid(_drifting_mine_boundary):
		_layout_mine_stop_line(
			_drifting_mine_boundary,
			boundary_x,
			boundary_cell.position.y - boundary_cell.size.y * 1.25,
			boundary_cell.position.y + boundary_cell.size.y * 2.25,
			boundary_cell.size.x
		)
		_drifting_mine_boundary.visible = not drifting_mine_resolved
	if is_instance_valid(_drifting_mine_boundary_label):
		_drifting_mine_boundary_label.position = Vector2(
			boundary_x - 34.0,
			boundary_cell.position.y - boundary_cell.size.y * 1.65
		)
		_drifting_mine_boundary_label.size = Vector2(68.0, 24.0)
		_drifting_mine_boundary_label.visible = not drifting_mine_resolved


func _layout_reef_line_nodes(radius: float) -> void:
	if (
		_reef_line_nodes.size() != reef_segments.size()
		or not is_instance_valid(_handmade_surface)
	):
		return
	for segment_index in reef_segments.size():
		var segment: Dictionary = reef_segments[segment_index]
		var divider_column := int(segment["divider"])
		var start_row := int(segment["start_row"])
		var end_row := int(segment["end_row"])
		var path_points := PackedVector2Array()
		for row in range(start_row, end_row + 1):
			var left_points := _full_hex_points(
				cell_nodes[row * column_count + divider_column]
			)
			var right_points := _full_hex_points(
				cell_nodes[row * column_count + divider_column + 1]
			)
			var top_point := (
				(left_points[1] + right_points[5]) * 0.5
				- _handmade_surface.position
			)
			var bottom_point := (
				(left_points[2] + right_points[4]) * 0.5
				- _handmade_surface.position
			)
			path_points.append(top_point)
			path_points.append(bottom_point)
		var reef_line := _reef_line_nodes[segment_index]
		reef_line.points = path_points
		reef_line.width = radius * OCEAN_REEF_GAP_FACTOR * 0.72


func _layout_current_line_nodes(radius: float) -> void:
	if (
		_current_line_nodes.size() != current_paths.size()
		or _current_arrow_nodes.size() != current_paths.size()
	):
		return
	for path_index in current_paths.size():
		var path: Array = current_paths[path_index]
		var control_points := PackedVector2Array()
		for cell_value in path:
			var cell_index := int(cell_value)
			if not _is_valid_index(cell_index):
				continue
			var cell := cell_nodes[cell_index]
			control_points.append(cell.position + cell.size * 0.5)

		var offset_points := PackedVector2Array()
		for point_index in control_points.size():
			var previous_point := control_points[maxi(0, point_index - 1)]
			var next_point := control_points[mini(control_points.size() - 1, point_index + 1)]
			var tangent := (next_point - previous_point).normalized()
			var normal := Vector2(-tangent.y, tangent.x)
			offset_points.append(
				control_points[point_index]
				+ normal * radius * OCEAN_CURRENT_OFFSET_FACTOR
			)
		var smooth_points := _smooth_current_points(offset_points)
		var line_entry: Dictionary = _current_line_nodes[path_index]
		var wash_line := line_entry["wash"] as Line2D
		var ink_line := line_entry["ink"] as Line2D
		wash_line.points = smooth_points
		wash_line.width = radius * 0.30
		ink_line.points = smooth_points
		ink_line.width = maxf(1.5, radius * 0.075)

		var arrow := _current_arrow_nodes[path_index]
		if smooth_points.size() < 3:
			arrow.visible = false
			continue
		var arrow_index := clampi(
			roundi(float(smooth_points.size() - 1) * 0.64),
			1,
			smooth_points.size() - 2
		)
		var arrow_tangent := (
			smooth_points[arrow_index + 1] - smooth_points[arrow_index - 1]
		).normalized()
		var arrow_length := radius * 0.34
		var arrow_half_height := radius * 0.13
		arrow.polygon = PackedVector2Array([
			Vector2(arrow_length * 0.58, 0.0),
			Vector2(-arrow_length * 0.42, -arrow_half_height),
			Vector2(-arrow_length * 0.12, 0.0),
			Vector2(-arrow_length * 0.42, arrow_half_height),
		])
		arrow.position = smooth_points[arrow_index]
		arrow.rotation = arrow_tangent.angle()
		arrow.visible = true
	_refresh_current_line_visibility()


func _smooth_current_points(points: PackedVector2Array) -> PackedVector2Array:
	if points.size() < 3:
		return points
	var smooth_points := PackedVector2Array()
	var samples_per_segment := 6
	for segment_index in points.size() - 1:
		var point_0 := points[maxi(0, segment_index - 1)]
		var point_1 := points[segment_index]
		var point_2 := points[segment_index + 1]
		var point_3 := points[mini(points.size() - 1, segment_index + 2)]
		for sample_index in samples_per_segment:
			var t := float(sample_index) / float(samples_per_segment)
			var t_squared := t * t
			var t_cubed := t_squared * t
			smooth_points.append(
				0.5 * (
					2.0 * point_1
					+ (-point_0 + point_2) * t
					+ (2.0 * point_0 - 5.0 * point_1 + 4.0 * point_2 - point_3)
					* t_squared
					+ (-point_0 + 3.0 * point_1 - 3.0 * point_2 + point_3)
					* t_cubed
				)
			)
	smooth_points.append(points[points.size() - 1])
	return smooth_points


func _refresh_current_line_visibility() -> void:
	for path_index in mini(current_paths.size(), _current_line_nodes.size()):
		var path: Array = current_paths[path_index]
		var path_locked := (
			not path.is_empty()
			and _is_tidal_cell_locked(int(path[0]))
		)
		var line_entry: Dictionary = _current_line_nodes[path_index]
		var wash_line := line_entry["wash"] as Line2D
		var ink_line := line_entry["ink"] as Line2D
		var wash_color := OCEAN_CURRENT_WASH_COLOR
		var ink_color := OCEAN_CURRENT_INK_COLOR
		if _current_drift_active and not path_locked:
			var pulse := 0.55 + sin(_current_drift_progress * PI) * 0.45
			wash_color = OCEAN_CURRENT_WASH_COLOR.lerp(
				OCEAN_CURRENT_FLOW_WASH_COLOR,
				pulse
			)
			ink_color = OCEAN_CURRENT_INK_COLOR.lerp(
				OCEAN_CURRENT_FLOW_INK_COLOR,
				pulse
			)
		elif path_index == _hovered_current_path:
			wash_color = Color(0.94, 0.79, 0.35, 0.58)
			ink_color = Color(0.16, 0.55, 0.61, 0.94)
		wash_line.default_color = wash_color
		ink_line.default_color = ink_color
		wash_line.visible = not path_locked
		ink_line.visible = not path_locked
		if path_index < _current_arrow_nodes.size():
			_current_arrow_nodes[path_index].color = ink_color
			_current_arrow_nodes[path_index].visible = not path_locked


func _update_ocean_paper_geometry() -> void:
	ocean_hex_bounds = Rect2()
	ocean_paper_rect = Rect2()
	ocean_shared_edge_count = 0
	_ocean_shared_edges.clear()
	if topology != HEX_TOPOLOGY or cell_nodes.is_empty() or not is_instance_valid(_handmade_surface):
		return

	var edge_records: Dictionary = {}
	var has_bounds := false
	for cell in cell_nodes:
		var points := _full_hex_points(cell)
		for point in points:
			if not has_bounds:
				ocean_hex_bounds = Rect2(point, Vector2.ZERO)
				has_bounds = true
			else:
				ocean_hex_bounds = ocean_hex_bounds.expand(point)
		for point_index in 6:
			var edge_start := points[point_index]
			var edge_end := points[(point_index + 1) % 6]
			var key := _ocean_edge_key(edge_start, edge_end)
			if edge_records.has(key):
				var record: Dictionary = edge_records[key]
				record["count"] = int(record["count"]) + 1
				edge_records[key] = record
			else:
				edge_records[key] = {
					"start": edge_start,
					"end": edge_end,
					"count": 1,
				}

	for record_value in edge_records.values():
		var record: Dictionary = record_value
		if int(record["count"]) != 2:
			continue
		var edge_start: Vector2 = record["start"]
		var edge_end: Vector2 = record["end"]
		_ocean_shared_edges.append(PackedVector2Array([edge_start, edge_end]))
	ocean_shared_edge_count = _ocean_shared_edges.size()

	var safe_rect := _handmade_play_rect()
	if safe_rect.size.x <= 0.0 or safe_rect.size.y <= 0.0:
		return
	var paper_size := Vector2(
		minf(
			ocean_hex_bounds.size.x + OCEAN_BOARD_PAPER_MARGIN.x * 2.0,
			safe_rect.size.x
		),
		minf(
			ocean_hex_bounds.size.y + OCEAN_BOARD_PAPER_MARGIN.y * 2.0,
			safe_rect.size.y
		)
	)
	var paper_position := ocean_hex_bounds.get_center() - paper_size * 0.5
	paper_position.x = clampf(
		paper_position.x,
		safe_rect.position.x,
		safe_rect.end.x - paper_size.x
	)
	paper_position.y = clampf(
		paper_position.y,
		safe_rect.position.y,
		safe_rect.end.y - paper_size.y
	)
	ocean_paper_rect = Rect2(paper_position, paper_size)


func _full_hex_points(cell: MineCell) -> PackedVector2Array:
	var points := PackedVector2Array()
	var center := _handmade_surface.position + cell.position + cell.size * 0.5
	var radius := minf(cell.size.y * 0.5, cell.size.x / HEX_HORIZONTAL_FACTOR)
	for point_index in 6:
		var angle := deg_to_rad(-90.0 + float(point_index) * 60.0)
		points.append(center + Vector2(cos(angle), sin(angle)) * radius)
	return points


func _ocean_edge_key(edge_start: Vector2, edge_end: Vector2) -> String:
	var start_key := Vector2i(roundi(edge_start.x * 10.0), roundi(edge_start.y * 10.0))
	var end_key := Vector2i(roundi(edge_end.x * 10.0), roundi(edge_end.y * 10.0))
	if start_key.x > end_key.x or (start_key.x == end_key.x and start_key.y > end_key.y):
		var swap := start_key
		start_key = end_key
		end_key = swap
	return "%d:%d|%d:%d" % [start_key.x, start_key.y, end_key.x, end_key.y]


func _handmade_play_rect() -> Rect2:
	if not is_instance_valid(_handmade_surface):
		return Rect2()
	return Rect2(_handmade_surface.position, _handmade_surface.size)


func _ocean_paper_points() -> PackedVector2Array:
	var rect := ocean_paper_rect
	var cut := minf(
		OCEAN_BOARD_CORNER_CUT,
		minf(rect.size.x, rect.size.y) * 0.16
	)
	return PackedVector2Array([
		rect.position + Vector2(cut, 0.0),
		Vector2(rect.end.x - cut, rect.position.y),
		Vector2(rect.end.x, rect.position.y + cut),
		Vector2(rect.end.x, rect.end.y - cut),
		Vector2(rect.end.x - cut, rect.end.y),
		Vector2(rect.position.x + cut, rect.end.y),
		Vector2(rect.position.x, rect.end.y - cut),
		Vector2(rect.position.x, rect.position.y + cut),
	])


func _draw_ocean_paper() -> void:
	if ocean_paper_rect.size.x <= 0.0 or ocean_paper_rect.size.y <= 0.0:
		return
	if OCEAN_BOARD_PAPER_COLOR.a > 0.0 or OCEAN_BOARD_PAPER_EDGE.a > 0.0:
		var paper_points := _ocean_paper_points()
		if OCEAN_BOARD_PAPER_COLOR.a > 0.0:
			draw_colored_polygon(paper_points, OCEAN_BOARD_PAPER_COLOR)
		if OCEAN_BOARD_PAPER_EDGE.a > 0.0:
			var paper_outline := paper_points.duplicate()
			paper_outline.append(paper_points[0])
			draw_polyline(paper_outline, OCEAN_BOARD_PAPER_EDGE, 1.5, true)
	for edge in _ocean_shared_edges:
		draw_dashed_line(
			edge[0],
			edge[1],
			OCEAN_BOARD_CREASE_COLOR,
			1.5,
			5.5,
			true,
			true
		)


func _draw() -> void:
	if row_count <= 0 or column_count <= 0:
		return
	if topology == HEX_TOPOLOGY:
		_draw_ocean_paper()
		return
	if level_number < 1 or level_number > 7:
		return
	var play_rect := _handmade_play_rect()
	var paper_rect := play_rect
	draw_rect(paper_rect, LAND_BOARD_PAPER_COLOR, true)
	if has_node("HandmadeGridOverlay"):
		return
	draw_dashed_line(
		paper_rect.position,
		Vector2(paper_rect.end.x, paper_rect.position.y),
		LAND_BOARD_PAPER_EDGE,
		1.6,
		7.0,
		true,
		true
	)
	draw_dashed_line(
		Vector2(paper_rect.end.x, paper_rect.position.y),
		paper_rect.end,
		LAND_BOARD_PAPER_EDGE,
		1.6,
		7.0,
		true,
		true
	)
	draw_dashed_line(
		paper_rect.end,
		Vector2(paper_rect.position.x, paper_rect.end.y),
		LAND_BOARD_PAPER_EDGE,
		1.6,
		7.0,
		true,
		true
	)
	draw_dashed_line(
		Vector2(paper_rect.position.x, paper_rect.end.y),
		paper_rect.position,
		LAND_BOARD_PAPER_EDGE,
		1.6,
		7.0,
		true,
		true
	)
	var slot_size := play_rect.size / Vector2(column_count, row_count)
	for column in range(1, column_count):
		var x := play_rect.position.x + slot_size.x * column
		var line_start := Vector2(x, play_rect.position.y + 3.0)
		var line_end := Vector2(x, play_rect.end.y - 3.0)
		draw_line(
			line_start - Vector2(0.9, 0.0),
			line_end - Vector2(0.9, 0.0),
			LAND_BOARD_CREASE_LIGHT,
			2.2,
			true
		)
		draw_dashed_line(
			line_start,
			line_end,
			LAND_BOARD_CREASE_GREEN,
			1.3,
			5.5,
			true,
			true
		)
	for row in range(1, row_count):
		var y := play_rect.position.y + slot_size.y * row
		var line_start := Vector2(play_rect.position.x + 3.0, y)
		var line_end := Vector2(play_rect.end.x - 3.0, y)
		draw_line(
			line_start - Vector2(0.0, 0.9),
			line_end - Vector2(0.0, 0.9),
			LAND_BOARD_CREASE_LIGHT,
			2.2,
			true
		)
		draw_dashed_line(
			line_start,
			line_end,
			LAND_BOARD_CREASE_GREEN,
			1.3,
			5.5,
			true,
			true
		)
	draw_rect(play_rect.grow(-1.5), LAND_BOARD_PAPER_EDGE, false, 1.2, true)


func _apply_opening_assist(cell_index: int) -> void:
	var protected_cells: Array[int] = [cell_index]
	if (
		opening_assist_mode == OpeningAssist.OPEN_REGION
		and not _is_near_reef_expansion_boundary(cell_index)
	):
		protected_cells.append_array(_get_neighbors(cell_index))

	var relocated_core_count := 0
	var relocated_core_bands: Array[int] = []
	var relocated_core_boundary_pairs: Array = []
	for protected_index in protected_cells:
		if mines[protected_index] and not flagged[protected_index]:
			mines[protected_index] = false
			relocated_core_count += 1
			relocated_core_bands.append(_reef_band_index(protected_index))
			relocated_core_boundary_pairs.append(
				_reef_boundary_pair_for_cell(protected_index)
			)
	if relocated_core_count == 0:
		return

	var relocation_candidates: Array[int] = []
	for candidate_index in cell_count:
		if (
			not mines[candidate_index]
			and not revealed[candidate_index]
			and (not mobile_current_enabled or not mobile_current_route_cells[candidate_index])
			and (not drifting_mine_enabled or not drifting_mine_route_cells[candidate_index])
			and not obstacles[candidate_index]
			and not pollution_nodes[candidate_index]
			and not protected_cells.has(candidate_index)
		):
			relocation_candidates.append(candidate_index)
	for index in range(relocation_candidates.size() - 1, 0, -1):
		var swap_index := _random.randi_range(0, index)
		var temporary := relocation_candidates[index]
		relocation_candidates[index] = relocation_candidates[swap_index]
		relocation_candidates[swap_index] = temporary
	assert(
		relocation_candidates.size() >= relocated_core_count,
		"Opening assistance requires enough unprotected cells for relocated cores."
	)
	var relocated_count := 0
	while relocated_count < relocated_core_count:
		var selected_index := -1
		var required_boundary_pair: Array = relocated_core_boundary_pairs[relocated_count]
		var required_band := (
			relocated_core_bands[relocated_count]
			if (
				topology == HEX_TOPOLOGY
				and not reef_dividers.is_empty()
				and required_boundary_pair.is_empty()
			)
			else -1
		)
		for strict_pass_val in [true, false]:
			var strict_pass := bool(strict_pass_val)
			if not strict_pass and selected_index >= 0:
				break
			var use_boss_constraints: bool = strict_pass and boss_level and topology != HEX_TOPOLOGY
			for relocation_index in relocation_candidates:
				if (
					mines[relocation_index]
					or _would_complete_four_core_square(relocation_index)
					or (
						use_boss_constraints
						and _would_exceed_boss_root_mine_cap(relocation_index)
					)
					or (
						required_band >= 0
						and _reef_band_index(relocation_index) != required_band
					)
					or (
						not required_boundary_pair.is_empty()
						and not required_boundary_pair.has(relocation_index)
					)
					or (
						required_boundary_pair.is_empty()
						and not _reef_boundary_pair_for_cell(relocation_index).is_empty()
					)
				):
					continue
				if use_boss_constraints:
					mines[relocation_index] = true
					var connected := _are_safe_cells_connected()
					mines[relocation_index] = false
					if not connected:
						continue
				if not flagged[relocation_index]:
					selected_index = relocation_index
					break
				# A preplaced flag may be the only legal destination across a reef.
				selected_index = relocation_index
			if selected_index >= 0:
				break
		assert(selected_index >= 0, "Opening assistance needs a valid relocation position.")
		mines[selected_index] = true
		relocated_count += 1
	assert(
		relocated_count == relocated_core_count,
		"Opening assistance must relocate every protected core."
	)
	_ensure_current_paths_have_cores(protected_cells)
	_reset_array(adjacent_counts, 0)
	_calculate_adjacent_counts()
	_calculate_mobile_current_adjacent_counts()
	_refresh_current_endpoint_cells()
	assert(
		mines.count(true) == _base_core_count(),
		"Opening assistance must preserve the base core count."
	)


func _ensure_current_paths_have_cores(excluded_cells: Array[int] = []) -> void:
	if current_paths.is_empty():
		return
	for path_value in current_paths:
		var path: Array = path_value
		var path_has_core := false
		for cell_value in path:
			if mines[int(cell_value)]:
				path_has_core = true
				break
		if path_has_core or path.is_empty():
			continue

		var placed_path_core := false
		var target_offset := _random.randi_range(0, path.size() - 1)
		for target_step in path.size():
			var target_index := int(path[(target_offset + target_step) % path.size()])
			if (
				mines[target_index]
				or obstacles[target_index]
				or pollution_nodes[target_index]
				or excluded_cells.has(target_index)
				or not _reef_boundary_pair_for_cell(target_index).is_empty()
			):
				continue
			var source_offset := _random.randi_range(0, cell_count - 1)
			for source_step in cell_count:
				var source_index := (source_offset + source_step) % cell_count
				if (
					not mines[source_index]
					or not _reef_boundary_pair_for_cell(source_index).is_empty()
					or _is_cell_in_current_path(source_index)
					or (
						not reef_dividers.is_empty()
						and _reef_band_index(source_index) != _reef_band_index(target_index)
					)
					or (
						tidal_zone_count > 0
						and tidal_zone_indices[source_index] != tidal_zone_indices[target_index]
					)
				):
					continue
				mines[source_index] = false
				mines[target_index] = true
				placed_path_core = true
				break
			if placed_path_core:
				break
		assert(placed_path_core, "Each current path needs at least one pollution core.")


func _is_cell_in_current_path(cell_index: int) -> bool:
	for path_value in current_paths:
		var path: Array = path_value
		if path.has(cell_index):
			return true
	return false


func _reef_band_index(cell_index: int) -> int:
	var column := cell_index % column_count
	var band_index := 0
	for divider_column in reef_dividers:
		if column > divider_column:
			band_index += 1
	return band_index


func _place_balanced_ocean_cores(candidates: Array[int]) -> bool:
	if topology != HEX_TOPOLOGY or reef_dividers.is_empty():
		return false
	var band_candidates: Array = []
	for band_index in reef_dividers.size() + 1:
		band_candidates.append([])
	for candidate_index in candidates:
		band_candidates[_reef_band_index(candidate_index)].append(candidate_index)

	var band_targets: Array[int] = []
	var band_remainders: Array[float] = []
	var assigned_count := 0
	for band in band_candidates:
		var exact_target := float(core_count) * float(band.size()) / float(candidates.size())
		var base_target := floori(exact_target)
		band_targets.append(base_target)
		band_remainders.append(exact_target - float(base_target))
		assigned_count += base_target
	while assigned_count < core_count:
		var selected_band := -1
		var highest_remainder := -1.0
		for band_index in band_candidates.size():
			if (
				band_targets[band_index] >= band_candidates[band_index].size()
				or band_remainders[band_index] <= highest_remainder
			):
				continue
			selected_band = band_index
			highest_remainder = band_remainders[band_index]
		if selected_band < 0:
			return false
		band_targets[selected_band] += 1
		band_remainders[selected_band] = -1.0
		assigned_count += 1

	var placed_by_band: Array[int] = []
	for band_index in band_candidates.size():
		placed_by_band.append(0)

	var boundary_pairs := _reef_expansion_boundary_pairs()
	var boundary_safe_cells: Dictionary = {}
	var boundary_side_offset := _random.randi_range(0, 1)
	for pair_index in boundary_pairs.size():
		var pair: Array = boundary_pairs[pair_index]
		var preferred_position := (pair_index + boundary_side_offset) % 2
		var ordered_candidates := [
			int(pair[preferred_position]),
			int(pair[1 - preferred_position]),
		]
		for candidate_index in ordered_candidates:
			var band_index := _reef_band_index(candidate_index)
			if (
				mines[candidate_index]
				or placed_by_band[band_index] >= band_targets[band_index]
			):
				continue
			mines[candidate_index] = true
			placed_by_band[band_index] += 1
			for pair_cell_value in pair:
				var pair_cell := int(pair_cell_value)
				if pair_cell != candidate_index:
					boundary_safe_cells[pair_cell] = true
			break

	for band_index in band_candidates.size():
		var band: Array = band_candidates[band_index]
		for index in range(band.size() - 1, 0, -1):
			var swap_index := _random.randi_range(0, index)
			var temporary = band[index]
			band[index] = band[swap_index]
			band[swap_index] = temporary
		for candidate_value in band:
			if placed_by_band[band_index] >= band_targets[band_index]:
				break
			var candidate_index := int(candidate_value)
			if mines[candidate_index] or boundary_safe_cells.has(candidate_index):
				continue
			mines[candidate_index] = true
			placed_by_band[band_index] += 1
	return mines.count(true) == core_count


func _base_core_count() -> int:
	return core_count - mobile_current_core_count if mobile_current_enabled else core_count


func _place_mobile_current_cores() -> bool:
	if not mobile_current_enabled:
		return false
	mobile_current_mines.fill(false)
	var static_candidates: Array[int] = []
	for cell_index in cell_count:
		if obstacles[cell_index] or pollution_nodes[cell_index] \
				or mobile_current_route_cells[cell_index]:
			continue
		static_candidates.append(cell_index)
	var static_core_count := core_count - mobile_current_core_count
	if static_core_count < 0 or static_candidates.size() < static_core_count:
		return false
	for index in range(static_candidates.size() - 1, 0, -1):
		var swap_index := _random.randi_range(0, index)
		var temporary := static_candidates[index]
		static_candidates[index] = static_candidates[swap_index]
		static_candidates[swap_index] = temporary
	_reset_array(mines, false)
	for index in static_core_count:
		mines[static_candidates[index]] = true
	mobile_current_revealed.fill(false)
	mobile_current_flagged.fill(false)
	mobile_current_ever_flagged.fill(false)
	mobile_current_confirmed.fill(false)
	var placed_mobile_cores := 0
	var cores_per_group := int(mobile_current_core_count / mobile_current_group_count)
	var extra_core_groups := mobile_current_core_count % mobile_current_group_count
	for group_id in mobile_current_group_count:
		var group_candidates: Array[int] = []
		for local_index in mobile_current_shape.size():
			if _mobile_current_group_for_local(local_index) == group_id:
				group_candidates.append(local_index)
		for index in range(group_candidates.size() - 1, 0, -1):
			var swap_index := _random.randi_range(0, index)
			var temporary := group_candidates[index]
			group_candidates[index] = group_candidates[swap_index]
			group_candidates[swap_index] = temporary
		var group_core_target := cores_per_group + (1 if group_id < extra_core_groups else 0)
		if group_core_target <= 0 or group_core_target >= group_candidates.size():
			return false
		for candidate_index in group_core_target:
			mobile_current_mines[group_candidates[candidate_index]] = true
			placed_mobile_cores += 1
	return (
		mines.count(true) == static_core_count
		and mobile_current_mines.count(true) == mobile_current_core_count
	)


func _are_safe_cells_connected() -> bool:
	var total_safe := 0
	var start_cell := -1
	for i in cell_count:
		if obstacles[i] or pollution_nodes[i] or mines[i]:
			continue
		total_safe += 1
		if start_cell < 0:
			start_cell = i
	if total_safe <= 1:
		return true
	var visited: Array[bool] = []
	visited.resize(cell_count)
	visited.fill(false)
	var queue: Array[int] = [start_cell]
	visited[start_cell] = true
	var head := 0
	var use_fast_graph := (
		tidal_zone_count == 0
		and number_neighbor_indices.size() == cell_count
	)
	while head < queue.size():
		var cur := queue[head]
		head += 1
		if use_fast_graph:
			for n_raw in number_neighbor_indices[cur]:
				var n_idx := int(n_raw)
				if visited[n_idx] or obstacles[n_idx] or pollution_nodes[n_idx] or mines[n_idx]:
					continue
				visited[n_idx] = true
				queue.append(n_idx)
		else:
			for n_idx in _get_neighbors(cur):
				if visited[n_idx] or obstacles[n_idx] or pollution_nodes[n_idx] or mines[n_idx]:
					continue
				visited[n_idx] = true
				queue.append(n_idx)
	return queue.size() == total_safe


func _would_complete_four_core_square_at(cell_index: int) -> bool:
	if topology == HEX_TOPOLOGY or mines[cell_index]:
		return false
	var row := int(cell_index / column_count)
	var col := cell_index % column_count
	for dr in [-1, 0]:
		var r0: int = row + dr
		if r0 < 0 or r0 >= row_count - 1:
			continue
		for dc in [-1, 0]:
			var c0: int = col + dc
			if c0 < 0 or c0 >= column_count - 1:
				continue
			var tl := r0 * column_count + c0
			var tr := tl + 1
			var bl := tl + column_count
			var br := bl + 1
			if (
				(tl == cell_index or mines[tl] or pollution_nodes[tl])
				and (tr == cell_index or mines[tr] or pollution_nodes[tr])
				and (bl == cell_index or mines[bl] or pollution_nodes[bl])
				and (br == cell_index or mines[br] or pollution_nodes[br])
			):
				return true
	return false


func _may_disconnect_safe_cells(cell_index: int) -> bool:
	if number_neighbor_indices.size() != cell_count:
		return true
	var safe_neighbors: Array[int] = []
	for n_raw in number_neighbor_indices[cell_index]:
		var n_idx := int(n_raw)
		if obstacles[n_idx] or pollution_nodes[n_idx] or mines[n_idx]:
			continue
		safe_neighbors.append(n_idx)
	if safe_neighbors.size() <= 1:
		return false
	var visited_local: Array[bool] = []
	visited_local.resize(safe_neighbors.size())
	visited_local.fill(false)
	var queue: Array[int] = [0]
	visited_local[0] = true
	var head := 0
	while head < queue.size():
		var idx_a := queue[head]
		head += 1
		var cell_a := safe_neighbors[idx_a]
		var ra := int(cell_a / column_count)
		var ca := cell_a % column_count
		for idx_b in range(safe_neighbors.size()):
			if visited_local[idx_b]:
				continue
			var cell_b := safe_neighbors[idx_b]
			var rb := int(cell_b / column_count)
			var cb := cell_b % column_count
			if absi(ra - rb) <= 1 and absi(ca - cb) <= 1:
				visited_local[idx_b] = true
				queue.append(idx_b)
	return queue.size() < safe_neighbors.size()


func _would_exceed_boss_root_mine_cap(cell_index: int) -> bool:
	if boss_root_mine_cap < 0 or not boss_level or topology == HEX_TOPOLOGY:
		return false
	for g in pollution_node_count:
		var ring := _get_pollution_group_neighbor_indices(g)
		if not ring.has(cell_index):
			continue
		var ring_mines := 0
		for n_idx in ring:
			if mines[n_idx]:
				ring_mines += 1
		if ring_mines >= boss_root_mine_cap:
			return true
	return false


func _try_generate_boss_land_candidate(
	candidates: Array[int],
	cell_root_groups: Array
) -> Dictionary:
	_reset_array(mines, false)
	var shuffled: Array[int] = candidates.duplicate()
	for index in range(shuffled.size() - 1, 0, -1):
		var swap_index := _random.randi_range(0, index)
		var temporary := shuffled[index]
		shuffled[index] = shuffled[swap_index]
		shuffled[swap_index] = temporary
	var root_mine_counts: Array[int] = []
	root_mine_counts.resize(pollution_node_count)
	root_mine_counts.fill(0)
	var placed := 0
	var used_fallback := false
	for pass_idx in range(3):
		var enforce_cap := pass_idx == 0 and boss_root_mine_cap >= 0
		var enforce_connected := pass_idx <= 1
		for c in shuffled:
			if placed >= core_count:
				break
			if mines[c]:
				continue
			var groups: Array = cell_root_groups[c]
			if enforce_cap:
				var exceeds_cap := false
				for g_raw in groups:
					if root_mine_counts[int(g_raw)] >= boss_root_mine_cap:
						exceeds_cap = true
						break
				if exceeds_cap:
					continue
			if _would_complete_four_core_square_at(c):
				continue
			mines[c] = true
			if enforce_connected and _may_disconnect_safe_cells(c) and not _are_safe_cells_connected():
				mines[c] = false
				continue
			for g_raw in groups:
				root_mine_counts[int(g_raw)] += 1
			if pass_idx > 0:
				used_fallback = true
			placed += 1
		if placed == core_count:
			break
	return {
		"ok": placed == core_count and not _has_four_core_square(),
		"strict": not used_fallback,
	}


func _sim_reveal_boss_safe(
	start_index: int,
	playable: Array[bool],
	total_adj: Array[int],
	sim_revealed: Array[bool],
	sim_flagged: Array[bool],
	active_revealed: Array[int],
	in_active: Array[bool]
) -> int:
	if (
		not _is_valid_index(start_index)
		or not playable[start_index]
		or mines[start_index]
		or sim_revealed[start_index]
		or sim_flagged[start_index]
	):
		return 0
	var queue: Array[int] = [start_index]
	sim_revealed[start_index] = true
	if total_adj[start_index] > 0 and not in_active[start_index]:
		in_active[start_index] = true
		active_revealed.append(start_index)
	var newly_revealed := 1
	var head := 0
	while head < queue.size():
		var cur: int = queue[head]
		head += 1
		if total_adj[cur] > 0:
			continue
		for n_raw in number_neighbor_indices[cur]:
			var n_idx := int(n_raw)
			if (
				not playable[n_idx]
				or mines[n_idx]
				or sim_revealed[n_idx]
				or sim_flagged[n_idx]
			):
				continue
			sim_revealed[n_idx] = true
			if total_adj[n_idx] > 0 and not in_active[n_idx]:
				in_active[n_idx] = true
				active_revealed.append(n_idx)
			newly_revealed += 1
			queue.append(n_idx)
	return newly_revealed


func _evaluate_boss_land_solvability(max_guesses_cutoff: int = 999) -> Dictionary:
	var playable: Array[bool] = []
	playable.resize(cell_count)
	var hidden_adj: Array[int] = []
	hidden_adj.resize(cell_count)
	hidden_adj.fill(0)
	var total_adj: Array[int] = []
	total_adj.resize(cell_count)
	total_adj.fill(0)
	var total_safe := 0
	for i in range(cell_count):
		var is_playable := not obstacles[i] and not pollution_nodes[i]
		playable[i] = is_playable
		if is_playable and not mines[i]:
			total_safe += 1
	for i in range(cell_count):
		if not playable[i] or mines[i]:
			continue
		var h_count := 0
		var t_count := 0
		for n_raw in number_neighbor_indices[i]:
			var n_idx := int(n_raw)
			if mines[n_idx]:
				h_count += 1
				t_count += 1
			elif pollution_nodes[n_idx]:
				t_count += 1
		hidden_adj[i] = h_count
		total_adj[i] = t_count
	if total_safe <= 0:
		return {"guesses": 0, "opening_size": 0, "stall_mines": []}

	var start_cell := -1
	var best_opening := -1
	var zero_visited: Array[bool] = []
	zero_visited.resize(cell_count)
	zero_visited.fill(false)
	var comp_seen: Array[bool] = []
	comp_seen.resize(cell_count)
	comp_seen.fill(false)
	for i in range(cell_count):
		if not playable[i] or mines[i] or total_adj[i] != 0 or zero_visited[i]:
			continue
		var comp_queue: Array[int] = [i]
		var comp_touched: Array[int] = [i]
		comp_seen[i] = true
		zero_visited[i] = true
		var head := 0
		while head < comp_queue.size():
			var cur: int = comp_queue[head]
			head += 1
			if total_adj[cur] > 0:
				continue
			for n_raw in number_neighbor_indices[cur]:
				var n_idx := int(n_raw)
				if not playable[n_idx] or mines[n_idx] or comp_seen[n_idx]:
					continue
				comp_seen[n_idx] = true
				comp_touched.append(n_idx)
				if total_adj[n_idx] == 0:
					zero_visited[n_idx] = true
				comp_queue.append(n_idx)
		for t_idx in comp_touched:
			comp_seen[t_idx] = false
		if comp_touched.size() > best_opening:
			best_opening = comp_touched.size()
			start_cell = i
	if start_cell < 0:
		var best_hidden := 999
		var best_total := 999
		for i in range(cell_count):
			if not playable[i] or mines[i]:
				continue
			if (
				hidden_adj[i] < best_hidden
				or (hidden_adj[i] == best_hidden and total_adj[i] < best_total)
			):
				best_hidden = hidden_adj[i]
				best_total = total_adj[i]
				start_cell = i

	var sim_revealed: Array[bool] = []
	sim_revealed.resize(cell_count)
	sim_revealed.fill(false)
	var sim_flagged: Array[bool] = []
	sim_flagged.resize(cell_count)
	sim_flagged.fill(false)
	var active_revealed: Array[int] = []
	var in_active: Array[bool] = []
	in_active.resize(cell_count)
	in_active.fill(false)
	var sim_revealed_count := _sim_reveal_boss_safe(
		start_cell,
		playable,
		total_adj,
		sim_revealed,
		sim_flagged,
		active_revealed,
		in_active
	)
	var sim_flagged_count := 0
	var opening_size := sim_revealed_count
	var guesses := 0
	var first_stall_mines: Array[int] = []

	while sim_revealed_count < total_safe:
		var made_progress := true
		while made_progress and sim_revealed_count < total_safe:
			made_progress = false
			var frontier_cells: Array[int] = []
			var frontier_unknowns: Array = []
			var frontier_rem: Array[int] = []
			var next_active: Array[int] = []
			var scan_count := active_revealed.size()
			for idx in range(scan_count):
				var u := active_revealed[idx]
				var unknowns_u: Array[int] = []
				var flagged_u := 0
				for n_raw in number_neighbor_indices[u]:
					var n_idx := int(n_raw)
					if not playable[n_idx]:
						continue
					if sim_flagged[n_idx]:
						flagged_u += 1
					elif not sim_revealed[n_idx]:
						unknowns_u.append(n_idx)
				if unknowns_u.is_empty():
					in_active[u] = false
					continue
				var rem_u := hidden_adj[u] - flagged_u
				if rem_u == 0:
					for v in unknowns_u:
						if not sim_revealed[v] and not sim_flagged[v]:
							sim_revealed_count += _sim_reveal_boss_safe(
								v,
								playable,
								total_adj,
								sim_revealed,
								sim_flagged,
								active_revealed,
								in_active
							)
							made_progress = true
					in_active[u] = false
				elif rem_u == unknowns_u.size():
					for v in unknowns_u:
						if not sim_flagged[v]:
							sim_flagged[v] = true
							sim_flagged_count += 1
							made_progress = true
					in_active[u] = false
				else:
					next_active.append(u)
					frontier_cells.append(u)
					frontier_unknowns.append(unknowns_u)
					frontier_rem.append(rem_u)
			for k in range(scan_count, active_revealed.size()):
				next_active.append(active_revealed[k])
			active_revealed = next_active
			if made_progress:
				continue

			for a in range(frontier_cells.size()):
				var u := frontier_cells[a]
				var ru := int(u / column_count)
				var cu := u % column_count
				var unk_a: Array = frontier_unknowns[a]
				var rem_a := frontier_rem[a]
				for b in range(a + 1, frontier_cells.size()):
					var v := frontier_cells[b]
					var rv := int(v / column_count)
					var cv := v % column_count
					if absi(ru - rv) > 2 or absi(cu - cv) > 2:
						continue
					var unk_b: Array = frontier_unknowns[b]
					var only_a: Array[int] = []
					var only_b: Array[int] = []
					var shared_count := 0
					for x_raw in unk_a:
						var x := int(x_raw)
						if unk_b.has(x):
							shared_count += 1
						else:
							only_a.append(x)
					for y_raw in unk_b:
						var y := int(y_raw)
						if not unk_a.has(y):
							only_b.append(y)
					if shared_count == 0 or (only_a.is_empty() and only_b.is_empty()):
						continue
					var diff_ba := frontier_rem[b] - rem_a
					if diff_ba == only_b.size():
						for x in only_b:
							if not sim_flagged[x]:
								sim_flagged[x] = true
								sim_flagged_count += 1
								made_progress = true
						for x in only_a:
							if not sim_revealed[x] and not sim_flagged[x]:
								sim_revealed_count += _sim_reveal_boss_safe(
									x,
									playable,
									total_adj,
									sim_revealed,
									sim_flagged,
									active_revealed,
									in_active
								)
								made_progress = true
					elif -diff_ba == only_a.size():
						for x in only_a:
							if not sim_flagged[x]:
								sim_flagged[x] = true
								sim_flagged_count += 1
								made_progress = true
						for x in only_b:
							if not sim_revealed[x] and not sim_flagged[x]:
								sim_revealed_count += _sim_reveal_boss_safe(
									x,
									playable,
									total_adj,
									sim_revealed,
									sim_flagged,
									active_revealed,
									in_active
								)
								made_progress = true
					if made_progress:
						break
				if made_progress:
					break
			if made_progress:
				continue

			var unflagged_mines := core_count - sim_flagged_count
			var unknown_total := (total_safe - sim_revealed_count) + unflagged_mines
			if unknown_total > 0:
				if unflagged_mines == 0:
					for c in range(cell_count):
						if playable[c] and not mines[c] and not sim_revealed[c] and not sim_flagged[c]:
							sim_revealed_count += _sim_reveal_boss_safe(
								c,
								playable,
								total_adj,
								sim_revealed,
								sim_flagged,
								active_revealed,
								in_active
							)
							made_progress = true
				elif unflagged_mines == unknown_total:
					for c in range(cell_count):
						if playable[c] and not sim_revealed[c] and not sim_flagged[c]:
							sim_flagged[c] = true
							sim_flagged_count += 1
							made_progress = true

		if sim_revealed_count >= total_safe:
			break
		guesses += 1
		if guesses == 1:
			for u in active_revealed:
				for n_raw in number_neighbor_indices[u]:
					var n_idx := int(n_raw)
					if mines[n_idx] and not sim_flagged[n_idx] and not first_stall_mines.has(n_idx):
						first_stall_mines.append(n_idx)
			if first_stall_mines.is_empty():
				for c in range(cell_count):
					if mines[c] and not sim_flagged[c]:
						first_stall_mines.append(c)
		if guesses > max_guesses_cutoff:
			return {
				"guesses": guesses,
				"opening_size": opening_size,
				"stall_mines": first_stall_mines,
			}
		var best_adj_guess := -1
		var best_adj_score := 999
		var best_any_guess := -1
		var best_any_score := 999
		for c in range(cell_count):
			if not playable[c] or mines[c] or sim_revealed[c] or sim_flagged[c]:
				continue
			var touches_revealed := false
			for n_raw in number_neighbor_indices[c]:
				if sim_revealed[int(n_raw)]:
					touches_revealed = true
					break
			var score := total_adj[c]
			if touches_revealed and score < best_adj_score:
				best_adj_score = score
				best_adj_guess = c
			if score < best_any_score:
				best_any_score = score
				best_any_guess = c
		var guess_cell := best_adj_guess if best_adj_guess >= 0 else best_any_guess
		if guess_cell < 0:
			break
		sim_revealed_count += _sim_reveal_boss_safe(
			guess_cell,
			playable,
			total_adj,
			sim_revealed,
			sim_flagged,
			active_revealed,
			in_active
		)

	return {
		"guesses": guesses,
		"opening_size": opening_size,
		"stall_mines": first_stall_mines,
	}


func _place_boss_land_cores(candidates: Array[int]) -> bool:
	if not boss_level or topology == HEX_TOPOLOGY:
		return false
	const INITIAL_CANDIDATES := 16
	const MAX_REPAIRS := 32
	const IDEAL_OPENING_MIN := 5
	const IDEAL_OPENING_MAX := 44
	var cell_root_groups: Array = []
	for _i in range(cell_count):
		var empty_groups: Array[int] = []
		cell_root_groups.append(empty_groups)
	if boss_root_mine_cap >= 0:
		for g in range(pollution_node_count):
			var ring := _get_pollution_group_neighbor_indices(g)
			for n_idx in ring:
				cell_root_groups[n_idx].append(g)
	var best_mines: Array[bool] = []
	var best_strict := false
	var best_guesses := 999
	var best_opening_penalty := 999999
	var best_stall_mines: Array = []
	for _attempt in range(INITIAL_CANDIDATES):
		var gen := _try_generate_boss_land_candidate(candidates, cell_root_groups)
		if not bool(gen["ok"]):
			continue
		var is_strict := bool(gen["strict"])
		if best_strict and not is_strict:
			continue
		var cutoff := best_guesses if (not best_mines.is_empty() and is_strict == best_strict) else 999
		var eval := _evaluate_boss_land_solvability(cutoff)
		var guesses := int(eval["guesses"])
		var opening_size := int(eval["opening_size"])
		var opening_penalty := 0
		if opening_size < IDEAL_OPENING_MIN:
			opening_penalty = (IDEAL_OPENING_MIN - opening_size) * 4
		elif opening_size > IDEAL_OPENING_MAX:
			opening_penalty = opening_size - IDEAL_OPENING_MAX
		var better := (
			best_mines.is_empty()
			or (is_strict and not best_strict)
			or guesses < best_guesses
			or (guesses == best_guesses and opening_penalty < best_opening_penalty)
		)
		if better:
			best_mines = mines.duplicate()
			best_strict = is_strict
			best_guesses = guesses
			best_opening_penalty = opening_penalty
			best_stall_mines = eval["stall_mines"]
		if best_strict and best_guesses == 0 and best_opening_penalty == 0:
			break
	if best_mines.is_empty():
		return false

	if best_strict and best_guesses > 0 and candidates.size() > 1:
		mines = best_mines.duplicate()
		var root_mine_counts: Array[int] = []
		root_mine_counts.resize(pollution_node_count)
		root_mine_counts.fill(0)
		for cell_idx in range(cell_count):
			if not mines[cell_idx]:
				continue
			for g_raw in cell_root_groups[cell_idx]:
				root_mine_counts[int(g_raw)] += 1
		var playable_deg: Array[int] = []
		playable_deg.resize(cell_count)
		playable_deg.fill(0)
		for cell_idx in range(cell_count):
			if obstacles[cell_idx] or pollution_nodes[cell_idx]:
				continue
			var deg := 0
			for n_raw in number_neighbor_indices[cell_idx]:
				var n_idx := int(n_raw)
				if not obstacles[n_idx] and not pollution_nodes[n_idx]:
					deg += 1
			playable_deg[cell_idx] = deg
		var working_stall_mines: Array = best_stall_mines.duplicate()
		var no_improve_streak := 0
		for _repair in range(MAX_REPAIRS):
			if best_guesses == 0 or working_stall_mines.is_empty():
				break
			var src := int(working_stall_mines[_random.randi_range(0, working_stall_mines.size() - 1)])
			mines[src] = false
			for g_raw in cell_root_groups[src]:
				root_mine_counts[int(g_raw)] -= 1
			var chosen_dst := -1
			for _probe in range(24):
				var dst := candidates[_random.randi_range(0, candidates.size() - 1)]
				if dst == src or mines[dst] or working_stall_mines.has(dst):
					continue
				if _probe < 16 and playable_deg[dst] < 5:
					continue
				if boss_root_mine_cap >= 0:
					var cap_blocked := false
					for g_raw in cell_root_groups[dst]:
						if root_mine_counts[int(g_raw)] >= boss_root_mine_cap:
							cap_blocked = true
							break
					if cap_blocked:
						continue
				if _would_complete_four_core_square_at(dst):
					continue
				mines[dst] = true
				if _may_disconnect_safe_cells(dst) and not _are_safe_cells_connected():
					mines[dst] = false
					continue
				chosen_dst = dst
				break
			if chosen_dst < 0:
				mines[src] = true
				for g_raw in cell_root_groups[src]:
					root_mine_counts[int(g_raw)] += 1
				continue
			var eval := _evaluate_boss_land_solvability(best_guesses)
			var guesses := int(eval["guesses"])
			var opening_size := int(eval["opening_size"])
			var opening_penalty := 0
			if opening_size < IDEAL_OPENING_MIN:
				opening_penalty = (IDEAL_OPENING_MIN - opening_size) * 4
			elif opening_size > IDEAL_OPENING_MAX:
				opening_penalty = opening_size - IDEAL_OPENING_MAX
			var is_better := (
				(guesses < best_guesses and opening_size <= 52)
				or (guesses == best_guesses and opening_penalty < best_opening_penalty)
			)
			var is_lateral := (
				not is_better
				and no_improve_streak >= 8
				and guesses == best_guesses
				and opening_size <= 46
			)
			if is_better:
				for g_raw in cell_root_groups[chosen_dst]:
					root_mine_counts[int(g_raw)] += 1
				best_mines = mines.duplicate()
				best_guesses = guesses
				best_opening_penalty = opening_penalty
				working_stall_mines = eval["stall_mines"]
				no_improve_streak = 0
				if best_guesses == 0 and best_opening_penalty == 0:
					break
			elif is_lateral:
				for g_raw in cell_root_groups[chosen_dst]:
					root_mine_counts[int(g_raw)] += 1
				working_stall_mines = eval["stall_mines"]
				no_improve_streak = 0
			else:
				mines[chosen_dst] = false
				mines[src] = true
				for g_raw in cell_root_groups[src]:
					root_mine_counts[int(g_raw)] += 1
				no_improve_streak += 1

	mines = best_mines
	return mines.count(true) == core_count and not _has_four_core_square()


func _place_random_cores() -> void:
	if mobile_current_enabled:
		var placed_mobile_current_cores := _place_mobile_current_cores()
		assert(
			placed_mobile_current_cores,
			"Mobile-current levels need enough route-free cells for every core."
		)
		if not placed_mobile_current_cores:
			push_error(
				"Mobile-current core placement failed; the level configuration is invalid."
			)
			return
		assert(
			get_runtime_mine_count() == core_count,
			"Static and mobile cores together must equal the configured core count."
		)
		for cell_index in cell_count:
			assert(
				not (mobile_current_route_cells[cell_index] and mines[cell_index]),
				"Static cores cannot occupy the mobile-current route."
			)
		return
	var candidates: Array[int] = []
	for cell_index in cell_count:
		if not obstacles[cell_index] and not pollution_nodes[cell_index] \
				and (not drifting_mine_enabled or not drifting_mine_route_cells[cell_index]):
			candidates.append(cell_index)
	assert(candidates.size() >= core_count, "The board needs enough playable cells for all cores.")
	_reset_array(mines, false)
	if _place_balanced_ocean_cores(candidates):
		_ensure_current_paths_have_cores()
		assert(mines.count(true) == core_count, "The board must contain the configured pollution core count.")
		return
	if _place_boss_land_cores(candidates):
		assert(mines.count(true) == core_count, "The board must contain the configured pollution core count.")
		assert(not _has_four_core_square(), "A 2x2 area cannot be completely polluted.")
		return
	for index in range(candidates.size() - 1, 0, -1):
		var swap_index := _random.randi_range(0, index)
		var temporary := candidates[index]
		candidates[index] = candidates[swap_index]
		candidates[swap_index] = temporary

	var placed_core_count := 0
	if level_number == 3:
		for candidate_index in candidates:
			if _is_near_obstacle(candidate_index):
				mines[candidate_index] = true
				placed_core_count = 1
				break
	for candidate_index in candidates:
		if mines[candidate_index] or _would_complete_four_core_square(candidate_index):
			continue
		if (
			level_number == 3
			and _is_near_obstacle(candidate_index)
			and _count_cores_near_obstacles() >= 3
		):
			continue
		mines[candidate_index] = true
		placed_core_count += 1
		if placed_core_count == core_count:
			break

	_ensure_current_paths_have_cores()
	assert(placed_core_count == core_count, "The board needs enough valid core positions.")
	assert(mines.count(true) == core_count, "The board must contain the configured pollution core count.")
	assert(not _has_four_core_square(), "A 2x2 area cannot be completely polluted.")


func _has_four_core_square() -> bool:
	if topology == HEX_TOPOLOGY:
		return false
	for row in range(row_count - 1):
		for column in range(column_count - 1):
			var top_left := row * column_count + column
			var top_left_hazard := mines[top_left] or pollution_nodes[top_left]
			var top_right_hazard := mines[top_left + 1] or pollution_nodes[top_left + 1]
			var bottom_left_hazard := (
				mines[top_left + column_count]
				or pollution_nodes[top_left + column_count]
			)
			var bottom_right_hazard := (
				mines[top_left + column_count + 1]
				or pollution_nodes[top_left + column_count + 1]
			)
			if (
				top_left_hazard
				and top_right_hazard
				and bottom_left_hazard
				and bottom_right_hazard
			):
				return true
	return false


func _would_complete_four_core_square(cell_index: int) -> bool:
	if topology == HEX_TOPOLOGY or mines[cell_index]:
		return false
	mines[cell_index] = true
	var completes_square := _has_four_core_square()
	mines[cell_index] = false
	return completes_square


func _is_near_obstacle(cell_index: int) -> bool:
	for neighbor in _get_neighbors(cell_index):
		if obstacles[neighbor]:
			return true
	return false


func _count_cores_near_obstacles() -> int:
	var nearby_cells := {}
	for obstacle_index in cell_count:
		if not obstacles[obstacle_index]:
			continue
		for neighbor in _get_neighbors(obstacle_index):
			if not obstacles[neighbor]:
				nearby_cells[neighbor] = true
	var nearby_core_count := 0
	for cell_index in nearby_cells:
		if mines[int(cell_index)]:
			nearby_core_count += 1
	return nearby_core_count


func _choose_guide_cell() -> int:
	var zero_cells: Array[int] = []
	var lowest_number_cells: Array[int] = []
	var lowest_number := 9

	for cell_index in cell_count:
		if (
			mines[cell_index]
			or obstacles[cell_index]
			or pollution_nodes[cell_index]
			or _is_tidal_cell_locked(cell_index)
		):
			continue
		var number := adjacent_counts[cell_index]
		if number == 0:
			zero_cells.append(cell_index)
		elif number < lowest_number:
			lowest_number = number
			lowest_number_cells = [cell_index]
		elif number == lowest_number:
			lowest_number_cells.append(cell_index)

	var candidates := zero_cells if not zero_cells.is_empty() else lowest_number_cells
	assert(not candidates.is_empty(), "A guide requires at least one safe cell.")
	return candidates[_random.randi_range(0, candidates.size() - 1)]


func _is_drifting_mine_ring_resolved() -> bool:
	if not drifting_mine_enabled or drifting_mine_resolved:
		return false
	for cell_index in cell_count:
		var field_distance := _drifting_mine_field_distance(cell_index)
		if field_distance < 1 or field_distance > 2 \
				or obstacles[cell_index] or pollution_nodes[cell_index]:
			continue
		if mines[cell_index]:
			if not flagged[cell_index]:
				return false
		elif not revealed[cell_index]:
			return false
	return true


func _update_drifting_mine_disarm_ready() -> void:
	if not drifting_mine_enabled or drifting_mine_resolved \
			or _drifting_mine_shifting:
		return
	if _is_drifting_mine_ring_resolved():
		current_path_feedback.emit(tr("TXT_0387"))
		_resolve_drifting_mine()


func _reset_pollution_reset_timer() -> void:
	_pollution_reset_timer_active = false
	_pollution_reset_time_remaining = 0.0
	_pollution_reset_last_second = -1
	_refresh_board_processing()


func _cancel_pollution_reset_timer() -> bool:
	var was_active := _pollution_reset_timer_active
	_pollution_reset_timer_active = false
	_pollution_reset_time_remaining = 0.0
	_pollution_reset_last_second = -1
	return was_active


func _refresh_pollution_reset_timer(announce: bool = true) -> void:
	if not _pollution_reset_timer_active:
		return
	_pollution_reset_time_remaining = pollution_reset_seconds
	_pollution_reset_last_second = ceili(pollution_reset_seconds)
	if announce:
		current_path_feedback.emit(
			tr("TXT_0481") % ceili(pollution_reset_seconds)
		)
	_refresh_board_processing()


func _get_pollution_group_neighbor_indices(group_index: int) -> Array[int]:
	var neighbor_indices: Array[int] = []
	if group_index < 0 or group_index >= pollution_node_count:
		return neighbor_indices
	var checked_neighbors := {}
	for node_index in cell_count:
		if (
			pollution_node_groups[node_index] != group_index
			or not pollution_nodes[node_index]
		):
			continue
		for neighbor in _get_neighbors(node_index):
			if (
				obstacles[neighbor]
				or pollution_nodes[neighbor]
				or checked_neighbors.has(neighbor)
			):
				continue
			checked_neighbors[neighbor] = true
			neighbor_indices.append(neighbor)
	neighbor_indices.sort()
	return neighbor_indices


func _get_pollution_group_regrowth_indices(group_index: int) -> Array[int]:
	var immediate_area := _get_pollution_group_neighbor_indices(group_index)
	var regrowth_area: Array[int] = immediate_area.duplicate()
	var included := {}
	for cell_index in immediate_area:
		included[cell_index] = true
	for cell_index in immediate_area:
		for outer_neighbor in _get_neighbors(cell_index):
			if (
				obstacles[outer_neighbor]
				or pollution_nodes[outer_neighbor]
				or included.has(outer_neighbor)
			):
				continue
			included[outer_neighbor] = true
			regrowth_area.append(outer_neighbor)
	regrowth_area.sort()
	return regrowth_area


func _start_pollution_reset_timer() -> void:
	if (
		pollution_reset_seconds <= 0.0
		or _pollution_reset_timer_active
		or game_state != GameState.PLAYING
		or cleansed_pollution_node_count >= pollution_node_count
	):
		return
	_pollution_reset_timer_active = true
	_refresh_pollution_reset_timer()


func _advance_pollution_reset_timer(delta: float) -> void:
	if (
		not _pollution_reset_timer_active
		or game_state != GameState.PLAYING
		or not interaction_enabled
	):
		return
	var scale := _pollution_time_scale()
	_pollution_reset_time_remaining = maxf(
		0.0,
		_pollution_reset_time_remaining - maxf(0.0, delta) / scale
	)
	var seconds_remaining := ceili(_pollution_reset_time_remaining * scale)
	if (
		seconds_remaining > 0
		and seconds_remaining != _pollution_reset_last_second
	):
		_pollution_reset_last_second = seconds_remaining
		current_path_feedback.emit(
			(
				tr("TXT_0482")
				if seconds_remaining <= 5
				else tr("TXT_0481")
			) % seconds_remaining
		)
	if _pollution_reset_time_remaining > 0.0:
		return
	var area_changed := false
	for group_index in pollution_node_count:
		if pollution_node_group_cleansed[group_index]:
			continue
		area_changed = _reset_pollution_group_area(group_index) or area_changed
	# Restart silently so the spread feedback survives until the next tick.
	_refresh_pollution_reset_timer(false)
	if area_changed:
		current_path_feedback.emit(tr("TXT_0483"))
	_refresh_board_processing()


func _pollution_group_area_has_progress(area_indices: Array[int]) -> bool:
	for cell_index in area_indices:
		if revealed[cell_index] or flagged[cell_index] or confirmed[cell_index]:
			return true
	return false


func _reset_pollution_group_area(group_index: int) -> bool:
	if (
		group_index < 0
		or group_index >= pollution_node_count
		or pollution_node_group_cleansed[group_index]
	):
		return false
	var area_indices := _get_pollution_group_regrowth_indices(group_index)
	if area_indices.is_empty() or not _pollution_group_area_has_progress(area_indices):
		return false

	var old_global_core_count := mines.count(true)
	var old_area_core_count := 0
	var old_area_layout: Array[bool] = []
	old_area_layout.resize(area_indices.size())
	var removed_flag := false
	for local_index in area_indices.size():
		var cell_index := area_indices[local_index]
		old_area_layout[local_index] = mines[cell_index]
		if mines[cell_index]:
			old_area_core_count += 1
		if revealed[cell_index]:
			revealed[cell_index] = false
			revealed_safe_count = maxi(0, revealed_safe_count - 1)
		if flagged[cell_index]:
			removed_flag = true
		flagged[cell_index] = false
		confirmed[cell_index] = false
		mines[cell_index] = false

	_reroll_pollution_group_mines(
		area_indices,
		old_area_layout,
		old_area_core_count,
		group_index
	)
	assert(
		mines.count(true) == old_global_core_count,
		"Pollution regrowth must preserve the board's total core count."
	)
	var new_area_core_count := 0
	for cell_index in area_indices:
		if mines[cell_index]:
			new_area_core_count += 1
	assert(
		new_area_core_count == old_area_core_count,
		"Pollution regrowth must preserve the affected area's core count."
	)

	_recalculate_used_flags()
	_calculate_adjacent_counts()
	_calculate_mobile_current_adjacent_counts()
	_refresh_all_cells()
	if scan_target_mode:
		for cell_index in cell_nodes.size():
			cell_nodes[cell_index].set_scan_target_mode(
				scan_target_mode,
				is_scan_candidate(cell_index)
			)
	if removed_flag:
		flags_changed.emit(used_flags, get_runtime_mine_count())
	return true


func _reroll_pollution_group_mines(
	area_indices: Array[int],
	old_layout: Array[bool],
	area_core_count: int,
	group_index: int = -1
) -> bool:
	if area_core_count <= 0 or area_core_count >= area_indices.size():
		_restore_pollution_group_mines(area_indices, old_layout)
		return false
	var check_boss_limits := (
		boss_level
		and topology != HEX_TOPOLOGY
		and boss_root_mine_cap >= 0
		and group_index >= 0
	)
	var boss_ring1: Array[int] = (
		_get_pollution_group_neighbor_indices(group_index)
		if check_boss_limits
		else []
	)
	var candidates: Array[int] = area_indices.duplicate()
	for attempt in 80:
		for cell_index in area_indices:
			mines[cell_index] = false
		for candidate_index in range(candidates.size() - 1, 0, -1):
			var swap_index := _random.randi_range(0, candidate_index)
			var temporary: int = candidates[candidate_index]
			candidates[candidate_index] = candidates[swap_index]
			candidates[swap_index] = temporary
		for mine_index in area_core_count:
			mines[candidates[mine_index]] = true
		var matches_old_layout := true
		for local_index in area_indices.size():
			if mines[area_indices[local_index]] != old_layout[local_index]:
				matches_old_layout = false
				break
		if matches_old_layout or _has_four_core_square():
			continue
		if check_boss_limits and attempt < 60:
			var ring_mines := 0
			for n_idx in boss_ring1:
				if mines[n_idx]:
					ring_mines += 1
			if ring_mines > boss_root_mine_cap or not _are_safe_cells_connected():
				continue
		return true
	_restore_pollution_group_mines(area_indices, old_layout)
	return false


func _restore_pollution_group_mines(
	area_indices: Array[int],
	old_layout: Array[bool]
) -> void:
	for local_index in area_indices.size():
		mines[area_indices[local_index]] = old_layout[local_index]


func _refresh_pollution_nodes() -> void:
	if pollution_node_count == 0:
		return
	_update_drifting_mine_disarm_ready()
	var changed := false
	for group_index in pollution_node_count:
		if drifting_mine_enabled and not drifting_mine_resolved \
				and group_index == drifting_mine_group_index:
			continue
		if pollution_node_group_cleansed[group_index]:
			continue
		var resolved := true
		for neighbor in _get_pollution_group_neighbor_indices(group_index):
			if mines[neighbor]:
				if not flagged[neighbor]:
					resolved = false
					break
			elif not revealed[neighbor]:
				resolved = false
				break
		if not resolved:
			continue
		pollution_node_group_cleansed[group_index] = true
		cleansed_pollution_node_count += 1
		for node_index in cell_count:
			if pollution_node_groups[node_index] == group_index:
				pollution_nodes_cleansed[node_index] = true
				_refresh_cell(node_index)
		changed = true
	if changed:
		_update_boss_tree_visual()
		pollution_nodes_changed.emit(
			cleansed_pollution_node_count,
			pollution_node_count
		)
		if cleansed_pollution_node_count >= pollution_node_count:
			_cancel_pollution_reset_timer()
			current_path_feedback.emit(tr("TXT_0494"))
			_refresh_board_processing()
		else:
			_refresh_pollution_reset_timer()


func _all_required_safe_cells_revealed() -> bool:
	if not drifting_mine_enabled:
		return revealed_safe_count == safe_cell_count
	for cell_index in cell_count:
		if mines[cell_index] or obstacles[cell_index] or pollution_nodes[cell_index]:
			continue
		if not revealed[cell_index]:
			return false
	return true


func get_runtime_mine_count() -> int:
	return mines.count(true) + (
		mobile_current_mines.count(true)
		if mobile_current_enabled
		else 0
	)


func _recalculate_used_flags() -> void:
	used_flags = flagged.count(true) + (
		mobile_current_flagged.count(true)
		if mobile_current_enabled
		else 0
	)


func _remove_one_wrong_flag() -> bool:
	for cell_index in cell_count:
		if not flagged[cell_index] or mines[cell_index]:
			continue
		flagged[cell_index] = false
		confirmed[cell_index] = false
		_recalculate_used_flags()
		return true
	if mobile_current_enabled:
		for local_index in mobile_current_shape.size():
			if not mobile_current_flagged[local_index] \
					or mobile_current_mines[local_index]:
				continue
			mobile_current_flagged[local_index] = false
			mobile_current_confirmed[local_index] = false
			_recalculate_used_flags()
			return true
	return false


func _clear_base_flags_under_mobile_group(group_id: int) -> bool:
	var removed_flag := false
	for local_index in mobile_current_shape.size():
		if _mobile_current_group_for_local(local_index) != group_id:
			continue
		var board_index := _mobile_current_board_index(local_index)
		if not _is_valid_index(board_index) or not flagged[board_index]:
			continue
		flagged[board_index] = false
		confirmed[board_index] = false
		removed_flag = true
	if removed_flag:
		_recalculate_used_flags()
		flags_changed.emit(used_flags, get_runtime_mine_count())
	return removed_flag


func get_wrong_flag_count() -> int:
	var wrong_flag_count := 0
	for cell_index in cell_count:
		if flagged[cell_index] and not mines[cell_index]:
			wrong_flag_count += 1
	if mobile_current_enabled:
		for local_index in mobile_current_shape.size():
			if mobile_current_flagged[local_index] \
					and not mobile_current_mines[local_index]:
				wrong_flag_count += 1
	return wrong_flag_count


func _is_game_complete() -> bool:
	return (
		(not mobile_current_enabled or mobile_current_resolved)
		and _all_required_safe_cells_revealed()
		and cleansed_pollution_node_count == pollution_node_count
	)


func _is_tidal_cell_locked(cell_index: int) -> bool:
	return (
		tidal_zone_count > 0
		and _is_valid_index(cell_index)
		and tidal_zone_indices[cell_index] > active_tidal_zone_index
	)


func _tidal_zone_progress(zone_index: int) -> Vector2i:
	var remaining_safe := 0
	var wrong_flags := 0
	for cell_index in cell_count:
		if tidal_zone_indices[cell_index] != zone_index \
				or obstacles[cell_index] or pollution_nodes[cell_index] \
				or mines[cell_index] or _is_mobile_current_cell(cell_index):
			continue
		if not revealed[cell_index]:
			remaining_safe += 1
			if flagged[cell_index]:
				wrong_flags += 1
	return Vector2i(remaining_safe, wrong_flags)


func _is_tidal_zone_complete(zone_index: int) -> bool:
	if tidal_zone_count <= 0 or zone_index < 0 or zone_index >= tidal_zone_count:
		return false
	for cell_index in cell_count:
		if tidal_zone_indices[cell_index] != zone_index:
			continue
		if obstacles[cell_index] or pollution_nodes[cell_index] or mines[cell_index] \
				or _is_mobile_current_cell(cell_index):
			continue
		if not revealed[cell_index]:
			return false
	return true


func _advance_tidal_zone_if_complete(emit_change: bool = true) -> void:
	if tidal_zone_count <= 0:
		return
	var previous_zone := active_tidal_zone_index
	var resolved_zone := 0
	while (
		resolved_zone < tidal_zone_count - 1
		and _is_tidal_zone_complete(resolved_zone)
	):
		resolved_zone += 1
	active_tidal_zone_index = resolved_zone
	if active_tidal_zone_index == previous_zone:
		if emit_change:
			var progress := _tidal_zone_progress(active_tidal_zone_index)
			if progress.y > 0:
				current_path_feedback.emit(
					tr("TXT_0431")
					% [active_tidal_zone_index + 1, progress.x, progress.y]
				)
			else:
				current_path_feedback.emit(
					tr("TXT_0430")
					% [active_tidal_zone_index + 1, progress.x]
				)
		return
	if current_flow_interval > 0:
		current_reveals_until_flow = current_flow_interval
		_current_flow_started = false
	_reveal_tidal_safe_patch(active_tidal_zone_index)
	_calculate_adjacent_counts()
	if emit_change:
		_refresh_current_endpoint_cells()
		_refresh_all_cells()
		for cell_index in cell_nodes.size():
			cell_nodes[cell_index].set_scan_target_mode(
				scan_target_mode,
				is_scan_candidate(cell_index)
			)
		tidal_zone_changed.emit(active_tidal_zone_index, tidal_zone_count)


func _reveal_tidal_safe_patch(zone_index: int) -> int:
	if zone_index < 0 or zone_index >= tidal_zone_count:
		return 0
	var zero_candidates: Array[int] = []
	var safe_candidates: Array[int] = []
	var lowest_number_index := -1
	var lowest_number := 9
	for cell_index in cell_count:
		if (
			tidal_zone_indices[cell_index] != zone_index
			or revealed[cell_index]
			or mines[cell_index]
			or obstacles[cell_index]
			or pollution_nodes[cell_index]
			or _is_mobile_current_cell(cell_index)
		):
			continue
		safe_candidates.append(cell_index)
		if adjacent_counts[cell_index] == 0:
			zero_candidates.append(cell_index)
		elif adjacent_counts[cell_index] < lowest_number:
			lowest_number_index = cell_index
			lowest_number = adjacent_counts[cell_index]
	if not zero_candidates.is_empty():
		var previous_revealed_count := revealed_safe_count
		_reveal_area(zero_candidates[0])
		return revealed_safe_count - previous_revealed_count
	if lowest_number_index < 0:
		return 0

	var pending: Array[int] = [lowest_number_index]
	var queued := {lowest_number_index: true}
	var revealed_count := 0
	while not pending.is_empty() and revealed_count < tidal_safe_patch_size:
		var cell_index: int = pending.pop_front()
		if revealed[cell_index]:
			continue
		revealed[cell_index] = true
		revealed_safe_count += 1
		revealed_count += 1
		for neighbor in _get_neighbors(cell_index):
			if (
				queued.has(neighbor)
				or tidal_zone_indices[neighbor] != zone_index
				or not safe_candidates.has(neighbor)
			):
				continue
			queued[neighbor] = true
			pending.append(neighbor)
	return revealed_count


func _calculate_adjacent_counts() -> void:
	for cell_index in cell_count:
		adjacent_counts[cell_index] = _adjacent_hazard_count(cell_index)


func _pollution_node_counts_as_hazard(cell_index: int) -> bool:
	if not _is_valid_index(cell_index) or not pollution_nodes[cell_index]:
		return false
	return not (
		drifting_mine_enabled
		and drifting_mine_resolved
		and cell_index == _drifting_mine_cell_index()
	)


func _adjacent_hazard_count(cell_index: int) -> int:
	var count := 0
	for neighbor in _get_number_neighbors(cell_index):
		if mines[neighbor] or _pollution_node_counts_as_hazard(neighbor) \
				or _mobile_current_mine_at_board(neighbor):
			count += 1
	return count


func _mobile_current_mine_at_board(cell_index: int) -> bool:
	var local_index := _mobile_current_local_at_board(cell_index)
	return (
		local_index >= 0
		and local_index < mobile_current_mines.size()
		and mobile_current_mines[local_index]
	)


func _calculate_mobile_current_adjacent_counts() -> void:
	if not mobile_current_enabled:
		return
	for local_index in mobile_current_shape.size():
		var board_index := _mobile_current_board_index(local_index)
		mobile_current_adjacent_counts[local_index] = (
			_adjacent_hazard_count(board_index)
			if _is_valid_index(board_index)
			else 0
		)


func _reveal_area(start_index: int) -> void:
	var queue: Array[int] = [start_index]
	var queued: Array[bool] = []
	_reset_array(queued, false)
	queued[start_index] = true

	while not queue.is_empty():
		var current: int = queue.pop_front()
		if (
			revealed[current]
			or _is_mobile_current_cell(current)
			or _is_tidal_cell_locked(current)
			or flagged[current]
			or mines[current]
			or obstacles[current]
			or pollution_nodes[current]
		):
			continue

		revealed[current] = true
		revealed_safe_count += 1

		if adjacent_counts[current] > 0:
			continue

		for neighbor in _get_neighbors(current):
			if (
				not queued[neighbor]
				and not _is_mobile_current_cell(neighbor)
				and not _is_tidal_cell_locked(neighbor)
				and not revealed[neighbor]
				and not flagged[neighbor]
				and not mines[neighbor]
				and not obstacles[neighbor]
				and not pollution_nodes[neighbor]
			):
				queued[neighbor] = true
				queue.push_back(neighbor)


func _rebuild_number_neighbor_graph() -> void:
	number_neighbor_indices.clear()
	for cell_index in cell_count:
		var candidates := (
			_get_hex_neighbors(cell_index)
			if topology == HEX_TOPOLOGY
			else _get_square_neighbors(cell_index)
		)
		var cell_neighbors := PackedInt32Array()
		for neighbor in candidates:
			if not _has_reef_edge(cell_index, neighbor):
				cell_neighbors.append(neighbor)
		number_neighbor_indices.append(cell_neighbors)


func _get_number_neighbors(cell_index: int) -> Array[int]:
	var neighbors: Array[int] = []
	if not _is_valid_index(cell_index) or number_neighbor_indices.size() != cell_count:
		return neighbors
	for neighbor in number_neighbor_indices[cell_index]:
		var neighbor_index := int(neighbor)
		if (
			tidal_zone_count > 0
			and tidal_zone_indices[cell_index] != tidal_zone_indices[neighbor_index]
			and _is_tidal_cell_locked(neighbor_index)
		):
			continue
		neighbors.append(neighbor_index)
	return neighbors


func _get_neighbors(cell_index: int) -> Array[int]:
	var neighbors: Array[int] = []
	for neighbor in _get_number_neighbors(cell_index):
		if (
			tidal_zone_count > 0
			and tidal_zone_indices[cell_index] != tidal_zone_indices[neighbor]
			and (
				_is_tidal_cell_locked(cell_index)
				or _is_tidal_cell_locked(neighbor)
			)
		):
			continue
		neighbors.append(neighbor)
	return neighbors


func _get_raw_hex_neighbor_records(cell_index: int) -> Array[Dictionary]:
	var records: Array[Dictionary] = []
	if not _is_valid_index(cell_index):
		return records
	var row := int(cell_index / column_count)
	var column := cell_index % column_count
	var offsets: Array = (
		[
			Vector2i(-1, -1), Vector2i(0, -1),
			Vector2i(-1, 0), Vector2i(1, 0),
			Vector2i(-1, 1), Vector2i(0, 1),
		]
		if row % 2 == 0
		else [
			Vector2i(0, -1), Vector2i(1, -1),
			Vector2i(-1, 0), Vector2i(1, 0),
			Vector2i(0, 1), Vector2i(1, 1),
		]
	)
	var sides := [5, 0, 4, 1, 3, 2]
	for offset_index in offsets.size():
		var offset: Vector2i = offsets[offset_index]
		var neighbor_column: int = column + offset.x
		var neighbor_row: int = row + offset.y
		if neighbor_row < 0 or neighbor_row >= row_count:
			continue
		if neighbor_column < 0 or neighbor_column >= column_count:
			continue
		records.append({
			"index": neighbor_row * column_count + neighbor_column,
			"side": sides[offset_index],
		})
	return records


func _get_hex_side_between(cell_index: int, neighbor_index: int) -> int:
	if topology != HEX_TOPOLOGY:
		return -1
	for record in _get_raw_hex_neighbor_records(cell_index):
		if int(record["index"]) == neighbor_index:
			return int(record["side"])
	return -1


func _get_hex_neighbors(cell_index: int) -> Array[int]:
	var neighbors: Array[int] = []
	for record in _get_raw_hex_neighbor_records(cell_index):
		neighbors.append(int(record["index"]))
	return neighbors


func _get_square_neighbors(cell_index: int) -> Array[int]:
	var neighbors: Array[int] = []
	var row := int(cell_index / column_count)
	var column := cell_index % column_count

	for row_offset in range(-1, 2):
		for column_offset in range(-1, 2):
			if row_offset == 0 and column_offset == 0:
				continue
			var neighbor_row := row + row_offset
			var neighbor_column := column + column_offset
			if neighbor_row < 0 or neighbor_row >= row_count:
				continue
			if neighbor_column < 0 or neighbor_column >= column_count:
				continue
			neighbors.append(neighbor_row * column_count + neighbor_column)

	return neighbors


func _refresh_all_cells() -> void:
	for cell_index in cell_count:
		_refresh_cell(cell_index)
	_refresh_mobile_current_cells()
	_refresh_keyboard_cursor()
	_update_boss_tree_visual()


func _refresh_cell(cell_index: int) -> void:
	var game_finished := (
		game_state == GameState.WON
		or game_state == GameState.LOST
		or not interaction_enabled
		or _current_drift_active
		or _mobile_current_shifting
		or _is_mobile_current_cell(cell_index)
	)
	var core_visible := game_state == GameState.LOST and mines[cell_index]
	var wrong_flag := game_state == GameState.LOST and flagged[cell_index] and not mines[cell_index]
	var solved_core := game_state == GameState.WON and mines[cell_index]
	var display_adjacent_count := adjacent_counts[cell_index]
	if not cell_nodes.is_empty():
		cell_nodes[cell_index].configure_drifting_mine(
			drifting_mine_enabled and cell_index == _drifting_mine_cell_index(),
			_drifting_mine_field_distance(cell_index),
			_drifting_mine_warning_progress,
			drifting_mine_resolved,
			drifting_mine_disarm_ready,
			drifting_mine_locks_remaining,
			drifting_mine_total_locks
		)
		cell_nodes[cell_index].render_state(
			revealed[cell_index],
			flagged[cell_index],
			core_visible,
			display_adjacent_count,
			game_finished,
			wrong_flag,
			solved_core,
			cell_index == guide_cell_index,
			confirmed[cell_index],
			pollution_nodes[cell_index],
			pollution_nodes_cleansed[cell_index],
			game_state == GameState.WON,
			game_state == GameState.LOST,
			_is_tidal_cell_locked(cell_index)
		)


func _reset_array(array: Array, value: Variant) -> void:
	array.resize(cell_count)
	array.fill(value)


func _is_valid_index(cell_index: int) -> bool:
	return cell_index >= 0 and cell_index < cell_count
