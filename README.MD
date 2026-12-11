PC Builder XR
Name: Bartek Sobiegraj
Student Number: C23398751
Class Group: TU857

Video:
Video: https://youtu.be/nhEsdo4LBTA
[![YouTube](http://img.youtu.be/nhEsdo4LBTA/0.jpg)](https://www.youtu.be/nhEsdo4LBTA)

# Description of the project

PC Builder XR is an educational extended reality experience that was developed in Godot for the Quest 3. It's purpose is to teach users that are new to computers and would like to order and assemble one themself.

The new learner will be shown a virtual workbench that's filled with the essential computer components in their own surroundings using meta quest pass-through. They can then pick up said components, rotate them, and examine them. Each component has a label that identifies them as well as a bubble of information that spawns upon pick up.

On the left hand-side of the learner is an instruction screen that will guide the learner through 7 simple assembly steps. Components will be assembled per each step and cannot be done before completing the current one. When a component is installed correctly, the user is presented with visual and audio feedback.

The project focuses on identifying components and learning the basic assembly sequence rather than simulating every detail of building a real computer. Screws, cables, electrical connections and boot testing are outside its scope.
The project focuses mainly on identifying components and learning the basic assembly process, this process does exclude things like screws and cables due to the many variations of existing components available nowadays.

# Instructions for use

Instructions
1. Launch the application on a Quest with hand tracking enabled.
2. Stand or sit comfortably, the bench will adjust the height with accordance to you
3. Touch any component with your finger and pinch your index finger and thumb to pick it up, there's an indication on on the wrist for when the user is pinching or not.
4. Move and rotate your hand to examine the component. Read the information displayed above it.
5. Follow the instruction screen and release the component near its correct socket to install it.
6. Complete the following stages in order:
   Step	Task
   1	Install the CPU.
   2	Install all four RAM sticks.
   3	Install the M.2 SSD.
   4	Install the CPU cooler.
   5	Install the GPU.
   6	Install the motherboard and PSU inside the case.
   7	Attach the glass side panel.
7. If a component falls out of reach, touch the Recover Items button. Repeat if multiple items are missing.
8. Once all stages are completed, the instruction screen displays a completion message.
9. Touch Restart to reset the assembly and try again.


# How it works

The project uses hands a basis for hand tracking and gesture detection which was provided by Godó Hands. The finger-tip detects nearby objects that can be grabbed. When the index pinch is detected, the component stores its self as a transform relative to the hand. It's position and rotation update with the users hand, this allows for the learner to use it naturally.

Physics are disabled while grabbing and get restored when released.

Components all share the same script - pc_component.gd script to be exact and reusable scenes. Each component has an exported name, socket grou and snap distance. When an item is grabbed and released, the script searches for its nearest available socket, if viable it connects it within a certain distance upon release. this is all done through a marker3d snap point. 

All components use rigid bodies and collision shapes. While developing, the components had the tendency to start bouncing or freak out when touching the work bench. An alignment system was introduced to fix this , it compares the local face directions with the downward direction using dot products, then uses a quaternion to rotate to the closest face to the table, the component is then aligned and frozen until its grabbed again. This fixes the issue and keeps the physics realistic enough for a proper user experience.

While the learner is going through the experience, the instruction assembly guide signals and tracks where the user is currently at, it only moves onto the next step when all previous requirements were met, if the user tries to install anything that they shouldn't, they're prompted that they need to finish they're current step. this is accompanied with tween fade installation feedback and audtiostreamplayer3d for successful audio.

The recovery button returns one item that has fallen at a time, if the user drops something its teleported to the work bench recovery point. The restart button works similarly but instead returns the components to their original parents and transforms any sockets, groups and the assembly guide. Originally, when this was implemented, it made the gesture recognition no longer work.

Development and testing was done on the Quest 3. it features grabbing, rotation, snapping, dependencies, progress, recovery, alignment, and restarting while making sure to keep the hand tracking.



# List of classes/assets in the project
| Class/asset | Source |
|-----------|-----------|
| `pc_component.gd` | Self written |
| `assembly_guide.gd` | Self written |
| `component_info.gd` | Self written |
| `recover_button.gd` | Self written |
| `restart_button.gd` | Self written |
| `hand.gd` | Modified from [Godó Hands](https://github.com/skooter500/hands) |
| `pc_builder_xr.tscn` | Modified from [Godó Hands](https://github.com/skooter500/hands) |
| `cpu.tscn` | Self created using Godot primitives |
| `ram.tscn` | Self created using Godot primitives |
| `ssd.tscn` | Self created using Godot primitives |
| `cooler.tscn` | Self created using Godot primitives |
| `gpu.tscn` | Self created using Godot primitives |
| `case.tscn` | Self created scene using an imported model |
| `psu.tscn` | Self created scene using an imported model |
| `panel.tscn` | Modified from the imported PC case model |
| Motherboard model | Self created using Godot primitives |
| CPU socket | Self created |
| RAM sockets | Self created |
| SSD socket | Self created |
| GPU socket | Self created |
| CPU cooler socket | Self created |
| Motherboard socket | Self created |
| PSU socket | Self created |
| Glass panel socket | Self created |
| Instruction screen | Self created using Godot UI and 3D nodes |
| `component_info.tscn` | Self created |
| Component labels | Self created |
| Installation feedback labels | Self created |
| Recovery button | Self created |
| Restart button | Self created |
| Workbench model | From [InnerScene](https://www.innerscene.com/tools/library/3d-parts/trade-160-commercial-workbench-eb987083) |
| PC case model | From [Grab3D](https://grab3d.com/models/electronics/pc-case/) |
| PSU model | From [Grab3D](https://grab3d.com/models/electronics/power-supply-unit/) ||
| Glass panel model | Modified from [Grab3D PC Case](https://grab3d.com/models/electronics/pc-case/) |
| Godot plushie | From [Godó Hands](https://github.com/skooter500/hands), modified to support physics |
| Installation sound effect | [Kenney](https://kenney.nl/assets/interface-sounds) |
| Hand models | From [Godó Hands](https://github.com/skooter500/hands) |
| Godot XR Tools | From [Godot XR Tools](https://github.com/GodotVR/godot-xr-tools) |
| Godot OpenXR Vendors | From [Godot OpenXR Vendors](https://github.com/GodotVR/godot_openxr_vendors) |
| Debug Draw 3D | From [Debug Draw 3D](https://github.com/DmitriySalnikov/godot_debug_draw_3d) |
| OpenXR action map | From [Godó Hands](https://github.com/skooter500/hands) |
| Project configuration | Modified from [Godó Hands](https://github.com/skooter500/hands) |

# References
- Bryan Duggan, XR26 course repository and Godó Hands..
- Godot documentation.
- Godot OpenXR Vendors.
- Godot XR Tools.
- Godot Hand Pose Detector.
- InnerScene workbench model.
- Grab3D PC case model.

# What I am most proud of in the assignment

I am most proud of getting the complete assembly process working using hand tracking on the Quest 3. The same component system supports all computer parts through a shared script, and the learner can easily assemble them in a structured sequence without using controllers.

I'm also proud of the fact that i got the physics to not freak out as that was a major problem during the development process. 

# What I learned

This project helped me develop my understanding of XR development in Godot, particularly hand tracking, gesture detection, rigid bodies, collision layers and masks, local and global transforms, and reusable scenes. I also gained experience using signals to communicate between components and the assembly guide, and tweens to provide visual feedback.

# Proposal submitted earlier can go here:

XRproject

My idea for this project is to create a walkthrough experience of building a pc, it will start with proper handling, precautions, and move to assembly with proper management, the user will be able to interact with different components like ram, CPU, GPU, PSU, motherboard and case.
