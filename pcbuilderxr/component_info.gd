extends Node3D

# Reference for the labels that are shown in the information bubble when a learner grabs a component
@onready var title_label: Label3D = $TitleLabel
@onready var description_label: Label3D = $DescriptionLabel



# Store current component that the information bubble is on
var target: Node3D = null


# Educational descriptions for each PC component - this is to add immersive learning for the user
var descriptions = {
	"CPU": "Executes instructions and performs calculations to run programs.",
	"RAM": "Temporarily stores data that the processor needs to access quickly.",
	"SSD": "Stores files, applications and the operating system, even when powered off.",
	"CPU Cooler": "Removes heat from the processor to prevent overheating.",
	"GPU": "Processes graphics and renders images, videos and 3D environments.",
	"Motherboard": "Connects computer components and allows them to communicate.",
	"PSU": "Converts electricity into the power required by computer components.",
	"PC Case": "Houses and protects the internal components of the computer.",
	"Glass Panel": "Protects internal components while keeping them visible."
}


# when a component is picked up, display its name and description
func setup(component: Node3D, component_name: String) -> void:
	target = component

	title_label.text = component_name
	description_label.text = descriptions.get(
		component_name,
		"No description available."
	)



# Update the position + rotation of the bubble every frame
func _process(_delta: float) -> void:
	# Get rid of the bubble when there is nothing being picked up
	if not is_instance_valid(target):
		queue_free()
		return



	# Transform the bubbles position 30 cm above the component
	global_position = target.global_position + Vector3(0, 0.30, 0)

	var camera = get_viewport().get_camera_3d()


	# Rotate the bubble so that it aligns with the users headset
	if is_instance_valid(camera):
		if global_position.distance_to(camera.global_position) > 0.01:
			look_at(camera.global_position, Vector3.UP, true)