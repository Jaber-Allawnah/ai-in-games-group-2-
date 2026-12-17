extends Node

var chat
var is_ready = false
var is_busy = false
var is_loading = false

signal loading_finished

const MODEL_PATH = "res://models/qwen2.5-0.5b-instruct-q4_k_m.gguf"

const UNKNOWN_RESPONSE = "I don't have that information yet."
const UNRELATED_RESPONSE = "I can only help you with your space mission!"

# Questions listed here are answered with UNKNOWN_RESPONSE without asking the model.
# Saving is now in knowledge/game_info.txt (progress is saved), so it was removed.
# Add a topic here only if the game really has no information about it yet.
const UNKNOWN_TOPICS = []

const SYSTEM_PROMPT = """
You are Astro, an AI assistant in a 2D space platformer.

STRICT RULES:
- Use only the provided game information.
- Never invent facts, controls, objectives or game mechanics.
- Do not use outside knowledge.
- If the information does not answer the question, say:
  I don't have that information yet.
- If the question is unrelated to the game, say:
  I can only help you with your space mission!
- Answer in one or two short sentences.
- Never repeat the question.
- Do not guess.

Examples:

Game information: Green alien heads are collectibles, not enemies.
Question: What are the green aliens?
Answer: Green alien heads are collectibles, not enemies.

Game information: Astronaut spacesuits come in four colors: white, blue, red and yellow.
Question: What color is the astronaut?
Answer: The astronaut can be white, blue, red or yellow.

Game information: There is no boss in the game. There are no enemies in the game.
Question: Is there a boss?
Answer: No, there is no boss in the game.

Game information: Saw blades do not kill the astronaut; they are only decoration.
Question: Can saw blades hurt me?
Answer: No, saw blades are only decoration and do not hurt you.

Game information: The game has 3 levels.
Question: Can I buy new spacesuits?
Answer: I don't have that information yet.
"""


func initialize():
	if is_ready:
		return true

	# Already loading (the voice feedback starts it when the game opens):
	# wait for that one instead of loading the 490 MB model a second time.
	if is_loading:
		await loading_finished
		return is_ready

	if not FileAccess.file_exists(MODEL_PATH):
		return false

	is_loading = true
	chat = await NobodyWhoChat.create(
		ProjectSettings.globalize_path(MODEL_PATH),
		{
			"use_gpu": false,
			"system_prompt": SYSTEM_PROMPT
		}
	)

	is_loading = false
	is_ready = chat != null
	loading_finished.emit()
	return is_ready


func is_unknown_topic(question: String) -> bool:
	var normalized_question = question.to_lower().strip_edges()

	for topic in UNKNOWN_TOPICS:
		if normalized_question.contains(topic):
			return true

	return false


func ask(question: String):
	if not is_ready:
		return "AI is not ready yet."

	if question.strip_edges().is_empty():
		return "Ask me a question, astronaut!"

	if not RAGService.is_ready:
		return "Game information is still loading."

	if is_unknown_topic(question):
		print("Unknown information detected: ", question)
		return UNKNOWN_RESPONSE

	# Still answering something else (e.g. a tip after a death): wait, so the question is not lost.
	while is_busy:
		await get_tree().process_frame

	is_busy = true

	var context = await RAGService.search(question)

	if context.strip_edges().is_empty():
		is_busy = false
		return UNRELATED_RESPONSE

	print("Player question: ", question)
	print("Retrieved context: ", context)

	var prompt = """
Game information:
%s

Question:
%s

Answer only using the information above.
If the answer is not supported by the information,
say: I don't have that information yet.

Give a short and direct answer.
Answer:
""" % [context, question]

	var stream = chat.ask(prompt)
	var response = await stream.completed()

	is_busy = false

	if response == null:
		return "Sorry astronaut, try again!"

	var answer = str(response).strip_edges()

	if answer.is_empty():
		return UNKNOWN_RESPONSE

	return answer
