@tool
class_name GAVSVoiceCommand
extends Resource
## One voice command: when text is spoken, action is pressed like a key.

## Input action from the Input Map (Project Settings > Input Map).
@export_custom(PROPERTY_HINT_INPUT_NAME, "show_builtin,loose_mode") var action: StringName
## Word or phrase that triggers the action, e.g. "doom". Case and
## punctuation are ignored; it must be spoken as whole word(s).
@export var text: String


func _init(p_action: StringName = &"", p_text: String = "") -> void:
	action = p_action
	text = p_text
