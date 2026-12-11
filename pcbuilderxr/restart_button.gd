extends Area3D

# Reference to the assembly guide
@export var assembly_guide: Node3D


# Makes sure the button cant be pressed repeatedly by the learner
var restarting := false



# Connect the signal to detect contact with the button
func _ready() -> void:
	area_entered.connect(_on_area_entered)


# Checks for when the learner presses the button
func _on_area_entered(area: Area3D) -> void:
	if area.is_in_group("finger_tip") and not restarting:
		restarting = true
		call_deferred("restart_assembly")


# Reset the area without reloading the scene
func restart_assembly() -> void:
	var components = get_tree().get_nodes_in_group("grabbable")



	# Reset each component to its original position for when the learner started
	for component in components:
		if component.has_method("reset_component"):
			component.reset_component()


	# Resets the instruction screen and progress
	if is_instance_valid(assembly_guide):
		assembly_guide.reset_guide()

	print("Assembly restarted")



	# Timer on the button so it cant be pressed repeatedly
	await get_tree().create_timer(1.0).timeout

	restarting = false