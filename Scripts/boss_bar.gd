extends CanvasLayer

const TOP := 6.0
const WIDTH := 160.0
const DRAIN := 0.2
const FADE := 0.4
const NOTE_HOLD := 2.2
const GLITCH_FLICKERS := 7
const GLITCH_STEP := 0.09
const REFILL_TIME := 1.2
const AFTER_HOLD := 0.5
const SAY_TOP := 30.0

var _correcting := false
var _box := VBoxContainer.new()
var _name := Label.new()
var _bar := ProgressBar.new()
var _drain: Tween = null


func _init() -> void:
	layer = 1
	# prank
	process_mode = Node.PROCESS_MODE_ALWAYS
	_box.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_box.position = Vector2(-WIDTH / 2.0 - 1.0, TOP)
	_box.custom_minimum_size.x = WIDTH + 2.0
	_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box.add_theme_constant_override("separation", 2)
	_name.theme_type_variation = &"HudLabel"
	_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var frame := PanelContainer.new()
	frame.theme_type_variation = &"BarFrame"
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bar.custom_minimum_size = Vector2(WIDTH, 6)
	_bar.show_percentage = false
	_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(_bar)
	_box.add_child(_name)
	_box.add_child(frame)
	add_child(_box)
	_box.modulate.a = 0.0


func open(title: String, maximum: int, current: int) -> void:
	_name.text = title
	_bar.max_value = maximum
	_bar.value = current
	create_tween().tween_property(_box, "modulate:a", 1.0, FADE)


func set_health(current: int) -> void:
	if _drain != null:
		_drain.kill()
	_drain = create_tween()
	_drain.tween_property(_bar, "value", float(current), DRAIN)


# swap
func rename(title: String, maximum: int) -> void:
	_name.text = title
	_bar.max_value = maximum


func refill(current: int, time: float) -> Tween:
	if _drain != null:
		_drain.kill()
	_drain = create_tween()
	_drain.tween_property(_bar, "value", float(current), time)
	return _drain


# taunt
func say(text: String) -> Label:
	var l := Label.new()
	l.text = text
	l.theme_type_variation = &"HudLabel"
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.set_anchors_preset(Control.PRESET_TOP_WIDE)
	l.position.y = SAY_TOP
	add_child(l)
	return l


# gotcha
func correct(title: String, maximum: int, note: String) -> void:
	_correcting = true
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.6)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var panel := PanelContainer.new()
	var text := Label.new()
	text.text = note
	text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	panel.add_child(text)
	center.add_child(panel)
	add_child(dim)
	add_child(center)
	move_child(_box, -1)
	dim.modulate.a = 0.0
	center.modulate.a = 0.0
	var fade_in := create_tween().set_parallel(true)
	fade_in.tween_property(dim, "modulate:a", 1.0, 0.25)
	fade_in.tween_property(center, "modulate:a", 1.0, 0.25)
	Audio.play_sfx("error")
	await _wait(NOTE_HOLD)
	# glitch
	var old := _name.text
	for i in GLITCH_FLICKERS:
		_name.text = title if i % 2 == 1 else old
		_name.modulate = Color.RED if i % 2 == 0 else Color.WHITE
		Audio.play_sfx("menu_move")
		await _wait(GLITCH_STEP)
	_name.modulate = Color.WHITE
	rename(title, maximum)
	Audio.play_sfx("buy")
	await refill(maximum, REFILL_TIME).finished
	await _wait(AFTER_HOLD)
	var fade_out := create_tween().set_parallel(true)
	fade_out.tween_property(dim, "modulate:a", 0.0, 0.25)
	fade_out.tween_property(center, "modulate:a", 0.0, 0.25)
	await fade_out.finished
	dim.queue_free()
	center.queue_free()
	_correcting = false


func _wait(time: float) -> void:
	await get_tree().create_timer(time, true).timeout


# locked
func _input(event: InputEvent) -> void:
	if _correcting and (event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel")):
		get_viewport().set_input_as_handled()


func close() -> void:
	var t := create_tween()
	t.tween_property(_box, "modulate:a", 0.0, FADE)
	t.tween_callback(queue_free)
