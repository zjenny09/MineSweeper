extends Control

const GAME_SCENE_PATH := "res://scenes/main.tscn"
const SKY_GAME_SCENE_PATH := "res://scenes/sky_level_15_prototype.tscn"
const UNIVERSE_GAME_SCENE_PATH := "res://scenes/universe_endless.tscn"
const BADGE_BOOK_SCENE_PATH := "res://scenes/badge_book.tscn"
const BADGE_HALL_SCENE_PATH := "res://scenes/badge_hall.tscn"
const SAVE_STORE_SCRIPT: Script = preload("res://scripts/save_store.gd")
const OCEAN_ROUTE_SCRIPT: Script = preload("res://scripts/ocean_level_route.gd")
const DEMO_CONFIG := preload("res://scripts/demo_config.gd")
const ART := preload("res://scripts/art_catalog.gd")
const LOCALIZATION_STYLE := preload("res://scripts/localization_style.gd")
const MENU_PRIMARY_PATH := ART.WELCOME_MENU_PRIMARY_NORMAL
const MENU_PRIMARY_SELECTED_PATH := ART.WELCOME_MENU_PRIMARY_HOVER
const MENU_PRIMARY_PRESSED_PATH := ART.WELCOME_MENU_PRIMARY_PRESSED
const MENU_PAPER_PATH := ART.WELCOME_MENU_SECONDARY_NORMAL
const MENU_PAPER_SELECTED_PATH := ART.WELCOME_MENU_SECONDARY_HOVER
const MENU_PAPER_PRESSED_PATH := ART.WELCOME_MENU_SECONDARY_PRESSED
const WELCOME_TITLE_LOGO_ZH_PATH := ART.WELCOME_TITLE_LOGO_ZH
const WELCOME_TITLE_LOGO_EN_PATH := ART.WELCOME_TITLE_LOGO_EN
const MENU_FONT_PATH := ART.UI_FONT
const LANGUAGE_CHINESE := "zh_CN"
const LANGUAGE_ENGLISH := "en"
const DIFFICULTY_NAMES := ["TXT_0960", "TXT_0961", "TXT_0962"]
const LEVEL_SELECT_BACKGROUND_PATH := ART.LEVEL_SELECT_DESKTOP_BACKGROUND
const LEVEL_SELECT_MAP_PATH := ART.LEVEL_SELECT_LAND_MAP
const LEVEL_SELECT_INFO_PATH := ART.LEVEL_SELECT_BOTTOM_INFO_BAR
const LEVEL_SELECT_MARKER_PATH := ART.LEVEL_SELECT_MARKER_BUTTON
const LEVEL_SELECT_SHORTCUT_PATH := ART.LEVEL_SELECT_SHORTCUT_BUTTON
const OCEAN_LEVEL_SELECT_BACKGROUND_PATH := ART.OCEAN_LEVEL_SELECT_BACKGROUND
const OCEAN_LEVEL_SELECT_MAP_PATH := ART.OCEAN_LEVEL_SELECT_MAP
const OCEAN_LEVEL_SELECT_MARKER_PATH := ART.OCEAN_LEVEL_SELECT_MARKER
const OCEAN_LEVEL_SELECT_FINAL_MARKER_PATH := ART.OCEAN_LEVEL_SELECT_FINAL_MARKER
const SKY_LEVEL_SELECT_MAP_PATH := ART.SKY_LEVEL_SELECT_MAP
const LAND_LEVEL_MARKER_POSITIONS := [
	Vector2(110, 325),
	Vector2(230, 250),
	Vector2(330, 270),
	Vector2(410, 180),
	Vector2(505, 245),
	Vector2(610, 175),
	Vector2(825, 145),
]
const OCEAN_LEVEL_MARKER_POSITIONS := [
	Vector2(105, 230),
	Vector2(230, 135),
	Vector2(355, 232),
	Vector2(480, 130),
	Vector2(605, 232),
	Vector2(730, 135),
	Vector2(855, 232),
]

const SKY_LEVEL_MARKER_POSITIONS := [
	Vector2(92, 326),
	Vector2(225, 248),
	Vector2(360, 270),
	Vector2(468, 184),
	Vector2(575, 250),
	Vector2(710, 178),
	Vector2(842, 112),
]
const MECHANIC_GUIDE_FIRST_LEVELS := {
	&"eco_scan": 1,
	&"land_obstacles": 3,
	&"pollution_nodes": 5,
	&"ancient_tree_roots": 7,
	&"hex_ocean_board": 8,
	&"coral_reefs": 10,
	&"drifting_mines": 11,
	&"tidal_zones": 13,
	&"sky_sphere": 15,
	&"sky_breeze": 17,
	&"storm_shield": 19,
	&"storm_eyes": 20,
}

@export var save_path := "user://save_v1.json"

@onready var game_host: Control = %GameHost
@onready var main_menu: Control = %MainMenu
@onready var level_select: Control = %LevelSelect
@onready var settings_page: Control = %Settings
@onready var start_button: Button = %StartButton
@onready var continue_button: Button = %ContinueButton
@onready var choose_level_button: Button = %ChooseLevelButton
@onready var settings_button: Button = %SettingsButton
@onready var exit_button: Button = %ExitButton
@onready var title_logo: TextureRect = %TitleLogo
@onready var menu_title: Label = \
		$MainMenu/PageMargin/Columns/MenuPanel/Margin/VBox/Title
@onready var menu_chinese_title: Label = \
		$MainMenu/PageMargin/Columns/MenuPanel/Margin/VBox/ChineseTitle
@onready var menu_tagline: Label = \
		$MainMenu/PageMargin/Columns/MenuPanel/Margin/VBox/Tagline
@onready var level_grid: Control = %LevelGrid
@onready var level_map_root: Control = $LevelSelect/LevelMapRoot
@onready var level_select_title: Label = $LevelSelect/LevelSelectTitle
@onready var progress_label: Label = %ProgressLabel
@onready var level_select_background: TextureRect = %LevelSelectBackground
@onready var level_map_artwork: TextureRect = %LevelMapArtwork
@onready var level_info_artwork: TextureRect = %LevelInfoArtwork
@onready var selected_level_label: Label = %SelectedLevelLabel
@onready var selected_level_status_label: Label = %SelectedLevelStatusLabel
@onready var selected_level_rules_label: Label = %SelectedLevelRulesLabel
@onready var selected_best_time_label: Label = %SelectedBestTimeLabel
@onready var level_back_button: Button = %LevelBackButton
@onready var level_help_button: Button = %LevelHelpButton
@onready var level_badge_book_button: Button = %LevelBadgeBookButton
@onready var level_previous_chapter_button: Button = %LevelPreviousChapterButton
@onready var level_next_chapter_button: Button = %LevelNextChapterButton
@onready var level_welcome_button: Button = %LevelWelcomeButton
@onready var volume_slider: HSlider = %VolumeSlider
@onready var volume_value_label: Label = %VolumeValueLabel
@onready var bgm_toggle_button: CheckButton = %BgmToggleButton
@onready var sfx_toggle_button: CheckButton = %SfxToggleButton
@onready var display_mode_option: OptionButton = %DisplayModeOption
@onready var operation_mode_option: OptionButton = %OperationModeOption
@onready var difficulty_option: OptionButton = %DifficultyOption
@onready var language_option: OptionButton = %LanguageOption
@onready var settings_help_button: Button = %SettingsHelpButton
@onready var settings_badge_book_button: Button = %SettingsBadgeBookButton
@onready var settings_back_button: Button = %SettingsBackButton
@onready var help_page: Control = %Help
@onready var version_label: Label = \
		$MainMenu/PageMargin/Columns/MenuPanel/Margin/VBox/VersionLabel

var save_store
var active_game: Control
var badge_book: BadgeBook
var badge_hall: BadgeHall
var _record_progress := true
var _persist_scan_state := true
var _persist_guide_state := true
var _persist_universe_progress := true
var _universe_milestone_hall_pending := false
var _session_seen_mechanic_guides: Dictionary = {}
var _settings_return_to_game := false
var _help_return_page := &"level_select"
var _badge_hall_return_page := &"main_menu"
var _badge_book_return_page := &"level_select"
var _badge_book_victory_level := 0
var _badge_book_chapter := &"land"
var _level_select_chapter := &"land"
var _selected_level_number := 1
var _selected_land_level_number := 1
var _selected_ocean_level_number := 8
var _selected_sky_level_number := 15
var _level_marker_buttons: Dictionary = {}
var _level_marker_texture: Texture2D
var _ocean_level_marker_texture: Texture2D
var _ocean_final_marker_texture: Texture2D
var _level_select_land_background: Texture2D
var _level_select_land_map: Texture2D
var _level_select_ocean_background: Texture2D
var _level_select_ocean_map: Texture2D
var _level_select_sky_map: Texture2D
var _runtime_texture_cache: Dictionary = {}
var _chapter_transition_running := false
var _level_select_ui_initialized := false
var _save_dirty := false
var _save_debounce_timer: Timer
var _last_scan_capacity := 0
var _is_demo := false
var _demo_badge_panel: PanelContainer
var _demo_badge_label: Label
var _demo_modal_overlay: Control
var _demo_modal_card: PanelContainer
var _demo_modal_title: Label
var _demo_modal_body: Label
var _demo_modal_highlights: Label
var _demo_modal_notice: Label
var _demo_modal_wishlist_button: Button
var _demo_modal_secondary_button: Button
var _demo_modal_menu_button: Button
var _demo_modal_mode := &""
var _demo_modal_level_number := 0


