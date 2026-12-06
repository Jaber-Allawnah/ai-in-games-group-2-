
extends Node

var encoder
var is_ready = false
var documents: Array = []
var embeddings: Array = []

const EMBEDDING_PATH = "res://models/user-bge-m3-q8_0.gguf"
const KNOWLEDGE_PATH = "res://knowledge/game_info.txt"

const MIN_SIMILARITY = 0.30
const TOP_K = 3

func _ready():
	print("Loading Embedding Model...")

	if not FileAccess.file_exists(EMBEDDING_PATH):
		print("Embedding Model not found!")
		return

	encoder = await NobodyWhoEncoder.create(
		ProjectSettings.globalize_path(EMBEDDING_PATH),
		{}
	)

	if encoder == null:
		print("Failed to load Embedding Model!")
		return

	if not FileAccess.file_exists(KNOWLEDGE_PATH):
		print("Knowledge file not found!")
		return

	var content = FileAccess.get_file_as_string(KNOWLEDGE_PATH)

	for line in content.split("\n"):
		var text = line.strip_edges()

		if not text.is_empty():
			documents.append(text)

	if documents.is_empty():
		print("Knowledge file is empty!")
		return

	var result = await encoder.encode_batch(documents)

	if result == null:
		print("Failed to encode documents!")
		return

	embeddings = result
	is_ready = true

	print("RAG Service is ready!")
	print("Documents loaded: ", documents.size())


func search(question: String) -> String:
	if not is_ready:
		return ""

	if question.strip_edges().is_empty():
		return ""

	var question_vector = await encoder.encode(question)

	if question_vector == null:
		return ""

	var results: Array = []

	print("Search question: ", question)

	for i in range(documents.size()):
		var score = NobodyWhoEncoder.cosine_similarity(
			question_vector,
			embeddings[i]
		)

		if score >= MIN_SIMILARITY:
			results.append({
				"text": documents[i],
				"score": score
			})

	if results.is_empty():
		print("Low relevance: Question rejected.")
		return ""

	results.sort_custom(
		func(a, b): return a["score"] > b["score"]
	)

	var context = ""

	for i in range(min(TOP_K, results.size())):
		context += results[i]["text"] + "\n"

		print("Similarity score: ", results[i]["score"])
		print("Retrieved document: ", results[i]["text"])

	return context.strip_edges()
