extends CharacterBody2D

@export_range(1, 4) var player_id := 1
@export var run_speed := 190.0
@export var sprint_speed := 285.0
@export var ground_acceleration := 1800.0
@export var ground_deceleration := 2200.0
@export var air_acceleration := 1100.0
@export var gravity := 1550.0
@export var fall_speed := 740.0
@export var jump_speed := 475.0
@export var jump_cut_speed := 180.0
@export var wall_slide_speed := 105.0
@export var wall_jump_speed := Vector2(280.0, 440.0)
@export var wall_jump_lock_time := 0.15
@export var coyote_time := 0.1
@export var jump_buffer_time := 0.1

var _jump_requested := false
var _can_cut_jump := false
var _coyote_remaining := 0.0
var _jump_buffer_remaining := 0.0
var _wall_lock_remaining := 0.0


func _ready() -> void:
	InputManager.player_jump_pressed.connect(_on_player_jump_pressed)
	var marker: Label = $Marker
	marker.text = "P%d" % player_id
	var color := ColorBus.get_group_color(player_id)
	if color >= 0:
		var palette = ColorBus.COLOR_THEME
		marker.text = "%s%d" % [palette.color_shapes[color], player_id]
		$Body.color = palette.colors[color]


func _physics_process(delta: float) -> void:
	var grounded := is_on_floor()
	var move := InputManager.get_move_axis(player_id)
	var jump_held := InputManager.is_jump_pressed(player_id)
	var jump_pressed := _jump_requested
	_jump_requested = false
	if jump_pressed:
		_jump_buffer_remaining = jump_buffer_time
	if grounded:
		_coyote_remaining = coyote_time
		_wall_lock_remaining = 0.0

	_update_horizontal(move, grounded, delta)
	var wall := get_wall_normal() if is_on_wall_only() else Vector2.ZERO
	if not grounded:
		var max_fall := wall_slide_speed if move * wall.x < 0.0 else fall_speed
		velocity.y = minf(velocity.y + gravity * delta, max_fall)

	if jump_pressed or _jump_buffer_remaining > 0.0:
		if wall != Vector2.ZERO and _wall_lock_remaining <= 0.0:
			velocity.x = signf(wall.x) * wall_jump_speed.x
			_wall_lock_remaining = wall_jump_lock_time
			_start_jump(wall_jump_speed.y)
		elif grounded or _coyote_remaining > 0.0:
			_start_jump(jump_speed)

	if _can_cut_jump:
		if not jump_held:
			velocity.y = maxf(velocity.y, -jump_cut_speed)
			_can_cut_jump = false
		elif velocity.y >= 0.0:
			_can_cut_jump = false

	move_and_slide()
	_coyote_remaining = maxf(0.0, _coyote_remaining - delta)
	_jump_buffer_remaining = maxf(0.0, _jump_buffer_remaining - delta)
	_wall_lock_remaining = maxf(0.0, _wall_lock_remaining - delta)


func _on_player_jump_pressed(requesting_player: int) -> void:
	if requesting_player == player_id:
		_jump_requested = true


func _update_horizontal(move: float, grounded: bool, delta: float) -> void:
	if _wall_lock_remaining > 0.0:
		return
	var speed := sprint_speed if InputManager.is_sprint_pressed(player_id) else run_speed
	var acceleration := air_acceleration
	if grounded:
		acceleration = ground_deceleration if is_zero_approx(move) else ground_acceleration
	velocity.x = move_toward(velocity.x, move * speed, acceleration * delta)


func _start_jump(speed: float) -> void:
	velocity.y = -speed
	_can_cut_jump = true
	_coyote_remaining = 0.0
	_jump_buffer_remaining = 0.0
