extends Node

var failures := 0
var scenarios := 0
var completed_intros := 0
var game: Control
var board: MinesweeperBoard
var guide: FirstMoveGuide


func _ready() -> void:
	call_deferred("_run")


func _expect(condition: bool, detail: String) -> void:
	if not condition:
		failures += 1
		push_error(detail)


func _settle() -> void:
	await get_tree().process_frame
	await get_tree().process_frame


func _place_mines() -> void:
	board.mines.fill(false)
	for index in [0, 4, 20, 22, 24]:
		board.mines[index] = true
	board.set_opening_assist_mode(MinesweeperBoard.OpeningAssist.NONE)
	board.call("_calculate_adjacent_counts")
	board.call("_refresh_all_cells")


func _prepare(preflag: bool = false) -> void:
	game.set_seen_mechanic_guides([])
	game.set_operation_mode(0)
	game.start_level(0, 12)
	_place_mines()
	if preflag:
		board.toggle_flag(4)
	completed_intros = 0
	board.reveal_cell(6)
	await _settle()
	_expect(guide.is_dialogue_mode(), "The charged first-level probe starts its introduction.")


func _press_c() -> void:
	var event := InputEventKey.new()
	event.pressed = true
	event.keycode = KEY_C
	event.physical_keycode = KEY_C
	game.call("_unhandled_input", event)


func _probe(index: int) -> void:
	var actors: LandTabletopActors = game.get("land_tabletop_actors")
	actors.robot_hotspot.pressed.emit()
	_expect(board.scan_target_mode, "Clicking Ren must enable real cell targeting.")
	game.call("_on_scan_target_requested", index)


func _test_required_scan_and_reveal_bonus() -> void:
	await _prepare()
	var before := board.revealed_safe_count
	guide.exit_button.pressed.emit()
	guide.complete_dialogue()
	game.call("_on_tutorial_exit_requested")
	board.reveal_cell(1)
	_expect(guide.is_dialogue_mode() and completed_intros == 0, "Skip and ordinary board clicks cannot complete the probe introduction.")
	_expect(board.revealed_safe_count == before, "Normal reveals wait until the introductory probe is used.")
	_expect(not guide.exit_button.visible, "The introductory probe has no skip control.")
	guide.next_button.pressed.emit()
	_expect(not guide.next_button.visible, "The final page waits for a real probe instead of a finish button.")
	guide.call("_on_next_pressed")
	_expect(completed_intros == 0, "Advancing past the last page cannot bypass the required probe.")
	game.set_session_paused(true)
	game.set_session_paused(false)
	_expect(not board.interaction_enabled, "Resuming cannot bypass the probe requirement.")
	_probe(0)
	_expect(board.confirmed[0] and completed_intros == 1, "A real mine probe completes the introduction exactly once.")
	_expect(game.get_scan_energy() == 0, "The introductory probe is consumed before its replacement is earned.")
	board.reveal_cell(6)
	board.toggle_flag(0)
	_expect(game.get_scan_energy() == 0, "An already open cell and an automatic marker do not earn the replacement.")
	board.reveal_cell(1)
	_expect(board.revealed[1] and game.get_scan_energy() == 12, "The next productive reveal grants one full probe.")
	_probe(4)
	board.reveal_cell(3)
	_expect(game.get_scan_energy() == 1, "Using the replacement does not grant another replacement.")
	scenarios += 1


func _test_keyboard_cancel_and_safe_probe() -> void:
	await _prepare()
	game.set_operation_mode(1)
	guide.next_button.pressed.emit()
	_press_c()
	_expect(board.scan_target_mode and not guide.visible, "Keyboard activation exposes the board without marking the introduction read.")
	game.call("_on_scan_target_requested", 6)
	_expect(game.get_scan_energy() == 12 and completed_intros == 0, "An invalid probe target consumes nothing and does not complete the introduction.")
	_press_c()
	_expect(guide.visible and guide.is_dialogue_mode() and completed_intros == 0, "Cancel returns to the same required introduction.")
	_expect(not board.interaction_enabled, "Cancel does not unlock ordinary board actions.")
	_press_c()
	game.call("_on_scan_target_requested", 1)
	_expect(board.revealed[1] and completed_intros == 1, "A valid keyboard probe completes the introduction.")
	_expect(game.get_scan_energy() == 0, "The probe's own safe reveal must not trigger its replacement.")
	board.toggle_flag(4)
	_expect(game.get_scan_energy() == 12, "The first subsequent flag placement can earn the replacement.")
	scenarios += 1


