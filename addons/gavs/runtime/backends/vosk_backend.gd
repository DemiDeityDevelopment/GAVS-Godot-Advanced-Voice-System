class_name GAVSVoskBackend
extends GAVSSpeechBackend
## Offline speech recognition with Vosk (https://alphacephei.com/vosk).
## Uses the GAVSVosk GDExtension in addons/gavs/bin/. By default the
## recognizer only listens for the words of the voice commands (grammar
## mode), which makes command recognition fast and accurate.

const Settings := preload("res://addons/gavs/runtime/gavs_settings.gd")

## Restrict recognition to the command phrases (recommended for commands).
var use_command_grammar: bool = ProjectSettings.get_setting(Settings.VOSK_COMMAND_GRAMMAR, Settings.DEFAULT_VOSK_COMMAND_GRAMMAR)
## Words recognized with a lower confidence (0..1) are replaced by [unk].
## Raise it if commands trigger by mistake, lower it if they are missed.
var min_confidence: float = ProjectSettings.get_setting(Settings.VOSK_MIN_CONFIDENCE, Settings.DEFAULT_VOSK_MIN_CONFIDENCE)

var _vosk: Object
var _running := false
var _phrases := PackedStringArray()
var _last_partial := ""


func needs_microphone() -> bool:
	return true


func set_command_phrases(phrases: PackedStringArray) -> void:
	_phrases = phrases
	if _vosk != null and _vosk.is_model_loaded() and use_command_grammar:
		_vosk.set_grammar(_build_grammar())


func initialize() -> bool:
	_running = false
	if _vosk != null and _vosk.is_model_loaded():
		_running = _vosk.start(get_sample_rate(), _build_grammar() if use_command_grammar else "")
		return _running
	if not ClassDB.class_exists(&"GAVSVosk"):
		error.emit("GAVS: GDExtension GAVSVosk not loaded (addons/gavs/bin/gavs.gdextension).")
		return false
	_vosk = ClassDB.instantiate(&"GAVSVosk")
	if not _vosk.load_library(_library_path()):
		error.emit("GAVS: Vosk library could not be loaded: %s" % _library_path())
		return false
	_vosk.set_log_level(-1)
	var model_path := Settings.get_vosk_model_path()
	var model_dir := ProjectSettings.globalize_path(model_path)
	if not DirAccess.dir_exists_absolute(model_dir):
		error.emit("GAVS: Vosk model folder not found: %s" % model_path)
		return false
	if not _vosk.load_model(model_dir):
		error.emit("GAVS: Vosk model could not be loaded: %s" % model_path)
		return false
	_running = _vosk.start(get_sample_rate(), _build_grammar() if use_command_grammar else "")
	return _running


func push_audio(samples: PackedFloat32Array) -> void:
	if not _running:
		return
	if _vosk.accept_audio(samples):
		_last_partial = ""
		var text := _filter_by_confidence(_vosk.get_result())
		if not text.is_empty():
			final_result.emit(text)
	else:
		var partial := _parse(_vosk.get_partial_result(), "partial")
		if partial != _last_partial:
			_last_partial = partial
			partial_result.emit(partial)


func shutdown() -> void:
	_running = false
	_vosk = null


## Words of the command phrases that the loaded model does not know.
func get_unknown_words() -> PackedStringArray:
	var unknown := PackedStringArray()
	if _vosk == null or not _vosk.is_model_loaded():
		return unknown
	for phrase in _phrases:
		for word in phrase.split(" ", false):
			if not _vosk.has_word(word) and not unknown.has(word):
				unknown.append(word)
	return unknown


func _build_grammar() -> String:
	var known := PackedStringArray()
	var unknown := get_unknown_words()
	for phrase in _phrases:
		var ok := true
		for word in phrase.split(" ", false):
			if unknown.has(word):
				ok = false
		if ok and not known.has(phrase):
			known.append(phrase)
	if not unknown.is_empty():
		push_warning("GAVS: the Vosk model does not know these words, they cannot be recognized: %s" % ", ".join(unknown))
	var list: Array = Array(known)
	list.append("[unk]") # Everything else.
	return JSON.stringify(list)


static func _library_path() -> String:
	var file := "libvosk.dll"
	if OS.has_feature("editor"):
		return ProjectSettings.globalize_path("res://addons/gavs/bin/windows/".path_join(file))
	# Exported game: GDExtension dependencies are copied next to the executable.
	return OS.get_executable_path().get_base_dir().path_join(file)


## Builds the result text, replacing uncertain words by [unk].
func _filter_by_confidence(json: String) -> String:
	var data: Variant = JSON.parse_string(json) if not json.is_empty() else null
	if not data is Dictionary:
		return ""
	if not data.has("result"):
		return str(data.get("text", "")).strip_edges()
	var words := PackedStringArray()
	for entry: Dictionary in data["result"]:
		var word := str(entry.get("word", ""))
		words.append(word if float(entry.get("conf", 0.0)) >= min_confidence else "[unk]")
	return " ".join(words)


static func _parse(json: String, key: String) -> String:
	if json.is_empty():
		return ""
	var data: Variant = JSON.parse_string(json)
	if data is Dictionary:
		return str(data.get(key, "")).strip_edges()
	return ""
