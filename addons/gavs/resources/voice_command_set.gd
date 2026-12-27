@tool
class_name GAVSVoiceCommandSet
extends Resource
## A list of voice commands. GAVSListener loads the set that is configured in
## Project Settings > GAVS > Commands > Command Set.

@export var commands: Array[GAVSVoiceCommand] = []


## All different input actions used by this set.
func get_actions() -> Array[StringName]:
	var actions: Array[StringName] = []
	for command in commands:
		if command != null and command.action != &"" and not actions.has(command.action):
			actions.append(command.action)
	return actions
