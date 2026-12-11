extends RigidBody3D

# Signal for when a component is installed
signal component_installed(component_name: String)


# properties for each PC component
@export var component_name: String = "CPU"
@export var socket_group: String = "cpu_socket"
@export var snap_distance: float = 0.05
@export var feedback_duration: float = 2.0
@export var fade_duration: float = 1.0
@export var required_socket_group: String = ""
@export var dependency_message: String = ""

# Track state of the component
var held := false
var installed := false
var holding_hand: Node3D = null


# Stores the position and rotation with the learners hand
var grab_offset := Transform3D.IDENTITY

# stores collision settings
var original_collision_mask: int
var original_collision_layer: int

# Loads information bubble

var info_scene = preload("res://pcbuilderxr/component_info.tscn")
var info_bubble: Node3D = null

@onready var grab_area: Area3D = $GrabArea

# Stores parent for when the user restarts the experience

var original_parent: Node3D
var original_transform: Transform3D

# Starts the component and its collision 
func _ready() -> void:
	original_parent = get_parent()
	original_transform = transform

	grab_area.area_entered.connect(_on_area_entered)
	grab_area.area_exited.connect(_on_area_exited)

	# detection of physical contact 
	contact_monitor = true
	max_contacts_reported = 4
	body_entered.connect(_on_body_entered)


# Updates the position and rotation of a component when its held by the learner
func _physics_process(_delta: float) -> void:
	if held and is_instance_valid(holding_hand):
		var target = holding_hand.global_transform * grab_offset
		global_position = target.origin
		global_basis = target.basis.orthonormalized()

# function which handles grabbing components
func grab(hand: Node3D) -> void:
	# Disables components that are installed or held from being grabbed again
	if held or installed:
		return

	# Checks components position that is relative to the hand
	holding_hand = hand
	grab_offset = hand.global_transform.affine_inverse() * global_transform

	# saves collision settings before its disabled
	original_collision_mask = collision_mask
	original_collision_layer = collision_layer

	collision_mask = 0
	collision_layer = 0

	# Disables physics when a component is held - only for that component
	freeze_mode = RigidBody3D.FREEZE_MODE_STATIC
	freeze = true
	held = true

	# Create the information bubble when component is held
	info_bubble = info_scene.instantiate()
	get_tree().current_scene.add_child(info_bubble)
	info_bubble.setup(self, component_name)

	print(component_name, " grabbed")


# function for when the user lets go of a component
func release() -> void:
	if not held:
		return

	held = false
	holding_hand = null

	# Gets rid of bubble when component is let go
	if is_instance_valid(info_bubble):
		info_bubble.queue_free()
		info_bubble = null

	# removes any movement or rotation of object upon letting go
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO

	# If let go near an appropriate socket, tries to snap the component to it
	if try_snap():
		collision_mask = original_collision_mask
		collision_layer = original_collision_layer
		return

	# Slightly raises the component to get rid of collision (or if it want to freak out) 
	global_position += Vector3(0, 0.05, 0)

	# if component is let go and not installed, gives it back its original collision settings
	collision_mask = original_collision_mask
	collision_layer = original_collision_layer

	freeze = false
	sleeping = false

	print(component_name, " released")

# Function that checks for the nearest appliable socket for the component
func try_snap() -> bool:
	print("Searching group: '", socket_group, "'")
	print("Sockets found: ", get_tree().get_nodes_in_group(socket_group).size())
	var closest_socket: Node3D = null
	var closest_distance: float = INF

	# Checks which socket belongs to which to component
	for socket in get_tree().get_nodes_in_group(socket_group):

		# Ignores sockets that are already installed with a component
		if socket.get_meta("occupied", false):
			print("Socket already occupied: ", socket.name)
			continue

		# Calculates the distance between a component and the recovery point ( if past a certain distance, it can be brought back )
		var snap_point = socket.get_node("SnapPoint")
		var distance = global_position.distance_to(
			snap_point.global_position
		)

		print("Socket: ", socket.name)
		print("Distance: ", distance)
		print("Maximum distance: ", snap_distance)

		# Select closest socket to a corresponding component (need to be within a certain distance for it to snap)
		if distance <= snap_distance and distance < closest_distance:
			closest_socket = socket
			closest_distance = distance

	# Disables installation if not the right socket or too far away from it
	if closest_socket == null:
		return false

	var guide = get_tree().get_first_node_in_group("assembly_guide")

	# Checks for if the learner is trying to install the guided component, if not, prompt the user to refer to the instruction screen
	if is_instance_valid(guide):
		if not guide.can_install(component_name):
			show_feedback(
				closest_socket,
				"Complete the current step first!",
				false
			)
			return false

	# Checks if component has been installed
	if not check_dependencies():
		show_feedback(closest_socket, dependency_message, false)
		return false

	var snap_point = closest_socket.get_node("SnapPoint")

	# If component fits the socket, attach it, then disable its physics and make it relative to the object/component its attached to
	freeze = true
	reparent(closest_socket, true)
	global_transform = snap_point.global_transform
	installed = true

	# Hides label after the component is installed
	var component_label = get_node_or_null("ComponentLabel")
	if component_label:
		component_label.hide()

	# Disable the socket if it contains a component to prevent another installation
	closest_socket.set_meta("occupied", true)

	show_feedback(closest_socket)

	# Plays the success sound if it exists
	var sound = closest_socket.get_parent().get_node_or_null("SuccessSound")

	if sound:
		sound.play()

	# Tells the instruction screen if component(s) has been installed
	component_installed.emit(component_name)

	print(component_name, " installed into ", closest_socket.name)
	print("Snap distance: ", closest_distance)

	return true

