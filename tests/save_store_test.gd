extends SceneTree

const SaveStore = preload("../scripts/save_store.gd")
const TEST_PATH := "user://green_sweeper_save_test.json"
const TEMP_PATH := TEST_PATH + ".tmp"
const BACKUP_PATH := TEST_PATH + ".bak"

var _failures: Array[String] = []


func _init() -> void:
	call_deferred("_run_tests")


func _run_tests() -> void:
	_cleanup()
	_test_defaults()
	_test_save_and_load()
	_test_schema_one_scan_migration()
	_test_schema_two_ocean_migration()
	_test_schema_six_universe_migration()
	_test_universe_board_tracking()
	_test_schema_seven_universe_validation()
	_test_schema_seven_cleared_migration()
	_test_scan_limits_and_grant()
	_test_legacy_display_migration()
	_test_removed_level_migration()
	_test_backup_recovery()
	_test_structural_corruption_uses_backup()
	_test_corrupt_file_falls_back()
	_test_unlocking()
	_test_best_time_only_improves()
	_test_ocean_progress_persistence()
	_test_settings_limits()
	_cleanup()

	if _failures.is_empty():
		print("GreenSweeperSaveStore: all tests passed")
		quit(0)
		return
	for failure in _failures:
		push_error(failure)
	quit(1)


func _test_defaults() -> void:
	var store = SaveStore.new(TEST_PATH)
	var data: Dictionary = store.get_data()
	_check(data["schema_version"] == 7, "default schema version should be 7")
	_check(store.get_last_played_level() == 0, "default last played level should be 0")
	_check(not store.has_seen_first_move_guide(), "new saves should show the first-move guide")
	_check(store.get_scan_energy() == 0, "new saves should start with empty scan energy")
	_check(not store.has_claimed_level_one_scan_grant(), "new saves should not pre-claim the level-one grant")
	_check(store.get_universe_boards_created() == 0, "new saves should start with no universe boards")
	_check(store.get_universe_boards_cleared() == 0, "new saves should start with no cleared universe boards")
	_check(
		not store.has_triggered_universe_thousand_milestone(),
		"new saves should not pre-claim the thousand-board milestone"
	)
	_check(data["levels"].size() == 21, "defaults should contain all twenty-one levels")
	for number in range(1, 22):
		_check(not store.is_level_completed(number), "level %d should default to incomplete" % number)
		_check(store.get_best_time_ms(number) == -1, "level %d should default to no best time" % number)
	_check(is_equal_approx(store.get_master_volume(), 1.0), "default volume should be 1")
	_check(not store.is_fullscreen(), "fullscreen should default to false")
	_check(store.get_window_mode() == 1, "new saves should default to a maximized window")
	_check(store.get_operation_mode() == 0, "new saves should default to mouse operation")


func _test_save_and_load() -> void:
	var store = SaveStore.new(TEST_PATH)
	store.mark_level_started(2)
	store.record_completion(1, 4200)
	store.mark_level_started(2)
	store.mark_first_move_guide_seen()
	_check(store.claim_level_one_scan_grant(), "the first level-one grant claim should succeed")
	store.set_scan_energy(7)
	store.record_universe_board_created()
	store.record_universe_board_cleared()
	store.set_master_volume(0.35)
	store.set_fullscreen(true)
	store.set_operation_mode(1)
	_check(store.save_data(), "save_data should succeed")

	var loaded = SaveStore.new(TEST_PATH)
	loaded.load_data()
	_check(loaded.get_last_played_level() == 2, "last played level should persist")
	_check(loaded.has_seen_first_move_guide(), "first-move guide state should persist")
	_check(loaded.get_scan_energy() == 7, "shared scan energy should persist")
	_check(loaded.has_claimed_level_one_scan_grant(), "the one-time scan grant should persist")
	_check(loaded.get_universe_boards_created() == 1, "universe board count should persist")
	_check(loaded.get_universe_boards_cleared() == 1, "universe cleared count should persist")
	_check(
		not loaded.has_triggered_universe_thousand_milestone(),
		"unclaimed universe milestone state should persist"
	)
	_check(loaded.is_level_completed(1), "completion should persist")
	_check(loaded.get_best_time_ms(1) == 4200, "best time should persist")
	_check(is_equal_approx(loaded.get_master_volume(), 0.35), "volume should persist")
	_check(loaded.is_fullscreen(), "fullscreen should persist")
	_check(loaded.get_window_mode() == 2, "legacy fullscreen API should map to borderless fullscreen")
	_check(loaded.get_operation_mode() == 1, "keyboard operation mode should persist")


