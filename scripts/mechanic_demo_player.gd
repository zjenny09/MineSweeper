@tool
class_name MechanicDemoPlayer
extends Control

const ART := preload("res://scripts/art_catalog.gd")
const UI_FONT: Font = preload(ART.UI_FONT)
const ENGLISH_FONT: Font = preload("res://assets/fonts/PatrickHand-Regular.ttf")

const SKY_HIDDEN_FACE := "res://assets/art/sky_levels/board/pentagon_hidden_surface.png"
const SKY_REVEALED_FACE := "res://assets/art/sky_levels/board/pentagon_revealed_surface.png"
const DESIGN_SIZE := Vector2(520.0, 210.0)

const ALL_DEMO_IDS: Array[StringName] = [
	&"controls_overview_land",
	&"controls_overview_ocean",
	&"controls_overview_sky",
	&"reveal_flag",
	&"reading_numbers",
	&"chording",
	&"probe_charge",
	&"probe_use",
	&"land_obstacle",
	&"land_nodule",
	&"land_regrowth",
	&"ancient_root",
	&"ocean_reef",
	&"ocean_buoy",
	&"ocean_tide",
	&"sky_sphere",
	&"sky_breeze",
	&"sky_shield",
	&"sky_storm_eye",
	&"universe_links",
	&"universe_wormhole",
	&"universe_shield",
]

static var _tex_cache: Dictionary = {}

var _demo_id: StringName = &"reveal_flag"
var _theme_name: StringName = &"land"
var _keyboard_mode := false
var _compact := false
var _time := 0.0
var _video_player: VideoStreamPlayer


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	focus_mode = Control.FOCUS_NONE
	clip_contents = true
	custom_minimum_size = Vector2(240.0, 120.0)
	visibility_changed.connect(_update_processing)
	_update_processing()


func configure(
	demo_id: StringName,
	theme_name: StringName = &"land",
	keyboard_mode: bool = false,
	compact: bool = false
) -> void:
	_demo_id = demo_id if demo_id in ALL_DEMO_IDS else &"reveal_flag"
	_theme_name = theme_name
	_keyboard_mode = keyboard_mode
	_compact = compact
	_time = 0.0
	_sync_optional_video()
	_update_processing()
	queue_redraw()


func set_keyboard_mode(enabled: bool) -> void:
	if _keyboard_mode == enabled:
		return
	_keyboard_mode = enabled
	queue_redraw()


func refresh_language() -> void:
	queue_redraw()


func reset_playback() -> void:
	_time = 0.0
	if is_instance_valid(_video_player):
		_video_player.stop()
		_video_player.play()
	queue_redraw()


func get_demo_id() -> StringName:
	return _demo_id


func _sync_optional_video() -> void:
	var ogv_path := "res://assets/videos/demo_%s.ogv" % String(_demo_id)
	if ResourceLoader.exists(ogv_path):
		var stream := load(ogv_path) as VideoStream
		if stream != null:
			if not is_instance_valid(_video_player):
				_video_player = VideoStreamPlayer.new()
				_video_player.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
				_video_player.expand = true
				_video_player.loop = true
				_video_player.mouse_filter = Control.MOUSE_FILTER_IGNORE
				add_child(_video_player)
			_video_player.stream = stream
			_video_player.visible = true
			_video_player.play()
			return
	if is_instance_valid(_video_player):
		_video_player.stop()
		_video_player.visible = false


func _update_processing() -> void:
	set_process(is_visible_in_tree())


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		set_process(false)
		return
	_time += maxf(0.0, delta)
	queue_redraw()


func _tex(path: String) -> Texture2D:
	if _tex_cache.has(path):
		return _tex_cache[path] as Texture2D
	var loaded := load(path) as Texture2D
	_tex_cache[path] = loaded
	return loaded


func _font() -> Font:
	return ENGLISH_FONT if TranslationServer.get_locale().begins_with("en") else UI_FONT


func _loop_duration() -> float:
	match _demo_id:
		&"controls_overview_land", &"controls_overview_ocean":
			return 6.0
		&"controls_overview_sky":
			return 6.8
		&"probe_use", &"land_regrowth", &"ocean_buoy", &"sky_storm_eye":
			return 5.2
		&"ocean_tide", &"land_nodule", &"ancient_root":
			return 4.8
		_:
			return 4.4


func _draw() -> void:
	if is_instance_valid(_video_player) and _video_player.visible:
		return
	if size.x <= 4.0 or size.y <= 4.0:
		return
	var scale_fit := minf(size.x / DESIGN_SIZE.x, size.y / DESIGN_SIZE.y)
	var offset := (size - DESIGN_SIZE * scale_fit) * 0.5
	draw_set_transform(offset, 0.0, Vector2.ONE * scale_fit)

	_draw_stage_card()
	var dur := _loop_duration()
	var t := fmod(_time, dur) / dur

	match _demo_id:
		&"controls_overview_land", &"controls_overview_ocean":
			_draw_controls_overview_flat(t)
		&"controls_overview_sky":
			_draw_controls_overview_sky(t)
		&"reveal_flag":
			_draw_reveal_flag(t)
		&"reading_numbers":
			_draw_reading_numbers(t)
		&"chording":
			_draw_chording(t)
		&"probe_charge":
			_draw_probe_charge(t)
		&"probe_use":
			_draw_probe_use(t)
		&"land_obstacle":
			_draw_land_obstacle(t)
		&"land_nodule":
			_draw_land_nodule(t)
		&"land_regrowth":
			_draw_land_regrowth(t)
		&"ancient_root":
			_draw_ancient_root(t)
		&"ocean_reef":
			_draw_ocean_reef(t)
		&"ocean_buoy":
			_draw_ocean_buoy(t)
		&"ocean_tide":
			_draw_ocean_tide(t)
		&"sky_sphere":
			_draw_sky_sphere(t)
		&"sky_breeze":
			_draw_sky_breeze(t)
		&"sky_shield":
			_draw_sky_shield(t)
		&"sky_storm_eye":
			_draw_sky_storm_eye(t)
		&"universe_links":
			_draw_universe_links(t)
		&"universe_wormhole":
			_draw_universe_wormhole(t)
		&"universe_shield":
			_draw_universe_shield(t)

	_draw_progress_bar(t)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _stage_palette() -> Dictionary:
	match _theme_name:
		&"ocean":
			return {
				"bg": Color(0.84, 0.94, 0.96, 1.0),
				"border": Color(0.22, 0.56, 0.68, 0.45),
				"ink": Color(0.06, 0.25, 0.35, 1.0),
				"accent": Color(0.18, 0.72, 0.86, 1.0),
				"pill_bg": Color(0.95, 0.99, 1.0, 0.92),
			}
		&"sky":
			return {
				"bg": Color(0.89, 0.94, 0.99, 1.0),
				"border": Color(0.32, 0.52, 0.78, 0.45),
				"ink": Color(0.09, 0.22, 0.38, 1.0),
				"accent": Color(0.30, 0.68, 0.96, 1.0),
				"pill_bg": Color(0.96, 0.98, 1.0, 0.92),
			}
		&"universe":
			return {
				"bg": Color(0.11, 0.14, 0.24, 1.0),
				"border": Color(0.42, 0.64, 0.92, 0.50),
				"ink": Color(0.92, 0.96, 1.0, 1.0),
				"accent": Color(0.54, 0.78, 1.0, 1.0),
				"pill_bg": Color(0.18, 0.23, 0.36, 0.92),
			}
	return {
		"bg": Color(0.95, 0.94, 0.85, 1.0),
		"border": Color(0.28, 0.62, 0.40, 0.42),
		"ink": Color(0.12, 0.30, 0.18, 1.0),
		"accent": Color(0.26, 0.68, 0.38, 1.0),
		"pill_bg": Color(1.0, 0.98, 0.92, 0.92),
	}


