extends Area3D

@export var max_distance: float = 0.8

@export var recovery_point: Marker3D

var recovering := false


func _ready() -> void:
	area_entered.connect(_on_area_entered)
	print("Recovery button ready")


func _on_area_entered(area: Area3D) -> void:
	if area.is_in_group("finger_tip"):
		print("RECOVERY BUTTON PRESSED")

		if not recovering:
			recovering = true
			call_deferred("recover_items")


func recover_items() -> void:
	print("Recovery function started")

	if not is_instance_valid(recovery_point):
		print("ERROR: RecoveryPoint not found")
		recovering = false
		return

	var components = get_tree().get_nodes_in_group("grabbable")

	print("Objects found: ", components.size())

	for component in components:

		if not is_instance_valid(component):
			continue

		print("Checking: ", component.name)

		if not component is RigidBody3D:
			print("Skipped: Not a rigid body")
			continue

		if not "held" in component or not "installed" in component:
			print("Skipped: Missing properties")
			continue

		if component.held:
			print("Skipped: Currently held")
			continue

		if component.installed:
			print("Skipped: Already installed")
			continue

		var distance = recovery_point.global_position.y - component.global_position.y

		print("Distance below recovery point: ", distance)

		if distance <= max_distance:
			print("Skipped: Within allowed distance")
			continue

		print("Teleporting: ", component.name)

		component.freeze = true

		var target = Transform3D(
			Basis.IDENTITY,
			recovery_point.global_position
		)

		component.global_transform = target

		PhysicsServer3D.body_set_state(
			component.get_rid(),
			PhysicsServer3D.BODY_STATE_TRANSFORM,
			target
		)

		component.linear_velocity = Vector3.ZERO
		component.angular_velocity = Vector3.ZERO

		await get_tree().physics_frame

		if is_instance_valid(component):
			component.freeze = false
			component.sleeping = false
			print("Successfully recovered: ", component.name)

		recovering = false
		return

	print("No lost components found")
	recovering = false
