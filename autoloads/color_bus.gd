extends Node

signal stage_colors_loaded
signal group_triggered(group_id: int)

const MAX_PLAYERS := 4
const GROUP_COUNT := 4
const COLOR_THEME = preload("res://themes/default_theme.tres")

var _player_colors := PackedInt32Array()


## The first entry is Player 1's palette index. An invalid roster leaves the stage intact.
func load_stage(player_colors: PackedInt32Array) -> bool:
	if player_colors.is_empty() or player_colors.size() > MAX_PLAYERS:
		return false
	for color in player_colors:
		if color < 0 or color >= COLOR_THEME.color_names.size():
			return false
	_player_colors = player_colors.duplicate()
	stage_colors_loaded.emit()
	return true


## Assigns the four groups in order, wrapping back to Player 1 as needed.
func get_group_player(group_id: int) -> int:
	if group_id < 1 or group_id > GROUP_COUNT or _player_colors.is_empty():
		return 0
	return (group_id - 1) % _player_colors.size() + 1


func get_group_color(group_id: int) -> int:
	var player_id := get_group_player(group_id)
	if player_id == 0:
		return -1
	return _player_colors[player_id - 1]


func trigger_player(player_id: int) -> void:
	if player_id < 1 or player_id > _player_colors.size():
		return
	for group_id in range(1, GROUP_COUNT + 1):
		if get_group_player(group_id) == player_id:
			group_triggered.emit(group_id)