func _draw_stage_card() -> void:
	var pal: Dictionary = _stage_palette()
	var rect := Rect2(Vector2(2.0, 2.0), DESIGN_SIZE - Vector2(4.0, 4.0))
	draw_rect(rect, pal["bg"], true)
	draw_rect(rect, pal["border"], false, 2.0)


func _draw_progress_bar(t: float) -> void:
	var pal: Dictionary = _stage_palette()
	var bar_bg := Rect2(8.0, DESIGN_SIZE.y - 6.0, DESIGN_SIZE.x - 16.0, 3.0)
	draw_rect(bar_bg, Color(0.5, 0.5, 0.5, 0.22), true)
	var bar_fill := Rect2(8.0, DESIGN_SIZE.y - 6.0, (DESIGN_SIZE.x - 16.0) * clampf(t, 0.0, 1.0), 3.0)
	draw_rect(bar_fill, pal["accent"], true)


func _draw_caption(key: String) -> void:
	if key.is_empty():
		return
	var pal: Dictionary = _stage_palette()
	var pill := Rect2(20.0, DESIGN_SIZE.y - 38.0, DESIGN_SIZE.x - 40.0, 26.0)
	draw_rect(pill, pal["pill_bg"], true)
	draw_rect(pill, pal["border"], false, 1.4)
	var font := _font()
	var font_size := 15 if TranslationServer.get_locale().begins_with("en") else 14
	if _compact:
		font_size -= 1
	draw_string(
		font,
		Vector2(pill.position.x + 8.0, pill.position.y + 18.0),
		tr(key),
		HORIZONTAL_ALIGNMENT_CENTER,
		pill.size.x - 16.0,
		font_size,
		pal["ink"]
	)


func _grid_pos(col: int, row: int, origin: Vector2, step: float) -> Vector2:
	if _theme_name == &"ocean":
		var x_step := step * 0.92
		var y_step := step * 0.80
		var row_shift := x_step * 0.5 if (row & 1) != 0 else 0.0
		return origin + Vector2(float(col) * x_step + row_shift, float(row) * y_step)
	return origin + Vector2(float(col) * step, float(row) * step)


func _draw_tile(
	center: Vector2,
	tile_size: float,
	state: StringName,
	digit: int = 0,
	ring_color: Color = Color.TRANSPARENT,
	focus_box: bool = false
) -> void:
	var half := tile_size * 0.5
	var rect := Rect2(center - Vector2.ONE * half, Vector2.ONE * tile_size)
	var ocean := _theme_name == &"ocean"
	var sky := _theme_name == &"sky"

	if ocean:
		rect = Rect2(center - Vector2(half * 0.92, half * 1.05), Vector2(tile_size * 0.92, tile_size * 1.05))
	var base_tex: Texture2D
	if state in [&"hidden", &"flagged", &"scan_target", &"shuffle"]:
		if ocean:
			base_tex = _tex(ART.OCEAN_V2_CELL_HIDDEN)
		elif sky:
			base_tex = _tex(SKY_HIDDEN_FACE)
		else:
			base_tex = _tex(ART.LAND_V2_CELL_HIDDEN)
	elif state == &"tide_locked":
		base_tex = _tex(ART.OCEAN_V2_TIDAL_LOCKED_CELL)
	elif state in [&"mine", &"mine_hit"]:
		if ocean:
			base_tex = _tex(ART.OCEAN_V2_CELL_POLLUTED)
		elif sky:
			base_tex = _tex(SKY_HIDDEN_FACE)
		else:
			base_tex = _tex(ART.LAND_V2_CELL_POLLUTED)
	else:
		if ocean:
			base_tex = _tex(ART.OCEAN_V2_CELL_REVEALED)
		elif sky:
			base_tex = _tex(SKY_REVEALED_FACE)
		else:
			base_tex = _tex(ART.LAND_V2_CELL_REVEALED)

	if base_tex != null:
		var tint := Color(0.75, 0.95, 1.0, 1.0) if state == &"scan_target" else Color.WHITE
		if state == &"mine_hit":
			tint = Color(1.0, 0.65, 0.65, 1.0)
		draw_texture_rect(base_tex, rect, false, tint)

	match state:
		&"revealed":
			if digit > 0:
				var d_tex: Texture2D = null
				if ocean and digit <= ART.OCEAN_V2_DIGIT_PATHS.size():
					d_tex = _tex(str(ART.OCEAN_V2_DIGIT_PATHS[digit - 1]))
				elif sky and digit <= ART.SKY_V2_DIGIT_PATHS.size():
					d_tex = _tex(str(ART.SKY_V2_DIGIT_PATHS[digit - 1]))
				elif digit <= ART.LAND_V2_DIGIT_PATHS.size():
					d_tex = _tex(str(ART.LAND_V2_DIGIT_PATHS[digit - 1]))
				if d_tex != null:
					var d_rect := rect.grow(-tile_size * 0.22)
					draw_texture_rect(d_tex, d_rect, false)
				else:
					draw_string(_font(), center + Vector2(-half, 7.0), str(digit), HORIZONTAL_ALIGNMENT_CENTER, tile_size, 18, Color(0.16, 0.44, 0.24))
		&"flagged", &"confirmed":
			var m_path := ART.OCEAN_V2_MARKER if ocean else (ART.SKY_V2_MARKER if sky else ART.LAND_V2_MARKER_HEALTHY)
			var m_tex := _tex(m_path)
			if m_tex != null:
				draw_texture_rect(m_tex, rect.grow(-tile_size * 0.16), false)
			if state == &"confirmed":
				draw_arc(center + Vector2(half * 0.48, -half * 0.48), 7.5, 0.0, TAU, 16, Color(0.16, 0.85, 0.72, 1.0), 2.5)
				draw_circle(center + Vector2(half * 0.48, -half * 0.48), 6.5, Color(0.12, 0.72, 0.56, 0.95))
				draw_arc(center + Vector2(half * 0.48, -half * 0.48), 3.0, 0.0, TAU, 12, Color.WHITE, 1.8)
		&"mine", &"mine_hit":
			var p_path := ART.OCEAN_V2_MINE if ocean else ART.LAND_V2_POLLUTION_SLIME
			var p_tex := _tex(p_path)
			if p_tex != null:
				draw_texture_rect(p_tex, rect.grow(-tile_size * 0.14), false)
		&"obstacle":
			var o_tex := _tex(ART.LAND_V2_MECHANIC_OBSTACLE)
			if o_tex != null:
				draw_texture_rect(o_tex, rect.grow(-tile_size * 0.08), false)
		&"nodule":
			var n_tex := _tex(ART.LAND_V2_POLLUTION_NODE_ACTIVE)
			if n_tex != null:
				draw_texture_rect(n_tex, rect.grow(-tile_size * 0.10), false)
		&"cleansed_nodule":
			var c_tex := _tex(ART.LAND_V2_POLLUTION_NODE_CLEANSED)
			if c_tex != null:
				draw_texture_rect(c_tex, rect.grow(-tile_size * 0.10), false)
		&"scan_target":
			draw_rect(rect.grow(-2.0), Color(0.20, 0.88, 0.98, 0.22), true)
			draw_rect(rect.grow(-2.0), Color(0.20, 0.88, 0.98, 0.95), false, 2.4)
		&"shuffle":
			draw_rect(rect.grow(-3.0), Color(0.68, 0.34, 0.78, 0.25), true)
			draw_string(_font(), center + Vector2(-half, 7.0), "?", HORIZONTAL_ALIGNMENT_CENTER, tile_size, 20, Color(0.45, 0.16, 0.56, 0.95))

	if ring_color.a > 0.02:
		draw_rect(rect.grow(1.5), ring_color, false, 2.8)
	if focus_box:
		draw_rect(rect.grow(2.5), Color(0.98, 0.84, 0.22, 0.98), false, 3.0)


