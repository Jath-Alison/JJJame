extends Node

signal player_triggered(player_id: int)
signal player_jump_pressed(player_id: int)

const KEYBOARD_1 := -1
const KEYBOARD_2 := -2
const NO_DEVICE := -3
const DEAD_ZONE := 0.25

const KEYBOARD_LAYOUTS := {
	KEYBOARD_1: {
		"left": KEY_A, "right": KEY_D, "jump": KEY_W, "down": KEY_S, "sprint": KEY_F, "trigger": KEY_G,
	},
	KEYBOARD_2: {
		"left": KEY_LEFT, "right": KEY_RIGHT, "jump": KEY_UP, "down": KEY_DOWN,
		"sprint": KEY_COMMA, "trigger": KEY_PERIOD,
	},
}

var _player_devices: Array[int] = []
var _gamepads: Array[int] = []


func _ready() -> void:
	_gamepads.assign(Input.get_connected_joypads())
	_gamepads.sort()
	Input.joy_connection_changed.connect(_on_joy_connection_changed)


## Starts a new roster in gamepad ID order, then fills seats with the two keyboards.
func configure_players(player_count: int) -> void:
	_player_devices.clear()
	_player_devices.resize(clampi(player_count, 0, ColorBus.MAX_PLAYERS))
	_player_devices.fill(NO_DEVICE)
	_fill_open_seats()


func get_player_device(player_id: int) -> int:
	if player_id < 1 or player_id > _player_devices.size():
		return NO_DEVICE
	return _player_devices[player_id - 1]


func get_move_axis(player_id: int) -> float:
	return _read_axis(player_id, "left", "right", JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_RIGHT, JOY_AXIS_LEFT_X)


func get_vertical_axis(player_id: int) -> float:
	return _read_axis(player_id, "jump", "down", JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_DOWN, JOY_AXIS_LEFT_Y)


func _read_axis(
	player_id: int, negative_key: String, positive_key: String,
	negative_button: JoyButton, positive_button: JoyButton, stick_axis: JoyAxis
) -> float:
	var device := get_player_device(player_id)
	if device == NO_DEVICE:
		return 0.0
	if device < 0:
		var keys: Dictionary = KEYBOARD_LAYOUTS[device]
		return float(Input.is_physical_key_pressed(keys[positive_key])) - float(
			Input.is_physical_key_pressed(keys[negative_key])
		)

	var dpad := float(Input.is_joy_button_pressed(device, positive_button)) - float(
		Input.is_joy_button_pressed(device, negative_button)
	)
	if dpad != 0.0:
		return dpad
	var axis := Input.get_joy_axis(device, stick_axis)
	if absf(axis) <= DEAD_ZONE:
		return 0.0
	return signf(axis) * inverse_lerp(DEAD_ZONE, 1.0, absf(axis))


func is_jump_pressed(player_id: int) -> bool:
	return _is_pressed(player_id, "jump", JOY_BUTTON_A)


func is_sprint_pressed(player_id: int) -> bool:
	return _is_pressed(player_id, "sprint", JOY_BUTTON_X)


func _is_pressed(player_id: int, keyboard_action: String, joy_button: JoyButton) -> bool:
	var device := get_player_device(player_id)
	if device == NO_DEVICE:
		return false
	if device < 0:
		return Input.is_physical_key_pressed(KEYBOARD_LAYOUTS[device][keyboard_action])
	return Input.is_joy_button_pressed(device, joy_button)


func _input(event: InputEvent) -> void:
	if not event.is_pressed() or event.is_echo():
		return

	var device := NO_DEVICE
	var is_jump := false
	if event is InputEventKey:
		for keyboard in KEYBOARD_LAYOUTS:
			var keys: Dictionary = KEYBOARD_LAYOUTS[keyboard]
			if event.physical_keycode == keys.jump or event.physical_keycode == keys.trigger:
				device = keyboard
				is_jump = event.physical_keycode == keys.jump
				break
	elif event is InputEventJoypadButton and event.button_index in [JOY_BUTTON_A, JOY_BUTTON_B]:
		device = event.device
		is_jump = event.button_index == JOY_BUTTON_A

	if device == NO_DEVICE:
		return
	var player_index := _player_devices.find(device)
	if player_index != -1:
		if is_jump:
			player_jump_pressed.emit(player_index + 1)
		else:
			get_viewport().set_input_as_handled()
			player_triggered.emit(player_index + 1)


func _on_joy_connection_changed(device: int, connected: bool) -> void:
	if connected:
		_gamepads.append(device)
		_gamepads.sort()
	else:
		_gamepads.erase(device)
		var player_index := _player_devices.find(device)
		if player_index != -1:
			_player_devices[player_index] = NO_DEVICE
	_fill_open_seats()


func _fill_open_seats() -> void:
	var available := _gamepads.duplicate()
	available.append_array([KEYBOARD_1, KEYBOARD_2])
	for device in available:
		var open_seat := _player_devices.find(NO_DEVICE)
		if open_seat == -1:
			break
		if not _player_devices.has(device):
			_player_devices[open_seat] = device