func _ready() -> void:
	_apply_menu_typography()
	_apply_menu_button_art()
	if Engine.is_editor_hint():
		return
	_is_demo = DEMO_CONFIG.is_demo_build()
	_save_debounce_timer = Timer.new()
	_save_debounce_timer.one_shot = true
	_save_debounce_timer.wait_time = 1.5
	_save_debounce_timer.timeout.connect(_flush_pending_save)
	add_child(_save_debounce_timer)
	var effective_save_path := (
		DEMO_CONFIG.DEMO_SAVE_PATH
		if _is_demo and save_path == SAVE_STORE_SCRIPT.DEFAULT_SAVE_PATH
		else save_path
	)
	save_store = SAVE_STORE_SCRIPT.new(effective_save_path)
	save_store.load_data()
	if _is_demo and save_store.get_difficulty() != GreenSweeperLevels.Difficulty.NORMAL:
		save_store.set_difficulty(GreenSweeperLevels.Difficulty.NORMAL)
		save_store.save_data()
	_last_scan_capacity = GreenSweeperLevels.scan_capacity_for_level(
		save_store.get_difficulty(),
		maxi(1, save_store.get_last_played_level())
	)
	TranslationServer.set_locale(save_store.get_language())
	volume_slider.value = save_store.get_master_volume()
	AudioManager.set_bgm_enabled(save_store.is_bgm_enabled())
	AudioManager.set_sfx_enabled(save_store.is_sfx_enabled())
	_refresh_settings_options()
	_refresh_audio_toggle_buttons()
	_on_volume_changed(volume_slider.value)
	LOCALIZATION_STYLE.apply(self, save_store.get_language())
	_refresh_menu_logo(save_store.get_language())
	if _is_demo:
		_ensure_demo_main_menu_badge()
		_ensure_demo_modal()
		_refresh_demo_localized_ui()
	_apply_display_mode(display_mode_option.selected)
	_connect_controls()

	var user_arguments := OS.get_cmdline_user_args()
	if user_arguments.has("--universe"):
		if _is_demo:
			show_main_menu()
			_show_demo_teaser_modal(&"universe")
		else:
			_start_universe_mode(false)
		return
	var requested_level := parse_level_argument(user_arguments)
	if requested_level > 0:
		if _is_demo and not DEMO_CONFIG.is_level_in_demo(requested_level):
			show_main_menu()
		else:
			start_cli_level(requested_level)
	else:
		if requested_level < 0:
			push_error(tr("TXT_0414"))
		show_main_menu()


func _refresh_menu_logo(language: String) -> void:
	if not is_instance_valid(title_logo):
		return
	var logo_path := (
		WELCOME_TITLE_LOGO_EN_PATH
		if language.begins_with("en")
		else WELCOME_TITLE_LOGO_ZH_PATH
	)
	var logo_tex := _load_runtime_texture(logo_path)
	if logo_tex != null:
		title_logo.texture = logo_tex
		title_logo.visible = true
		menu_title.visible = false
		menu_chinese_title.visible = false
	else:
		title_logo.visible = false
		menu_title.visible = true
		menu_chinese_title.visible = true


func _apply_menu_typography() -> void:
	var menu_font := load(MENU_FONT_PATH) as FontFile
	if menu_font == null:
		push_error("Menu display font could not be loaded: %s" % MENU_FONT_PATH)
		return
	for label in [menu_title, menu_chinese_title, menu_tagline]:
		label.add_theme_font_override("font", menu_font)


func _apply_menu_button_art() -> void:
	var primary_normal := _load_menu_style(MENU_PRIMARY_PATH, true)
	var primary_selected := _load_menu_style(MENU_PRIMARY_SELECTED_PATH, true)
	var primary_pressed := _load_menu_style(MENU_PRIMARY_PRESSED_PATH, true)
	var paper_normal := _load_menu_style(MENU_PAPER_PATH, false)
	var paper_selected := _load_menu_style(MENU_PAPER_SELECTED_PATH, false)
	var paper_pressed := _load_menu_style(MENU_PAPER_PRESSED_PATH, false)
	if primary_normal == null or primary_selected == null \
			or primary_pressed == null or paper_normal == null \
			or paper_selected == null or paper_pressed == null:
		return
	_apply_button_styles(
		start_button,
		primary_normal,
		primary_selected,
		primary_pressed,
		Color(1.0, 1.0, 1.0),
		Color(0.07, 0.23, 0.11, 0.88),
		20,
		2
	)
	_apply_button_styles(
		continue_button,
		primary_normal,
		primary_selected,
		primary_pressed,
		Color(1.0, 1.0, 1.0),
		Color(0.07, 0.23, 0.11, 0.88),
		20,
		2
	)
	for button in [choose_level_button, settings_button, exit_button]:
		_apply_button_styles(
			button,
			paper_normal,
			paper_selected,
			paper_pressed,
			Color(0.07, 0.24, 0.13),
			Color(1.0, 0.985, 0.92, 0.86),
			19,
			1
		)


func _ensure_level_select_ui_art() -> void:
	if _level_select_ui_initialized:
		return
	_level_select_ui_initialized = true
	level_info_artwork.texture = _load_runtime_texture(LEVEL_SELECT_INFO_PATH)
	var shortcut_texture := _load_runtime_texture(LEVEL_SELECT_SHORTCUT_PATH)
	if shortcut_texture == null:
		return
	for button in [
		level_back_button,
		level_help_button,
		level_badge_book_button,
		level_previous_chapter_button,
		level_next_chapter_button,
		level_welcome_button,
	]:
		var style := StyleBoxTexture.new()
		style.texture = shortcut_texture
		style.content_margin_left = 8.0
		style.content_margin_top = 4.0
		style.content_margin_right = 8.0
		style.content_margin_bottom = 4.0
		button.add_theme_stylebox_override("normal", style)
		button.add_theme_stylebox_override("hover", style.duplicate())
		button.add_theme_stylebox_override("pressed", style.duplicate())
		button.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
		button.add_theme_color_override("font_color", Color("fff7df"))
		button.add_theme_color_override("font_focus_color", Color("fff7df"))
		button.add_theme_color_override("font_hover_color", Color.WHITE)
		button.add_theme_color_override("font_pressed_color", Color("e8f2d8"))
		button.add_theme_color_override("font_outline_color", Color(0.12, 0.08, 0.04, 0.65))
		button.add_theme_constant_override("outline_size", 1)
		button.add_theme_font_size_override("font_size", 12)


func _apply_level_select_chapter_art() -> void:
	_ensure_level_select_ui_art()
	var ocean := _level_select_chapter == &"ocean"
	var sky := _level_select_chapter == &"sky"
	var land := not ocean and not sky
	level_previous_chapter_button.visible = not land
	level_previous_chapter_button.disabled = land
	if ocean:
		_level_select_ocean_background = _load_runtime_texture(
			OCEAN_LEVEL_SELECT_BACKGROUND_PATH
		)
		_level_select_ocean_map = _load_runtime_texture(OCEAN_LEVEL_SELECT_MAP_PATH)
		level_select_background.texture = _level_select_ocean_background
		level_map_artwork.texture = _level_select_ocean_map
	elif sky:
		_level_select_land_background = _load_runtime_texture(LEVEL_SELECT_BACKGROUND_PATH)
		_level_select_sky_map = _load_runtime_texture(SKY_LEVEL_SELECT_MAP_PATH)
		level_select_background.texture = _level_select_land_background
		level_map_artwork.texture = _level_select_sky_map
	else:
		_level_select_land_background = _load_runtime_texture(LEVEL_SELECT_BACKGROUND_PATH)
		_level_select_land_map = _load_runtime_texture(LEVEL_SELECT_MAP_PATH)
		level_select_background.texture = _level_select_land_background
		level_map_artwork.texture = _level_select_land_map
	level_map_artwork.stretch_mode = (
		TextureRect.STRETCH_SCALE
		if ocean
		else TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	)
	if sky:
		level_select_title.text = tr("TXT_0056")
		level_select_title.add_theme_color_override("font_color", Color("49658f"))
		level_previous_chapter_button.text = tr("TXT_0044")
		level_previous_chapter_button.tooltip_text = tr("TXT_0037")
		level_next_chapter_button.text = tr("TXT_0048")
		level_next_chapter_button.tooltip_text = tr("TXT_0042")
	elif ocean:
		level_select_title.text = tr("TXT_0055")
		level_select_title.add_theme_color_override("font_color", Color("175c70"))
		level_previous_chapter_button.text = tr("TXT_0043")
		level_previous_chapter_button.tooltip_text = tr("TXT_0036")
		level_next_chapter_button.text = tr("TXT_0047")
		level_next_chapter_button.tooltip_text = tr("TXT_0040")
	else:
		level_select_title.text = tr("TXT_0054")
		level_select_title.add_theme_color_override("font_color", Color("1b4d2d"))
		level_previous_chapter_button.text = tr("TXT_0045")
		level_previous_chapter_button.tooltip_text = tr("TXT_0038")
		level_next_chapter_button.text = tr("TXT_0046")
		level_next_chapter_button.tooltip_text = tr("TXT_0039")
	var shortcut_font_size := (
		10
		if save_store != null and save_store.get_language() == LANGUAGE_ENGLISH
		else 12
	)
	for button in [
		level_back_button,
		level_help_button,
		level_badge_book_button,
		level_previous_chapter_button,
		level_next_chapter_button,
		level_welcome_button,
	]:
		button.add_theme_font_size_override("font_size", shortcut_font_size)
	if ocean:
		level_select_title.offset_top = 96.0
		level_select_title.offset_bottom = 152.0
		level_map_root.offset_left = -490.0
		level_map_root.offset_top = -210.0
		level_map_root.offset_right = 490.0
		level_map_root.offset_bottom = 225.0
		level_map_root.rotation = deg_to_rad(-1.0)
	elif sky:
		level_select_title.offset_top = 108.0
		level_select_title.offset_bottom = 164.0
		level_map_root.offset_left = -490.0
		level_map_root.offset_top = -205.0
		level_map_root.offset_right = 490.0
		level_map_root.offset_bottom = 225.0
		level_map_root.rotation = deg_to_rad(-1.0)
	else:
		level_select_title.offset_top = 125.0
		level_select_title.offset_bottom = 181.0
		level_map_root.offset_left = -470.0
		level_map_root.offset_top = -190.0
		level_map_root.offset_right = 470.0
		level_map_root.offset_bottom = 230.0
		level_map_root.rotation = deg_to_rad(-4.5)


func _load_runtime_texture(path: String) -> Texture2D:
	if _runtime_texture_cache.has(path):
		return _runtime_texture_cache[path] as Texture2D
	var texture := load(path) as Texture2D
	if texture == null:
		push_error("Shell artwork could not be loaded: %s" % path)
		return null
	_runtime_texture_cache[path] = texture
	return texture


func _load_menu_style(path: String, is_primary: bool = false) -> StyleBoxTexture:
	var texture := _load_runtime_texture(path)
	if texture == null:
		push_error("Menu paper artwork could not be loaded: %s" % path)
		return null
	var style := StyleBoxTexture.new()
	style.texture = texture
	style.content_margin_left = 38.0 if is_primary else 16.0
	style.content_margin_top = 4.0
	style.content_margin_right = 12.0 if is_primary else 16.0
	style.content_margin_bottom = 10.0
	style.expand_margin_left = 6.0
	style.expand_margin_top = 4.0
	style.expand_margin_right = 6.0
	style.expand_margin_bottom = 8.0
	return style


