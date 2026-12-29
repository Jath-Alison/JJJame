extends Node

const VOICE_COUNT := 8

# Voices are ordered from least to most recently started.
var _voices: Array[AudioStreamPlayer] = []


func _ready() -> void:
	for index in range(VOICE_COUNT):
		var voice := AudioStreamPlayer.new()
		voice.name = "SfxVoice%d" % (index + 1)
		add_child(voice)
		_voices.append(voice)


## Plays a one-shot effect, reusing the oldest voice when every voice is busy.
func play_sfx(stream: AudioStream) -> void:
	if stream == null:
		return

	var voice_index := 0
	for index in range(_voices.size()):
		if not _voices[index].playing:
			voice_index = index
			break

	var voice: AudioStreamPlayer = _voices.pop_at(voice_index)
	voice.stop()
	voice.stream = stream
	voice.play()
	_voices.append(voice)
