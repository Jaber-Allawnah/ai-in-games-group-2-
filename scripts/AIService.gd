extends Node

var chat
var is_ready = false
var is_busy = false

const MODEL_PATH = "res://models/qwen2.5-0.5b-instruct-q4_k_m.gguf"

const UNKNOWN_RESPONSE = "I don't have that information yet."
const UNRELATED_RESPONSE = "I can only help you with your space mission!"

const UNKNOWN_TOPICS = [
	"win the game",
	"beat the game",
	"winning conditions",
	"how to win",
	"how can i win",
	"how do i win",
	"how many levels",
	"number of levels",
	"mission objectives",
	"keyboard shortcuts",
	"game controls"
]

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

Game information: Green aliens are enemies.
Question: What are the green aliens?
Answer: Green aliens are enemies.

Game information: Astronaut spacesuits can have different colors.
Question: What color is the astronaut?
Answer: Astronaut spacesuits can have different colors.

Game information: The exact conditions for winning the game are not yet known.
Question: How can I win the game?
Answer: I don't have that information yet.
"""


func initialize():
	if is_ready:
		return true

	if not FileAccess.file_exists(MODEL_PATH):
		return false

	chat = await NobodyWhoChat.create(
		ProjectSettings.globalize_path(MODEL_PATH),
		{
			"use_gpu": false,
			"system_prompt": SYSTEM_PROMPT
		}
	)

	if chat == null:
		return false

	is_ready = true
	return true


func is_unknown_topic(question: String) -> bool:
	var normalized_question = question.to_lower().strip_edges()

	for topic in UNKNOWN_TOPICS:
		if normalized_question.contains(topic):
			return true

	return false


func ask(question: String):
	if not is_ready:
		return "AI is not ready yet."

	if is_busy:
		return "Please wait, astronaut!"

	if question.strip_edges().is_empty():
		return "Ask me a question, astronaut!"

	if not RAGService.is_ready:
		return "Game information is still loading."

	if is_unknown_topic(question):
		print("Unknown information detected: ", question)
		return UNKNOWN_RESPONSE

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
