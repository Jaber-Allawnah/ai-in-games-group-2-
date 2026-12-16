extends Node

var is_processing := false
var event_id := 0


func _ready():
	if not AIService.is_ready:
		var success = await AIService.initialize()

		if success:
			print("Astro Voice Feedback is ready!")
		else:
			print("Astro will use fallback messages.")


func on_player_death(reason: String):
	event_id += 1
	var current_event := event_id

	reason = reason.strip_edges()

	if reason.is_empty():
		reason = "Avoid dangerous areas and watch where you move."

	print("Death reason: ", reason)

	var fallback := "Be careful, astronaut! " + reason

	if is_processing:
		_speak_feedback(fallback)
		return

	is_processing = true

	var response := fallback

	if AIService.is_ready and RAGService.is_ready and not AIService.is_busy:

		var question := (
			"The player lost a life in the game.\n"
			+ "Confirmed reason and advice: " + reason + "\n"
			+ "Give one short encouraging tip related only to this reason.\n"
			+ "Do not invent another cause or new game mechanics."
		)

		var answer = await AIService.ask(question)
		var tip := str(answer).strip_edges()

		print("AI generated tip: ", tip)

		if _is_valid_tip(tip):
			response = reason

			if not reason.to_lower().contains(tip.to_lower()):
				response += " " + tip

		else:
			print("Using fallback message.")

	else:
		print("AI or RAG is not ready, or AI is busy.")
		print("Using fallback message.")

	if current_event == event_id:
		_speak_feedback(response)

	is_processing = false


func _is_valid_tip(tip: String) -> bool:
	if tip.is_empty():
		return false

	if tip.length() > 250:
		return false

	if tip == AIService.UNKNOWN_RESPONSE:
		return false

	if tip == AIService.UNRELATED_RESPONSE:
		return false

	if tip == "Please wait, astronaut!":
		return false

	if tip == "AI is not ready yet.":
		return false

	if tip == "Game information is still loading.":
		return false

	if tip == "Sorry astronaut, try again!":
		return false

	return true


func _speak_feedback(message: String):
	print("Astro final voice message: ", message)
	TextToSpeech.speak(message)


func on_level_completed():
	event_id += 1

	_speak_feedback(
		"Congratulations, astronaut! You completed the level!"
	)


func on_game_won():
	event_id += 1

	_speak_feedback(
		"Mission accomplished! Congratulations, astronaut! You won the game!"
	)