func _draw_cursor(pos: Vector2, press_01: float, badge_key: String = "") -> void:
	if press_01 > 0.01:
		var r := 6.0 + (1.0 - press_01) * 18.0
		draw_arc(pos, r, 0.0, TAU, 24, Color(0.98, 0.82, 0.24, press_01 * 0.9), 2.4, true)
	var arrow := PackedVector2Array([
		pos,
		pos + Vector2(0.0, 18.0),
		pos + Vector2(5.0, 14.0),
		pos + Vector2(10.0, 22.0),
		pos + Vector2(13.0, 20.0),
		pos + Vector2(8.0, 12.0),
		pos + Vector2(14.0, 11.0),
	])
	draw_colored_polygon(arrow, Color.WHITE)
	var outline := arrow.duplicate()
	outline.append(pos)
	draw_polyline(outline, Color(0.10, 0.14, 0.12, 0.92), 1.8, true)
	if not badge_key.is_empty():
		var text := tr(badge_key)
		var pill := Rect2(pos + Vector2(14.0, -4.0), Vector2(44.0, 19.0))
		draw_rect(pill, Color(0.14, 0.22, 0.18, 0.88), true)
		draw_rect(pill, Color(0.98, 0.88, 0.42, 0.95), false, 1.3)
		draw_string(_font(), pill.position + Vector2(2.0, 14.0), text, HORIZONTAL_ALIGNMENT_CENTER, pill.size.x - 4.0, 11, Color(1.0, 0.96, 0.84))


func _draw_keycaps(keys: Array, active_key: String, origin: Vector2) -> void:
	var x := origin.x
	for k_val in keys:
		var k := str(k_val)
		var w := 42.0 if k.length() > 2 else 28.0
		var active := k == active_key
		var r := Rect2(Vector2(x, origin.y + (2.0 if active else 0.0)), Vector2(w, 26.0))
		draw_rect(r, Color(0.98, 0.90, 0.36, 1.0) if active else Color(0.96, 0.95, 0.90, 0.92), true)
		draw_rect(r, Color(0.16, 0.56, 0.36, 0.95) if active else Color(0.32, 0.38, 0.34, 0.65), false, 2.0 if active else 1.4)
		draw_string(_font(), r.position + Vector2(2.0, 19.0), k, HORIZONTAL_ALIGNMENT_CENTER, w - 4.0, 13, Color(0.08, 0.18, 0.12))
		x += w + 6.0


func _draw_mini_top_emblem(
	center: Vector2,
	radius: float,
	ratio: float,
	ready: bool,
	targeting: bool,
	pulse_01: float
) -> void:
	if ready or targeting:
		draw_circle(center, radius + 7.0, Color(0.26, 0.94, 0.78, 0.28 + pulse_01 * 0.18))
	draw_arc(center, radius, 0.0, TAU, 36, Color(0.18, 0.24, 0.18, 0.42), 4.5, true)
	if ratio > 0.01:
		var arc_c := Color(0.24, 0.92, 0.76, 1.0) if (ready or targeting) else Color(0.28, 0.76, 0.44, 0.95)
		draw_arc(center, radius, -PI * 0.5, -PI * 0.5 + TAU * clampf(ratio, 0.0, 1.0), 32, arc_c, 4.5, true)
	var emblem_path := ART.OCEAN_V2_ROBOT_EMBLEM if _theme_name == &"ocean" else (ART.SKY_V2_ROBOT_EMBLEM if _theme_name == &"sky" else ART.LAND_V2_ROBOT_EMBLEM)
	var emblem_tex := _tex(emblem_path)
	if emblem_tex != null:
		var half := radius - 3.0
		draw_texture_rect(emblem_tex, Rect2(center - Vector2.ONE * half, Vector2.ONE * half * 2.0), false)
	var pill := Rect2(center + Vector2(-38.0, radius + 5.0), Vector2(76.0, 18.0))
	var label := tr("TXT_0965") if targeting else (tr("TXT_0964") if ready else "%d/3" % int(floor(ratio * 3.0 + 0.01)))
	draw_rect(pill, Color(0.99, 0.92, 0.42, 0.96) if ready else (Color(0.22, 0.88, 0.96, 0.96) if targeting else Color(0.96, 0.94, 0.86, 0.92)), true)
	draw_rect(pill, Color(0.18, 0.58, 0.42, 0.85), false, 1.4)
	draw_string(_font(), pill.position + Vector2(2.0, 13.5), label, HORIZONTAL_ALIGNMENT_CENTER, pill.size.x - 4.0, 11, Color(0.08, 0.22, 0.14))


