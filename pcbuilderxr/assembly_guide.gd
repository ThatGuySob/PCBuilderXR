extends Node3D

# References labels that are on the instruction screen
@onready var step_label: Label3D = $StepLabel
@onready var title_label: Label3D = $TitleLabel
@onready var instruction_label: Label3D = $InstructionLabel
@onready var progress_label: Label3D = $ProgressLabel


# This allows the screen to keep track of the current step
var current_step: int = 0



# Store the number "regardless of which componenet" of installed components
var installed_components: Dictionary = {}


# Defines the steps, instructions and required components - this changes for each time the user finishes a step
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



# Connect the installation signals (from sockets) from all components that can be grabbed
func _ready() -> void:
	for component in get_tree().get_nodes_in_group("grabbable"):
		if component.has_signal("component_installed"):
			component.component_installed.connect(
				_on_component_installed
			)

	update_screen()




# Update the component count for when a component is installed
func _on_component_installed(component_name: String) -> void:
	installed_components[component_name] = \
		installed_components.get(component_name, 0) + 1

	print("Guide detected installation: ", component_name)

	# Move to the next step once the current one is finished
	while current_step < steps.size():
		if not is_step_complete():
			break

		current_step += 1

	update_screen()



# Checks if all components for the current step are installed, if so allow the screen to move to the next step
func is_step_complete() -> bool:
	var required = steps[current_step]["required"]

	for component_name in required:
		var count = installed_components.get(component_name, 0)

		if count < required[component_name]:
			return false

	return true





# Update the information that is currently shown on the instruction screen
func update_screen() -> void:
	# Completion message for when all steps are finished - Congratulation message for the learner
	if current_step >= steps.size():
		step_label.text = "ALL STEPS COMPLETED"
		title_label.text = "Congratulations!"
		instruction_label.text = "You have successfully assembled your PC."
		progress_label.text = "100% Complete"

		title_label.modulate = Color.GREEN
		progress_label.modulate = Color.GREEN

		return


	# Retrieve instructions for current step
	var step = steps[current_step]

	step_label.text = "STEP %d OF %d" % [
		current_step + 1,
		steps.size()
	]

	title_label.text = step["title"]
	instruction_label.text = step["instruction"]

	var progress_text = []



	# show how many components have been installed for the current step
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


# Reset the progress and add the original label colour back
func reset_guide() -> void:
	current_step = 0
	installed_components.clear()

	title_label.modulate = Color.WHITE
	progress_label.modulate = Color.WHITE

	update_screen()



# Check when a component can be installed during the current step
func can_install(component_name: String) -> bool:
	if current_step >= steps.size():
		return false

	var required = steps[current_step]["required"]


	# Makes sure that components cant be installed in the wrong order
	if not required.has(component_name):
		return false

	var count = installed_components.get(component_name, 0)

	# Disables components from being installed when not needed
	return count < required[component_name]