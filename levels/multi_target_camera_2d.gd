extends Camera2D

const PLAYER_CONTROLLER = preload("res://entities/player/player.gd")

@export var players: Node2D
@export var room_bounds := Rect2()
@export var padding := Vector2(84.0, 60.0)
@export_range(0.1, 4.0, 0.05) var min_zoom := 1.0
@export_range(0.1, 4.0, 0.05) var max_zoom := 1.45
@export_range(0.1, 30.0, 0.1) var tracking_speed := 8.0


func _physics_process(delta: float) -> void:
	_frame_players(1.0 - exp(-tracking_speed * delta))


func snap_to_players() -> void:
	_frame_players(1.0)
	force_update_scroll()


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