func _press_pulse(t: float, trigger_t: float, span: float = 0.09) -> float:
	if t < trigger_t or t > trigger_t + span:
		return 0.0
	return 1.0 - (t - trigger_t) / span


# 1. Controls Overview (Land / Ocean)
func _draw_controls_overview_flat(t: float) -> void:
	var origin := Vector2(130.0, 56.0)
	var step := 42.0
	var p00 := _grid_pos(0, 0, origin, step)
	var p10 := _grid_pos(1, 0, origin, step)
	var p20 := _grid_pos(2, 0, origin, step)
	var p01 := _grid_pos(0, 1, origin, step)
	var p11 := _grid_pos(1, 1, origin, step)
	var p21 := _grid_pos(2, 1, origin, step)
	var emblem_pos := Vector2(368.0, 74.0)

	var s00: StringName = &"revealed" if t >= 0.14 else &"hidden"
	var s10: StringName = &"flagged" if t >= 0.36 else &"hidden"
	var s20: StringName = &"revealed" if t >= 0.56 else &"hidden"
	var s11: StringName = &"revealed"
	var s21: StringName = &"confirmed" if t >= 0.88 else (&"scan_target" if t >= 0.78 else &"hidden")
	var s01: StringName = &"revealed" if t >= 0.56 else &"hidden"

	var f_pos := p00 if t < 0.24 else (p10 if t < 0.46 else (p11 if t < 0.68 else (emblem_pos if t < 0.82 else p21)))
	_draw_tile(p00, 38.0, s00, 1, Color.TRANSPARENT, _keyboard_mode and t < 0.24)
	_draw_tile(p10, 38.0, s10, 0, Color.TRANSPARENT, _keyboard_mode and t >= 0.24 and t < 0.46)
	_draw_tile(p20, 38.0, s20, 1)
	_draw_tile(p01, 38.0, s01, 1)
	_draw_tile(p11, 38.0, s11, 1, Color.TRANSPARENT, _keyboard_mode and t >= 0.46 and t < 0.68)
	_draw_tile(p21, 38.0, s21, 0, Color.TRANSPARENT, _keyboard_mode and t >= 0.80)

	var ratio := 0.35 if t < 0.36 else (0.70 if t < 0.56 else (1.0 if t < 0.88 else 0.0))
	var ready := t >= 0.56 and t < 0.78
	var targeting := t >= 0.78 and t < 0.88
	_draw_mini_top_emblem(emblem_pos, 32.0, ratio, ready, targeting, 0.5 + 0.5 * sin(t * 24.0))

	if t >= 0.86 and t < 0.96:
		var bp := clampf((t - 0.86) / 0.08, 0.0, 1.0)
		draw_line(emblem_pos, emblem_pos.lerp(p21, bp), Color(0.24, 0.94, 1.0, 0.95), 4.0, true)

	if _keyboard_mode:
		var active_k := ""
		if _press_pulse(t, 0.12) > 0.0 or _press_pulse(t, 0.54) > 0.0 or _press_pulse(t, 0.86) > 0.0:
			active_k = "J"
		elif _press_pulse(t, 0.34) > 0.0:
			active_k = "K"
		elif _press_pulse(t, 0.76) > 0.0:
			active_k = "C"
		_draw_keycaps(["J", "K", "C"], active_k, Vector2(316.0, 134.0))
	else:
		var cur_pos := f_pos
		if t >= 0.24 and t < 0.36:
			cur_pos = p00.lerp(p10, clampf((t - 0.24) / 0.10, 0.0, 1.0))
		elif t >= 0.46 and t < 0.54:
			cur_pos = p10.lerp(p11, clampf((t - 0.46) / 0.08, 0.0, 1.0))
		elif t >= 0.68 and t < 0.78:
			cur_pos = p11.lerp(emblem_pos, clampf((t - 0.68) / 0.10, 0.0, 1.0))
		elif t >= 0.78 and t < 0.88:
			cur_pos = emblem_pos.lerp(p21, clampf((t - 0.78) / 0.08, 0.0, 1.0))
		var pulse := maxf(maxf(_press_pulse(t, 0.12), _press_pulse(t, 0.34)), maxf(_press_pulse(t, 0.54), maxf(_press_pulse(t, 0.78), _press_pulse(t, 0.86))))
		var badge := "TXT_1000" if (t >= 0.32 and t < 0.44) else ("TXT_1001" if (t >= 0.52 and t < 0.64) else "TXT_0999")
		_draw_cursor(cur_pos, pulse, badge if pulse > 0.01 else "")

	var cap := "TXT_0973"
	if t >= 0.72:
		cap = "TXT_0976"
	elif t >= 0.48:
		cap = "TXT_0975"
	elif t >= 0.26:
		cap = "TXT_0974"
	_draw_caption(cap)


# 2. Controls Overview Sky (adds sphere rotation beat)
func _draw_controls_overview_sky(t: float) -> void:
	if t < 0.22:
		_draw_sky_sphere_core(t / 0.22, "TXT_0977")
		return
	var sub_t := (t - 0.22) / 0.78
	_draw_controls_overview_flat(sub_t)


# 3. Reveal & Flag
func _draw_reveal_flag(t: float) -> void:
	var c1 := _grid_pos(0, 0, Vector2(180.0, 88.0), 66.0)
	var c2 := _grid_pos(1, 0, Vector2(210.0, 88.0), 66.0)
	var s1: StringName = &"revealed" if t >= 0.22 else &"hidden"
	var s2: StringName = &"flagged" if (t >= 0.52 and t < 0.82) else &"hidden"
	_draw_tile(c1, 56.0, s1, 1, Color.TRANSPARENT, _keyboard_mode and t < 0.38)
	_draw_tile(c2, 56.0, s2, 0, Color.TRANSPARENT, _keyboard_mode and t >= 0.38)
	if _keyboard_mode:
		var ak := "J" if _press_pulse(t, 0.20) > 0.0 else ("K" if (_press_pulse(t, 0.50) > 0.0 or _press_pulse(t, 0.80) > 0.0) else "")
		_draw_keycaps(["WASD", "J", "K"], ak, Vector2(316.0, 74.0))
	else:
		var cur := c1 if t < 0.38 else c1.lerp(c2, clampf((t - 0.38) / 0.12, 0.0, 1.0))
		var pulse := maxf(_press_pulse(t, 0.20), maxf(_press_pulse(t, 0.50), _press_pulse(t, 0.80)))
		var badge := "TXT_0999" if t < 0.38 else "TXT_1000"
		_draw_cursor(cur, pulse, badge if pulse > 0.01 else "")
	_draw_caption("TXT_0978")


