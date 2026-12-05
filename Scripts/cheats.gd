extends Node

# debug only
const ONE_SHOT_DAMAGE := 999
const COIN_GIFT := 500
const WARPS := {
	KEY_F4: ["res://Scenes/dungeon_room_arena_1.tscn", "FromRoom1"],
	KEY_F5: ["res://Scenes/dungeon_room_arena_2.tscn", "FromRoom2"],
	KEY_F6: ["res://Scenes/dungeon_room_boss.tscn", "FromRoom3"],
}

# flip to true to bind the cheat keys again
const ENABLED := false

var god := false
var one_shot := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if not ENABLED or not OS.is_debug_build():
		set_process_unhandled_input(false)


func _unhandled_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	match key.keycode:
		KEY_F1:
			god = not god
			_toast("God mode " + ("ON" if god else "OFF"))
		KEY_F2:
			one_shot = not one_shot
			_toast("One-shot " + ("ON" if one_shot else "OFF"))
		KEY_F3:
			PlayerStats.add_coins(COIN_GIFT)
			_toast("+%d coins" % COIN_GIFT)
		KEY_F7:
			PlayerStats.guards.clear()
			_toast("Mini-bosses reset")
		_:
			if not WARPS.has(key.keycode) or get_tree().paused:
				return
			RoomExit.pending_entry = WARPS[key.keycode][1]
			Transition.change_scene(WARPS[key.keycode][0])
	get_viewport().set_input_as_handled()


func _toast(text: String) -> void:
	RoomBanner.show_name(text)
	print("[cheat] ", text)
