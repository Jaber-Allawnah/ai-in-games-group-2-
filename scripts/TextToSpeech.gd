extends Node

var voice_id: String = ""


func _ready():
	var voices = DisplayServer.tts_get_voices_for_language("en")

	if voices.is_empty():
		print("No English TTS voices found!")
		return

	voice_id = voices[0]
	print("Text-to-Speech is ready!")


func speak(text: String):
	if text.strip_edges().is_empty():
		return

	if voice_id.is_empty():
		print("TTS voice is not available!")
		return

	DisplayServer.tts_stop()
	# The Sound slider in Settings also controls Astro's voice (0 to 100).
	DisplayServer.tts_speak(text, voice_id, roundi(GameState.sfx_volume * 100), 1.0, 1.0)


func stop():
	DisplayServer.tts_stop()