func _apply_button_styles(
	button: Button,
	normal_style: StyleBoxTexture,
	hover_style: StyleBoxTexture,
	pressed_style: StyleBoxTexture,
	focus_font_color: Color,
	outline_color: Color,
	font_size: int,
	outline_size: int = 1
) -> void:
	button.add_theme_stylebox_override("normal", normal_style)
	button.add_theme_stylebox_override("hover", hover_style)
	button.add_theme_stylebox_override("pressed", pressed_style)
	button.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	button.add_theme_color_override("font_focus_color", focus_font_color)
	button.add_theme_color_override("font_outline_color", outline_color)
	button.add_theme_constant_override("outline_size", outline_size)
	button.add_theme_font_size_override("font_size", font_size)


func _notification(what: int) -> void:
	if what in [NOTIFICATION_WM_CLOSE_REQUEST, NOTIFICATION_EXIT_TREE]:
		_flush_pending_save()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey:
		var key_event := event as InputEventKey
		if key_event.pressed and not key_event.echo:
			var toggles_display := key_event.keycode == KEY_F11 \
					or (key_event.keycode == KEY_ENTER and key_event.alt_pressed)
			if toggles_display:
				_toggle_display_mode()
				get_viewport().set_input_as_handled()
				return
	if not event.is_action_pressed("ui_cancel"):
		return
	if is_instance_valid(_demo_modal_overlay) and _demo_modal_overlay.visible:
		_close_demo_modal()
		get_viewport().set_input_as_handled()
	elif is_instance_valid(badge_book) and badge_book.visible:
		badge_book.request_close()
		get_viewport().set_input_as_handled()
	elif is_instance_valid(badge_hall) and badge_hall.visible:
		_close_badge_hall()
		get_viewport().set_input_as_handled()
	elif help_page.visible:
		_close_help()
		get_viewport().set_input_as_handled()
	elif settings_page.visible:
		_close_settings()
		get_viewport().set_input_as_handled()
	elif level_select.visible:
		_on_level_back_pressed()
		get_viewport().set_input_as_handled()


func show_main_menu() -> void:
	if is_instance_valid(settings_page) and settings_page.visible and save_store != null:
		_save_immediately()
	else:
		_flush_pending_save()
	_settings_return_to_game = false
	_destroy_active_game()
	_show_only(main_menu)
	AudioManager.play_menu_bgm()
	_refresh_continue_button()
	start_button.grab_focus()


func show_level_select(preserve_active_game: bool = false) -> void:
	_flush_pending_save()
	_settings_return_to_game = false
	if preserve_active_game and is_instance_valid(active_game):
		var active_level_number := int(active_game.get("current_level_index")) + 1
		if active_level_number >= 15:
			_level_select_chapter = &"sky"
		elif active_level_number >= 8:
			_level_select_chapter = &"ocean"
		else:
			_level_select_chapter = &"land"
	else:
		_level_select_chapter = &"land"
		_destroy_active_game()
	if _level_select_chapter == &"sky":
		_selected_level_number = _selected_sky_level_number
	elif _level_select_chapter == &"ocean":
		_selected_level_number = _selected_ocean_level_number
	else:
		_selected_level_number = _selected_land_level_number
	_apply_level_select_chapter_art()
	_rebuild_level_cards()
	_show_only(level_select)
	AudioManager.play_menu_bgm()
	level_back_button.text = tr("TXT_0495")
	level_back_button.grab_focus()


func show_settings(return_to_game: bool = false) -> void:
	_settings_return_to_game = return_to_game and is_instance_valid(active_game)
	_show_only(settings_page)
	volume_slider.grab_focus()


func _show_help(return_page: StringName) -> void:
	_help_return_page = return_page
	_show_only(help_page)
	help_page.call(
		"open_for",
		_help_section_for_context(return_page),
		save_store.get_operation_mode() == 1
	)


func _help_section_for_context(return_page: StringName) -> StringName:
	var from_game := return_page == &"game" \
			or (return_page == &"settings" and _settings_return_to_game)
	if from_game and is_instance_valid(active_game):
		if active_game.scene_file_path == UNIVERSE_GAME_SCENE_PATH:
			return &"universe"
		var level_index := int(active_game.get("current_level_index"))
		if level_index >= 14:
			return &"sky"
		if level_index >= 7:
			return &"ocean"
		return &"land"
	return &"menus" if return_page == &"settings" else _level_select_chapter


func _close_help() -> void:
	if _help_return_page == &"game" and is_instance_valid(active_game):
		_show_only(game_host)
		var pause_help := active_game.get_node_or_null("%PauseHelpButton") as Button
		if pause_help != null:
			pause_help.grab_focus()
		return
	if _help_return_page == &"settings":
		_show_only(settings_page)
		settings_help_button.grab_focus()
		return
	_show_only(level_select)
	level_help_button.grab_focus()


func _completed_level_numbers(extra_level: int = 0) -> Array[int]:
	var completed_levels: Array[int] = []
	for level_number in range(1, 22):
		if save_store.is_level_completed(level_number):
			completed_levels.append(level_number)
	if extra_level > 0 and extra_level not in completed_levels:
		completed_levels.append(extra_level)
	return completed_levels


func _ensure_badge_book() -> BadgeBook:
	if is_instance_valid(badge_book):
		return badge_book
	var scene := load(BADGE_BOOK_SCENE_PATH) as PackedScene
	badge_book = scene.instantiate() as BadgeBook
	badge_book.visible = false
	add_child(badge_book)
	badge_book.closed.connect(_close_badge_book)
	badge_book.next_level_requested.connect(_continue_from_badge_book)
	badge_book.return_to_victory_requested.connect(_return_to_victory_from_badge_book)
	badge_book.hall_requested.connect(_show_badge_hall_from_book)
	if save_store != null:
		LOCALIZATION_STYLE.apply(badge_book, save_store.get_language())
	return badge_book


func _ensure_badge_hall() -> BadgeHall:
	if is_instance_valid(badge_hall):
		return badge_hall
	var scene := load(BADGE_HALL_SCENE_PATH) as PackedScene
	badge_hall = scene.instantiate() as BadgeHall
	badge_hall.visible = false
	add_child(badge_hall)
	badge_hall.chapter_book_requested.connect(
		_on_badge_hall_chapter_book_requested
	)
	badge_hall.exit_requested.connect(_close_badge_hall)
	if save_store != null:
		LOCALIZATION_STYLE.apply(badge_hall, save_store.get_language())
	return badge_hall


func _show_badge_hall(
	return_page: StringName,
	focus_chapter: StringName = &"land"
) -> void:
	_badge_hall_return_page = return_page
	var hall := _ensure_badge_hall()
	hall.set_completed_levels(_completed_level_numbers())
	hall.set_universe_progress(
		save_store.get_universe_boards_cleared(),
		save_store.has_triggered_universe_thousand_milestone()
	)
	_show_only(hall)
	hall.focus_chapter(focus_chapter)


func _close_badge_hall() -> void:
	if is_instance_valid(badge_hall):
		badge_hall.visible = false
	if _badge_hall_return_page == &"settings":
		_show_only(settings_page)
		settings_badge_book_button.grab_focus()
		return
	if _badge_hall_return_page == &"game" and is_instance_valid(active_game):
		_show_only(game_host)
		if _universe_milestone_hall_pending:
			_universe_milestone_hall_pending = false
			if active_game.has_method("continue_after_universe_milestone_hall"):
				active_game.call("continue_after_universe_milestone_hall")
		var advance_button := active_game.get_node_or_null("%RestartButton") as Control
		if advance_button != null:
			advance_button.grab_focus()
		return
	if _badge_hall_return_page == &"main_menu":
		_show_only(main_menu)
		choose_level_button.grab_focus()
		return
	_show_only(level_select)
	level_badge_book_button.grab_focus()


func _on_badge_hall_chapter_book_requested(chapter: StringName) -> void:
	_show_badge_book(&"badge_hall", 0, chapter)


func _show_badge_hall_from_book() -> void:
	var return_page := _badge_hall_return_page
	if _badge_book_return_page == &"game":
		return_page = &"game"
	elif _badge_book_return_page != &"badge_hall":
		return_page = _badge_book_return_page
	if is_instance_valid(badge_book):
		badge_book.visible = false
	_show_badge_hall(return_page, _badge_book_chapter)


func _show_badge_book(
	return_page: StringName,
	victory_level: int = 0,
	chapter: StringName = &""
) -> void:
	_badge_book_return_page = return_page
	_badge_book_victory_level = victory_level
	if chapter != &"":
		_badge_book_chapter = chapter
	elif victory_level >= 15:
		_badge_book_chapter = &"sky"
	elif victory_level >= 8:
		_badge_book_chapter = &"ocean"
	else:
		_badge_book_chapter = &"land"
	var book := _ensure_badge_book()
	_show_only(book)
	book.open_book(
		_completed_level_numbers(victory_level),
		return_page,
		victory_level,
		chapter
	)


func _close_badge_book() -> void:
	if is_instance_valid(badge_book):
		badge_book.visible = false
	if _badge_book_return_page == &"badge_hall":
		_show_badge_hall(_badge_hall_return_page, _badge_book_chapter)
		return
	if _badge_book_return_page == &"settings":
		_show_only(settings_page)
		settings_badge_book_button.grab_focus()
		return
	if _badge_book_return_page == &"game" and is_instance_valid(active_game):
		_return_to_victory_from_badge_book()
		return
	if _badge_book_return_page == &"main_menu":
		_show_only(main_menu)
		choose_level_button.grab_focus()
		return
	_show_only(level_select)
	level_badge_book_button.grab_focus()


func _continue_from_badge_book() -> void:
	if _badge_book_return_page != &"game" or not is_instance_valid(active_game):
		return
	if is_instance_valid(badge_book):
		badge_book.visible = false
	_show_only(game_host)
	active_game.call("continue_after_badge_book")
	_badge_book_return_page = &"level_select"
	_badge_book_victory_level = 0


func _return_to_victory_from_badge_book() -> void:
	if not is_instance_valid(active_game):
		show_level_select()
		return
	if is_instance_valid(badge_book):
		badge_book.visible = false
	_show_only(game_host)
	var advance_button := active_game.get_node_or_null("%RestartButton") as Control
	if advance_button != null:
		advance_button.grab_focus()
	_badge_book_return_page = &"level_select"
	_badge_book_victory_level = 0


func _close_settings() -> void:
	_save_immediately()
	if _settings_return_to_game and is_instance_valid(active_game):
		_settings_return_to_game = false
		_show_only(game_host)
		active_game.get_node("%ResumeButton").grab_focus()
	else:
		show_main_menu()


