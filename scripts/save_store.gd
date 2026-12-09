class_name GreenSweeperSaveStore
extends RefCounted

const SCHEMA_VERSION := 7
const LEGACY_SCHEMA_VERSION := 1
const SCAN_SCHEMA_VERSION := 2
const OCEAN_PROGRESS_SCHEMA_VERSION := 3
const TWELVE_LEVEL_SCHEMA_VERSION := 4
const FOURTEEN_LEVEL_SCHEMA_VERSION := 5
const TWENTY_ONE_LEVEL_SCHEMA_VERSION := 6
const DEFAULT_SAVE_PATH := "user://save_v1.json"
const WINDOW_MODE_WINDOWED := 0
const WINDOW_MODE_MAXIMIZED := 1
const WINDOW_MODE_FULLSCREEN := 2
const OPERATION_MODE_MOUSE := 0
const OPERATION_MODE_KEYBOARD := 1
const LANGUAGE_CHINESE := "zh_CN"
const LANGUAGE_ENGLISH := "en"
const TEST_ALL_LEVELS_UNLOCKED := true

var _save_path: String
var _data: Dictionary


func _init(save_path: String = DEFAULT_SAVE_PATH) -> void:
	_save_path = save_path
	_data = _make_default_data()


func load_data() -> Dictionary:
	_data = _make_default_data()
	var loaded := _read_normalized_file(_save_path)
	if loaded.is_empty():
		loaded = _read_normalized_file(_save_path + ".bak")
	if not loaded.is_empty():
		_data = loaded
	return get_data()


func save_data() -> bool:
	var normalized := _normalize_data(_data)
	var temporary_path := _save_path + ".tmp"
	var parent_path := ProjectSettings.globalize_path(_save_path.get_base_dir())
	if not DirAccess.dir_exists_absolute(parent_path):
		if DirAccess.make_dir_recursive_absolute(parent_path) != OK:
			return false

	if FileAccess.file_exists(temporary_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(temporary_path))

	var file := FileAccess.open(temporary_path, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify(normalized))
	file.close()

	var validation_file := FileAccess.open(temporary_path, FileAccess.READ)
	if validation_file == null:
		_remove_file(temporary_path)
		return false
	var json := JSON.new()
	var parse_error := json.parse(validation_file.get_as_text())
	validation_file.close()
	if parse_error != OK or not _is_valid_serialized_data(json.data):
		_remove_file(temporary_path)
		return false

	var backup_path := _save_path + ".bak"
	var absolute_save_path := ProjectSettings.globalize_path(_save_path)
	var absolute_temporary_path := ProjectSettings.globalize_path(temporary_path)
	var absolute_backup_path := ProjectSettings.globalize_path(backup_path)
	var had_previous_save := FileAccess.file_exists(_save_path)
	if had_previous_save:
		if FileAccess.file_exists(backup_path):
			DirAccess.remove_absolute(absolute_backup_path)
		if DirAccess.rename_absolute(absolute_save_path, absolute_backup_path) != OK:
			_remove_file(temporary_path)
			return false
	if DirAccess.rename_absolute(absolute_temporary_path, absolute_save_path) != OK:
		if had_previous_save:
			DirAccess.rename_absolute(absolute_backup_path, absolute_save_path)
		_remove_file(temporary_path)
		return false

	_data = normalized
	return true


func get_data() -> Dictionary:
	return _data.duplicate(true)


func mark_level_started(number: int) -> void:
	if _is_valid_level(number):
		_data["last_played_level"] = number


func record_completion(number: int, elapsed_ms: int) -> void:
	if not _is_valid_level(number) or elapsed_ms < 0:
		return
	var key := str(number)
	var level_data: Dictionary = _data["levels"][key]
	level_data["completed"] = true
	var previous_best: int = level_data["best_time_ms"]
	if previous_best < 0 or elapsed_ms < previous_best:
		level_data["best_time_ms"] = elapsed_ms
	_data["last_played_level"] = number


