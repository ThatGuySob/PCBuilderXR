extends Area3D

@export var assembly_guide: Node3D

var restarting := false


func _ready() -> void:
	area_entered.connect(_on_area_entered)


func _on_area_entered(area: Area3D) -> void:
	if area.is_in_group("finger_tip") and not restarting:
		restarting = true
		call_deferred("restart_assembly")


func restart_assembly() -> void:
	var components = get_tree().get_nodes_in_group("grabbable")

	for component in components:
		if component.has_method("reset_component"):
			component.reset_component()

	if is_instance_valid(assembly_guide):
		assembly_guide.reset_guide()

	print("Assembly restarted")

	await get_tree().create_timer(1.0).timeout

	restarting = false
