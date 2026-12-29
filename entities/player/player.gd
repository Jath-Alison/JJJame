extends CharacterBody2D

const TERRAIN_LAYER_MASK := 1
const PLAYER_LAYER_MASK := 2
const RIDER_CONTACT_TOLERANCE := 1.0
const BUBBLE_RADIUS := 17.0
const BUBBLE_SPEED := 95.0
const REVIVE_COOLDOWN := 0.75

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
var _bubbled := false
var _revive_remaining := 0.0

@onready var _body: Polygon2D = $Body
@onready var _shape: RectangleShape2D = $CollisionShape2D.shape
@onready var _living_layer := collision_layer
@onready var _living_mask := collision_mask
@onready var _side_push_shape := _make_side_push_shape()


func _ready() -> void:
	InputManager.player_jump_pressed.connect(_on_player_jump_pressed)
	var marker: Label = $Marker
	marker.text = "P%d" % player_id
	var color := ColorBus.get_group_color(player_id)
	if color >= 0:
		var palette = ColorBus.COLOR_THEME
		marker.text = "%s%d" % [palette.color_shapes[color], player_id]
		_body.color = palette.colors[color]


func is_bubbled() -> bool:
	return _bubbled


func can_be_revived() -> bool:
	return _bubbled and _revive_remaining <= 0.0


func enter_bubble() -> void:
	if not is_inside_tree() or _bubbled:
		return
	_reset_motion()
	_revive_remaining = REVIVE_COOLDOWN
	_set_bubbled(true)


func respawn_at(spawn_position: Vector2) -> void:
	global_position = spawn_position
	force_update_transform()
	_reset_motion()
	_revive_remaining = 0.0
	_set_bubbled(false)


func move_bubble(bounds: Rect2, delta: float) -> void:
	var direction := Vector2(
		InputManager.get_move_axis(player_id),
		InputManager.get_vertical_axis(player_id)
	)
	position = (position + direction.limit_length() * BUBBLE_SPEED * delta).clamp(bounds.position, bounds.end)
	if _revive_remaining > 0.0:
		_revive_remaining = maxf(0.0, _revive_remaining - delta)
		if can_be_revived():
			queue_redraw()


func get_body_bounds() -> Rect2:
	return get_body_bounds_at(global_position)


func get_body_bounds_at(center: Vector2) -> Rect2:
	return Rect2(center - _shape.size * 0.5, _shape.size)


func can_respawn_at(point: Vector2) -> bool:
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = _shape
	query.transform = Transform2D(0.0, point)
	query.collision_mask = _living_mask
	query.exclude = [get_rid()]
	return get_world_2d().direct_space_state.intersect_shape(query, 1).is_empty()


func touches_bubble(bubble_position: Vector2) -> bool:
	var hitbox := get_body_bounds()
	var closest := bubble_position.clamp(hitbox.position, hitbox.end)
	return closest.distance_squared_to(bubble_position) <= BUBBLE_RADIUS * BUBBLE_RADIUS


func _draw() -> void:
	if _bubbled:
		var ready := can_be_revived()
		draw_circle(Vector2.ZERO, BUBBLE_RADIUS, Color(_body.color, 0.35 if ready else 0.2), true, -1.0, true)
		draw_circle(Vector2.ZERO, BUBBLE_RADIUS, Color(_body.color, 1.0 if ready else 0.55), false, 2.0, true)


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
	var wall := _terrain_wall_normal()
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

	_move_with_player_contacts(delta, move)
	_coyote_remaining = maxf(0.0, _coyote_remaining - delta)
	_jump_buffer_remaining = maxf(0.0, _jump_buffer_remaining - delta)
	_wall_lock_remaining = maxf(0.0, _wall_lock_remaining - delta)


func _move_with_player_contacts(delta: float, move: float) -> void:
	var riders: Array[PhysicsBody2D] = []
	var drive_speed := velocity.x
	var rise_speed := velocity.y
	var pushed := false
	var lifted := false
	if rise_speed < 0.0:
		lifted = _lift_riders(Vector2(0.0, rise_speed * delta), [self], rise_speed)
	elif not is_zero_approx(drive_speed):
		riders = _ignore_riders()
		if is_on_floor() and move * drive_speed > 0.0:
			pushed = _push_player_ahead(Vector2(drive_speed * delta, 0.0), [self])
	move_and_slide()
	_clear_wall_overlap()
	if pushed:
		# A successful push should retain the driver's speed through side contact.
		velocity.x = drive_speed
	if rise_speed < 0.0 and _can_continue_hop(lifted):
		velocity.y = rise_speed
	_restore_riders(riders)


func _push_player_ahead(motion: Vector2, push_chain: Array[PhysicsBody2D]) -> bool:
	if (collision_mask & PLAYER_LAYER_MASK) == 0:
		return false
	var contact := KinematicCollision2D.new()
	if not test_move(global_transform, motion, contact, safe_margin):
		return false

	var teammate = contact.get_collider()
	if not teammate is CharacterBody2D or not teammate.is_in_group("player_bodies"):
		return false
	var direction := motion.normalized()
	if push_chain.has(teammate) or contact.get_normal().dot(direction) > -0.5:
		return false

	var remaining := motion.length() - maxf(0.0, contact.get_travel().dot(direction))
	if remaining <= 0.0:
		return false
	push_chain.append(teammate)
	return teammate._receive_push(direction * remaining, push_chain, 0.0)


func _lift_riders(motion: Vector2, push_chain: Array[PhysicsBody2D], lift_speed: float) -> bool:
	var lifted := false
	# A body squeezed against the floor can report the floor as its first upward collision.
	for rider in _get_riders():
		if push_chain.has(rider):
			continue
		push_chain.append(rider)
		if rider._receive_push(motion, push_chain, lift_speed):
			lifted = true
	return lifted