func is_level_unlocked(number: int) -> bool:
	if not _is_valid_level(number):
		return false
	if TEST_ALL_LEVELS_UNLOCKED:
		return true
	if number == 1 or number >= 8:
		return true
	return is_level_completed(number - 1)


func is_level_completed(number: int) -> bool:
	if not _is_valid_level(number):
		return false
	return bool(_data["levels"][str(number)]["completed"])


func get_best_time_ms(number: int) -> int:
	if not _is_valid_level(number):
		return -1
	return int(_data["levels"][str(number)]["best_time_ms"])


func get_last_played_level() -> int:
	return int(_data["last_played_level"])


func has_seen_first_move_guide() -> bool:
	return bool(_data["first_move_guide_seen"])


func mark_first_move_guide_seen() -> void:
	_data["first_move_guide_seen"] = true


func get_seen_mechanic_guides() -> Array[String]:
	var result: Array[String] = []
	for guide_id in _data["mechanic_guides_seen"]:
		result.append(str(guide_id))
	return result


func has_seen_mechanic_guide(guide_id: StringName) -> bool:
	return str(guide_id) in _data["mechanic_guides_seen"]


func mark_mechanic_guide_seen(guide_id: StringName) -> void:
	var serialized_id := str(guide_id)
	if serialized_id.is_empty() or serialized_id in _data["mechanic_guides_seen"]:
		return
	_data["mechanic_guides_seen"].append(serialized_id)


func get_universe_boards_created() -> int:
	return int(_data["universe"]["boards_created"])


func get_universe_boards_cleared() -> int:
	return int(_data["universe"]["boards_cleared"])


func has_triggered_universe_thousand_milestone() -> bool:
	return bool(_data["universe"]["thousand_milestone_triggered"])


func record_universe_board_created() -> void:
	var universe: Dictionary = _data["universe"]
	universe["boards_created"] = int(universe["boards_created"]) + 1


func record_universe_board_cleared() -> bool:
	var universe: Dictionary = _data["universe"]
	universe["boards_cleared"] = int(universe["boards_cleared"]) + 1
	if (
		int(universe["boards_cleared"]) >= 1000
		and not bool(universe["thousand_milestone_triggered"])
	):
		universe["thousand_milestone_triggered"] = true
		return true
	return false


func get_scan_energy() -> int:
	return int(_data["scan"]["energy"])


func set_scan_energy(value: int) -> void:
	var capacity := GreenSweeperLevels.max_scan_capacity(get_difficulty())
	_data["scan"]["energy"] = clampi(value, 0, capacity)


func has_claimed_level_one_scan_grant() -> bool:
	return bool(_data["scan"]["level_one_grant_claimed"])


func claim_level_one_scan_grant() -> bool:
	if has_claimed_level_one_scan_grant():
		return false
	_data["scan"]["level_one_grant_claimed"] = true
	_data["scan"]["energy"] = GreenSweeperLevels.scan_capacity_for_level(
		get_difficulty(),
		1
	)
	return true


func set_master_volume(value: float) -> void:
	if is_finite(value):
		_data["settings"]["master_volume"] = clampf(value, 0.0, 1.0)
	else:
		_data["settings"]["master_volume"] = 1.0


func set_bgm_enabled(value: bool) -> void:
	_data["settings"]["bgm_enabled"] = value


func set_sfx_enabled(value: bool) -> void:
	_data["settings"]["sfx_enabled"] = value


func set_fullscreen(value: bool) -> void:
	set_window_mode(WINDOW_MODE_FULLSCREEN if value else WINDOW_MODE_MAXIMIZED)


func set_window_mode(value: int) -> void:
	var mode := value if value >= WINDOW_MODE_WINDOWED and value <= WINDOW_MODE_FULLSCREEN else WINDOW_MODE_MAXIMIZED
	_data["settings"]["window_mode"] = mode
	_data["settings"]["fullscreen"] = mode == WINDOW_MODE_FULLSCREEN