# 4. Reading Numbers
func _draw_reading_numbers(t: float) -> void:
	var origin := Vector2(260.0, 88.0)
	var step := 44.0
	var coords: Array[Vector2i] = []
	var mines: Array[Vector2i] = []
	if _theme_name == &"ocean":
		coords.assign([Vector2i(0, 0), Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, -1), Vector2i(-1, -1), Vector2i(0, 1), Vector2i(-1, 1)])
		mines.assign([Vector2i(1, 0), Vector2i(-1, 0)])
	else:
		for r in range(-1, 2):
			for c in range(-1, 2):
				coords.append(Vector2i(c, r))
		mines.assign([Vector2i(-1, -1), Vector2i(1, 1)])
	var active_sweep := t >= 0.20
	var sweep_idx := int(floor(((t - 0.20) / 0.50) * float(coords.size() - 1))) if active_sweep else -1

	var idx := 0
	for coord in coords:
		var pos := _grid_pos(coord.x, coord.y, origin, step)
		var is_center := coord == Vector2i.ZERO
		var is_mine := coord in mines
		var st: StringName = &"revealed" if is_center else (&"mine" if (is_mine and t >= 0.65) else &"hidden")
		var ring := Color.TRANSPARENT
		if not is_center and active_sweep:
			if idx == sweep_idx or (t >= 0.65 and is_mine):
				ring = Color(0.95, 0.32, 0.42, 0.95) if is_mine else Color(0.24, 0.88, 0.56, 0.92)
		_draw_tile(pos, 40.0, st, 2 if is_center else 0, ring)
		if not is_center:
			idx += 1

	if _theme_name == &"sky":
		# Show corner-only face crossed out as non-neighbor
		var corner_pos := origin + Vector2(110.0, -34.0)
		_draw_tile(corner_pos, 34.0, &"hidden")
		draw_line(corner_pos - Vector2(10, 10), corner_pos + Vector2(10, 10), Color(0.92, 0.25, 0.25, 0.92), 3.0)
		draw_line(corner_pos + Vector2(-10, 10), corner_pos + Vector2(10, -10), Color(0.92, 0.25, 0.25, 0.92), 3.0)
		_draw_caption("TXT_0980")
	else:
		_draw_caption("TXT_0979")


# 5. Chording
func _draw_chording(t: float) -> void:
	var origin := Vector2(215.0, 88.0)
	var step := 44.0
	var opened := t >= 0.48
	for r in range(-1, 2):
		for c in range(-1, 2):
			if _theme_name == &"ocean" and abs(r + c) > 1 and not (r == 0 and c == 0):
				continue
			var pos := _grid_pos(c, r, origin, step)
			var is_center := c == 0 and r == 0
			var is_flag := (c == -1 and r == 0) or (c == 1 and r == 0)
			var st: StringName = &"revealed" if (is_center or (opened and not is_flag)) else (&"flagged" if is_flag else &"hidden")
			_draw_tile(pos, 40.0, st, 2 if is_center else (1 if opened else 0), Color.TRANSPARENT, _keyboard_mode and is_center)
	if opened and t < 0.72:
		var wave := (t - 0.48) / 0.24
		draw_arc(origin, 18.0 + wave * 64.0, 0.0, TAU, 36, Color(0.24, 0.90, 0.56, 1.0 - wave), 3.0, true)
	if _keyboard_mode:
		_draw_keycaps(["J"], "J" if _press_pulse(t, 0.44) > 0.0 else "", Vector2(360.0, 74.0))
	else:
		_draw_cursor(origin, _press_pulse(t, 0.44), "TXT_1001" if _press_pulse(t, 0.44) > 0.0 else "")
	_draw_caption("TXT_0981")


# 6. Probe Charge (highlights Top-Center Emblem ring!)
func _draw_probe_charge(t: float) -> void:
	var cells: Array[Vector2] = []
	cells.assign([Vector2(115, 66), Vector2(165, 66), Vector2(115, 114), Vector2(165, 114)])
	var count := 0 if t < 0.22 else (1 if t < 0.44 else (2 if t < 0.66 else 3))
	for i in range(4):
		var st: StringName = &"revealed" if (i == 0 and count >= 1) else (&"flagged" if (i == 1 and count >= 2) else (&"revealed" if (i == 2 and count >= 3) else &"hidden"))
		_draw_tile(cells[i], 42.0, st, 1 if st == &"revealed" else 0)
	var emblem_pos := Vector2(368.0, 78.0)
	_draw_mini_top_emblem(emblem_pos, 40.0, float(count) / 3.0, count >= 3, false, 0.5 + 0.5 * sin(t * 20.0))
	for orb_i in range(3):
		var start_t := 0.20 + float(orb_i) * 0.22
		if t >= start_t and t < start_t + 0.16:
			var p := (t - start_t) / 0.16
			var orb_p := cells[orb_i].lerp(emblem_pos, p)
			draw_circle(orb_p, 7.0, Color(0.26, 0.94, 0.78, 0.95))
	_draw_caption("TXT_0983" if count >= 3 else "TXT_0982")


# 7. Probe Use
func _draw_probe_use(t: float) -> void:
	var emblem_pos := Vector2(128.0, 78.0)
	var cell_a := Vector2(288.0, 86.0)
	var cell_b := Vector2(366.0, 86.0)
	var targeting := (t >= 0.18 and t < 0.44) or (t >= 0.56 and t < 0.80)
	var ratio := 1.0 if t < 0.44 else (0.0 if t < 0.54 else (1.0 if t < 0.80 else 0.0))
	_draw_mini_top_emblem(emblem_pos, 38.0, ratio, not targeting and ratio >= 1.0, targeting, 0.5 + 0.5 * sin(t * 22.0))

	var sa: StringName = &"revealed" if t >= 0.44 else (&"scan_target" if targeting else &"hidden")
	var sb: StringName = &"confirmed" if t >= 0.80 else (&"scan_target" if targeting else &"hidden")
	_draw_tile(cell_a, 54.0, sa, 1, Color.TRANSPARENT, _keyboard_mode and t >= 0.22 and t < 0.50)
	_draw_tile(cell_b, 54.0, sb, 0, Color.TRANSPARENT, _keyboard_mode and t >= 0.60 and t < 0.88)

	if t >= 0.36 and t < 0.48:
		var p := clampf((t - 0.36) / 0.08, 0.0, 1.0)
		draw_line(emblem_pos, emblem_pos.lerp(cell_a, p), Color(0.24, 0.94, 1.0, 0.95), 4.5, true)
	if t >= 0.72 and t < 0.84:
		var p := clampf((t - 0.72) / 0.08, 0.0, 1.0)
		draw_line(emblem_pos, emblem_pos.lerp(cell_b, p), Color(1.0, 0.86, 0.36, 0.95), 4.5, true)

	if _keyboard_mode:
		var ak := "C" if (_press_pulse(t, 0.18) > 0.0 or _press_pulse(t, 0.56) > 0.0) else ("J" if (_press_pulse(t, 0.36) > 0.0 or _press_pulse(t, 0.72) > 0.0) else "")
		_draw_keycaps(["C", "J"], ak, Vector2(280.0, 132.0))
	else:
		var cur := emblem_pos if t < 0.24 else (emblem_pos.lerp(cell_a, clampf((t - 0.24) / 0.10, 0.0, 1.0)) if t < 0.52 else cell_a.lerp(cell_b, clampf((t - 0.58) / 0.12, 0.0, 1.0)))
		var pulse := maxf(maxf(_press_pulse(t, 0.18), _press_pulse(t, 0.36)), _press_pulse(t, 0.72))
		_draw_cursor(cur, pulse, "TXT_0999" if pulse > 0.01 else "")
	_draw_caption("TXT_0984" if t >= 0.36 else "TXT_0983")


