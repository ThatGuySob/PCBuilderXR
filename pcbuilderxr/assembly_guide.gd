extends Node3D

@onready var step_label: Label3D = $StepLabel
@onready var title_label: Label3D = $TitleLabel
@onready var instruction_label: Label3D = $InstructionLabel
@onready var progress_label: Label3D = $ProgressLabel

var current_step: int = 0

var installed_components: Dictionary = {}

var steps = [
	{
		"title": "Install the CPU",
		"instruction": "Place the CPU into the CPU socket on the motherboard.",
		"required": {"CPU": 1}
	},
	{
		"title": "Install the RAM",
		"instruction": "Insert all four RAM sticks into the memory slots.",
		"required": {"RAM": 4}
	},
	{
		"title": "Install the SSD",
		"instruction": "Place the SSD into the M.2 slot on the motherboard.",
		"required": {"SSD": 1}
	},
	{
		"title": "Install the CPU cooler",
		"instruction": "Place the cooler directly above the CPU.",
		"required": {"CPU Cooler": 1}
	},
	{
		"title": "Install the GPU",
		"instruction": "Insert the graphics card into the PCIe slot.",
		"required": {"GPU": 1}
	},
	{
		"title": "Assemble the PC",
		"instruction": "Install the motherboard and power supply inside the case.",
		"required": {"Motherboard": 1, "PSU": 1}
	},
	{
		"title": "Close the case",
		"instruction": "Attach the glass panel to the side of the case.",
		"required": {"Glass Panel": 1}
	}
]


func _ready() -> void:
	for component in get_tree().get_nodes_in_group("grabbable"):
		if component.has_signal("component_installed"):
			component.component_installed.connect(
				_on_component_installed
			)

	update_screen()


func _on_component_installed(component_name: String) -> void:
	installed_components[component_name] = \
		installed_components.get(component_name, 0) + 1

	print("Guide detected installation: ", component_name)

	while current_step < steps.size():
		if not is_step_complete():
			break

		current_step += 1

	update_screen()


func is_step_complete() -> bool:
	var required = steps[current_step]["required"]

	for component_name in required:
		var count = installed_components.get(component_name, 0)

		if count < required[component_name]:
			return false

	return true


func update_screen() -> void:
	if current_step >= steps.size():
		step_label.text = "ALL STEPS COMPLETED"
		title_label.text = "Congratulations!"
		instruction_label.text = "You have successfully assembled your PC."
		progress_label.text = "100% Complete"

		title_label.modulate = Color.GREEN
		progress_label.modulate = Color.GREEN

		return

	var step = steps[current_step]

	step_label.text = "STEP %d OF %d" % [
		current_step + 1,
		steps.size()
	]

	title_label.text = step["title"]
	instruction_label.text = step["instruction"]

	var progress_text = []

	for component_name in step["required"]:
		var count = installed_components.get(component_name, 0)
		var total = step["required"][component_name]

		progress_text.append(
			"%s: %d/%d" % [
				component_name,
				mini(count, total),
				total
			]
		)

	progress_label.text = "\n".join(progress_text)

func reset_guide() -> void:
	current_step = 0
	installed_components.clear()

	title_label.modulate = Color.WHITE
	progress_label.modulate = Color.WHITE

	update_screen()

func can_install(component_name: String) -> bool:
	if current_step >= steps.size():
		return false

	var required = steps[current_step]["required"]

	if not required.has(component_name):
		return false

	var count = installed_components.get(component_name, 0)

	return count < required[component_name]
