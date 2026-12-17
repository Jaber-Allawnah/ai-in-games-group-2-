extends Control
## Astro chat panel, opened by the AI button in the HUD (see hud.gd).
## The game is paused while it is open. Type a question (or press Speak, talk,
## then Stop) and Astro answers in text and out loud.
## The AI itself lives in the autoloads AIService, SpeechToText and TextToSpeech.

signal closed

const MenuUtil = preload("res://scripts/ui/menu_util.gd")
const GREETING := "Hello astronaut! I'm Astro. Ask me anything about the game."

@onready var answer_label: Label = $Panel/Margin/VBox/AnswerBox/Scroll/Answer
@onready var question_input: LineEdit = $Panel/Margin/VBox/InputRow/Question
@onready var send_button: TextureButton = $Panel/Margin/VBox/InputRow/SendButton
@onready var mic_button: TextureButton = $Panel/Margin/VBox/InputRow/MicButton
@onready var mic_label: Label = $Panel/Margin/VBox/InputRow/MicButton/Label
@onready var close_button: TextureButton = $Panel/Margin/VBox/Header/CloseButton

var ai_ready := false
var busy := false  # true while Astro is thinking or listening


func _ready() -> void:
	# The microphone player must keep running while the game is paused.
	SpeechToText.process_mode = Node.PROCESS_MODE_ALWAYS

	MenuUtil.hook(send_button, _send)
	MenuUtil.hook(mic_button, _on_mic_pressed)
	MenuUtil.hook(close_button, close_chat)
	question_input.text_submitted.connect(func(_text): _send())

	_set_buttons(false)
	# Loading the AI model takes a moment, only the first time.
	ai_ready = await AIService.initialize()
	if not ai_ready:
		answer_label.text = "Astro could not start. Check the AI setup steps in the README."
		return
	answer_label.text = GREETING
	_set_buttons(true)
	_say(GREETING)


## Called by the HUD every time the AI button is pressed.
func open() -> void:
	show()
	question_input.grab_focus()


func close_chat() -> void:
	if SpeechToText.is_recording:
		SpeechToText.cancel_recording()
		mic_label.text = "Speak"
		busy = false
		_set_buttons(true)
	TextToSpeech.stop()
	hide()
	closed.emit()


## The level closed while we were listening (in multiplayer the other player can finish it):
## turn the microphone off, otherwise it stays on and the music stays quiet.
func _exit_tree() -> void:
	SpeechToText.cancel_recording()


## Esc closes the chat. _input (not _unhandled_input) so it works while typing.
func _input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		close_chat()


func _send() -> void:
	var question := question_input.text.strip_edges()
	if question.is_empty() or busy or not ai_ready:
		return
	busy = true
	_set_buttons(false)
	question_input.clear()
	answer_label.text = "You: %s\n\nAstro is thinking..." % question

	var response: String = await AIService.ask(question)

	answer_label.text = "You: %s\n\nAstro: %s" % [question, response]
	_say(response)
	busy = false
	_set_buttons(true)
	question_input.grab_focus()


## First press: start listening. Second press: stop, turn the voice into text, and ask.
func _on_mic_pressed() -> void:
	if not SpeechToText.is_recording:
		if busy or not ai_ready:
			return
		TextToSpeech.stop()
		if not SpeechToText.start_recording():
			answer_label.text = "One moment, astronaut! Press Speak again in a few seconds."
			return
		busy = true
		_set_buttons(false)
		_enable(mic_button, true)  # still needed to stop
		mic_label.text = "Stop"
		answer_label.text = "Listening... press Stop when you finish."
		return

	_enable(mic_button, false)
	mic_label.text = "Speak"
	answer_label.text = "Turning your voice into text..."
	var question: String = await SpeechToText.stop_recording()
	busy = false
	if question.is_empty():
		answer_label.text = "Sorry, I couldn't hear that. Try again!"
		_set_buttons(true)
		return
	question_input.text = question
	_send()


func _set_buttons(enabled: bool) -> void:
	_enable(send_button, enabled)
	_enable(mic_button, enabled)


## Image buttons have no "disabled" picture, so a disabled button is shown faded.
func _enable(button: TextureButton, enabled: bool) -> void:
	button.disabled = not enabled
	button.modulate.a = 1.0 if enabled else 0.5


## Reads the text out loud, only if the chat is still open.
func _say(text: String) -> void:
	if visible:
		TextToSpeech.speak(text)
