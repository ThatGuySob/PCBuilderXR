extends Area3D

# Max distance below the recovery point
@export var max_distance: float = 0.8


# Where the items will be teleported to
@export var recovery_point: Marker3D



# Makes sure only one item respawns at a time
var recovering := false


# Connect signal to the button for when the user presses it
func _ready() -> void:
	area_entered.connect(_on_area_entered)
	print("Recovery button ready")


# Checks if the user pressed the button
func _on_area_entered(area: Area3D) -> void:
	if area.is_in_group("finger_tip"):
		print("RECOVERY BUTTON PRESSED")

		if not recovering:
			recovering = true
			call_deferred("recover_items")


# Checks for any lost component (components that fell into the void)
func recover_items() -> void:
	print("Recovery function started")


	# Checks if the recovery point exists
	if not is_instance_valid(recovery_point):
		print("ERROR: RecoveryPoint not found")
		recovering = false
		return

	# Grabs all components related to a group
	var components = get_tree().get_nodes_in_group("grabbable")

	print("Objects found: ", components.size())

	for component in components:

		if not is_instance_valid(component):
			continue

		print("Checking: ", component.name)


		# Prevents objects that arent rigidbody (for example workbench or screen)
		if not component is RigidBody3D:
			print("Skipped: Not a rigid body")
			continue

		# Checks if its a component thats not held
		if not "held" in component or not "installed" in component:
			print("Skipped: Missing properties")
			continue


		# Checks for if the user is holding the component 
		if component.held:
			print("Skipped: Currently held")
			continue

		# Removes components that are already installed
		if component.installed:
			print("Skipped: Already installed")
			continue



		# Checks how far the object fell for if it applicable for recovery
		var distance = recovery_point.global_position.y - component.global_position.y

		print("Distance below recovery point: ", distance)


		# Skip components that arent over the distance
		if distance <= max_distance:
			print("Skipped: Within allowed distance")
			continue

		print("Teleporting: ", component.name)


		# Disables physics briefly
		component.freeze = true

		# New transform with the recovery position and rotation
		var target = Transform3D(
			Basis.IDENTITY,
			recovery_point.global_position
		)

		component.global_transform = target

		# update component in relation to the physics engine
		PhysicsServer3D.body_set_state(
			component.get_rid(),
			PhysicsServer3D.BODY_STATE_TRANSFORM,
			target
		)

		# Get rid of any rotation or position
		component.linear_velocity = Vector3.ZERO
		component.angular_velocity = Vector3.ZERO


		# Wait/sleep for next physics frame
		await get_tree().physics_frame

		if is_instance_valid(component):
			component.freeze = false
			component.sleeping = false
			print("Successfully recovered: ", component.name)

		# Stops function after successful retrieval
		recovering = false
		return



	# Allows the user to press the button even if theres no component to be recovered
	print("No lost components found")
	recovering = false