func set_operation_mode(value: int) -> void:
	var mode := value if value >= OPERATION_MODE_MOUSE and value <= OPERATION_MODE_KEYBOARD else OPERATION_MODE_MOUSE
	_data["settings"]["operation_mode"] = mode


func _is_valid_difficulty(value: int) -> bool:
	return value >= GreenSweeperLevels.Difficulty.NORMAL and value <= GreenSweeperLevels.Difficulty.HELL


func get_difficulty() -> int:
	return int(_data["settings"]["difficulty"])


func set_difficulty(value: int) -> void:
	_data["settings"]["difficulty"] = value if _is_valid_difficulty(value) else GreenSweeperLevels.Difficulty.HARD
	set_scan_energy(get_scan_energy())


func set_language(value: String) -> void:
	_data["settings"]["language"] = (
		LANGUAGE_ENGLISH
		if value == LANGUAGE_ENGLISH
		else LANGUAGE_CHINESE
	)


func get_master_volume() -> float:
	return float(_data["settings"]["master_volume"])


func is_bgm_enabled() -> bool:
	return bool(_data["settings"]["bgm_enabled"])


func is_sfx_enabled() -> bool:
	return bool(_data["settings"]["sfx_enabled"])


func get_window_mode() -> int:
	return int(_data["settings"]["window_mode"])


func get_operation_mode() -> int:
	return int(_data["settings"]["operation_mode"])


func get_language() -> String:
	return str(_data["settings"]["language"])


func is_fullscreen() -> bool:
	return get_window_mode() == WINDOW_MODE_FULLSCREEN


