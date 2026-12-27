class_name GAVSTextBackend
extends GAVSSpeechBackend
## Test backend without real speech recognition. Text passed to simulate() is
## reported as if it had been spoken. Useful for testing voice commands until
## a real backend (e.g. Whisper) exists.
##
## Set use_microphone to true to also run the microphone (for level meters);
## the audio is ignored.

var use_microphone := false


func needs_microphone() -> bool:
	return use_microphone


func initialize() -> bool:
	return true


## Reports text as a fully recognized phrase.
func simulate(text: String) -> void:
	final_result.emit(text)
