# modified code from Godó hands 


extends XRNode3D

# Stores hand gesture
var gesture: String

# Stores object thats held
var held_object = null


# Checks if the user is doing a hand gesture
func _on_hand_pose_detector_pose_started(p_name: String) -> void:
	gesture = p_name
	$label.text = gesture

	# if the user is pinching, run function grab
	if gesture == "Index Pinch":
		try_grab()




# Checks for when the user stops the gesture
func _on_hand_pose_detector_pose_ended(p_name: String) -> void:
	gesture = ""
	$label.text = "none"

	# Releases held component
	if p_name == "Index Pinch":
		if is_instance_valid(held_object):
			held_object.release()
			held_object = null



# Tries to grab the component when user finger is over it and pinches
func try_grab() -> void:
	# makes sure the user cant pick up multiple components with the same hand
	if is_instance_valid(held_object):
		return


	# Checks all grabbable components
	for object in get_tree().get_nodes_in_group("grabbable"):
		# Disables components that are held or installed
		if object.held or object.installed:
			continue



		# Checks fingertip area
		for area in object.grab_area.get_overlapping_areas():
			if area.is_in_group("finger_tip"):
				# Makes sure the finger tip is a part of the grabbing area
				if is_ancestor_of(area):
					object.grab(self)
					held_object = object
					return