func _read_normalized_file(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return {}
	var json := JSON.new()
	var parse_error := json.parse(file.get_as_text())
	file.close()
	if parse_error != OK or not _is_valid_serialized_data(json.data):
		return {}
	return _normalize_data(json.data as Dictionary)


func _make_default_data() -> Dictionary:
	var levels := {}
	for level in GreenSweeperLevels.LEVELS:
		levels[str(int(level["number"]))] = {
			"completed": false,
			"best_time_ms": -1,
		}
	return {
		"schema_version": SCHEMA_VERSION,
		"last_played_level": 0,
		"first_move_guide_seen": false,
		"mechanic_guides_seen": [],
		"scan": {
			"energy": 0,
			"level_one_grant_claimed": false,
		},
		"universe": {
			"boards_created": 0,
			"boards_cleared": 0,
			"thousand_milestone_triggered": false,
		},
		"levels": levels,
		"settings": {
			"master_volume": 1.0,
			"bgm_enabled": true,
			"sfx_enabled": true,
			"fullscreen": false,
			"window_mode": WINDOW_MODE_MAXIMIZED,
			"operation_mode": OPERATION_MODE_MOUSE,
			"difficulty": GreenSweeperLevels.Difficulty.NORMAL,
			"language": LANGUAGE_CHINESE,
		},
	}


func _normalize_data(source: Dictionary) -> Dictionary:
	var normalized := _make_default_data()
	var source_schema := _normalized_int(
		source.get("schema_version"),
		LEGACY_SCHEMA_VERSION
	)

	var last_played := _normalized_int(source.get("last_played_level"), 0)
	var migrated_last_played := _migrated_level_number(last_played, source_schema)
	if last_played == 0 or migrated_last_played > 0:
		normalized["last_played_level"] = migrated_last_played

	var guide_seen = source.get("first_move_guide_seen")
	if guide_seen is bool:
		normalized["first_move_guide_seen"] = guide_seen
	else:
		# Older saves predate this field. Any recorded play means the guide
		# must stay dismissed after upgrading.
		normalized["first_move_guide_seen"] = last_played != 0

	var source_mechanic_guides = source.get("mechanic_guides_seen")
	if source_mechanic_guides is Array:
		for guide_id in source_mechanic_guides:
			if guide_id is String and not guide_id.is_empty() \
					and guide_id not in normalized["mechanic_guides_seen"]:
				normalized["mechanic_guides_seen"].append(guide_id)

	var source_settings: Dictionary = source["settings"]
	# Existing saves predate the selector and used the Hard rules.
	var difficulty := _normalized_int(
		source_settings.get("difficulty"), GreenSweeperLevels.Difficulty.HARD
	)
	normalized["settings"]["difficulty"] = difficulty

	var source_scan = source.get("scan")
	if source_scan is Dictionary:
		var scan_energy := _normalized_int(source_scan.get("energy"), 0)
		var capacity := GreenSweeperLevels.max_scan_capacity(difficulty)
		normalized["scan"]["energy"] = clampi(scan_energy, 0, capacity)
		var grant_claimed = source_scan.get("level_one_grant_claimed")
		if grant_claimed is bool:
			normalized["scan"]["level_one_grant_claimed"] = grant_claimed

	if source_schema == SCHEMA_VERSION:
		var source_universe = source.get("universe")
		if source_universe is Dictionary:
			var boards_created := _normalized_int(source_universe.get("boards_created"), 0)
			if boards_created >= 0:
				normalized["universe"]["boards_created"] = boards_created
			var boards_cleared := _normalized_int(source_universe.get("boards_cleared"), -1)
			if boards_cleared < 0:
				# Older saves predate completion tracking and treated opened
				# boards as progress, so carry the recorded count over to keep
				# previously displayed progress stable.
				boards_cleared = maxi(boards_created, 0)
			normalized["universe"]["boards_cleared"] = boards_cleared
			var milestone_triggered = source_universe.get("thousand_milestone_triggered")
			if milestone_triggered is bool:
				normalized["universe"]["thousand_milestone_triggered"] = milestone_triggered

	var source_levels = source.get("levels")
	if source_levels is Dictionary:
		var maximum_source_level := 5
		if source_schema == SCHEMA_VERSION:
			maximum_source_level = GreenSweeperLevels.PLAYABLE_LEVELS.size()
		elif source_schema == TWENTY_ONE_LEVEL_SCHEMA_VERSION:
			maximum_source_level = 21
		elif source_schema == FOURTEEN_LEVEL_SCHEMA_VERSION:
			maximum_source_level = 14
		elif source_schema == TWELVE_LEVEL_SCHEMA_VERSION:
			maximum_source_level = 12
		elif source_schema == OCEAN_PROGRESS_SCHEMA_VERSION:
			maximum_source_level = 10
		for source_number in range(1, maximum_source_level + 1):
			var target_number := _migrated_level_number(source_number, source_schema)
			if target_number <= 0:
				continue
			var source_level = source_levels.get(str(source_number))
			if not source_level is Dictionary:
				continue
			var completed: Variant = source_level.get("completed")
			var best_time := _normalized_int(source_level.get("best_time_ms"), -1)
			if completed is bool and completed and best_time >= 0:
				var target_key := str(target_number)
				normalized["levels"][target_key]["completed"] = true
				normalized["levels"][target_key]["best_time_ms"] = best_time

	var volume = source_settings.get("master_volume")
	if (typeof(volume) == TYPE_INT or typeof(volume) == TYPE_FLOAT) and is_finite(float(volume)):
		normalized["settings"]["master_volume"] = clampf(float(volume), 0.0, 1.0)
	var bgm_enabled = source_settings.get("bgm_enabled")
	if bgm_enabled is bool:
		normalized["settings"]["bgm_enabled"] = bgm_enabled
	var sfx_enabled = source_settings.get("sfx_enabled")
	if sfx_enabled is bool:
		normalized["settings"]["sfx_enabled"] = sfx_enabled
	var mode := _normalized_int(source_settings.get("window_mode"), -1)
	if mode < WINDOW_MODE_WINDOWED or mode > WINDOW_MODE_FULLSCREEN:
		var legacy_fullscreen = source_settings.get("fullscreen")
		mode = WINDOW_MODE_FULLSCREEN if legacy_fullscreen is bool and legacy_fullscreen else WINDOW_MODE_MAXIMIZED
	normalized["settings"]["window_mode"] = mode
	normalized["settings"]["fullscreen"] = mode == WINDOW_MODE_FULLSCREEN
	var operation_mode := _normalized_int(
		source_settings.get("operation_mode"),
		OPERATION_MODE_MOUSE
	)
	if operation_mode < OPERATION_MODE_MOUSE or operation_mode > OPERATION_MODE_KEYBOARD:
		operation_mode = OPERATION_MODE_MOUSE
	normalized["settings"]["operation_mode"] = operation_mode
	var language := str(source_settings.get("language", LANGUAGE_CHINESE))
	normalized["settings"]["language"] = (
		LANGUAGE_ENGLISH
		if language == LANGUAGE_ENGLISH
		else LANGUAGE_CHINESE
	)

	return normalized


func _is_valid_serialized_data(value: Variant) -> bool:
	if not value is Dictionary:
		return false
	var serialized: Dictionary = value
	var schema_version := _normalized_int(serialized.get("schema_version"), -1)
	if schema_version not in [
		LEGACY_SCHEMA_VERSION,
		SCAN_SCHEMA_VERSION,
		OCEAN_PROGRESS_SCHEMA_VERSION,
		TWELVE_LEVEL_SCHEMA_VERSION,
		FOURTEEN_LEVEL_SCHEMA_VERSION,
		TWENTY_ONE_LEVEL_SCHEMA_VERSION,
		SCHEMA_VERSION,
	]:
		return false

	var last_played := _normalized_int(serialized.get("last_played_level"), -1)
	var maximum_legacy_level := 6
	if schema_version == OCEAN_PROGRESS_SCHEMA_VERSION:
		maximum_legacy_level = 10
	elif schema_version == TWELVE_LEVEL_SCHEMA_VERSION:
		maximum_legacy_level = 12
	elif schema_version == FOURTEEN_LEVEL_SCHEMA_VERSION:
		maximum_legacy_level = 14
	elif schema_version == TWENTY_ONE_LEVEL_SCHEMA_VERSION:
		maximum_legacy_level = 21
	var valid_last_played := (
		last_played == 0 or _is_valid_level(last_played)
		if schema_version == SCHEMA_VERSION
		else last_played >= 0 and last_played <= maximum_legacy_level
	)
	if not valid_last_played:
		return false
	if serialized.has("first_move_guide_seen") \
			and not serialized.get("first_move_guide_seen") is bool:
		return false
	if serialized.has("mechanic_guides_seen"):
		var mechanic_guides = serialized.get("mechanic_guides_seen")
		if not mechanic_guides is Array:
			return false
		for guide_id in mechanic_guides:
			if not guide_id is String or guide_id.is_empty():
				return false
	var settings = serialized.get("settings")
	if not settings is Dictionary:
		return false
	var difficulty := _normalized_int(
		settings.get("difficulty", GreenSweeperLevels.Difficulty.HARD), -1
	)
	if not _is_valid_difficulty(difficulty):
		return false
	if schema_version >= SCAN_SCHEMA_VERSION:
		var scan = serialized.get("scan")
		if not scan is Dictionary:
			return false
		var scan_energy := _normalized_int(scan.get("energy"), -1)
		if scan_energy < 0 or scan_energy > GreenSweeperLevels.max_scan_capacity(difficulty):
			return false
		if not scan.get("level_one_grant_claimed") is bool:
			return false
	if schema_version == SCHEMA_VERSION:
		var universe = serialized.get("universe")
		if not universe is Dictionary:
			return false
		var boards_created := _normalized_int(universe.get("boards_created"), -1)
		if boards_created < 0:
			return false
		if universe.has("boards_cleared") \
				and _normalized_int(universe.get("boards_cleared"), -1) < 0:
			return false
		if not universe.get("thousand_milestone_triggered") is bool:
			return false

	var levels = serialized.get("levels")
	if not levels is Dictionary:
		return false
	var required_level_numbers: Array[int] = []
	if schema_version == SCHEMA_VERSION:
		for level in GreenSweeperLevels.PLAYABLE_LEVELS:
			required_level_numbers.append(int(level["number"]))
	elif schema_version == TWENTY_ONE_LEVEL_SCHEMA_VERSION:
		for level_number in range(1, 22):
			required_level_numbers.append(level_number)
	elif schema_version == FOURTEEN_LEVEL_SCHEMA_VERSION:
		for level_number in range(1, 15):
			required_level_numbers.append(level_number)
	elif schema_version == TWELVE_LEVEL_SCHEMA_VERSION:
		for level_number in range(1, 13):
			required_level_numbers.append(level_number)
	elif schema_version == OCEAN_PROGRESS_SCHEMA_VERSION:
		for level_number in range(1, 11):
			required_level_numbers.append(level_number)
	else:
		for level_number in range(1, 6):
			required_level_numbers.append(level_number)
	for level_number in required_level_numbers:
		var key := str(level_number)
		var entry = levels.get(key)
		if not entry is Dictionary or not entry.get("completed") is bool:
			return false
		var best_time := _normalized_int(entry.get("best_time_ms"), -2)
		if entry["completed"]:
			if best_time < 0:
				return false
		elif best_time != -1:
			return false

	var volume = settings.get("master_volume")
	if not (typeof(volume) == TYPE_INT or typeof(volume) == TYPE_FLOAT):
		return false
	if not is_finite(float(volume)) or float(volume) < 0.0 or float(volume) > 1.0:
		return false
	if settings.has("bgm_enabled") and not settings.get("bgm_enabled") is bool:
		return false
	if settings.has("sfx_enabled") and not settings.get("sfx_enabled") is bool:
		return false
	if not settings.get("fullscreen") is bool:
		return false
	if settings.has("window_mode"):
		var mode := _normalized_int(settings.get("window_mode"), -1)
		if mode < WINDOW_MODE_WINDOWED or mode > WINDOW_MODE_FULLSCREEN:
			return false
	if settings.has("operation_mode"):
		var operation_mode := _normalized_int(settings.get("operation_mode"), -1)
		if operation_mode < OPERATION_MODE_MOUSE or operation_mode > OPERATION_MODE_KEYBOARD:
			return false
	if settings.has("language") \
			and str(settings.get("language")) not in [LANGUAGE_CHINESE, LANGUAGE_ENGLISH]:
		return false
	return true


func _migrated_level_number(number: int, source_schema: int) -> int:
	if number <= 0:
		return 0
	if source_schema == SCHEMA_VERSION:
		return number if _is_valid_level(number) else 0
	if source_schema == TWENTY_ONE_LEVEL_SCHEMA_VERSION:
		return number if number <= 21 else 0
	if source_schema == FOURTEEN_LEVEL_SCHEMA_VERSION:
		return number if number <= 14 else 0
	if source_schema == TWELVE_LEVEL_SCHEMA_VERSION:
		return number if number <= 12 else 0
	if number >= 1 and number <= 4:
		return number
	if number == 5:
		return 7
	if (
		source_schema == OCEAN_PROGRESS_SCHEMA_VERSION
		and number >= 6
		and number <= 10
	):
		return number + 2
	return 0


func _normalized_int(value: Variant, fallback: int) -> int:
	if typeof(value) == TYPE_INT:
		return int(value)
	if typeof(value) == TYPE_FLOAT and is_finite(float(value)):
		var rounded := roundi(float(value))
		if is_equal_approx(float(value), float(rounded)):
			return rounded
	return fallback


func _is_valid_level(number: int) -> bool:
	for level in GreenSweeperLevels.LEVELS:
		if int(level["number"]) == number:
			return true
	return false


func _remove_file(path: String) -> void:
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