func start_normal_level(level_number: int) -> void:
	_start_level_number(level_number, true, true)


func start_cli_level(level_number: int) -> void:
	_start_level_number(level_number, false, false)


func _start_universe_mode(persist_guides: bool = true) -> void:
	if _is_demo:
		_show_demo_teaser_modal(&"universe")
		return
	_destroy_active_game()
	AudioManager.play_universe_bgm()
	_record_progress = false
	_persist_scan_state = false
	_persist_guide_state = persist_guides
	_persist_universe_progress = persist_guides
	var universe_scene := load(UNIVERSE_GAME_SCENE_PATH) as PackedScene
	active_game = universe_scene.instantiate() as Control
	active_game.set("auto_start", false)
	active_game.set("difficulty", save_store.get_difficulty())
	game_host.add_child(active_game)
	active_game.level_select_requested.connect(_on_universe_return_to_sky)
	active_game.main_menu_requested.connect(show_main_menu)
	active_game.settings_requested.connect(_on_game_settings_requested)
	active_game.help_requested.connect(_on_game_help_requested)
	active_game.mechanic_guide_completed.connect(_on_game_mechanic_guide_completed)
	active_game.universe_board_created.connect(_on_universe_board_created)
	active_game.universe_board_cleared.connect(_on_universe_board_cleared)
	active_game.universe_milestone_finished.connect(
		_on_universe_milestone_finished
	)
	active_game.exit_game_requested.connect(_quit_game)
	active_game.call(
		"set_seen_mechanic_guides",
		_combined_seen_mechanic_guides()
	)
	_show_only(game_host)
	active_game.call("start_endless", 0)
	active_game.call("set_operation_mode", save_store.get_operation_mode())
	LOCALIZATION_STYLE.apply(active_game, save_store.get_language())


func _on_universe_board_created() -> void:
	if not _persist_universe_progress:
		return
	save_store.record_universe_board_created()
	_persist_universe_lifetime_progress(false)


func _on_universe_board_cleared() -> void:
	if not _persist_universe_progress:
		return
	var should_trigger: bool = save_store.record_universe_board_cleared()
	_persist_universe_lifetime_progress(should_trigger)


func _persist_universe_lifetime_progress(should_trigger: bool) -> void:
	if not _save_immediately():
		save_store.load_data()
		push_error("Universe lifetime progress could not be saved.")
		return
	if should_trigger and is_instance_valid(active_game) \
			and active_game.has_method("show_thousand_board_celebration"):
		active_game.call("show_thousand_board_celebration")


func _on_universe_milestone_finished() -> void:
	if not is_instance_valid(active_game):
		return
	_universe_milestone_hall_pending = true
	_show_badge_hall(&"game", &"universe")
	if is_instance_valid(badge_hall) and badge_hall.has_method("play_universe_trophy_placement"):
		badge_hall.call("play_universe_trophy_placement")


func _on_universe_return_to_sky() -> void:
	_destroy_active_game()
	_level_select_chapter = &"sky"
	_selected_sky_level_number = 21
	_selected_level_number = 21
	_apply_level_select_chapter_art()
	_rebuild_level_cards()
	_show_only(level_select)
	AudioManager.play_menu_bgm()
	level_back_button.text = tr("TXT_0495")
	level_back_button.grab_focus()


func get_active_game() -> Control:
	return active_game


func is_cli_read_only() -> bool:
	return active_game != null and not _persist_scan_state


func parse_level_argument(arguments: PackedStringArray) -> int:
	var requested := 0
	for argument in arguments:
		if not argument.begins_with("--level="):
			continue
		if requested != 0:
			return -1
		var raw_value := argument.trim_prefix("--level=")
		if raw_value.is_empty() or not raw_value.is_valid_int():
			return -1
		requested = int(raw_value)
		if not GreenSweeperLevels.is_valid_level_number(requested):
			return -1
	return requested


func _connect_controls() -> void:
	start_button.pressed.connect(_on_start_journey_pressed)
	continue_button.pressed.connect(_on_continue_pressed)
	choose_level_button.pressed.connect(_show_badge_hall.bind(&"main_menu"))
	settings_button.pressed.connect(show_settings)
	exit_button.pressed.connect(_quit_game)
	level_back_button.pressed.connect(_on_level_back_pressed)
	level_help_button.pressed.connect(_show_help.bind(&"level_select"))
	level_badge_book_button.pressed.connect(
		_show_badge_hall.bind(&"level_select")
	)
	level_previous_chapter_button.pressed.connect(_on_previous_chapter_pressed)
	level_next_chapter_button.pressed.connect(_on_next_chapter_pressed)
	level_welcome_button.pressed.connect(show_main_menu)
	settings_help_button.pressed.connect(_show_help.bind(&"settings"))
	settings_badge_book_button.pressed.connect(
		_show_badge_hall.bind(&"settings")
	)
	settings_back_button.pressed.connect(_close_settings)
	help_page.connect("back_requested", _close_help)
	volume_slider.value_changed.connect(_on_volume_changed)
	volume_slider.drag_ended.connect(_on_volume_drag_ended)
	bgm_toggle_button.toggled.connect(_on_bgm_toggled)
	sfx_toggle_button.toggled.connect(_on_sfx_toggled)
	display_mode_option.item_selected.connect(_on_display_mode_selected)
	operation_mode_option.item_selected.connect(_on_operation_mode_selected)
	difficulty_option.item_selected.connect(_on_difficulty_selected)
	language_option.item_selected.connect(_on_language_selected)


func _start_level_number(
	level_number: int,
	record_progress: bool,
	persist_scan_state: bool
) -> void:
	if not GreenSweeperLevels.is_valid_level_number(level_number):
		return
	if _is_demo and not DEMO_CONFIG.is_level_in_demo(level_number):
		return
	if record_progress and not _is_select_level_unlocked(level_number):
		return

	_destroy_active_game()
	_record_progress = record_progress
	_persist_scan_state = persist_scan_state
	_persist_guide_state = record_progress
	AudioManager.play_level_bgm(level_number)
	var game_scene := load(
		SKY_GAME_SCENE_PATH if level_number >= 15 else GAME_SCENE_PATH
	) as PackedScene
	active_game = game_scene.instantiate() as Control
	active_game.set("auto_start", false)
	active_game.set("demo_mode", _is_demo)
	active_game.set(
		"difficulty",
		GreenSweeperLevels.Difficulty.NORMAL if _is_demo else save_store.get_difficulty()
	)
	game_host.add_child(active_game)
	active_game.level_started.connect(_on_game_level_started)
	active_game.level_completed.connect(_on_game_level_completed)
	active_game.scan_energy_changed.connect(_on_game_scan_energy_changed)
	active_game.level_select_requested.connect(_on_game_level_select_requested)
	active_game.chapter_advance_requested.connect(_on_game_chapter_advance_requested)
	active_game.main_menu_requested.connect(show_main_menu)
	active_game.settings_requested.connect(_on_game_settings_requested)
	active_game.help_requested.connect(_on_game_help_requested)
	if active_game.has_signal("badge_book_requested"):
		active_game.connect("badge_book_requested", _on_game_badge_book_requested)
	active_game.mechanic_guide_completed.connect(_on_game_mechanic_guide_completed)
	active_game.exit_game_requested.connect(_quit_game)
	active_game.call(
		"set_first_move_guide_enabled",
		not save_store.has_seen_first_move_guide()
	)
	var initial_scan_energy := 0
	var target_capacity := GreenSweeperLevels.scan_capacity_for_level(
		save_store.get_difficulty(),
		level_number
	)
	if _persist_scan_state:
		if level_number == 1 and save_store.claim_level_one_scan_grant():
			_last_scan_capacity = GreenSweeperLevels.scan_capacity_for_level(
				save_store.get_difficulty(),
				1
			)
			_save_immediately()
		initial_scan_energy = save_store.get_scan_energy()
		if _last_scan_capacity > 0 and _last_scan_capacity != target_capacity:
			initial_scan_energy = clampi(
				roundi(
					float(initial_scan_energy)
					* float(target_capacity)
					/ float(_last_scan_capacity)
				),
				0,
				target_capacity
			)
			save_store.set_scan_energy(initial_scan_energy)
			_schedule_deferred_save()
		else:
			initial_scan_energy = clampi(initial_scan_energy, 0, target_capacity)
	_last_scan_capacity = target_capacity
	_show_only(game_host)
	active_game.start_level(
		GreenSweeperLevels.level_index_from_number(level_number),
		initial_scan_energy
	)
	active_game.call("set_operation_mode", save_store.get_operation_mode())
	LOCALIZATION_STYLE.apply(active_game, save_store.get_language())


func _on_start_journey_pressed() -> void:
	_selected_land_level_number = 1
	_selected_level_number = 1
	_level_select_chapter = &"land"
	show_level_select()


func _on_continue_pressed() -> void:
	var level_number: int = save_store.get_last_played_level()
	if level_number > 0 and _is_select_level_unlocked(level_number):
		start_normal_level(level_number)


func _on_game_level_started(level_number: int) -> void:
	_last_scan_capacity = GreenSweeperLevels.scan_capacity_for_level(
		save_store.get_difficulty(),
		level_number
	)
	AudioManager.play_level_bgm(level_number)
	active_game.call(
		"set_seen_mechanic_guides",
		_seen_mechanic_guides_for_level(level_number, not _record_progress)
	)
	if not _record_progress:
		return
	save_store.mark_level_started(level_number)
	if level_number == 1:
		save_store.mark_first_move_guide_seen()
	_save_immediately()


func _on_game_level_completed(level_number: int, elapsed_ms: int) -> void:
	if not _record_progress:
		return
	save_store.record_completion(level_number, elapsed_ms)
	_save_immediately()