func _test_schema_one_scan_migration() -> void:
	_cleanup()
	var source_store = SaveStore.new(TEST_PATH)
	var legacy_data: Dictionary = source_store.get_data()
	legacy_data["schema_version"] = 1
	legacy_data.erase("scan")
	legacy_data["last_played_level"] = 2
	var file := FileAccess.open(TEST_PATH, FileAccess.WRITE)
	file.store_string(JSON.stringify(legacy_data))
	file.close()
	var loaded = SaveStore.new(TEST_PATH)
	var migrated: Dictionary = loaded.load_data()
	_check(migrated["schema_version"] == 7, "schema-one saves should normalize to schema seven")
	_check(loaded.get_last_played_level() == 2, "schema migration should preserve progress")
	_check(loaded.get_scan_energy() == 0, "schema-one saves should migrate with empty energy")
	_check(not loaded.has_claimed_level_one_scan_grant(), "schema-one saves should leave the one-time grant available")
	_check(loaded.get_universe_boards_created() == 0, "schema-one saves should start universe progress at zero")
	_check(loaded.get_universe_boards_cleared() == 0, "schema-one saves should start universe cleared progress at zero")
	_cleanup()


func _test_schema_two_ocean_migration() -> void:
	_cleanup()
	var source_store = SaveStore.new(TEST_PATH)
	var schema_two_data: Dictionary = source_store.get_data()
	schema_two_data["schema_version"] = 2
	for number in range(6, 11):
		schema_two_data["levels"].erase(str(number))
	schema_two_data["last_played_level"] = 2
	schema_two_data["levels"]["1"] = {
		"completed": true,
		"best_time_ms": 4100,
	}
	schema_two_data["scan"]["energy"] = 7
	var file := FileAccess.open(TEST_PATH, FileAccess.WRITE)
	file.store_string(JSON.stringify(schema_two_data))
	file.close()
	var loaded = SaveStore.new(TEST_PATH)
	var migrated: Dictionary = loaded.load_data()
	_check(migrated["schema_version"] == 7, "schema-two saves should normalize to schema seven")
	_check(loaded.get_last_played_level() == 2, "schema-two migration should preserve land progress")
	_check(loaded.is_level_completed(1), "schema-two migration should preserve land completion")
	_check(loaded.get_scan_energy() == 7, "schema-two migration should preserve scan energy")
	_check(migrated["levels"].size() == 21, "schema-two migration should add all current levels")
	for number in range(6, 11):
		_check(not loaded.is_level_completed(number), "migrated ocean level %d should start incomplete" % number)
	_cleanup()


func _test_schema_six_universe_migration() -> void:
	_cleanup()
	var source_store = SaveStore.new(TEST_PATH)
	var schema_six_data: Dictionary = source_store.get_data()
	schema_six_data["schema_version"] = 6
	schema_six_data.erase("universe")
	schema_six_data["last_played_level"] = 21
	for number in range(1, 22):
		schema_six_data["levels"][str(number)] = {
			"completed": true,
			"best_time_ms": 1000 + number,
		}
	var file := FileAccess.open(TEST_PATH, FileAccess.WRITE)
	file.store_string(JSON.stringify(schema_six_data))
	file.close()
	var loaded = SaveStore.new(TEST_PATH)
	var migrated: Dictionary = loaded.load_data()
	_check(migrated["schema_version"] == 7, "schema-six saves should normalize to schema seven")
	_check(migrated["levels"].size() == 21, "schema-six migration should keep all twenty-one levels")
	_check(loaded.get_last_played_level() == 21, "schema-six migration should preserve level 21 as the continue target")
	for number in range(1, 22):
		_check(loaded.is_level_completed(number), "schema-six migration should preserve level %d completion" % number)
		_check(
			loaded.get_best_time_ms(number) == 1000 + number,
			"schema-six migration should preserve level %d best time" % number
		)
	_check(loaded.get_universe_boards_created() == 0, "schema-six migration should add a zero universe count")
	_check(loaded.get_universe_boards_cleared() == 0, "schema-six migration should add a zero universe cleared count")
	_check(
		not loaded.has_triggered_universe_thousand_milestone(),
		"schema-six migration should add an unclaimed universe milestone"
	)
	_cleanup()


