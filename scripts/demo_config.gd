class_name GreenSweeperDemoConfig
extends RefCounted

const DEMO_LEVEL_NUMBERS: Array[int] = [1, 5, 8, 11, 15]
const DEMO_SAVE_PATH := "user://save_demo_v1.json"
const STEAM_APP_ID := ""


static func is_demo_build() -> bool:
	return OS.has_feature("demo") or OS.get_cmdline_user_args().has("--demo")


static func is_level_in_demo(level_number: int) -> bool:
	return level_number in DEMO_LEVEL_NUMBERS


static func next_demo_level(level_number: int) -> int:
	var idx := DEMO_LEVEL_NUMBERS.find(level_number)
	if idx < 0 or idx + 1 >= DEMO_LEVEL_NUMBERS.size():
		return 0
	return DEMO_LEVEL_NUMBERS[idx + 1]


static func first_demo_level_for_chapter(chapter: StringName) -> int:
	match chapter:
		&"sky":
			return 15
		&"ocean":
			return 8
		_:
			return 1


static func demo_levels_for_chapter(chapter: StringName) -> Array[int]:
	match chapter:
		&"sky":
			return [15]
		&"ocean":
			return [8, 11]
		_:
			return [1, 5]


static func is_last_demo_level(level_number: int) -> bool:
	return (
		not DEMO_LEVEL_NUMBERS.is_empty()
		and level_number == DEMO_LEVEL_NUMBERS[DEMO_LEVEL_NUMBERS.size() - 1]
	)


static func get_steam_store_url() -> String:
	if STEAM_APP_ID.is_empty():
		return ""
	return "https://store.steampowered.com/app/%s/" % STEAM_APP_ID
