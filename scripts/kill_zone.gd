extends Area2D

@export var death_reason: String = ""


func _ready() -> void:
	body_entered.connect(_on_body_entered)


func _get_death_reason() -> String:
	# A text typed in the Inspector wins; otherwise it is chosen from the node's name.
	if not death_reason.strip_edges().is_empty():
		return death_reason

	var zone_name := str(name).to_lower()

	if zone_name.contains("spikes"):
		if zone_name.contains("ceiling"):
			return "You touched the ceiling spikes. Check the ceiling before flipping gravity."

		return "You touched the spikes. Time your jumps carefully and avoid the spikes."

	if zone_name.contains("liquid"):
		if zone_name.contains("ceiling"):
			return "You touched the green liquid on the ceiling. Check above you before flipping gravity."

		return "You touched the green liquid. Stay on safe platforms and time your jumps carefully."

	if zone_name.contains("pit_top"):
		return "You fell into an upper pit. Check your path before flipping gravity."

	if zone_name.contains("pit") or zone_name == "killzone":
		return "You fell off the platform. Time your jumps carefully."

	return "Avoid dangerous areas and watch where you move."


func _on_body_entered(body: Node2D) -> void:
	if not body.has_method("die"):
		return

	if not body.is_multiplayer_authority():
		return

	if GameState.level_finishing:
		return

	if body.get("is_dead") == true:
		return

	var reason := _get_death_reason()

	print("Hazard detected: ", name)

	AIVoiceFeedback.on_player_death(reason)

	body.die()