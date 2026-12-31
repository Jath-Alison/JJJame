extends Node2D

const PLAYER = preload("res://entities/player/Player.tscn")
const PLAYER_CONTROLLER = preload("res://entities/player/player.gd")
const ROOM_SIZE := Vector2(576, 320)
const WIPE_DELAY := 0.65
const SPAWN_SPACING := 30.0

var _bubble_bounds := Rect2(Vector2.ZERO, ROOM_SIZE).grow(-PLAYER_CONTROLLER.BUBBLE_RADIUS)
var _wipe_elapsed := 0.0

@onready var _terrain: StaticBody2D = $Terrain
@onready var _players: Node2D = $Players
@onready var _checkpoint: Marker2D = $Checkpoint
@onready var _wipe_notice: Label = $Overlay/WipeNotice
@onready var _spikes: Polygon2D = $Spikes
@onready var _camera = $MultiTargetCamera2D


func load_players(count: int) -> void:
	_wipe_elapsed = 0.0
	_wipe_notice.hide()
	for player in _players.get_children():
		_players.remove_child(player)
		player.queue_free()
	for index in range(count):
		var player := PLAYER.instantiate() as PLAYER_CONTROLLER
		player.name = "Player%d" % (index + 1)
		player.player_id = index + 1
		_players.add_child(player)
		player.respawn_at(_checkpoint_position(player.player_id))
	_camera.snap_to_players()


func _physics_process(delta: float) -> void:
	var hazard_bounds := Rect2(_spikes.to_global(_spikes.polygon[0]), Vector2.ZERO)
	for point in _spikes.polygon:
		hazard_bounds = hazard_bounds.expand(_spikes.to_global(point))
	var living: Array[PLAYER_CONTROLLER] = []
	var bubbles: Array[PLAYER_CONTROLLER] = []
	for player: PLAYER_CONTROLLER in _players.get_children():
		if not player.is_bubbled() and hazard_bounds.intersects(player.get_body_bounds(), true):
			player.enter_bubble()
		if player.is_bubbled():
			player.move_bubble(_visible_bubble_bounds(), delta)
			bubbles.append(player)
		else:
			living.append(player)
	if living.is_empty() and not bubbles.is_empty():
		_wipe_notice.show()
		_wipe_elapsed += delta
		if _wipe_elapsed >= WIPE_DELAY:
			_reset_checkpoint()
		return
	if _wipe_elapsed > 0.0:
		_wipe_elapsed = 0.0
		_wipe_notice.hide()

	for bubble in bubbles:
		if not bubble.can_be_revived():
			continue
		for teammate in living:
			if teammate.touches_bubble(bubble.global_position) and _try_revive(bubble, teammate, hazard_bounds):
				break


func _try_revive(bubble: PLAYER_CONTROLLER, teammate: PLAYER_CONTROLLER, hazard_bounds: Rect2) -> bool:
	var spacing := (bubble.get_body_bounds().size + teammate.get_body_bounds().size) * 0.5 + Vector2.ONE
	var side := -1.0 if bubble.global_position.x < teammate.global_position.x else 1.0
	var offsets := [Vector2(side * spacing.x, 0.0), Vector2(-side * spacing.x, 0.0), Vector2(0.0, -spacing.y)]
	for offset: Vector2 in offsets:
		var point := teammate.global_position + offset
		if not hazard_bounds.intersects(bubble.get_body_bounds_at(point), true) and bubble.can_respawn_at(point):
			bubble.respawn_at(point)
			return true
	return false


func _visible_bubble_bounds() -> Rect2:
	var visible_bounds: Rect2 = _camera.get_visible_bounds().grow(-PLAYER_CONTROLLER.BUBBLE_RADIUS)
	var clipped := _bubble_bounds.intersection(visible_bounds)
	return clipped if clipped.has_area() else _bubble_bounds


func _checkpoint_position(player_id: int) -> Vector2:
	return _checkpoint.global_position + Vector2((player_id - 1) * SPAWN_SPACING, 0.0)


func _reset_checkpoint() -> void:
	for player: PLAYER_CONTROLLER in _players.get_children():
		player.respawn_at(_checkpoint_position(player.player_id))
	_camera.snap_to_players()
	_wipe_elapsed = 0.0
	_wipe_notice.hide()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, ROOM_SIZE), Color("#181e2b"))
	for platform: CollisionPolygon2D in _terrain.get_children():
		draw_colored_polygon(platform.polygon, Color("#454f66"))
