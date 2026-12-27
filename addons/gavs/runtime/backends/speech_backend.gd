class_name GAVSSpeechBackend
extends RefCounted
## Base class for all speech-to-text backends (e.g. Whisper, Vosk, cloud API).
## A backend receives mono PCM audio and reports recognized text via its signals.

signal partial_result(text: String)
signal final_result(text: String)
signal error(message: String)


## Sample rate the backend expects, in Hz. Most STT models use 16000.
func get_sample_rate() -> int:
	return 16000


## Whether GAVS has to start the microphone for this backend.
func needs_microphone() -> bool:
	return true


## Receives all phrases of the voice commands (normalized, lower case).
## Backends can use them to restrict recognition to these words.
func set_command_phrases(_phrases: PackedStringArray) -> void:
	pass


## Prepares the backend (load model, open connection, ...). Returns true on success.
func initialize() -> bool:
	return false


## Feeds a chunk of mono audio samples in the range -1.0 .. 1.0.
func push_audio(_samples: PackedFloat32Array) -> void:
	pass


## Releases all resources.
func shutdown() -> void:
	pass
