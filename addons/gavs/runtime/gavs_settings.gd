@tool
extends RefCounted
## Names and defaults of the GAVS project settings.

## Path of the GAVSVoiceCommandSet resource the listener loads.
const COMMAND_SET := "gavs/commands/command_set"
const DEFAULT_COMMAND_SET := "res://addons/gavs/default_voice_commands.tres"

## Folder of the Vosk model.
const VOSK_MODEL_PATH := "gavs/vosk/model_path"
const DEFAULT_VOSK_MODEL_PATH := "res://addons/gavs/models/vosk-model-small-de-0.15"

## Only listen for the command words (fast, accurate). Off = free speech.
const VOSK_COMMAND_GRAMMAR := "gavs/vosk/only_command_words"
const DEFAULT_VOSK_COMMAND_GRAMMAR := true
## Words below this confidence (0..1) are replaced by [unk].
const VOSK_MIN_CONFIDENCE := "gavs/vosk/min_confidence"
const DEFAULT_VOSK_MIN_CONFIDENCE := 0.8


static func get_command_set_path() -> String:
	return ProjectSettings.get_setting(COMMAND_SET, DEFAULT_COMMAND_SET)


static func get_vosk_model_path() -> String:
	return ProjectSettings.get_setting(VOSK_MODEL_PATH, DEFAULT_VOSK_MODEL_PATH)


static func load_command_set() -> GAVSVoiceCommandSet:
	var path := get_command_set_path()
	if path.is_empty() or not ResourceLoader.exists(path):
		push_warning("GAVS: command set '%s' not found." % path)
		return null
	var res := load(path)
	if res is GAVSVoiceCommandSet:
		return res
	push_warning("GAVS: '%s' is not a GAVSVoiceCommandSet." % path)
	return null
