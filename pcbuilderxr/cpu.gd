extends RigidBody3D

var held := false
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
	if held:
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
	freeze = false

	print("CPU released")


func _on_area_entered(area: Area3D) -> void:
	if area.is_in_group("finger_tip"):
		print("Finger touching CPU")


func _on_area_exited(area: Area3D) -> void:
	if area.is_in_group("finger_tip"):
		print("Finger left CPU")