func _test_universe_board_tracking() -> void:
	_cleanup()
	var store = SaveStore.new(TEST_PATH)
	for _index in range(999):
		store.record_universe_board_created()
	_check(store.get_universe_boards_created() == 999, "every opened universe board should increment the started count")
	_check(store.get_universe_boards_cleared() == 0, "opening universe boards must not count as clearing them")
	_check(
		not store.has_triggered_universe_thousand_milestone(),
		"the universe milestone should remain unclaimed before clears"
	)
	var claimed_early := false
	for _index in range(999):
		if store.record_universe_board_cleared():
			claimed_early = true
	_check(not claimed_early, "the universe milestone should not trigger before one thousand cleared boards")
	_check(store.get_universe_boards_cleared() == 999, "every cleared universe board should increment the cleared count")
	_check(
		not store.has_triggered_universe_thousand_milestone(),
		"the universe milestone should remain unclaimed at 999 cleared boards"
	)
	_check(store.record_universe_board_cleared(), "the thousandth cleared universe board should claim the milestone")
	_check(store.get_universe_boards_cleared() == 1000, "the milestone claim should retain the thousandth increment")
	_check(
		store.has_triggered_universe_thousand_milestone(),
		"the thousandth cleared universe board should update milestone state immediately"
	)
	_check(
		not store.record_universe_board_cleared(),
		"universe milestone claims after the first should return false"
	)
	_check(store.get_universe_boards_cleared() == 1001, "universe cleared count should continue past the milestone")
	store.record_universe_board_created()
	_check(store.get_universe_boards_created() == 1000, "universe started count should continue independently")
	_check(store.save_data(), "universe progress should save")
	var loaded = SaveStore.new(TEST_PATH)
	loaded.load_data()
	_check(loaded.get_universe_boards_created() == 1000, "universe started count should survive reload")
	_check(loaded.get_universe_boards_cleared() == 1001, "universe cleared count should survive reload")
	_check(
		loaded.has_triggered_universe_thousand_milestone(),
		"claimed universe milestone state should survive reload"
	)
	_cleanup()


func _test_schema_seven_universe_validation() -> void:
	_cleanup()
	var source_store = SaveStore.new(TEST_PATH)
	var valid_data: Dictionary = source_store.get_data()
	valid_data["levels"]["1"] = {
		"completed": true,
		"best_time_ms": 1234,
	}
	var invalid_universes: Array = [
		null,
		[],
		{},
		{"boards_created": 0},
		{"thousand_milestone_triggered": false},
		{"boards_created": -1, "thousand_milestone_triggered": false},
		{"boards_created": 1.5, "thousand_milestone_triggered": false},
		{"boards_created": 0, "thousand_milestone_triggered": 0},
		{"boards_created": 0, "boards_cleared": -1, "thousand_milestone_triggered": false},
		{"boards_created": 0, "boards_cleared": 2.5, "thousand_milestone_triggered": false},
		{"boards_created": 0, "boards_cleared": "9", "thousand_milestone_triggered": false},
	]
	for fixture_index in invalid_universes.size():
		var malformed_data := valid_data.duplicate(true)
		malformed_data["universe"] = invalid_universes[fixture_index]
		var file := FileAccess.open(TEST_PATH, FileAccess.WRITE)
		file.store_string(JSON.stringify(malformed_data))
		file.close()
		var loaded = SaveStore.new(TEST_PATH)
		loaded.load_data()
		_check(
			not loaded.is_level_completed(1),
			"schema-seven universe fixture %d should fail strict validation" % fixture_index
		)
	valid_data["universe"] = {
		"boards_created": 42,
		"boards_cleared": 40,
		"thousand_milestone_triggered": false,
	}
	var valid_file := FileAccess.open(TEST_PATH, FileAccess.WRITE)
	valid_file.store_string(JSON.stringify(valid_data))
	valid_file.close()
	var valid_loaded = SaveStore.new(TEST_PATH)
	valid_loaded.load_data()
	_check(valid_loaded.is_level_completed(1), "valid schema-seven universe data should load")
	_check(valid_loaded.get_universe_boards_created() == 42, "valid schema-seven universe count should load")
	_check(valid_loaded.get_universe_boards_cleared() == 40, "valid schema-seven universe cleared count should load")
	_check(
		not valid_loaded.has_triggered_universe_thousand_milestone(),
		"valid schema-seven milestone state should load"
	)
	_cleanup()


