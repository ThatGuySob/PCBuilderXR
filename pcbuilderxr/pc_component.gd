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
var grab_offset := Vector3.ZERO

@onready var grab_area: Area3D = $GrabArea


func _ready() -> void:
	grab_area.area_entered.connect(_on_area_entered)
	grab_area.area_exited.connect(_on_area_exited)


func _physics_process(_delta: float) -> void:
	if held and is_instance_valid(holding_hand):
		global_position = holding_hand.to_global(grab_offset)


func grab(hand: Node3D) -> void:
	if held or installed:
		return

	holding_hand = hand
	grab_offset = hand.to_local(global_position)

	freeze = true
	held = true

	print(component_name, " grabbed")


func release() -> void:
	if not held:
		return

	held = false
	holding_hand = null

	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO

	if try_snap():
		return

	freeze = false
	print(component_name, " released")

func try_snap() -> bool:
	var closest_socket: Node3D = null
	var closest_distance: float = INF

	for socket in get_tree().get_nodes_in_group(socket_group):

		if socket.get_meta("occupied", false):
			continue

		var snap_point = socket.get_node("SnapPoint")
		var distance = global_position.distance_to(
			snap_point.global_position
		)

		if distance <= snap_distance and distance < closest_distance:
			closest_socket = socket
			closest_distance = distance

	if closest_socket == null:
		return false
		
	if not check_dependencies():
		show_feedback(closest_socket, dependency_message, false)
		return false

	var snap_point = closest_socket.get_node("SnapPoint")

	freeze = true
	reparent(closest_socket, true)
	global_transform = snap_point.global_transform
	installed = true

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