func _receive_push(motion: Vector2, push_chain: Array[PhysicsBody2D], lift_speed: float) -> bool:
	var riders: Array[PhysicsBody2D] = []
	# Move blockers first so each body can only travel into clear space.
	if is_zero_approx(motion.y):
		motion = _limit_side_push(motion)
		if motion.is_zero_approx():
			return false
		riders = _ignore_riders()
		_push_player_ahead(motion, push_chain)
	else:
		_lift_riders(motion, push_chain, lift_speed)
	var start := global_position
	move_and_collide(motion, false, safe_margin)
	force_update_transform()
	_clear_wall_overlap()
	_restore_riders(riders)
	var moved := (global_position - start).dot(motion.normalized()) > 0.001
	if moved and lift_speed < 0.0:
		velocity.y = minf(velocity.y, lift_speed)
	return moved


func _make_side_push_shape() -> RectangleShape2D:
	var shape := RectangleShape2D.new()
	# Leave out the floor and ceiling contact margins when checking sideways clearance.
	shape.size = Vector2(_shape.size.x, _shape.size.y - 4.0 * safe_margin)
	return shape


func _limit_side_push(motion: Vector2) -> Vector2:
	var query := _side_terrain_query()
	query.motion = motion
	var space := get_world_2d().direct_space_state
	var fractions := space.cast_motion(query)
	var allowed := motion
	if fractions[0] < 1.0:
		allowed.x = signf(motion.x) * maxf(0.0, absf(motion.x) * fractions[0] - safe_margin)

	# A sweep can skip an existing wall contact. Check the proposed endpoint too.
	query.motion = Vector2.ZERO
	query.transform = query.transform.translated(allowed)
	if not space.intersect_shape(query, 1).is_empty():
		return Vector2.ZERO
	return allowed


func _clear_wall_overlap() -> void:
	var query := _side_terrain_query()
	var space := get_world_2d().direct_space_state
	if space.intersect_shape(query, 1).is_empty():
		return
	# Body recovery under teammate pressure can leave a small overlap with a wall.
	for direction in [Vector2.LEFT, Vector2.RIGHT]:
		query.transform = global_transform.translated(direction * 2.0 * safe_margin)
		if space.intersect_shape(query, 1).is_empty():
			global_transform = query.transform
			force_update_transform()
			return


func _side_terrain_query() -> PhysicsShapeQueryParameters2D:
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = _side_push_shape
	query.collision_mask = _living_mask & TERRAIN_LAYER_MASK
	query.transform = global_transform
	return query


func _can_continue_hop(lifted: bool) -> bool:
	var has_clearance := lifted
	var ceiling_threshold := -cos(floor_max_angle)
	for index in range(get_slide_collision_count()):
		var collision := get_slide_collision(index)
		if collision.get_normal().dot(up_direction) > ceiling_threshold:
			continue
		if _is_terrain_contact(collision):
			return false
		var teammate := collision.get_collider() as CharacterBody2D
		if teammate != null and teammate.is_in_group("player_bodies") and teammate.velocity.y < 0.0:
			# The rider may have moved earlier in this tick.
			has_clearance = true
	return has_clearance


func _get_riders() -> Array[PhysicsBody2D]:
	var riders: Array[PhysicsBody2D] = []
	if (collision_mask & PLAYER_LAYER_MASK) == 0:
		return riders
	var bounds := get_body_bounds()
	for teammate in get_tree().get_nodes_in_group("player_bodies"):
		if teammate == self or teammate.is_bubbled() or teammate.get_world_2d() != get_world_2d():
			continue
		var teammate_bounds: Rect2 = teammate.get_body_bounds()
		var feet_on_top := absf(teammate_bounds.end.y - bounds.position.y) <= RIDER_CONTACT_TOLERANCE
		var overlaps_x := teammate_bounds.position.x < bounds.end.x and teammate_bounds.end.x > bounds.position.x
		if feet_on_top and overlaps_x:
			riders.append(teammate)
	return riders


func _ignore_riders() -> Array[PhysicsBody2D]:
	var riders := _get_riders()
	# Keep contact recovery from squeezing the lower player into the floor.
	for rider in riders:
		add_collision_exception_with(rider)
	return riders


func _restore_riders(riders: Array[PhysicsBody2D]) -> void:
	for rider in riders:
		remove_collision_exception_with(rider)


func _terrain_wall_normal() -> Vector2:
	if not is_on_wall_only():
		return Vector2.ZERO

	var floor_normal_threshold := cos(floor_max_angle)
	for index in range(get_slide_collision_count()):
		var collision := get_slide_collision(index)
		var normal := collision.get_normal()
		if absf(normal.dot(up_direction)) >= floor_normal_threshold:
			continue
		if _is_terrain_contact(collision):
			return normal
	return Vector2.ZERO


func _is_terrain_contact(collision: KinematicCollision2D) -> bool:
	var collider_layer := PhysicsServer2D.body_get_collision_layer(collision.get_collider_rid())
	return (collider_layer & TERRAIN_LAYER_MASK) != 0


func _on_player_jump_pressed(requesting_player: int) -> void:
	if requesting_player == player_id and not _bubbled:
		_jump_requested = true


func _set_bubbled(bubbled: bool) -> void:
	_bubbled = bubbled
	collision_layer = 0 if bubbled else _living_layer
	collision_mask = 0 if bubbled else _living_mask
	set_physics_process(not bubbled)
	_body.visible = not bubbled
	queue_redraw()


func _reset_motion() -> void:
	velocity = Vector2.ZERO
	_jump_requested = false
	_can_cut_jump = false
	_coyote_remaining = 0.0
	_jump_buffer_remaining = 0.0
	_wall_lock_remaining = 0.0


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
