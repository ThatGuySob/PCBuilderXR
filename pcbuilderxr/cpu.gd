
extends RigidBody3D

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

	print("CPU grabbed")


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
	print("CPU released")


func try_snap() -> bool:
	for socket in get_tree().get_nodes_in_group("cpu_socket"):
		var snap_point = socket.get_node("SnapPoint")

		var distance = global_position.distance_to(
			snap_point.global_position
		)

		if distance <= 0.05:
			freeze = true
			global_transform = snap_point.global_transform
			installed = true
			show_feedback(socket)
			socket.get_parent().get_node("SuccessSound").play()

			print("CPU installed successfully!")
			return true

	return false


func _on_area_entered(area: Area3D) -> void:
	if area.is_in_group("finger_tip"):
		print("Finger touching CPU")


func _on_area_exited(area: Area3D) -> void:
	if area.is_in_group("finger_tip"):
		print("Finger left CPU")

func show_feedback(socket: Node3D) -> void:
	var label = socket.get_parent().get_node("InstallationLabel")

	label.modulate.a = 1.0
	label.outline_modulate.a = 1.0
	label.show()

	var tween = create_tween()

	tween.tween_interval(2.0)

	tween.tween_property(label, "modulate:a", 0.0, 1.0)
	tween.parallel().tween_property(label, "outline_modulate:a", 0.0, 1.0)

	tween.tween_callback(label.hide)
