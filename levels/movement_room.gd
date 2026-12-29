extends Node2D

const PLAYER = preload("res://entities/player/Player.tscn")
const ROOM_SIZE := Vector2(576, 320)

@onready var _terrain: StaticBody2D = $Terrain
@onready var _players: Node2D = $Players


func load_players(count: int) -> void:
	for player in _players.get_children():
		_players.remove_child(player)
		player.queue_free()
	for index in range(count):
		var player = PLAYER.instantiate()
		player.name = "Player%d" % (index + 1)
		player.player_id = index + 1
		player.position = Vector2(44 + index * 36, 267)
		_players.add_child(player)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, ROOM_SIZE), Color("#181e2b"))
	for platform: CollisionPolygon2D in _terrain.get_children():
		draw_colored_polygon(platform.polygon, Color("#454f66"))