func _test_schema_seven_cleared_migration() -> void:
	_cleanup()
	var source_store = SaveStore.new(TEST_PATH)
	var legacy_data: Dictionary = source_store.get_data()
	legacy_data["universe"] = {
		"boards_created": 42,
		"thousand_milestone_triggered": false,
	}
	var file := FileAccess.open(TEST_PATH, FileAccess.WRITE)
	file.store_string(JSON.stringify(legacy_data))
	file.close()
	var loaded = SaveStore.new(TEST_PATH)
	loaded.load_data()
	_check(loaded.get_universe_boards_created() == 42, "cleared-count migration should keep the started count")
	_check(
		loaded.get_universe_boards_cleared() == 42,
		"saves predating cleared tracking should carry their progress over as cleared"
	)
	_check(
		not loaded.has_triggered_universe_thousand_milestone(),
		"cleared-count migration should not claim the milestone"
	)
	loaded.record_universe_board_cleared()
	_check(loaded.get_universe_boards_cleared() == 43, "cleared tracking should resume after migration")
	_check(loaded.save_data(), "migrated cleared progress should save")
	var reloaded = SaveStore.new(TEST_PATH)
	reloaded.load_data()
	_check(reloaded.get_universe_boards_cleared() == 43, "migrated cleared progress should persist")
	_cleanup()


func _test_scan_limits_and_grant() -> void:
	var store = SaveStore.new(TEST_PATH)
	_check(store.get_difficulty() == GreenSweeperLevels.Difficulty.NORMAL, "new saves start on Normal")
	store.set_scan_energy(-4)
	_check(store.get_scan_energy() == 0, "scan energy should clamp at zero")
	store.set_scan_energy(30)
	_check(store.get_scan_energy() == 15, "a Normal meter holds up to max chapter capacity (15)")
	store.set_difficulty(GreenSweeperLevels.Difficulty.HELL)
	_check(store.claim_level_one_scan_grant(), "the unclaimed grant should fill the level-1 meter")
	_check(store.get_scan_energy() == 15, "the one-time grant fills a level-1 Hell meter (15)")
	store.set_scan_energy(24)
	_check(store.save_data(), "Hell energy above Normal cap can be saved")
	var loaded = SaveStore.new(TEST_PATH)
	loaded.load_data()
	_check(loaded.get_difficulty() == GreenSweeperLevels.Difficulty.HELL and loaded.get_scan_energy() == 24, "Hell energy up to 27 survives reload")
	loaded.set_difficulty(GreenSweeperLevels.Difficulty.NORMAL)
	_check(loaded.get_scan_energy() == 15, "switching to Normal clamps carried energy")
	loaded.set_scan_energy(4)
	_check(not loaded.claim_level_one_scan_grant(), "a difficulty change cannot reclaim the grant")
	_check(loaded.get_scan_energy() == 4, "a repeated grant claim should not refill energy")


