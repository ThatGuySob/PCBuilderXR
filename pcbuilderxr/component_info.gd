extends Node3D

@onready var title_label: Label3D = $TitleLabel
@onready var description_label: Label3D = $DescriptionLabel

var target: Node3D = null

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


func setup(component: Node3D, component_name: String) -> void:
	target = component

	title_label.text = component_name
	description_label.text = descriptions.get(
		component_name,
		"No description available."
	)


func _process(_delta: float) -> void:
	if not is_instance_valid(target):
		queue_free()
		return

	global_position = target.global_position + Vector3(0, 0.30, 0)

	var camera = get_viewport().get_camera_3d()

	if is_instance_valid(camera):
		if global_position.distance_to(camera.global_position) > 0.01:
			look_at(camera.global_position, Vector3.UP, true)
