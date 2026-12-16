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

			# The AI often repeats the reason in other words ("You should check the
			# ceiling before flipping gravity."). Add its tip only if it says something new,
			# otherwise Astro says the same advice twice.
			if _adds_new_advice(reason, tip):
				response += " " + tip

		else:
			print("Using fallback message.")

	else:
		print("AI or RAG is not ready, or AI is busy.")
		print("Using fallback message.")

	if current_event == event_id:
		_speak_feedback(response)

	is_processing = false


## Small words that don't change the advice ("you should ...", "the", "and").
const FILLER_WORDS := [
	"you", "your", "should", "the", "a", "an", "and", "to", "of", "on", "in", "at",
	"be", "is", "are", "it", "this", "that", "so", "always", "try", "make", "sure",
	"can", "will", "just", "keep", "remember", "astronaut",
]


## True if at least half of the tip's real words are not already in the reason.
func _adds_new_advice(reason: String, tip: String) -> bool:
	var known := _advice_words(reason)
	var words := _advice_words(tip)
	if words.is_empty():
		return false

	var new_words := 0
	for word in words:
		if not known.has(word):
			new_words += 1
	return new_words * 2 >= words.size()


## The words of a sentence in lower case, without punctuation, filler words or a
## plural "s" ("jumps" and "jump" count as the same word).
func _advice_words(text: String) -> Array:
	var words := []
	var regex := RegEx.create_from_string("[a-z]+")
	for found in regex.search_all(text.to_lower()):
		var word: String = found.get_string()
		if word in FILLER_WORDS:
			continue
		if word.length() > 3 and word.ends_with("s"):
			word = word.left(-1)
		if not words.has(word):
			words.append(word)
	return words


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