func _test_legacy_display_migration() -> void:
	_cleanup()
	var legacy_store = SaveStore.new(TEST_PATH)
	var legacy_data: Dictionary = legacy_store.get_data()
	legacy_data["settings"].erase("difficulty")
	legacy_data["scan"]["energy"] = 12
	legacy_data["settings"].erase("window_mode")
	legacy_data["settings"].erase("operation_mode")
	legacy_data["settings"]["fullscreen"] = false
	var file := FileAccess.open(TEST_PATH, FileAccess.WRITE)
	file.store_string(JSON.stringify(legacy_data))
	file.close()
	var loaded = SaveStore.new(TEST_PATH)
	loaded.load_data()
	_check(loaded.get_difficulty() == GreenSweeperLevels.Difficulty.HARD and loaded.get_scan_energy() == 12, "older saves keep the original difficulty and full meter")
	_check(loaded.get_window_mode() == 1, "legacy windowed saves should migrate to maximized window")
	_check(loaded.get_operation_mode() == 0, "legacy saves should default to mouse operation")
	legacy_data["settings"]["fullscreen"] = true
	file = FileAccess.open(TEST_PATH, FileAccess.WRITE)
	file.store_string(JSON.stringify(legacy_data))
	file.close()
	loaded.load_data()
	_check(loaded.get_window_mode() == 2, "legacy fullscreen saves should migrate to borderless fullscreen")
	_cleanup()


func _test_removed_level_migration() -> void:
	_cleanup()
	var legacy_store = SaveStore.new(TEST_PATH)
	var legacy_data: Dictionary = legacy_store.get_data()
	legacy_data["schema_version"] = 1
	legacy_data.erase("scan")
	for number in range(7, 11):
		legacy_data["levels"].erase(str(number))
	legacy_data["last_played_level"] = 6
	legacy_data.erase("first_move_guide_seen")
	legacy_data["levels"]["6"] = {
		"completed": true,
		"best_time_ms": 7200,
	}
	var file := FileAccess.open(TEST_PATH, FileAccess.WRITE)
	file.store_string(JSON.stringify(legacy_data))
	file.close()
	var loaded = SaveStore.new(TEST_PATH)
	loaded.load_data()
	_check(loaded.get_last_played_level() == 0, "removed level 6 should not remain the continue target")
	_check(loaded.has_seen_first_move_guide(), "legacy play progress should keep the guide dismissed")
	_check(loaded.get_data()["levels"].size() == 21, "migration should create all current level records")
	_check(not loaded.is_level_completed(6), "removed level 6 should not become ocean level 6 progress")
	_cleanup()


func _test_backup_recovery() -> void:
	_cleanup()
	var store = SaveStore.new(TEST_PATH)
	store.record_completion(1, 3600)
	_check(store.save_data(), "backup fixture should save")
	var rename_error := DirAccess.rename_absolute(
		ProjectSettings.globalize_path(TEST_PATH),
		ProjectSettings.globalize_path(BACKUP_PATH)
	)
	_check(rename_error == OK, "backup fixture should simulate an interrupted replacement")
	var recovered = SaveStore.new(TEST_PATH)
	recovered.load_data()
	_check(recovered.is_level_completed(1), "a missing primary save should recover from backup")
	_check(recovered.get_best_time_ms(1) == 3600, "backup recovery should preserve the best time")
	recovered.record_completion(2, 4800)
	_check(recovered.save_data(), "saving after backup recovery should succeed")
	_check(FileAccess.file_exists(TEST_PATH), "saving after recovery should create a new primary file")
	_check(FileAccess.file_exists(BACKUP_PATH), "saving after recovery should preserve the only prior backup")
	var saved_again = SaveStore.new(TEST_PATH)
	saved_again.load_data()
	_check(saved_again.is_level_completed(2), "the new primary should contain progress saved after recovery")
	_cleanup()


func _test_structural_corruption_uses_backup() -> void:
	_cleanup()
	var store = SaveStore.new(TEST_PATH)
	store.record_completion(1, 5100)
	_check(store.save_data(), "structural corruption fixture should create its first save")
	store.set_master_volume(0.6)
	_check(store.save_data(), "structural corruption fixture should create a backup")
	var file := FileAccess.open(TEST_PATH, FileAccess.WRITE)
	_check(file != null, "structurally corrupt fixture should open")
	if file != null:
		file.store_string('{"schema_version":1}')
		file.close()
	var recovered = SaveStore.new(TEST_PATH)
	recovered.load_data()
	_check(recovered.is_level_completed(1), "an incomplete primary structure should fall back to the valid backup")
	_check(recovered.get_best_time_ms(1) == 5100, "structural backup recovery should preserve progress")
	_cleanup()


