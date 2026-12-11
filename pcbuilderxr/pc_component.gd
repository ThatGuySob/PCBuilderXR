extends RigidBody3D

signal component_installed(component_name: String)

@export var component_name: String = "CPU"
@export var socket_group: String = "cpu_socket"
@export var snap_distance: float = 0.05
@export var feedback_duration: float = 2.0
@export var fade_duration: float = 1.0
@export var required_socket_group: String = ""
@export var dependency_message: String = ""

var held := false
var installed := false
var holding_hand: Node3D = null
var grab_offset := Transform3D.IDENTITY
var original_collision_mask: int
var original_collision_layer: int
var info_scene = preload("res://pcbuilderxr/component_info.tscn")
var info_bubble: Node3D = null

@onready var grab_area: Area3D = $GrabArea
var original_parent: Node3D
var original_transform: Transform3D

func _ready() -> void:
	original_parent = get_parent()
	original_transform = transform

	grab_area.area_entered.connect(_on_area_entered)
	grab_area.area_exited.connect(_on_area_exited)

	contact_monitor = true
	max_contacts_reported = 4
	body_entered.connect(_on_body_entered)


func _physics_process(_delta: float) -> void:
	if held and is_instance_valid(holding_hand):
		var target = holding_hand.global_transform * grab_offset
		global_position = target.origin
		global_basis = target.basis.orthonormalized()

func grab(hand: Node3D) -> void:
	if held or installed:
		return

	holding_hand = hand
	grab_offset = hand.global_transform.affine_inverse() * global_transform

	original_collision_mask = collision_mask
	original_collision_layer = collision_layer

	collision_mask = 0
	collision_layer = 0

	freeze_mode = RigidBody3D.FREEZE_MODE_STATIC
	freeze = true
	held = true
	info_bubble = info_scene.instantiate()
	get_tree().current_scene.add_child(info_bubble)
	info_bubble.setup(self, component_name)

	print(component_name, " grabbed")


func release() -> void:
	if not held:
		return

	held = false
	holding_hand = null

	if is_instance_valid(info_bubble):
		info_bubble.queue_free()
		info_bubble = null

	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO

	if try_snap():
		collision_mask = original_collision_mask
		collision_layer = original_collision_layer
		return

	global_position += Vector3(0, 0.05, 0)

	collision_mask = original_collision_mask
	collision_layer = original_collision_layer

	freeze = false
	sleeping = false

	print(component_name, " released")

func try_snap() -> bool:
	print("Searching group: '", socket_group, "'")
	print("Sockets found: ", get_tree().get_nodes_in_group(socket_group).size())
	var closest_socket: Node3D = null
	var closest_distance: float = INF

	for socket in get_tree().get_nodes_in_group(socket_group):

		if socket.get_meta("occupied", false):
			print("Socket already occupied: ", socket.name)
			continue

		var snap_point = socket.get_node("SnapPoint")
		var distance = global_position.distance_to(
			snap_point.global_position
		)

		print("Socket: ", socket.name)
		print("Distance: ", distance)
		print("Maximum distance: ", snap_distance)

		if distance <= snap_distance and distance < closest_distance:
			closest_socket = socket
			closest_distance = distance

	if closest_socket == null:
		return false

	var guide = get_tree().get_first_node_in_group("assembly_guide")

	if is_instance_valid(guide):
		if not guide.can_install(component_name):
			show_feedback(
				closest_socket,
				"Complete the current step first!",
				false
			)
			return false

	if not check_dependencies():
		show_feedback(closest_socket, dependency_message, false)
		return false

	var snap_point = closest_socket.get_node("SnapPoint")

	freeze = true
	reparent(closest_socket, true)
	global_transform = snap_point.global_transform
	installed = true
	var component_label = get_node_or_null("ComponentLabel")
	if component_label:
		component_label.hide()

	closest_socket.set_meta("occupied", true)

	show_feedback(closest_socket)

	var sound = closest_socket.get_parent().get_node_or_null("SuccessSound")

	if sound:
		sound.play()

	component_installed.emit(component_name)

	print(component_name, " installed into ", closest_socket.name)
	print("Snap distance: ", closest_distance)

	return true

func _on_area_entered(area: Area3D) -> void:
	if area.is_in_group("finger_tip"):
		print("Finger touching ", component_name)


func _on_area_exited(area: Area3D) -> void:
	if area.is_in_group("finger_tip"):
		print("Finger left ", component_name)


func show_feedback(socket: Node3D, message: String = "", success: bool = true) -> void:
	var label = socket.get_parent().get_node_or_null("InstallationLabel")

	if not label:
		return

	if label.has_meta("feedback_tween"):
		var previous_tween = label.get_meta("feedback_tween")

		if previous_tween.is_valid():
			previous_tween.kill()

	if success:
		label.text = component_name + " installed!"
		label.modulate = Color.GREEN
	else:
		label.text = message
		label.modulate = Color.RED

	label.modulate.a = 1.0
	label.outline_modulate.a = 1.0
	label.show()

	var tween = create_tween()
	label.set_meta("feedback_tween", tween)

	tween.tween_interval(feedback_duration)

	tween.tween_property(label, "modulate:a", 0.0, fade_duration)
	tween.parallel().tween_property(label, "outline_modulate:a", 0.0, fade_duration)

	tween.tween_callback(label.hide)

func check_dependencies() -> bool:
	print("Component: ", component_name)
	print("Required group: '", required_socket_group, "'")

	if required_socket_group == "":
		print("No dependency configured")
		return true

	var sockets = get_tree().get_nodes_in_group(required_socket_group)

	print("Required sockets found: ", sockets.size())

	for socket in sockets:
		print("Socket: ", socket.name)
		print("Occupied: ", socket.get_meta("occupied", false))

		if socket.get_meta("occupied", false):
			print("Dependency satisfied")
			return true

	print("Dependency rejected")
	return false

func _on_body_entered(body: Node) -> void:
	if held or installed:
		return

	if body.is_in_group("workbench"):
		call_deferred("settle_on_table")


func settle_on_table() -> void:
	if held or installed:
		return

	freeze = true

	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO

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

	for face in faces:
		var world_face = (global_basis * face).normalized()
		var alignment = world_face.dot(Vector3.DOWN)

		if alignment > best_dot:
			best_dot = alignment
			closest_face = world_face

	var correction = Quaternion(closest_face, Vector3.DOWN)

	global_basis = (
		Basis(correction) * global_basis
	).orthonormalized()

func reset_component() -> void:
	freeze = true

	if installed:
		get_parent().set_meta("occupied", false)

	if held:
		if is_instance_valid(holding_hand):
			holding_hand.held_object = null

		collision_layer = original_collision_layer
		collision_mask = original_collision_mask

	held = false
	installed = false
	holding_hand = null

	if is_instance_valid(info_bubble):
		info_bubble.queue_free()
		info_bubble = null

	if get_parent() != original_parent:
		reparent(original_parent, true)

	transform = original_transform

	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO

	var component_label = get_node_or_null("ComponentLabel")

	if component_label:
		component_label.show()

	var feedback_label = get_node_or_null("InstallationLabel")

	if feedback_label:
		if feedback_label.has_meta("feedback_tween"):
			var tween = feedback_label.get_meta("feedback_tween")
			if tween.is_valid():
				tween.kill()

		feedback_label.hide()

	freeze = false
	sleeping = false
