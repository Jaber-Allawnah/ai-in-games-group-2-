extends Node

var microphone: AudioStreamPlayer
var record_effect: AudioEffectRecord
var is_recording = false
var is_transcribing = false
var transcription_thread: Thread


func _ready():
	var bus_index = AudioServer.bus_count
	AudioServer.add_bus()
	AudioServer.set_bus_name(bus_index, "Microphone")
	AudioServer.set_bus_mute(bus_index, true)

	record_effect = AudioEffectRecord.new()
	AudioServer.add_bus_effect(bus_index, record_effect)

	microphone = AudioStreamPlayer.new()
	microphone.stream = AudioStreamMicrophone.new()
	microphone.bus = "Microphone"
	add_child(microphone)


## Returns false if it could not start (the last recording is still being turned into text).
func start_recording() -> bool:
	if is_recording or is_transcribing:
		return false

	microphone.play()
	record_effect.set_recording_active(true)
	is_recording = true
	print("Recording started...")
	return true


## Stops the microphone and throws the recording away (no speech-to-text).
func cancel_recording() -> void:
	if not is_recording:
		return

	record_effect.set_recording_active(false)
	microphone.stop()
	is_recording = false


func stop_recording():
	if not is_recording:
		return ""

	record_effect.set_recording_active(false)
	microphone.stop()
	is_recording = false

	var recording = record_effect.get_recording()

	if recording == null:
		return ""

	var error = recording.save_to_wav("user://recording.wav")

	if error != OK:
		return ""

	print("Recording saved!")

	return await transcribe_audio()


func transcribe_audio() -> String:
	if is_transcribing:
		return ""

	is_transcribing = true

	var audio_path = ProjectSettings.globalize_path(
		"user://recording.wav"
	)

	var script_path = ProjectSettings.globalize_path(
		"res://scripts/transcribe.py"
	)

	transcription_thread = Thread.new()

	var error = transcription_thread.start(
		_run_whisper.bind(script_path, audio_path)
	)

	if error != OK:
		is_transcribing = false
		return ""

	while transcription_thread.is_alive():
		await get_tree().process_frame

	var text = str(transcription_thread.wait_to_finish())

	is_transcribing = false

	print("Recognized text: ", text)

	return text


func _run_whisper(script_path: String, audio_path: String) -> String:
	var output = []

	var exit_code = OS.execute(
		"py",
		["-3.11", script_path, audio_path],
		output
	)

	if exit_code != 0 or output.is_empty():
		return ""

	return str(output[0]).strip_edges()


func _exit_tree():
	if transcription_thread != null:
		if transcription_thread.is_started():
			transcription_thread.wait_to_finish()
