extends CenterContainer

@onready var player_count: OptionButton = $Layout/Content/Setup/PlayerCount
@onready var load_stage: Button = $Layout/Content/Setup/LoadStage
@onready var roster: VBoxContainer = $Layout/Content/Roster
@onready var triggers: HBoxContainer = $Layout/Content/Triggers
@onready var status: Label = $Layout/Content/Status
@onready var inputs: VBoxContainer = $Layout/Content/Inputs
@onready var movement_room = $Layout/Room/Viewport/MovementRoom

var _color_pickers: Array[OptionButton] = []
var _input_labels: Array[Label] = []


func _ready() -> void:
	var palette = ColorBus.COLOR_THEME
	for index in range(ColorBus.MAX_PLAYERS):
		var player_id := index + 1
		player_count.add_item(str(player_id))

		var row := HBoxContainer.new()
		var label := Label.new()
		label.text = "Player %d color" % player_id
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(label)
		var picker := OptionButton.new()
		for color in range(palette.color_names.size()):
			picker.add_item("%s %s" % [palette.color_shapes[color], palette.color_names[color]])
		picker.select(index)
		row.add_child(picker)
		_color_pickers.append(picker)
		roster.add_child(row)

		var button := Button.new()
		button.text = "Trigger P%d" % player_id
		button.pressed.connect(_trigger_player.bind(player_id))
		triggers.add_child(button)

		var input_label := Label.new()
		inputs.add_child(input_label)
		_input_labels.append(input_label)

	InputManager.player_triggered.connect(_trigger_player)
	player_count.select(0)
	player_count.item_selected.connect(_show_roster)
	load_stage.pressed.connect(_load_stage)
	_show_roster(player_count.selected)
	_load_stage()


func _process(_delta: float) -> void:
	for index in range(_input_labels.size()):
		var label := _input_labels[index]
		if not label.visible:
			continue
		var player_id := index + 1
		var device := InputManager.get_player_device(player_id)
		var device_name: String
		match device:
			InputManager.KEYBOARD_1:
				device_name = "Keyboard 1"
			InputManager.KEYBOARD_2:
				device_name = "Keyboard 2"
			InputManager.NO_DEVICE:
				device_name = "Waiting for a controller"
			_:
				device_name = "Gamepad %d" % device

		label.text = "P%d · %s · Move %+.2f · Jump %s · Sprint %s" % [
			player_id, device_name, InputManager.get_move_axis(player_id),
			"on" if InputManager.is_jump_pressed(player_id) else "off",
			"on" if InputManager.is_sprint_pressed(player_id) else "off",
		]


func _show_roster(last_player_index: int) -> void:
	for index in range(ColorBus.MAX_PLAYERS):
		roster.get_child(index).visible = index <= last_player_index


func _load_stage() -> void:
	var colors := PackedInt32Array()
	var count := player_count.selected + 1
	for index in range(count):
		colors.append(_color_pickers[index].selected)

	if not ColorBus.load_stage(colors):
		status.text = "Unable to load stage colors."
		return

	InputManager.configure_players(count)
	movement_room.load_players(count)
	load_stage.release_focus()
	for index in range(ColorBus.MAX_PLAYERS):
		var button := triggers.get_child(index) as Button
		button.disabled = index >= count
		_input_labels[index].visible = index < count
	status.text = "Stage loaded. Use a trigger key, button, or preview control."


func _trigger_player(player_id: int) -> void:
	ColorBus.trigger_player(player_id)
	var groups := PackedStringArray()
	for group_id in range(1, ColorBus.GROUP_COUNT + 1):
		if ColorBus.get_group_player(group_id) == player_id:
			groups.append(str(group_id))
	var label := "group" if groups.size() == 1 else "groups"
	status.text = "Player %d triggered %s %s." % [player_id, label, ", ".join(groups)]