func _transition_to_ocean_chapter() -> void:
	if _chapter_transition_running:
		return
	_chapter_transition_running = true
	if not is_instance_valid(active_game):
		_chapter_transition_running = false
		return

	_selected_land_level_number = 5 if _is_demo else 7
	_selected_level_number = _selected_land_level_number
	_level_select_chapter = &"land"
	_destroy_active_game()
	_apply_level_select_chapter_art()
	_rebuild_level_cards()
	_show_only(level_select)
	await get_tree().process_frame
	level_select.pivot_offset = level_select.size * 0.5
	level_select.scale = Vector2.ONE
	level_select.rotation = 0.0
	await get_tree().create_timer(0.45).timeout

	var close_tween := create_tween()
	close_tween.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	close_tween.tween_property(level_select, "scale:x", 0.06, 0.34)
	close_tween.parallel().tween_property(level_select, "rotation", deg_to_rad(-1.8), 0.34)
	await close_tween.finished

	_level_select_chapter = &"ocean"
	_selected_ocean_level_number = 8
	_selected_level_number = 8
	_apply_level_select_chapter_art()
	_rebuild_level_cards()
	level_select.rotation = deg_to_rad(1.8)

	var open_tween := create_tween()
	open_tween.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	open_tween.tween_property(level_select, "scale:x", 1.0, 0.42)
	open_tween.parallel().tween_property(level_select, "rotation", 0.0, 0.42)
	await open_tween.finished
	level_select.scale = Vector2.ONE
	level_select.rotation = 0.0
	_chapter_transition_running = false
	level_next_chapter_button.grab_focus()


func _transition_to_sky_chapter() -> void:
	if _chapter_transition_running:
		return
	_chapter_transition_running = true
	if not is_instance_valid(active_game):
		_chapter_transition_running = false
		return

	_selected_ocean_level_number = 11 if _is_demo else 14
	_selected_level_number = _selected_ocean_level_number
	_level_select_chapter = &"ocean"
	_destroy_active_game()
	_apply_level_select_chapter_art()
	_rebuild_level_cards()
	_show_only(level_select)
	await get_tree().process_frame
	level_select.pivot_offset = level_select.size * 0.5
	level_select.scale = Vector2.ONE
	level_select.rotation = 0.0
	await get_tree().create_timer(0.85).timeout

	var close_tween := create_tween()
	close_tween.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	close_tween.tween_property(level_select, "scale:x", 0.06, 0.34)
	close_tween.parallel().tween_property(level_select, "rotation", deg_to_rad(-1.8), 0.34)
	await close_tween.finished

	_level_select_chapter = &"sky"
	_selected_sky_level_number = 15
	_selected_level_number = 15
	_apply_level_select_chapter_art()
	_rebuild_level_cards()
	level_select.rotation = deg_to_rad(1.8)

	var open_tween := create_tween()
	open_tween.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	open_tween.tween_property(level_select, "scale:x", 1.0, 0.42)
	open_tween.parallel().tween_property(level_select, "rotation", 0.0, 0.42)
	await open_tween.finished
	level_select.scale = Vector2.ONE
	level_select.rotation = 0.0
	_chapter_transition_running = false
	level_next_chapter_button.grab_focus()


func _on_game_scan_energy_changed(energy: int) -> void:
	if not _persist_scan_state:
		return
	save_store.set_scan_energy(energy)
	_schedule_deferred_save()


func _schedule_deferred_save() -> void:
	_save_dirty = true
	if is_instance_valid(_save_debounce_timer):
		_save_debounce_timer.start()


func _flush_pending_save() -> void:
	if is_instance_valid(_save_debounce_timer):
		_save_debounce_timer.stop()
	if not _save_dirty or save_store == null:
		return
	_save_dirty = false
	save_store.save_data()


func _save_immediately() -> bool:
	_save_dirty = false
	if is_instance_valid(_save_debounce_timer):
		_save_debounce_timer.stop()
	if save_store == null:
		return false
	return save_store.save_data()


func _quit_game() -> void:
	_flush_pending_save()
	get_tree().quit()


func _combined_seen_mechanic_guides() -> Array[String]:
	var guide_ids: Array[String] = save_store.get_seen_mechanic_guides()
	for stored_id in _session_seen_mechanic_guides:
		var guide_id := str(stored_id)
		if not guide_id.is_empty() and guide_id not in guide_ids:
			guide_ids.append(guide_id)
	return guide_ids


func _seen_mechanic_guides_for_level(
	level_number: int,
	assume_previous_guides: bool
) -> Array[String]:
	var guide_ids := _combined_seen_mechanic_guides()
	for guide_key in MECHANIC_GUIDE_FIRST_LEVELS:
		var first_level := int(MECHANIC_GUIDE_FIRST_LEVELS[guide_key])
		var guide_id := str(guide_key)
		if first_level == level_number \
				and not _session_seen_mechanic_guides.has(guide_key):
			guide_ids.erase(guide_id)
		elif assume_previous_guides and first_level < level_number \
				and guide_id not in guide_ids:
			guide_ids.append(guide_id)
	return guide_ids


func _on_game_mechanic_guide_completed(guide_id: StringName) -> void:
	if guide_id.is_empty():
		return
	_session_seen_mechanic_guides[guide_id] = true
	if not _persist_guide_state:
		return
	save_store.mark_mechanic_guide_seen(guide_id)
	_save_immediately()


func _on_game_chapter_advance_requested() -> void:
	if not is_instance_valid(active_game):
		return
	var level_number := int(active_game.get("current_level_index")) + 1
	if _is_demo:
		match level_number:
			1:
				call_deferred("start_normal_level", 5)
			5:
				call_deferred("_transition_to_ocean_chapter")
			8:
				call_deferred("start_normal_level", 11)
			11:
				call_deferred("_transition_to_sky_chapter")
			15:
				call_deferred("_show_demo_complete_modal")
		return
	if level_number == 7 \
			and (not _record_progress or save_store.is_level_completed(7)):
		call_deferred("_transition_to_ocean_chapter")
	elif level_number == 14 \
			and (not _record_progress or save_store.is_level_completed(14)):
		call_deferred("_transition_to_sky_chapter")
	elif level_number == 21 \
			and (not _record_progress or save_store.is_level_completed(21)):
		call_deferred("_start_universe_mode")


func _on_game_level_select_requested() -> void:
	show_level_select(true)


func _on_game_settings_requested() -> void:
	show_settings(true)


func _on_game_help_requested() -> void:
	_show_help(&"game")


func _on_game_badge_book_requested(level_number: int) -> void:
	_show_badge_book(&"game", level_number)


func _rebuild_level_cards() -> void:
	for child in level_grid.get_children():
		level_grid.remove_child(child)
		child.free()
	_level_marker_buttons.clear()

	var chapter_levels: Array = _chapter_levels()
	if _level_select_chapter == &"ocean":
		var route := OCEAN_ROUTE_SCRIPT.new() as Control
		route.name = "OceanLevelRoute"
		route.mouse_filter = Control.MOUSE_FILTER_IGNORE
		level_grid.add_child(route)
		route.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		route.set("marker_positions", PackedVector2Array(OCEAN_LEVEL_MARKER_POSITIONS))

	var completed_count := 0
	for level in chapter_levels:
		if _is_select_level_completed(int(level.number)):
			completed_count += 1

	if _is_demo:
		var chapter_demo_levels := DEMO_CONFIG.demo_levels_for_chapter(_level_select_chapter)
		var demo_completed_count := 0
		for demo_level_number in chapter_demo_levels:
			if _is_select_level_completed(demo_level_number):
				demo_completed_count += 1
		if not _is_level_in_current_chapter(_selected_level_number) \
				or not _is_select_level_unlocked(_selected_level_number):
			var last_played_demo: int = save_store.get_last_played_level()
			if _is_level_in_current_chapter(last_played_demo) \
					and DEMO_CONFIG.is_level_in_demo(last_played_demo):
				_selected_level_number = last_played_demo
			else:
				_selected_level_number = DEMO_CONFIG.first_demo_level_for_chapter(
					_level_select_chapter
				)
		for level in chapter_levels:
			_create_level_marker(level)
		progress_label.text = tr("TXT_1007") % [
			demo_completed_count,
			chapter_demo_levels.size(),
			chapter_levels.size(),
		]
		if _level_select_chapter == &"sky":
			level_next_chapter_button.tooltip_text = tr("TXT_1021")
	else:
		if not _is_level_in_current_chapter(_selected_level_number) \
				or not _is_select_level_unlocked(_selected_level_number):
			match _level_select_chapter:
				&"sky":
					_selected_level_number = 15
				&"ocean":
					_selected_level_number = 8
				_:
					var last_played: int = save_store.get_last_played_level()
					_selected_level_number = (
						last_played
						if last_played >= 1 and last_played <= 7 \
								and save_store.is_level_unlocked(last_played)
						else 1
					)

		for level in chapter_levels:
			_create_level_marker(level)
		progress_label.text = tr("TXT_0062") % [
			completed_count,
			chapter_levels.size(),
		]
	_refresh_level_marker_states()
	_update_level_selection_info()
	if save_store != null:
		LOCALIZATION_STYLE.apply(level_select, save_store.get_language())


func _chapter_levels() -> Array:
	match _level_select_chapter:
		&"sky":
			return GreenSweeperLevels.SKY_LEVELS
		&"ocean":
			return GreenSweeperLevels.OCEAN_LEVELS
	return GreenSweeperLevels.LAND_LEVELS


func _chapter_marker_positions() -> Array:
	match _level_select_chapter:
		&"sky":
			return SKY_LEVEL_MARKER_POSITIONS
		&"ocean":
			return OCEAN_LEVEL_MARKER_POSITIONS
	return LAND_LEVEL_MARKER_POSITIONS


func _is_level_in_current_chapter(level_number: int) -> bool:
	match _level_select_chapter:
		&"sky":
			return level_number >= 15 and level_number <= 21
		&"ocean":
			return level_number >= 8 and level_number <= 14
	return level_number >= 1 and level_number <= 7


func _is_select_level_unlocked(level_number: int) -> bool:
	if _is_demo:
		return DEMO_CONFIG.is_level_in_demo(level_number)
	return save_store.is_level_unlocked(level_number)


func _is_select_level_completed(level_number: int) -> bool:
	return save_store.is_level_completed(level_number)


func _marker_texture_for_level(level_number: int) -> Texture2D:
	if _level_select_chapter == &"ocean":
		if level_number == 14:
			if _ocean_final_marker_texture == null:
				_ocean_final_marker_texture = _load_runtime_texture(
					OCEAN_LEVEL_SELECT_FINAL_MARKER_PATH
				)
			return _ocean_final_marker_texture
		if _ocean_level_marker_texture == null:
			_ocean_level_marker_texture = _load_runtime_texture(
				OCEAN_LEVEL_SELECT_MARKER_PATH
			)
		return _ocean_level_marker_texture
	if _level_marker_texture == null:
		_level_marker_texture = _load_runtime_texture(LEVEL_SELECT_MARKER_PATH)
	return _level_marker_texture


