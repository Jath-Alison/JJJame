extends Label

@export_range(1, 4) var group_id := 1

var _triggered := false


func _ready() -> void:
	ColorBus.stage_colors_loaded.connect(_reset)
	ColorBus.group_triggered.connect(_on_group_triggered)
	_refresh()


func _reset() -> void:
	_triggered = false
	_refresh()


func _on_group_triggered(triggered_group: int) -> void:
	if triggered_group == group_id:
		_triggered = not _triggered
		_refresh()


func _refresh() -> void:
	var color := ColorBus.get_group_color(group_id)
	if color == -1:
		remove_theme_color_override("font_color")
		text = "Group %d · Unassigned" % group_id
		return

	var palette = ColorBus.COLOR_THEME
	var player_id := ColorBus.get_group_player(group_id)
	var state := "On" if _triggered else "Off"
	add_theme_color_override("font_color", palette.colors[color])
	text = "%s  Group %d → P%d · %s" % [palette.color_shapes[color], group_id, player_id, state]