func _test_repeated_flags_do_not_earn_bonus() -> void:
	await _prepare(true)
	_probe(0)
	board.toggle_flag(4)
	board.toggle_flag(4)
	_expect(game.get_scan_energy() == 0, "Removing and replacing an old flag do not count as a new productive operation.")
	board.toggle_flag(20)
	_expect(game.get_scan_energy() == 12, "A genuinely new flag placement earns the pending replacement.")
	scenarios += 1


func _test_productive_chord_earns_bonus() -> void:
	await _prepare()
	_probe(0)
	var before := board.revealed_safe_count
	board.chord_cell(6)
	_expect(board.revealed_safe_count > before and game.get_scan_energy() == 12, "A productive expansion earns one full probe, including a winning expansion.")
	scenarios += 1


func _test_restart_before_probe() -> void:
	await _prepare()
	_press_c()
	game.restart_level()
	await _settle()
	_expect(completed_intros == 0 and not game.get("_seen_mechanic_guides").has(&"eco_scan"), "Restarting before the probe cannot mark the introduction read.")
	_expect(not board.scan_target_mode and not guide.is_dialogue_mode(), "Restart clears the abandoned targeting and required dialogue.")
	_place_mines()
	board.reveal_cell(6)
	await _settle()
	_expect(guide.is_dialogue_mode() and not guide.exit_button.visible, "The unfinished introduction remains required on retry.")
	scenarios += 1


func _test_restart_discards_pending_bonus() -> void:
	await _prepare()
	_probe(0)
	game.restart_level()
	_place_mines()
	board.reveal_cell(6)
	_expect(game.get_scan_energy() == 1, "A restart cannot carry an unearned introductory replacement into a new round.")
	scenarios += 1


func _test_regular_probe_does_not_grant_bonus() -> void:
	game.set_seen_mechanic_guides([&"eco_scan"])
	game.start_level(0, 12)
	_place_mines()
	board.reveal_cell(6)
	_probe(0)
	board.reveal_cell(1)
	_expect(game.get_scan_energy() == 1, "Normal probes keep ordinary one-point charging without a tutorial reward.")
	scenarios += 1


func _test_other_guides_remain_optional() -> void:
	game.set_seen_mechanic_guides([])
	game.start_level(2, 0)
	await _settle()
	_expect(guide.is_dialogue_mode() and guide.exit_button.visible, "Unrelated mechanism explanations remain skippable.")
	guide.exit_button.pressed.emit()
	_expect(not guide.is_dialogue_mode(), "The ordinary skip button still closes another mechanism guide.")
	scenarios += 1


func _run() -> void:
	game = load("res://scenes/main.tscn").instantiate()
	game.set("auto_start", false)
	add_child(game)
	game.set_first_move_guide_enabled(false)
	board = game.get("board") as MinesweeperBoard
	guide = game.get("first_move_guide") as FirstMoveGuide
	game.mechanic_guide_completed.connect(func(id: StringName) -> void:
		if id == &"eco_scan":
			completed_intros += 1
	)
	await _test_required_scan_and_reveal_bonus()
	await _test_keyboard_cancel_and_safe_probe()
	await _test_repeated_flags_do_not_earn_bonus()
	await _test_productive_chord_earns_bonus()
	await _test_restart_before_probe()
	await _test_restart_discards_pending_bonus()
	_test_regular_probe_does_not_grant_bonus()
	await _test_other_guides_remain_optional()
	print("SCAN_TUTORIAL scenarios=", scenarios, " failures=", failures, " no_save=true")
	get_tree().quit(1 if failures > 0 else 0)