func _test_corrupt_file_falls_back() -> void:
	var file := FileAccess.open(TEST_PATH, FileAccess.WRITE)
	_check(file != null, "corrupt-file fixture should open")
	if file != null:
		file.store_string("{not valid json")
		file.close()
	var store = SaveStore.new(TEST_PATH)
	store.load_data()
	_check(store.get_last_played_level() == 0, "corrupt data should reset last played level")
	_check(not store.is_level_completed(1), "corrupt data should reset completion")
	_check(is_equal_approx(store.get_master_volume(), 1.0), "corrupt data should reset settings")


func _test_unlocking() -> void:
	var store = SaveStore.new(TEST_PATH)
	_check(store.is_level_unlocked(1), "first level should always be unlocked")
	_check(store.is_level_unlocked(2) == SaveStore.TEST_ALL_LEVELS_UNLOCKED, "initial access to level 2 follows the playtest unlock setting")
	store.record_completion(1, 1000)
	_check(store.is_level_unlocked(2), "completing level 1 should unlock level 2")
	_check(store.is_level_unlocked(3) == SaveStore.TEST_ALL_LEVELS_UNLOCKED, "a level beyond campaign progress follows the playtest unlock setting")
	_check(not store.is_level_unlocked(0), "invalid level should not be unlocked")
	for number in range(8, 15):
		_check(store.is_level_unlocked(number), "ocean level %d should remain directly available" % number)
	_check(not store.is_level_unlocked(22), "a level beyond the campaign should not be unlocked")


func _test_best_time_only_improves() -> void:
	var store = SaveStore.new(TEST_PATH)
	store.record_completion(1, 5000)
	store.record_completion(1, 7000)
	_check(store.get_best_time_ms(1) == 5000, "slower completion should not replace best time")
	store.record_completion(1, 3000)
	_check(store.get_best_time_ms(1) == 3000, "faster completion should replace best time")


func _test_ocean_progress_persistence() -> void:
	_cleanup()
	var store = SaveStore.new(TEST_PATH)
	store.mark_level_started(6)
	store.record_completion(6, 6800)
	store.record_completion(6, 7200)
	_check(store.get_last_played_level() == 6, "ocean play should become the continue target")
	_check(store.is_level_completed(6), "ocean completion should be recorded")
	_check(store.get_best_time_ms(6) == 6800, "slower ocean times should not replace the best time")
	_check(store.save_data(), "ocean progress should save")
	var loaded = SaveStore.new(TEST_PATH)
	loaded.load_data()
	_check(loaded.get_last_played_level() == 6, "ocean continue target should survive reload")
	_check(loaded.is_level_completed(6), "ocean completion should survive reload")
	_check(loaded.get_best_time_ms(6) == 6800, "ocean best time should survive reload")
	_cleanup()


func _test_settings_limits() -> void:
	var store = SaveStore.new(TEST_PATH)
	store.set_master_volume(-0.5)
	_check(is_equal_approx(store.get_master_volume(), 0.0), "volume should clamp at 0")
	store.set_master_volume(1.5)
	_check(is_equal_approx(store.get_master_volume(), 1.0), "volume should clamp at 1")
	store.set_fullscreen(true)
	_check(store.is_fullscreen(), "fullscreen setter should accept true")
	store.set_fullscreen(false)
	_check(not store.is_fullscreen(), "fullscreen setter should accept false")
	_check(store.get_window_mode() == 1, "legacy false fullscreen should map to maximized window")
	store.set_window_mode(0)
	_check(store.get_window_mode() == 0, "windowed mode should be stored")
	store.set_window_mode(2)
	_check(store.get_window_mode() == 2 and store.is_fullscreen(), "borderless fullscreen mode should be stored")
	store.set_window_mode(99)
	_check(store.get_window_mode() == 1, "invalid display modes should fall back to maximized")
	store.set_operation_mode(1)
	_check(store.get_operation_mode() == 1, "keyboard operation mode should be stored")
	store.set_operation_mode(99)
	_check(store.get_operation_mode() == 0, "invalid operation modes should fall back to mouse")


func _check(condition: bool, message: String) -> void:
	if not condition:
		_failures.append(message)


func _cleanup() -> void:
	for path in [TEST_PATH, TEMP_PATH, BACKUP_PATH]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
