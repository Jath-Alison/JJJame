extends Camera2D

const PLAYER_CONTROLLER = preload("res://entities/player/player.gd")

@export var players: Node2D
@export var room_bounds := Rect2()
@export var padding := Vector2(84.0, 60.0)
@export_range(0.1, 4.0, 0.05) var min_zoom := 1.0
@export_range(0.1, 4.0, 0.05) var max_zoom := 1.45
@export_range(0.1, 30.0, 0.1) var tracking_speed := 8.0
@export_range(0.0, 10.0, 0.05) var offscreen_tether_time := 1.5

var _offscreen_times: Dictionary = {}


func _physics_process(delta: float) -> void:
	_frame_players(1.0 - exp(-tracking_speed * delta))
	_update_offscreen_tether(delta)


func snap_to_players() -> void:
	_offscreen_times.clear()
	_frame_players(1.0)
	force_update_scroll()


func get_visible_bounds() -> Rect2:
	var half_view := get_viewport_rect().size / (2.0 * zoom)
	return Rect2(global_position - half_view, half_view * 2.0)


func _frame_players(weight: float) -> void:
	if players == null:
		return
	var bounds := Rect2()
	for child in players.get_children():
		var player := child as PLAYER_CONTROLLER
		if player == null or player.is_bubbled():
			continue
		var body := player.get_body_bounds()
		bounds = bounds.merge(body) if bounds.has_area() else body
	if not bounds.has_area():
		return

	var viewport_size := get_viewport_rect().size
	var padded_size := bounds.size + padding * 2.0
	var desired_zoom := clampf(_fit_zoom(viewport_size, padded_size), min_zoom, max_zoom)
	var fit_zoom := maxf(min_zoom, _fit_zoom(viewport_size, bounds.size))
	var next_zoom := minf(lerpf(zoom.x, desired_zoom, weight), fit_zoom)
	var half_view := viewport_size / (2.0 * next_zoom)

	var center := global_position.lerp(bounds.get_center(), weight)
	var player_slack := (half_view - bounds.size * 0.5).max(Vector2.ZERO)
	center = center.clamp(bounds.get_center() - player_slack, bounds.get_center() + player_slack)
	if room_bounds.has_area():
		var room_center := room_bounds.get_center()
		var room_slack := (room_bounds.size * 0.5 - half_view).max(Vector2.ZERO)
		center = center.clamp(room_center - room_slack, room_center + room_slack)

	zoom = Vector2.ONE * next_zoom
	global_position = center


func _fit_zoom(viewport_size: Vector2, subject_size: Vector2) -> float:
	return minf(viewport_size.x / subject_size.x, viewport_size.y / subject_size.y)


func _update_offscreen_tether(delta: float) -> void:
	if players == null:
		_offscreen_times.clear()
		return
	var living: Array[PLAYER_CONTROLLER] = []
	for child in players.get_children():
		var player := child as PLAYER_CONTROLLER
		if player != null and not player.is_bubbled():
			living.append(player)
	if living.size() <= 1:
		_offscreen_times.clear()
		return

	var visible_bounds := get_visible_bounds()
	var next_times: Dictionary = {}
	var centroid := Vector2.ZERO
	for player in living:
		centroid += player.get_body_bounds().get_center()
	centroid /= float(living.size())

	var tether_target: PLAYER_CONTROLLER = null
	var tether_distance := -1.0
	var tether_elapsed := -1.0
	for player in living:
		var body := player.get_body_bounds()
		if visible_bounds.intersects(body, true):
			continue
		var id := player.get_instance_id()
		var elapsed := float(_offscreen_times.get(id, 0.0)) + delta
		next_times[id] = elapsed
		if elapsed <= offscreen_tether_time:
			continue
		var distance := body.get_center().distance_squared_to(centroid)
		if (
			tether_target == null
			or distance > tether_distance
			or (is_equal_approx(distance, tether_distance) and elapsed > tether_elapsed)
			or (
				is_equal_approx(distance, tether_distance)
				and is_equal_approx(elapsed, tether_elapsed)
				and player.player_id < tether_target.player_id
			)
		):
			tether_target = player
			tether_distance = distance
			tether_elapsed = elapsed

	_offscreen_times = next_times
	if tether_target != null:
		_offscreen_times.clear()
		tether_target.enter_bubble()
