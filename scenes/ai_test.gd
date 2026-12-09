extends Control

@onready var npc_label = $VBoxContainer/Label
@onready var player_input = $VBoxContainer/LineEdit
@onready var send_button = $VBoxContainer/Button
@onready var mic_button = $VBoxContainer/MicButton


func _ready():
	send_button.disabled = true
	mic_button.disabled = true
	mic_button.text = "🎙️ Speak"

	npc_label.text = "Loading AI..."
	player_input.placeholder_text = "Ask Astro a question..."

	send_button.pressed.connect(_on_send_pressed)
	mic_button.pressed.connect(_on_mic_pressed)

	var success = await AIService.initialize()

	if not success:
		npc_label.text = "Failed to load AI"
		return

	npc_label.text = "Hello astronaut! I'm Astro, your AI assistant."

	send_button.disabled = false
	mic_button.disabled = false

	TextToSpeech.speak(npc_label.text)


func _on_send_pressed():
	var question = player_input.text.strip_edges()

	if question.is_empty():
		return

	send_button.disabled = true
	mic_button.disabled = true

	player_input.clear()
	npc_label.text = "Thinking..."

	var response = await AIService.ask(question)

	npc_label.text = response
	TextToSpeech.speak(response)

	send_button.disabled = false
	mic_button.disabled = false


func _on_mic_pressed():
	if not SpeechToText.is_recording:
		DisplayServer.tts_stop()
		SpeechToText.start_recording()
		mic_button.text = "🔴 Stop Recording"
		npc_label.text = "Listening..."
		send_button.disabled = true

	else:
		mic_button.disabled = true
		npc_label.text = "Converting speech to text..."

		await get_tree().process_frame
		await get_tree().process_frame

		var question = await SpeechToText.stop_recording()

		mic_button.text = " Speak🎙️"

		if question.is_empty():
			npc_label.text = "Could not recognize speech. Try again!"
			mic_button.disabled = false
			send_button.disabled = false
			return

		player_input.text = question

		await _on_send_pressed()