func _create_level_marker(level: Dictionary) -> void:
	var level_number: int = level.number
	var marker_root := Control.new()
	marker_root.name = "LevelMarker%02d" % level_number
	var marker_positions := _chapter_marker_positions()
	var first_level_number := 1
	if _level_select_chapter == &"ocean":
		first_level_number = 8
	elif _level_select_chapter == &"sky":
		first_level_number = 15
	var position_index := level_number - first_level_number
	marker_root.position = marker_positions[position_index] - Vector2(44.0, 44.0)
	marker_root.size = Vector2(88.0, 88.0)
	marker_root.pivot_offset = marker_root.size * 0.5
	var marker_rotation := 4.5 if _level_select_chapter == &"land" else 1.2
	marker_root.rotation = deg_to_rad(marker_rotation)
	marker_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	level_grid.add_child(marker_root)

	var glow := Panel.new()
	glow.name = "Glow"
	glow.position = Vector2(-6.0, -6.0)
	glow.size = Vector2(100.0, 100.0)
	glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var glow_style := StyleBoxFlat.new()
	glow_style.bg_color = Color(0.98, 0.84, 0.25, 0.30)
	glow_style.corner_radius_top_left = 50
	glow_style.corner_radius_top_right = 50
	glow_style.corner_radius_bottom_left = 50
	glow_style.corner_radius_bottom_right = 50
	glow_style.shadow_color = Color(0.98, 0.84, 0.25, 0.48)
	glow_style.shadow_size = 10
	glow.add_theme_stylebox_override("panel", glow_style)
	marker_root.add_child(glow)

	var button := Button.new()
	button.name = "LevelButton%02d" % level_number
	button.position = Vector2(8.0, 8.0)
	button.size = Vector2(72.0, 72.0)
	button.pivot_offset = button.size * 0.5
	button.focus_mode = Control.FOCUS_ALL
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var marker_name := tr(str(level.name))
	button.text = (
		"%02d" % level_number
		if save_store.get_language() == LANGUAGE_ENGLISH
		else marker_name
	)
	button.tooltip_text = tr("TXT_0061") % [level_number, marker_name]
	var marker_texture := _marker_texture_for_level(level_number)
	if marker_texture != null:
		var marker_style := StyleBoxTexture.new()
		marker_style.texture = marker_texture
		marker_style.content_margin_left = 12.0
		marker_style.content_margin_top = 12.0
		marker_style.content_margin_right = 12.0
		marker_style.content_margin_bottom = 12.0
		button.add_theme_stylebox_override("normal", marker_style)
		button.add_theme_stylebox_override("hover", marker_style.duplicate())
		button.add_theme_stylebox_override("pressed", marker_style.duplicate())
		button.add_theme_stylebox_override("disabled", marker_style.duplicate())
	button.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	# Markers manage their own bilingual typography: the global localization
	# pass would otherwise shrink English numerals to ~10px.
	button.set_meta(&"localization_style_skip", true)
	var marker_english: bool = save_store.get_language() == LANGUAGE_ENGLISH
	if marker_english:
		button.add_theme_font_override(
			"font", load("res://assets/fonts/Fredoka-SemiBold.ttf")
		)
	button.add_theme_font_size_override(
		"font_size", 17 if marker_english else 13
	)
	button.add_theme_constant_override("outline_size", 1)
	button.pressed.connect(_on_level_marker_pressed.bind(level_number))
	marker_root.add_child(button)
	if _is_demo and not DEMO_CONFIG.is_level_in_demo(level_number):
		_attach_demo_lock_tag(marker_root)
	_level_marker_buttons[level_number] = {
		"root": marker_root,
		"button": button,
		"glow": glow,
	}


func _refresh_level_marker_states() -> void:
	var last_played: int = save_store.get_last_played_level()
	for level in _chapter_levels():
		var level_number: int = level.number
		var marker: Dictionary = _level_marker_buttons[level_number]
		var root_control := marker["root"] as Control
		var button := marker["button"] as Button
		var glow := marker["glow"] as Control
		var unlocked: bool = _is_select_level_unlocked(level_number)
		var completed: bool = _is_select_level_completed(level_number)
		var selected: bool = level_number == _selected_level_number
		var in_progress: bool = (
			level_number == last_played
			and not completed
		)
		button.disabled = (not unlocked) if not _is_demo else false
		glow.visible = selected
		root_control.scale = Vector2.ONE * (1.10 if selected else 1.0)
		if not unlocked:
			button.modulate = (
				Color(0.68, 0.63, 0.54, 0.92)
				if (_is_demo and selected)
				else Color(0.47, 0.45, 0.40, 0.82)
			)
			button.add_theme_color_override(
				"font_color",
				Color("4e463a") if (_is_demo and selected) else Color("756f63")
			)
			button.add_theme_color_override("font_disabled_color", Color("756f63"))
		elif selected:
			button.modulate = Color(1.0, 0.91, 0.48, 1.0)
			button.add_theme_color_override("font_color", Color("195536"))
		elif in_progress:
			button.modulate = Color(0.66, 0.94, 0.82, 1.0)
			button.add_theme_color_override("font_color", Color("174d35"))
		elif completed:
			button.modulate = Color(0.72, 0.94, 0.58, 1.0)
			button.add_theme_color_override("font_color", Color("174d35"))
		else:
			button.modulate = Color(1.0, 0.98, 0.88, 1.0)
			button.add_theme_color_override("font_color", Color("5b4935"))
		var interaction_color := Color("174d35")
		if _level_select_chapter == &"ocean":
			interaction_color = Color("0e5368")
		elif _level_select_chapter == &"sky":
			interaction_color = Color("49658f")
		button.add_theme_color_override("font_hover_color", interaction_color)
		button.add_theme_color_override("font_pressed_color", interaction_color)
		button.add_theme_color_override("font_outline_color", Color(1.0, 0.98, 0.88, 0.82))


func _on_level_marker_pressed(level_number: int) -> void:
	if _is_demo and not DEMO_CONFIG.is_level_in_demo(level_number):
		if _selected_level_number == level_number:
			_show_demo_teaser_modal(&"locked_level", level_number)
			return
		_selected_level_number = level_number
		if _level_select_chapter == &"sky":
			_selected_sky_level_number = level_number
		elif _level_select_chapter == &"ocean":
			_selected_ocean_level_number = level_number
		else:
			_selected_land_level_number = level_number
		_refresh_level_marker_states()
		_update_level_selection_info()
		return
	if not _is_select_level_unlocked(level_number):
		return
	if _selected_level_number == level_number:
		_start_level_number(
			level_number,
			true,
			true
		)
		return
	_selected_level_number = level_number
	if _level_select_chapter == &"sky":
		_selected_sky_level_number = level_number
	elif _level_select_chapter == &"ocean":
		_selected_ocean_level_number = level_number
	else:
		_selected_land_level_number = level_number
	_refresh_level_marker_states()
	_update_level_selection_info()


func _update_level_selection_info() -> void:
	var level := GreenSweeperLevels.get_level_by_number(
		_selected_level_number, save_store.get_difficulty()
	)
	if level.is_empty():
		return
	selected_level_rules_label.text = "%s · %s %d" % [
		tr(DIFFICULTY_NAMES[save_store.get_difficulty()]),
		tr("TXT_0154"),
		level.core_count,
	]
	selected_level_label.text = tr("TXT_0060") % [
		_selected_level_number,
		tr(str(level.name)),
	]
	var unlocked: bool = _is_select_level_unlocked(_selected_level_number)
	var completed: bool = _is_select_level_completed(_selected_level_number)
	var in_progress: bool = (
		_selected_level_number == save_store.get_last_played_level()
		and not completed
	)
	var status: String = tr("TXT_0066")
	if _is_demo and not unlocked:
		status = tr("TXT_1005")
		level_back_button.text = tr("TXT_1020")
	else:
		if _is_demo:
			level_back_button.text = tr("TXT_0495")
		if completed:
			status = tr("TXT_0069")
		elif in_progress:
			status = tr("TXT_0068")
		elif unlocked:
			status = tr("TXT_0067")
	selected_level_status_label.text = tr("TXT_0064") % status
	var best_time: int = save_store.get_best_time_ms(_selected_level_number)
	selected_best_time_label.text = (
		tr("TXT_0070") % _format_time(best_time)
		if best_time >= 0
		else tr("TXT_0071")
	)


func _on_previous_chapter_pressed() -> void:
	match _level_select_chapter:
		&"sky":
			_selected_sky_level_number = _selected_level_number
			_level_select_chapter = &"ocean"
			_selected_level_number = _selected_ocean_level_number
		&"ocean":
			_selected_ocean_level_number = _selected_level_number
			_level_select_chapter = &"land"
			_selected_level_number = _selected_land_level_number
		_:
			return
	_apply_level_select_chapter_art()
	_rebuild_level_cards()
	if _level_select_chapter == &"land":
		level_next_chapter_button.grab_focus()
	else:
		level_previous_chapter_button.grab_focus()


func _on_next_chapter_pressed() -> void:
	match _level_select_chapter:
		&"sky":
			if _is_demo:
				_show_demo_teaser_modal(&"universe")
				return
			_selected_sky_level_number = _selected_level_number
			_start_universe_mode()
			return
		&"ocean":
			_selected_ocean_level_number = _selected_level_number
			_level_select_chapter = &"sky"
			_selected_level_number = _selected_sky_level_number
		_:
			_selected_land_level_number = _selected_level_number
			_level_select_chapter = &"ocean"
			_selected_level_number = _selected_ocean_level_number
	_apply_level_select_chapter_art()
	_rebuild_level_cards()
	level_next_chapter_button.grab_focus()


func _on_level_back_pressed() -> void:
	if _is_demo and not DEMO_CONFIG.is_level_in_demo(_selected_level_number):
		_show_demo_teaser_modal(&"locked_level", _selected_level_number)
		return
	if _is_select_level_unlocked(_selected_level_number):
		_start_level_number(
			_selected_level_number,
			true,
			true
		)


func _refresh_continue_button() -> void:
	var last_level: int = save_store.get_last_played_level()
	var can_continue: bool = last_level > 0 and _is_select_level_unlocked(last_level)
	continue_button.disabled = not can_continue
	if can_continue:
		var level: Dictionary = GreenSweeperLevels.get_level_by_number(last_level)
		continue_button.text = tr("TXT_0004") % [
			last_level,
			tr(str(level.name)),
		]
		continue_button.tooltip_text = tr("TXT_0011")
	else:
		continue_button.text = tr("TXT_0003")
		continue_button.tooltip_text = tr("TXT_0010")