# 8. Land Obstacle
func _draw_land_obstacle(t: float) -> void:
	var c_obs := Vector2(216.0, 88.0)
	var c_safe := Vector2(284.0, 88.0)
	_draw_tile(c_obs - Vector2(68.0, 0.0), 50.0, &"revealed", 1)
	_draw_tile(c_obs, 50.0, &"obstacle")
	_draw_tile(c_safe, 50.0, &"revealed" if t >= 0.62 else &"hidden", 0)
	if t >= 0.20 and t < 0.44:
		draw_line(c_obs - Vector2(14, 14), c_obs + Vector2(14, 14), Color(0.92, 0.22, 0.22, 0.95), 3.5)
		draw_line(c_obs + Vector2(-14, 14), c_obs + Vector2(14, -14), Color(0.92, 0.22, 0.22, 0.95), 3.5)
	if not _keyboard_mode:
		var cur := c_obs if t < 0.45 else c_obs.lerp(c_safe, clampf((t - 0.45) / 0.15, 0.0, 1.0))
		_draw_cursor(cur, maxf(_press_pulse(t, 0.20), _press_pulse(t, 0.60)))
	_draw_caption("TXT_0985")


# 9. Land Pollution Nodule
func _draw_land_nodule(t: float) -> void:
	var origin := Vector2(250.0, 88.0)
	var cleansed := t >= 0.68
	var safe_open := t >= 0.28
	var mine_flag := t >= 0.50
	for r in range(-1, 2):
		for c in range(-1, 2):
			var pos := origin + Vector2(float(c) * 42.0, float(r) * 42.0)
			if c == 0 and r == 0:
				_draw_tile(pos, 39.0, &"cleansed_nodule" if cleansed else &"nodule")
			elif c == 1 and r == 0:
				_draw_tile(pos, 39.0, &"flagged" if mine_flag else &"hidden")
			else:
				_draw_tile(pos, 39.0, &"revealed" if safe_open else &"hidden", 1 if c == 0 else 0)
	if cleansed and t < 0.88:
		var p := (t - 0.68) / 0.20
		draw_arc(origin, 16.0 + p * 46.0, 0.0, TAU, 32, Color(0.32, 0.92, 0.48, 1.0 - p), 3.2, true)
	_draw_caption("TXT_0986")


# 10. Land Regrowth Countdown
func _draw_land_regrowth(t: float) -> void:
	var origin := Vector2(210.0, 92.0)
	var expired := t >= 0.36 and t < 0.68
	var reset_phase := t >= 0.68
	var timer_ratio := clampf(1.0 - t / 0.36, 0.0, 1.0) if t < 0.36 else (0.0 if expired else clampf((t - 0.68) / 0.16, 0.0, 1.0))
	# Timer bar above board
	var bar := Rect2(140.0, 16.0, 240.0, 14.0)
	draw_rect(bar, Color(0.24, 0.16, 0.28, 0.22), true)
	draw_rect(Rect2(bar.position, Vector2(bar.size.x * timer_ratio, bar.size.y)), Color(0.28, 0.84, 0.44) if reset_phase else Color(0.76, 0.34, 0.78), true)
	draw_rect(bar, Color(0.32, 0.22, 0.36, 0.7), false, 1.5)

	for r in range(-1, 2):
		for c in range(-1, 2):
			var pos := origin + Vector2(float(c) * 40.0, float(r) * 40.0)
			if c == 0 and r == 0:
				_draw_tile(pos, 37.0, &"cleansed_nodule" if reset_phase else &"nodule")
			else:
				var st: StringName = &"shuffle" if expired else (&"revealed" if not reset_phase else &"revealed")
				_draw_tile(pos, 37.0, st, 1)
	if expired:
		var wp := (t - 0.36) / 0.32
		draw_arc(origin, 18.0 + wp * 72.0, 0.0, TAU, 36, Color(0.72, 0.26, 0.82, 1.0 - wp), 4.0, true)
	_draw_caption("TXT_0987")


# 11. Ancient Tree Roots
func _draw_ancient_root(t: float) -> void:
	var tree_pos := Vector2(260.0, 50.0)
	var branches: Array[Vector2] = []
	branches.assign([Vector2(150.0, 128.0), Vector2(260.0, 134.0), Vector2(370.0, 128.0)])
	var done_count := 0 if t < 0.22 else (1 if t < 0.46 else (2 if t < 0.70 else 3))
	for i in range(3):
		var clean := i < done_count
		draw_line(tree_pos + Vector2(0.0, 16.0), branches[i], Color(0.28, 0.76, 0.42, 0.92) if clean else Color(0.58, 0.26, 0.64, 0.88), 5.0, true)
		_draw_tile(branches[i], 38.0, &"cleansed_nodule" if clean else &"nodule")
	var tree_tex := _tex(ART.LAND_V2_BOSS_TREE_CLEANSED if done_count >= 3 else ART.LAND_V2_BOSS_TREE_ACTIVE)
	if tree_tex != null:
		draw_texture_rect(tree_tex, Rect2(tree_pos - Vector2(34.0, 32.0), Vector2(68.0, 64.0)), false)
	_draw_caption("TXT_0988")


