extends CharacterBody2D

@export var display_name := "Boss Slime"
@export var max_health := 18
@export var contact_damage := 1    
@export var contact_knockback_force := 180.0
@export var attack_damage := 3    
@export var attack_interval := 5.0 
@export var loot_rewarded := 5
# waits
@export var asleep := false
# miniboss
@export var guard_id := ""
# proximity
@export var wake_range := 0.0
# hitbox
@export var damage_size := Vector2.ZERO
# chase
@export var chase_speed := 0.0
# prank
@export var fake_name := ""
@export var fake_health := 0
@export_multiline var fake_line := ""

signal defeated

const WIN_SCREEN := preload("res://Scenes/win_screen.tscn")
const BossBar := preload("res://Scripts/boss_bar.gd")
const WIN_DELAY := 0.6
const CHASE_STOP := 14.0
const LINE_TIME := 2.2
const WRONG_BAR := "Wait...
looks like this is
the wrong boss bar."

@onready var animated_sprite_2d: AnimatedSprite2D = $AnimatedSprite2D
@onready var damage_area: Area2D = $DamageArea

var health: int
var dying = false
var is_attacking = false
var _attack_timer := 0.0
var _bar: BossBar = null
var _faked := true
var _faking := false

func _ready() -> void:
	# beaten
	if not guard_id.is_empty() and PlayerStats.is_guard_beaten(guard_id):
		queue_free()
		return
	dying = false
	health = max_health
	# once
	_faked = fake_name.is_empty() or PlayerStats.is_guard_beaten(guard_id + ":reveal")
	if not _faked:
		health = fake_health
	if damage_size != Vector2.ZERO:
		var box := RectangleShape2D.new()
		box.size = damage_size
		$DamageArea/CollisionShape2D.shape = box
	
	if animated_sprite_2d:
		animated_sprite_2d.position.y = 0

func wake() -> void:
	asleep = false
	_attack_timer = 0.0
	_bar = BossBar.new()
	get_tree().current_scene.add_child(_bar)
	if _faked:
		_bar.open(display_name, max_health, health)
	else:
		_bar.open(fake_name, fake_health, health)


func _physics_process(delta: float) -> void:
	if asleep and not dying and wake_range > 0.0:
		var near := get_player()
		if near and global_position.distance_to(near.global_position) < wake_range:
			wake()
	if dying or asleep or _faking:
		return

	# contact
	damage_overlapping_player()

	if is_attacking:
		velocity = Vector2.ZERO
		move_and_slide()
		return

	_attack_timer += delta
	if _attack_timer >= attack_interval:
		_attack_timer = 0.0
		execute_pound_attack()
		return

	velocity = Vector2.ZERO
	animated_sprite_2d.play("idle")
	
	var player = get_player()
	if player:
		var to: Vector2 = player.global_position - global_position
		if chase_speed > 0.0 and to.length() > CHASE_STOP:
			velocity = to.normalized() * chase_speed
		var dir_x = to.x
		if dir_x != 0:
			animated_sprite_2d.scale.x = sign(dir_x) * abs(animated_sprite_2d.scale.x)

	move_and_slide()

func execute_pound_attack() -> void:
	is_attacking = true
	velocity = Vector2.ZERO
	
	animated_sprite_2d.position.y = -16
	animated_sprite_2d.play("jump_up")
	await animated_sprite_2d.animation_finished
	
	await get_tree().create_timer(0.3).timeout
	
	animated_sprite_2d.play("pound")
	
	trigger_screenshake()
	check_and_damage_player_in_range()
	
	await animated_sprite_2d.animation_finished
	animated_sprite_2d.position.y = 0
	animated_sprite_2d.play("idle")
	is_attacking = false

func check_and_damage_player_in_range() -> void:
	if _faking:
		return
	for other_area in damage_area.get_overlapping_areas():
		var player := other_area.get_parent() as Player
		if player != null and other_area.name == "Hurtbox":
			player.take_damage(attack_damage, global_position, display_name)
			return

func trigger_screenshake() -> void:
	Juice.shake(0.9)

func get_player() -> Player:
	return get_tree().get_first_node_in_group("player")

func damage_overlapping_player() -> void:
	for other_area in damage_area.get_overlapping_areas():
		var player := other_area.get_parent() as Player
		if player != null and other_area.name == "Hurtbox":
			apply_contact_to_player(player)
			return

func apply_contact_to_player(player: Player) -> void:
	if _faking or asleep:
		return
	if not player.take_damage(contact_damage, Vector2.INF, display_name):
		return

	var push_dir = (player.global_position - global_position).normalized()
	if push_dir == Vector2.ZERO:
		push_dir = Vector2.RIGHT

	player.knockback(push_dir * contact_knockback_force)

func take_damage(amount: int) -> void:
	if dying or _faking:
		return

	health -= amount
	Juice.hit(animated_sprite_2d, amount, Juice.ENEMY_HIT, 0.35)
	PlayerStats.made_progress = true
	# gotcha
	if not _faked and health <= 1:
		health = 1
		if _bar:
			_bar.set_health(health)
		_fake_out()
		return
	if _bar:
		_bar.set_health(maxi(health, 0))
	if health <= 0:
		dying = true
		if _bar:
			_bar.close()
		velocity = Vector2.ZERO
		damage_area.set_deferred("monitoring", false)
		PlayerStats.add_coins(loot_rewarded)
		if not guard_id.is_empty():
			PlayerStats.beat_guard(guard_id)
		animated_sprite_2d.play("death")

		await animated_sprite_2d.animation_finished
		hide()
		# miniboss
		if not guard_id.is_empty():
			Audio.play_sfx("enemy_die")
			defeated.emit()
			queue_free()
			return
		await get_tree().create_timer(WIN_DELAY, false).timeout
		var player := get_player()
		if player == null or player.dying:
			queue_free()
			return
		var win := WIN_SCREEN.instantiate()
		get_tree().current_scene.add_child(win)
		win.open()
		queue_free()
		return

func _on_damage_area_entered(other_area: Area2D) -> void:
	var player := other_area.get_parent() as Player
	if player != null and other_area.name == "Hurtbox":
		apply_contact_to_player(player)


# prank
func _fake_out() -> void:
	_faking = true
	_faked = true
	PlayerStats.beat_guard(guard_id + ":reveal")
	velocity = Vector2.ZERO
	Audio.play_sfx("hit")
	var line: Label = _bar.say(fake_line)
	await get_tree().create_timer(LINE_TIME, false).timeout
	line.queue_free()
	# menu
	while get_tree().paused:
		await get_tree().process_frame
	_attack_timer = 0.0
	get_tree().paused = true
	await _bar.correct(display_name, max_health, WRONG_BAR)
	health = max_health
	get_tree().paused = false
	_faking = false