# Check if the finger tip entered an area
func _on_area_entered(area: Area3D) -> void:
	if area.is_in_group("finger_tip"):
		print("Finger touching ", component_name)


# Check if the finger tip left an area
func _on_area_exited(area: Area3D) -> void:
	if area.is_in_group("finger_tip"):
		print("Finger left ", component_name)


# Shows feedback for if a component was successfully installed or not
func show_feedback(socket: Node3D, message: String = "", success: bool = true) -> void:
	var label = socket.get_parent().get_node_or_null("InstallationLabel")

	if not label:
		return

	# Stops feedback animation before showing a new message
	if label.has_meta("feedback_tween"):
		var previous_tween = label.get_meta("feedback_tween")

		if previous_tween.is_valid():
			previous_tween.kill()

	# Uses green success and red for errors
	if success:
		label.text = component_name + " installed!"
		label.modulate = Color.GREEN
	else:
		label.text = message
		label.modulate = Color.RED

	# Bring back label visibility and opacity
	label.modulate.a = 1.0
	label.outline_modulate.a = 1.0
	label.show()

	# Create tween so that the message slowly fades away
	var tween = create_tween()
	label.set_meta("feedback_tween", tween)

	tween.tween_interval(feedback_duration)

	# Fades away the text and its outline at the same time
	tween.tween_property(label, "modulate:a", 0.0, fade_duration)
	tween.parallel().tween_property(label, "outline_modulate:a", 0.0, fade_duration)

	# Hide label once animation is finished
	tween.tween_callback(label.hide)

# Checks if the component dependency has been completed
func check_dependencies() -> bool:
	print("Component: ", component_name)
	print("Required group: '", required_socket_group, "'")

	# if there is no dependency made/configured, allow installation
	if required_socket_group == "":
		print("No dependency configured")
		return true

	var sockets = get_tree().get_nodes_in_group(required_socket_group)

	print("Required sockets found: ", sockets.size())

	# Checks if a socket for a specific group is already occupied
	for socket in sockets:
		print("Socket: ", socket.name)
		print("Occupied: ", socket.get_meta("occupied", false))

		if socket.get_meta("occupied", false):
			print("Dependency satisfied")
			return true

	print("Dependency rejected")
	return false

# Function for when a component collision shape meets the workbenches collision shape
func _on_body_entered(body: Node) -> void:
	if held or installed:
		return

	# Changes the alignment function so that it doesnt change physics while it detects a collision
	if body.is_in_group("workbench"):
		call_deferred("settle_on_table")


# Function for making the components parralel to the workbench
func settle_on_table() -> void:
	if held or installed:
		return

	# Freezes component when in contact with the workbench so that it doesnt freak out or bounce
	freeze = true

	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO

	# Creates the 6 local faces of the component
	var faces = [
		Vector3.UP,
		Vector3.DOWN,
		Vector3.LEFT,
		Vector3.RIGHT,
		Vector3.FORWARD,
		Vector3.BACK
	]

	var closest_face = Vector3.ZERO
	var best_dot: float = -INF

	# Checks which face is closest to the ground (workbench)
	for face in faces:
		var world_face = (global_basis * face).normalized()
		var alignment = world_face.dot(Vector3.DOWN)

		if alignment > best_dot:
			best_dot = alignment
			closest_face = world_face

	# Calculates the rotation needed so that the component aligns itself with the nearest face down to the workbench
	var correction = Quaternion(closest_face, Vector3.DOWN)

	# gives rotation upon alignment so that the component snaps to it flat
	global_basis = (
		Basis(correction) * global_basis
	).orthonormalized()

# Function for giving back a component its original state when the learner restarts the experience
func reset_component() -> void:
	freeze = true

	# Shows that the socket is available if a component was installed before the reset
	if installed:
		get_parent().set_meta("occupied", false)

	# Clears any held component/object and gives it back original collisions
	if held:
		if is_instance_valid(holding_hand):
			holding_hand.held_object = null

		collision_layer = original_collision_layer
		collision_mask = original_collision_mask

	# Resets the component and its state
	held = false
	installed = false
	holding_hand = null

	# Get rid of info bubbles if they exist prior to the reset
	if is_instance_valid(info_bubble):
		info_bubble.queue_free()
		info_bubble = null

	# Assigns the component back to its parent
	if get_parent() != original_parent:
		reparent(original_parent, true)

	# Gives back component original tranform properties if any were changed
	transform = original_transform

	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO

	# Makes the component label visible again so the learner can see what is what
	var component_label = get_node_or_null("ComponentLabel")

	if component_label:
		component_label.show()

	var feedback_label = get_node_or_null("InstallationLabel")

	# Stops any feedback animation and hides feedback label
	if feedback_label:
		if feedback_label.has_meta("feedback_tween"):
			var tween = feedback_label.get_meta("feedback_tween")
			if tween.is_valid():
				tween.kill()

		feedback_label.hide()

	# Restores physics in the component so that the user can interact with it again
	freeze = false
	sleeping = false