# 12. Ocean Coral Reef
func _draw_ocean_reef(t: float) -> void:
	var c_left_num := Vector2(186.0, 94.0)
	var c_left_mine := Vector2(130.0, 94.0)
	var c_right_mine := Vector2(292.0, 94.0)
	var c_top_route := Vector2(238.0, 42.0)
	_draw_tile(c_left_mine, 46.0, &"mine")
	_draw_tile(c_left_num, 46.0, &"revealed", 1, Color(0.24, 0.86, 0.56, 0.85))
	_draw_tile(c_right_mine, 46.0, &"mine")
	_draw_tile(c_top_route, 46.0, &"revealed", 1)

	# Reef barrier in center
	var reef_tex := _tex(ART.OCEAN_REEF_STRIP_FULL)
	if reef_tex != null:
		draw_texture_rect(reef_tex, Rect2(228.0, 68.0, 22.0, 56.0), false)
	else:
		draw_line(Vector2(239.0, 64.0), Vector2(239.0, 128.0), Color(0.92, 0.36, 0.32), 6.0)

	# Crossed out link across reef
	draw_line(c_left_num + Vector2(22.0, 0.0), c_right_mine - Vector2(22.0, 0.0), Color(0.92, 0.25, 0.25, 0.78), 2.5)
	draw_line(Vector2(231.0, 84.0), Vector2(247.0, 104.0), Color(0.96, 0.22, 0.22, 0.96), 3.2)
	draw_line(Vector2(231.0, 104.0), Vector2(247.0, 84.0), Color(0.96, 0.22, 0.22, 0.96), 3.2)
	if t >= 0.45:
		draw_arc(Vector2(239.0, 66.0), 48.0, PI, TAU, 24, Color(0.16, 0.76, 0.62, 0.85), 2.5, true)
	_draw_caption("TXT_0989")


# 13. Ocean Drifting Buoys
func _draw_ocean_buoy(t: float) -> void:
	var stop_x := 380.0
	var line_tex := _tex(ART.OCEAN_V2_MINE_STOP_LINE)
	if line_tex != null:
		draw_texture_rect(line_tex, Rect2(stop_x - 8.0, 26.0, 16.0, 130.0), false)
	else:
		draw_line(Vector2(stop_x, 26.0), Vector2(stop_x, 156.0), Color(0.92, 0.28, 0.28), 3.5)

	var solved := t < 0.52
	if solved:
		var drift := minf(t / 0.30, 1.0) * 44.0
		var bx := 146.0 + drift
		for i in range(4):
			var pos := Vector2(bx + float(i) * 42.0, 84.0)
			var done := t >= 0.32
			var st: StringName = (&"flagged" if i in [1, 2] else &"revealed") if done else &"hidden"
			_draw_tile(pos, 38.0, st, 1 if st == &"revealed" else 0, Color(0.24, 0.92, 0.62, 0.9) if done else Color(0.20, 0.78, 0.94, 0.8))
	else:
		var p := (t - 0.52) / 0.48
		var bx := 224.0 + p * 96.0
		var crossed := bx + 126.0 >= stop_x
		for i in range(4):
			var pos := Vector2(bx + float(i) * 42.0, 84.0)
			_draw_tile(pos, 38.0, &"hidden", 0, Color(0.94, 0.24, 0.24, 0.95) if crossed else Color(0.96, 0.72, 0.24, 0.85))
	_draw_caption("TXT_0990")


# 14. Ocean Tidal Zones
func _draw_ocean_tide(t: float) -> void:
	var receded := t >= 0.46
	var wave_x := 268.0 if not receded else lerpf(268.0, 420.0, clampf((t - 0.46) / 0.22, 0.0, 1.0))
	var border_num := 2 if receded else 1
	_draw_tile(Vector2(174.0, 88.0), 46.0, &"mine")
	_draw_tile(Vector2(230.0, 88.0), 46.0, &"revealed", border_num, Color(0.98, 0.84, 0.24, 0.95) if receded else Color.TRANSPARENT)
	_draw_tile(Vector2(290.0, 88.0), 46.0, &"mine" if receded else &"tide_locked")
	_draw_tile(Vector2(346.0, 88.0), 46.0, &"hidden" if receded else &"tide_locked")
	if wave_x < 415.0:
		draw_rect(Rect2(wave_x, 30.0, 420.0 - wave_x, 118.0), Color(0.16, 0.58, 0.82, 0.28), true)
		draw_line(Vector2(wave_x, 30.0), Vector2(wave_x, 148.0), Color(0.45, 0.88, 1.0, 0.92), 3.0)
	_draw_caption("TXT_0991")


# 15. Sky 3D Sphere Rotation
func _draw_sky_sphere(t: float) -> void:
	_draw_sky_sphere_core(t, "TXT_0992")


func _draw_sky_sphere_core(t: float, cap_key: String) -> void:
	var center := Vector2(250.0, 84.0)
	var radius := 62.0
	draw_circle(center, radius, Color(0.68, 0.86, 0.98, 0.92))
	draw_arc(center, radius, 0.0, TAU, 48, Color(0.32, 0.62, 0.86, 0.92), 2.5, true)
	var spin := t * TAU * 0.5
	for i in range(5):
		var a := float(i) * 0.85 + spin
		var px := cos(a)
		if px > -0.2:
			var face_p := center + Vector2(sin(a) * radius * 0.68, float((i % 3) - 1) * 26.0)
			var s := 22.0 * clampf(px + 0.55, 0.35, 1.0)
			_draw_tile(face_p, s, &"revealed" if i % 2 == 0 else &"hidden", 1 if i % 2 == 0 else 0)
	if _keyboard_mode:
		_draw_keycaps(["WASD"], "WASD" if int(t * 6.0) % 2 == 0 else "", Vector2(356.0, 74.0))
	else:
		draw_arc(center, radius + 12.0, -0.4, 0.6, 16, Color(0.18, 0.62, 0.88, 0.88), 2.5, true)
		_draw_cursor(center + Vector2(sin(t * TAU) * 34.0, 8.0), 0.4, "TXT_0999")
	_draw_caption(cap_key)


# 16. Sky Breeze
func _draw_sky_breeze(t: float) -> void:
	var c1 := Vector2(190.0, 86.0)
	var c2 := Vector2(280.0, 86.0)
	_draw_tile(c1, 50.0, &"revealed" if t >= 0.18 else &"hidden", 1)
	_draw_tile(c2, 50.0, &"revealed" if t >= 0.56 else &"hidden", 0)
	if t >= 0.30 and t < 0.72:
		var wp := (t - 0.30) / 0.42
		var wx := lerpf(110.0, 390.0, wp)
		for lane in range(3):
			var ly := 62.0 + float(lane) * 22.0
			draw_line(Vector2(wx - 70.0, ly), Vector2(wx, ly + sin(wp * 8.0 + float(lane)) * 6.0), Color(0.32, 0.86, 0.96, 0.85), 2.8, true)
	_draw_caption("TXT_0993")