func _refresh_settings_options() -> void:
	display_mode_option.clear()
	display_mode_option.add_item(tr("TXT_0022"), 0)
	display_mode_option.add_item(tr("TXT_0023"), 1)
	display_mode_option.add_item(tr("TXT_0024"), 2)
	display_mode_option.select(save_store.get_window_mode())
	operation_mode_option.clear()
	operation_mode_option.add_item(tr("TXT_0026"), 0)
	operation_mode_option.add_item(
		tr("TXT_0027"),
		1
	)
	operation_mode_option.select(save_store.get_operation_mode())
	difficulty_option.clear()
	for difficulty in DIFFICULTY_NAMES.size():
		difficulty_option.add_item(tr(DIFFICULTY_NAMES[difficulty]), difficulty)
	_refresh_difficulty_option()
	language_option.clear()
	language_option.add_item(tr("TXT_0029"), 0)
	language_option.add_item(tr("TXT_0460"), 1)
	language_option.select(1 if save_store.get_language() == LANGUAGE_ENGLISH else 0)


func _on_volume_changed(value: float) -> void:
	volume_value_label.text = "%d%%" % roundi(value * 100.0)
	_apply_master_volume(value)
	if save_store != null:
		save_store.set_master_volume(value)


func _on_volume_drag_ended(value_changed: bool) -> void:
	if not value_changed:
		return
	save_store.set_master_volume(volume_slider.value)
	_save_immediately()


func _on_bgm_toggled(enabled: bool) -> void:
	AudioManager.play_menu_select()
	AudioManager.set_bgm_enabled(enabled)
	save_store.set_bgm_enabled(enabled)
	_refresh_audio_toggle_buttons()
	_save_immediately()


func _on_sfx_toggled(enabled: bool) -> void:
	if enabled:
		AudioManager.set_sfx_enabled(true)
		AudioManager.play_menu_select()
	else:
		AudioManager.play_menu_select()
		AudioManager.set_sfx_enabled(false)
	save_store.set_sfx_enabled(enabled)
	_refresh_audio_toggle_buttons()
	_save_immediately()


func _refresh_audio_toggle_buttons() -> void:
	var bgm_enabled: bool = save_store.is_bgm_enabled()
	var sfx_enabled: bool = save_store.is_sfx_enabled()
	bgm_toggle_button.set_pressed_no_signal(bgm_enabled)
	sfx_toggle_button.set_pressed_no_signal(sfx_enabled)
	bgm_toggle_button.text = tr("TXT_0016") % (
		tr("TXT_0019") if bgm_enabled else tr("TXT_0020")
	)
	sfx_toggle_button.text = tr("TXT_0018") % (
		tr("TXT_0019") if sfx_enabled else tr("TXT_0020")
	)


func _on_display_mode_selected(index: int) -> void:
	_apply_display_mode(index)
	save_store.set_window_mode(index)
	_save_immediately()


func _on_operation_mode_selected(index: int) -> void:
	save_store.set_operation_mode(index)
	operation_mode_option.select(save_store.get_operation_mode())
	if is_instance_valid(active_game):
		active_game.call("set_operation_mode", save_store.get_operation_mode())
	_save_immediately()


func _is_round_live() -> bool:
	return is_instance_valid(active_game) and active_game.call("is_round_live")


func _refresh_difficulty_option() -> void:
	if _is_demo:
		difficulty_option.select(
			difficulty_option.get_item_index(GreenSweeperLevels.Difficulty.NORMAL)
		)
		difficulty_option.disabled = true
		difficulty_option.tooltip_text = tr("TXT_1008")
		difficulty_option.accessibility_name = tr("TXT_0959")
		return
	difficulty_option.select(difficulty_option.get_item_index(save_store.get_difficulty()))
	difficulty_option.disabled = _is_round_live()
	difficulty_option.tooltip_text = tr("TXT_0963") if difficulty_option.disabled else ""
	difficulty_option.accessibility_name = tr("TXT_0959")


func _on_difficulty_selected(index: int) -> void:
	if _is_demo:
		_refresh_difficulty_option()
		return
	if _is_round_live():
		_refresh_difficulty_option()
		return
	var next_difficulty := difficulty_option.get_item_id(index)
	save_store.set_difficulty(next_difficulty)
	var level_num := (
		int(active_game.get("current_level_index")) + 1
		if is_instance_valid(active_game) and active_game.get("current_level_index") != null
		else maxi(1, save_store.get_last_played_level())
	)
	_last_scan_capacity = GreenSweeperLevels.scan_capacity_for_level(
		next_difficulty,
		level_num
	)
	if is_instance_valid(active_game):
		active_game.set("difficulty", next_difficulty)
	_save_immediately()


func _on_language_selected(index: int) -> void:
	var language := LANGUAGE_ENGLISH if index == 1 else LANGUAGE_CHINESE
	if save_store.get_language() == language:
		return
	save_store.set_language(language)
	_save_immediately()
	TranslationServer.set_locale(language)
	_refresh_settings_options()
	_refresh_audio_toggle_buttons()
	if _level_select_ui_initialized:
		_apply_level_select_chapter_art()
		_rebuild_level_cards()
		level_back_button.text = tr("TXT_0495")
	_refresh_continue_button()
	if is_instance_valid(active_game) \
			and active_game.has_method("refresh_localized_interface"):
		active_game.call("refresh_localized_interface")
	if is_instance_valid(badge_book):
		badge_book.refresh_language()
	if is_instance_valid(badge_hall):
		badge_hall.refresh_language()
	help_page.call("refresh_language")
	LOCALIZATION_STYLE.apply(self, language)
	_refresh_menu_logo(language)
	if _is_demo:
		_refresh_demo_localized_ui()


func _toggle_display_mode() -> void:
	var next_mode := 1 if DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN else 2
	display_mode_option.select(next_mode)
	_on_display_mode_selected(next_mode)


func _apply_master_volume(value: float) -> void:
	var bus_index := AudioServer.get_bus_index("Master")
	if bus_index < 0:
		return
	AudioServer.set_bus_mute(bus_index, value <= 0.0)
	if value > 0.0:
		AudioServer.set_bus_volume_db(bus_index, linear_to_db(value))


func _apply_display_mode(mode: int) -> void:
	match mode:
		0:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
			var window_size := Vector2i(1280, 720)
			DisplayServer.window_set_size(window_size)
			var screen := DisplayServer.window_get_current_screen()
			var usable_rect := DisplayServer.screen_get_usable_rect(screen)
			DisplayServer.window_set_position(usable_rect.position + (usable_rect.size - window_size) / 2)
		1:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_MAXIMIZED)
		2:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)


func _show_only(page: Control) -> void:
	main_menu.visible = page == main_menu
	level_select.visible = page == level_select
	settings_page.visible = page == settings_page
	if settings_page.visible:
		_refresh_difficulty_option()
	help_page.visible = page == help_page
	game_host.visible = page == game_host
	if is_instance_valid(badge_book):
		badge_book.visible = page == badge_book
	if is_instance_valid(badge_hall):
		badge_hall.visible = page == badge_hall
	if page == main_menu or page == level_select:
		AudioManager.play_menu_bgm()


func _destroy_active_game() -> void:
	_flush_pending_save()
	_universe_milestone_hall_pending = false
	if not is_instance_valid(active_game):
		active_game = null
		return
	game_host.remove_child(active_game)
	active_game.queue_free()
	active_game = null


func _format_time(elapsed_ms: int) -> String:
	var minutes := int(elapsed_ms / 60000)
	var seconds := int(elapsed_ms / 1000) % 60
	var tenths := int(elapsed_ms / 100) % 10
	return "%02d:%02d.%d" % [minutes, seconds, tenths]


func _ensure_demo_main_menu_badge() -> void:
	if is_instance_valid(_demo_badge_panel) or not is_instance_valid(version_label):
		return
	var menu_vbox := version_label.get_parent() as VBoxContainer
	if menu_vbox == null:
		return
	_demo_badge_panel = PanelContainer.new()
	_demo_badge_panel.name = "DemoBadgePanel"
	_demo_badge_panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_demo_badge_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var badge_style := StyleBoxFlat.new()
	badge_style.bg_color = Color("24633a")
	badge_style.border_color = Color("f6edd4")
	badge_style.set_border_width_all(2)
	badge_style.set_corner_radius_all(14)
	badge_style.content_margin_left = 14.0
	badge_style.content_margin_right = 14.0
	badge_style.content_margin_top = 4.0
	badge_style.content_margin_bottom = 4.0
	badge_style.shadow_color = Color(0.08, 0.19, 0.11, 0.24)
	badge_style.shadow_size = 6
	_demo_badge_panel.add_theme_stylebox_override("panel", badge_style)

	_demo_badge_label = Label.new()
	_demo_badge_label.name = "DemoBadgeLabel"
	_demo_badge_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_demo_badge_label.add_theme_color_override("font_color", Color("fff9e8"))
	_demo_badge_label.add_theme_font_size_override("font_size", 14)
	var menu_font := load(MENU_FONT_PATH) as FontFile
	if menu_font != null:
		_demo_badge_label.add_theme_font_override("font", menu_font)
	_demo_badge_panel.add_child(_demo_badge_label)
	menu_vbox.add_child(_demo_badge_panel)
	menu_vbox.move_child(_demo_badge_panel, version_label.get_index())


func _attach_demo_lock_tag(marker_root: Control) -> void:
	var tag := PanelContainer.new()
	tag.name = "DemoLockTag"
	tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tag.position = Vector2(10.0, 74.0)
	tag.custom_minimum_size = Vector2(68.0, 20.0)
	tag.size = Vector2(68.0, 20.0)
	var style := StyleBoxFlat.new()
	style.bg_color = Color("3f3529")
	style.border_color = Color("dfd1b4")
	style.set_border_width_all(1)
	style.set_corner_radius_all(9)
	style.content_margin_left = 5.0
	style.content_margin_right = 5.0
	style.content_margin_top = 1.0
	style.content_margin_bottom = 1.0
	tag.add_theme_stylebox_override("panel", style)

	var label := Label.new()
	label.name = "DemoLockLabel"
	label.set_meta(&"localization_style_skip", true)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.text = tr("TXT_1004")
	label.add_theme_color_override("font_color", Color("f7edd4"))
	var english: bool = save_store != null and save_store.get_language() == LANGUAGE_ENGLISH
	if english:
		var en_font := load("res://assets/fonts/Fredoka-SemiBold.ttf") as Font
		if en_font != null:
			label.add_theme_font_override("font", en_font)
	else:
		var zh_font := load(MENU_FONT_PATH) as FontFile
		if zh_font != null:
			label.add_theme_font_override("font", zh_font)
	label.add_theme_font_size_override("font_size", 10 if english else 11)
	tag.add_child(label)
	marker_root.add_child(tag)


