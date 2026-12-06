
extends Control

@onready var npc_label = $VBoxContainer/Label
@onready var player_input = $VBoxContainer/LineEdit
@onready var send_button = $VBoxContainer/Button

func _ready():
	send_button.disabled = true
	npc_label.text = "Loading AI..."
	player_input.placeholder_text = "Ask Astro a question..."
	send_button.pressed.connect(_on_send_pressed)

	var success = await AIService.initialize()

	if not success:
		npc_label.text = "Failed to load AI"
		return

	npc_label.text = "Hello astronaut! I'm Astro, your AI assistant."
	send_button.disabled = false

func _on_send_pressed():
	var question = player_input.text.strip_edges()

	if question.is_empty():
		return

	send_button.disabled = true
	player_input.clear()
	npc_label.text = "Thinking..."

	var response = await AIService.ask(question)

	npc_label.text = response
	send_button.disabled = false