# 17. Sky Storm Shield
func _draw_sky_shield(t: float) -> void:
	var c := Vector2(260.0, 86.0)
	var hit := t >= 0.34
	_draw_tile(c, 60.0, &"flagged" if t >= 0.60 else (&"mine_hit" if hit else &"hidden"))
	if hit and t < 0.82:
		var sp := clampf((t - 0.34) / 0.25, 0.0, 1.0)
		draw_circle(c, 42.0 * sp, Color(0.55, 0.92, 1.0, 0.22))
		draw_arc(c, 42.0 * sp, 0.0, TAU, 36, Color(0.32, 0.88, 1.0, 0.95), 3.4, true)
	if not _keyboard_mode:
		_draw_cursor(c, _press_pulse(t, 0.32))
	_draw_caption("TXT_0994")


# 18. Sky Storm Eye
func _draw_sky_storm_eye(t: float) -> void:
	var center := Vector2(260.0, 84.0)
	var eye_done := t >= 0.72
	# Edge arrow cue in first beat
	if t < 0.28:
		var ax := 410.0 + sin(t * 30.0) * 4.0
		draw_colored_polygon(PackedVector2Array([Vector2(ax + 12.0, 84.0), Vector2(ax - 6.0, 74.0), Vector2(ax - 6.0, 94.0)]), Color(0.24, 0.84, 0.96, 0.95))

	var offsets: Array[Vector2] = []
	offsets.assign([Vector2(-48, 0), Vector2(48, 0), Vector2(0, -48), Vector2(0, 48)])
	for i in range(4):
		var st: StringName = &"flagged" if (i == 1 and t >= 0.52) else (&"revealed" if t >= 0.38 else &"hidden")
		_draw_tile(center + offsets[i], 38.0, st, 1 if st == &"revealed" else 0)

	var eye_tex := _tex(ART.SKY_V2_STORM_EYE_BODY)
	if eye_tex != null:
		var tint := Color(0.45, 0.95, 0.72, 0.85) if eye_done else Color.WHITE
		draw_texture_rect(eye_tex, Rect2(center - Vector2(22.0, 22.0), Vector2(44.0, 44.0)), false, tint)
	if eye_done and t < 0.92:
		var ep := (t - 0.72) / 0.20
		draw_arc(center, 18.0 + ep * 48.0, 0.0, TAU, 32, Color(0.32, 0.96, 0.78, 1.0 - ep), 3.5, true)
	_draw_caption("TXT_0995")


# 19. Universe Star Links
func _draw_universe_links(t: float) -> void:
	var a := Vector2(180.0, 90.0)
	var b := Vector2(280.0, 62.0)
	var c := Vector2(300.0, 118.0)
	var d := Vector2(376.0, 90.0) # Unconnected
	draw_line(a, b, Color(0.75, 0.82, 0.86, 0.85), 2.2, true)
	draw_arc((a + c) * 0.5 + Vector2(0.0, -34.0), 70.0, 0.5, 2.6, 24, Color(0.38, 0.82, 0.96, 0.85), 2.4, true)
	_draw_star(a, &"number", 2)
	_draw_star(b, &"mine" if t >= 0.45 else &"hidden", 0)
	_draw_star(c, &"mine" if t >= 0.45 else &"hidden", 0)
	_draw_star(d, &"hidden", 0)
	var p := fmod(t * 2.0, 1.0)
	draw_circle(a.lerp(b, p), 4.5, Color(0.95, 0.92, 0.45, 0.95))
	draw_circle(a.lerp(c, p), 4.5, Color(0.45, 0.92, 1.0, 0.95))
	_draw_caption("TXT_0996")


# 20. Universe Wormhole
func _draw_universe_wormhole(t: float) -> void:
	var a := Vector2(146.0, 90.0)
	var b := Vector2(374.0, 90.0)
	var mid := Vector2(260.0, 32.0)
	var pts := PackedVector2Array()
	for i in range(25):
		var s := float(i) / 24.0
		var inv := 1.0 - s
		pts.append(inv * inv * a + 2.0 * inv * s * mid + s * s * b)
	draw_polyline(pts, Color(0.72, 0.36, 0.98, 0.85), 4.0, true)
	draw_arc(a, 22.0, 0.0, TAU * 0.8, 24, Color(0.78, 0.48, 1.0, 0.85), 2.2)
	draw_arc(b, 22.0, 0.0, TAU * 0.8, 24, Color(0.78, 0.48, 1.0, 0.85), 2.2)
	_draw_star(a, &"number", 1)
	_draw_star(b, &"mine" if t >= 0.45 else &"hidden", 0)
	var idx := clampi(int(fmod(t * 1.4, 1.0) * 24.0), 0, 24)
	draw_circle(pts[idx], 5.5, Color(0.96, 0.84, 1.0, 1.0))
	_draw_caption("TXT_0997")


# 21. Universe Shield
func _draw_universe_shield(t: float) -> void:
	var c := Vector2(260.0, 86.0)
	var hit := t >= 0.36
	_draw_star(c, &"flagged" if t >= 0.62 else (&"mine" if hit else &"hidden"), 0)
	if hit and t < 0.85:
		var sp := clampf((t - 0.36) / 0.25, 0.0, 1.0)
		draw_arc(c, 32.0 * sp, 0.0, TAU, 36, Color(0.45, 0.84, 1.0, 0.92), 3.4, true)
	_draw_cursor(c, _press_pulse(t, 0.34))
	_draw_caption("TXT_0998")


func _draw_star(center: Vector2, st: StringName, digit: int) -> void:
	var r := 18.0
	var fill := Color("e8e1d0")
	var edge := Color("8297a0")
	if st == &"number":
		fill = Color("badce2")
		edge = Color("568996")
	elif st == &"mine":
		fill = Color("70506f")
		edge = Color("d455a6")
	elif st == &"flagged":
		fill = Color("d9e1db")
		edge = Color("c49535")
	draw_circle(center, r, fill)
	draw_arc(center, r, 0.0, TAU, 32, edge, 2.2)
	if st == &"number":
		draw_string(_font(), center + Vector2(-r, 6.0), str(digit), HORIZONTAL_ALIGNMENT_CENTER, r * 2.0, 17, Color("2d6f91"))
	elif st == &"flagged":
		draw_colored_polygon(PackedVector2Array([center + Vector2(0, -8), center + Vector2(7, 6), center + Vector2(-7, 6)]), Color("ffe58a"))
	elif st == &"mine":
		draw_circle(center, 6.0, Color("d455a6"))