func _ensure_demo_modal() -> void:
	if is_instance_valid(_demo_modal_overlay):
		return
	var overlay := ColorRect.new()
	overlay.name = "DemoModalOverlay"
	overlay.visible = false
	overlay.z_index = 40
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.color = Color(0.08, 0.11, 0.09, 0.64)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(overlay)
	_demo_modal_overlay = overlay

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.add_child(center)

	var card := PanelContainer.new()
	card.name = "DemoModalCard"
	card.custom_minimum_size = Vector2(620.0, 0.0)
	var card_style := StyleBoxFlat.new()
	card_style.bg_color = Color("f6eedb")
	card_style.border_color = Color("5a4b37")
	card_style.set_border_width_all(3)
	card_style.set_corner_radius_all(24)
	card_style.shadow_color = Color(0.06, 0.08, 0.06, 0.38)
	card_style.shadow_size = 18
	card_style.content_margin_left = 34.0
	card_style.content_margin_right = 34.0
	card_style.content_margin_top = 28.0
	card_style.content_margin_bottom = 26.0
	card.add_theme_stylebox_override("panel", card_style)
	center.add_child(card)
	_demo_modal_card = card

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 14)
	card.add_child(vbox)

	var menu_font := load(MENU_FONT_PATH) as FontFile

	var title := Label.new()
	title.name = "DemoModalTitle"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.add_theme_color_override("font_color", Color("1c5432"))
	title.add_theme_font_size_override("font_size", 28)
	if menu_font != null:
		title.add_theme_font_override("font", menu_font)
	vbox.add_child(title)
	_demo_modal_title = title

	var body := Label.new()
	body.name = "DemoModalBody"
	body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_theme_color_override("font_color", Color("40372b"))
	body.add_theme_font_size_override("font_size", 16)
	body.add_theme_constant_override("line_spacing", 5)
	if menu_font != null:
		body.add_theme_font_override("font", menu_font)
	vbox.add_child(body)
	_demo_modal_body = body

	var highlights_box := PanelContainer.new()
	var highlights_style := StyleBoxFlat.new()
	highlights_style.bg_color = Color("ede2c9")
	highlights_style.border_color = Color(0.35, 0.29, 0.22, 0.28)
	highlights_style.set_border_width_all(1)
	highlights_style.set_corner_radius_all(14)
	highlights_style.content_margin_left = 18.0
	highlights_style.content_margin_right = 18.0
	highlights_style.content_margin_top = 14.0
	highlights_style.content_margin_bottom = 14.0
	highlights_box.add_theme_stylebox_override("panel", highlights_style)
	vbox.add_child(highlights_box)

	var highlights := Label.new()
	highlights.name = "DemoModalHighlights"
	highlights.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	highlights.add_theme_color_override("font_color", Color("2d4734"))
	highlights.add_theme_font_size_override("font_size", 15)
	highlights.add_theme_constant_override("line_spacing", 6)
	if menu_font != null:
		highlights.add_theme_font_override("font", menu_font)
	highlights_box.add_child(highlights)
	_demo_modal_highlights = highlights

	var notice := Label.new()
	notice.name = "DemoModalNotice"
	notice.visible = false
	notice.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	notice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	notice.add_theme_color_override("font_color", Color("8a4d19"))
	notice.add_theme_font_size_override("font_size", 14)
	if menu_font != null:
		notice.add_theme_font_override("font", menu_font)
	vbox.add_child(notice)
	_demo_modal_notice = notice

	var primary_normal := _load_menu_style(MENU_PRIMARY_PATH, true)
	var primary_selected := _load_menu_style(MENU_PRIMARY_SELECTED_PATH, true)
	var primary_pressed := _load_menu_style(MENU_PRIMARY_PRESSED_PATH, true)
	var paper_normal := _load_menu_style(MENU_PAPER_PATH, false)
	var paper_selected := _load_menu_style(MENU_PAPER_SELECTED_PATH, false)
	var paper_pressed := _load_menu_style(MENU_PAPER_PRESSED_PATH, false)

	var wishlist_btn := Button.new()
	wishlist_btn.name = "DemoWishlistButton"
	wishlist_btn.custom_minimum_size = Vector2(360.0, 52.0)
	wishlist_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	wishlist_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	if menu_font != null:
		wishlist_btn.add_theme_font_override("font", menu_font)
	if primary_normal != null and primary_selected != null and primary_pressed != null:
		_apply_button_styles(
			wishlist_btn,
			primary_normal,
			primary_selected,
			primary_pressed,
			Color(1.0, 1.0, 1.0),
			Color(0.07, 0.23, 0.11, 0.88),
			18,
			2
		)
	wishlist_btn.add_theme_color_override("font_color", Color("fffef3"))
	wishlist_btn.pressed.connect(_on_demo_wishlist_pressed)
	vbox.add_child(wishlist_btn)
	_demo_modal_wishlist_button = wishlist_btn

	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 16)
	vbox.add_child(row)

	var secondary_btn := Button.new()
	secondary_btn.name = "DemoSecondaryButton"
	secondary_btn.custom_minimum_size = Vector2(210.0, 44.0)
	secondary_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	if menu_font != null:
		secondary_btn.add_theme_font_override("font", menu_font)
	if paper_normal != null and paper_selected != null and paper_pressed != null:
		_apply_button_styles(
			secondary_btn,
			paper_normal,
			paper_selected,
			paper_pressed,
			Color(0.07, 0.24, 0.13),
			Color(1.0, 0.985, 0.92, 0.86),
			16,
			1
		)
	secondary_btn.add_theme_color_override("font_color", Color("1c5432"))
	secondary_btn.pressed.connect(_close_demo_modal)
	row.add_child(secondary_btn)
	_demo_modal_secondary_button = secondary_btn

	var menu_btn := Button.new()
	menu_btn.name = "DemoMainMenuButton"
	menu_btn.custom_minimum_size = Vector2(180.0, 44.0)
	menu_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	if menu_font != null:
		menu_btn.add_theme_font_override("font", menu_font)
	if paper_normal != null and paper_selected != null and paper_pressed != null:
		_apply_button_styles(
			menu_btn,
			paper_normal,
			paper_selected,
			paper_pressed,
			Color(0.07, 0.24, 0.13),
			Color(1.0, 0.985, 0.92, 0.86),
			16,
			1
		)
	menu_btn.add_theme_color_override("font_color", Color("1c5432"))
	menu_btn.pressed.connect(_on_demo_modal_main_menu_pressed)
	row.add_child(menu_btn)
	_demo_modal_menu_button = menu_btn


func _refresh_demo_localized_ui() -> void:
	if not _is_demo:
		return
	if is_instance_valid(_demo_badge_label):
		_demo_badge_label.text = tr("TXT_1002")
		_demo_badge_label.set_meta(&"localization_style_skip", true)
		var english: bool = save_store != null and save_store.get_language() == LANGUAGE_ENGLISH
		if english:
			var en_font := load("res://assets/fonts/Fredoka-SemiBold.ttf") as Font
			if en_font != null:
				_demo_badge_label.add_theme_font_override("font", en_font)
			_demo_badge_label.add_theme_font_size_override("font_size", 12)
		else:
			var zh_font := load(MENU_FONT_PATH) as FontFile
			if zh_font != null:
				_demo_badge_label.add_theme_font_override("font", zh_font)
			_demo_badge_label.add_theme_font_size_override("font_size", 14)
	if is_instance_valid(version_label):
		version_label.visible = false
	if is_instance_valid(_demo_modal_overlay) and _demo_modal_overlay.visible:
		_refresh_demo_modal_copy()


func _refresh_demo_modal_copy() -> void:
	if not is_instance_valid(_demo_modal_overlay):
		return
	if _demo_modal_mode == &"complete":
		_demo_modal_title.text = tr("TXT_1009")
		_demo_modal_body.text = tr("TXT_1010")
		_demo_modal_secondary_button.text = tr("TXT_1016")
	elif _demo_modal_mode == &"universe":
		_demo_modal_title.text = tr("TXT_1011")
		_demo_modal_body.text = tr("TXT_1013")
		_demo_modal_secondary_button.text = tr("TXT_1017")
	else:
		_demo_modal_title.text = tr("TXT_1011")
		var level := GreenSweeperLevels.get_level_by_number(_demo_modal_level_number)
		var level_name := tr(str(level.get("name", ""))) if not level.is_empty() else ""
		_demo_modal_body.text = tr("TXT_1012") % [_demo_modal_level_number, level_name]
		_demo_modal_secondary_button.text = tr("TXT_1017")
	_demo_modal_highlights.text = tr("TXT_1014")
	_demo_modal_wishlist_button.text = tr("TXT_1015")
	_demo_modal_menu_button.text = tr("TXT_1018")
	_demo_modal_notice.text = tr("TXT_1019")
	if save_store != null:
		LOCALIZATION_STYLE.apply(_demo_modal_overlay, save_store.get_language())


func _show_demo_teaser_modal(mode: StringName, level_number: int = 0) -> void:
	_ensure_demo_modal()
	_demo_modal_mode = mode
	_demo_modal_level_number = level_number
	_demo_modal_notice.visible = false
	_refresh_demo_modal_copy()
	_demo_modal_overlay.visible = true
	_demo_modal_overlay.move_to_front()
	_demo_modal_secondary_button.grab_focus()


func _show_demo_complete_modal() -> void:
	if is_instance_valid(active_game):
		_selected_sky_level_number = 15
		_selected_level_number = 15
		_level_select_chapter = &"sky"
		_destroy_active_game()
		_apply_level_select_chapter_art()
		_rebuild_level_cards()
		_show_only(level_select)
		AudioManager.play_menu_bgm()
	_show_demo_teaser_modal(&"complete")


func _close_demo_modal() -> void:
	if is_instance_valid(_demo_modal_overlay):
		_demo_modal_overlay.visible = false
	if level_select.visible and is_instance_valid(level_back_button):
		level_back_button.grab_focus()


func _on_demo_modal_main_menu_pressed() -> void:
	_close_demo_modal()
	show_main_menu()


func _on_demo_wishlist_pressed() -> void:
	var store_url := DEMO_CONFIG.get_steam_store_url()
	if not store_url.is_empty():
		OS.shell_open(store_url)
		return
	if is_instance_valid(_demo_modal_notice):
		_demo_modal_notice.text = tr("TXT_1019")
		_demo_modal_notice.visible = true
