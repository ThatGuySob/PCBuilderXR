extends XRNode3D

var gesture: String
var held_object = null


func _on_hand_pose_detector_pose_started(p_name: String) -> void:
	gesture = p_name
	$label.text = gesture

	if gesture == "Index Pinch":
		try_grab()


func _on_hand_pose_detector_pose_ended(p_name: String) -> void:
	gesture = ""
	$label.text = "none"

	if p_name == "Index Pinch":
		if is_instance_valid(held_object):
			held_object.release()
			held_object = null


func try_grab() -> void:
	if is_instance_valid(held_object):
		return

	for object in get_tree().get_nodes_in_group("grabbable"):
		if object.held or object.installed:
			continue

		for area in object.grab_area.get_overlapping_areas():
			if area.is_in_group("finger_tip"):
				if is_ancestor_of(area):
					object.grab(self)
					held_object = object
					return