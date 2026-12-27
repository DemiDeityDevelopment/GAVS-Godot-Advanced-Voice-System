extends Node
## Runtime singleton of GAVS, available as "GAVSListener" once the plugin is enabled.
##
## Flow:
##   microphone (GAVSMicCapture) -> speech backend (GAVSSpeechBackend)
##   -> recognized text -> matching voice command -> input action pressed
##
## A recognized command is sent through Input.parse_input_event() as an
## InputEventAction, so games react exactly as if a bound key had been
## pressed: Input.is_action_just_pressed(), _input() and _unhandled_input()
## all see it.

const Settings := preload("res://addons/gavs/runtime/gavs_settings.gd")

## Emitted while speech is still being recognized (partial result).
signal partial_result(text: String)
## Emitted when a phrase has been fully recognized.
signal final_result(text: String)
## Emitted when a recognized phrase triggered an input action.
signal command_triggered(action: StringName, text: String)
## Emitted for every fully recognized phrase after the commands were checked.
## triggered_actions is empty if the phrase did not match any command.
signal text_processed(text: String, triggered_actions: Array[StringName])
## Emitted when listening starts or stops.
signal listening_changed(is_listening: bool)
## Emitted when something goes wrong (no microphone, backend missing, ...).
signal error(message: String)

## How long (seconds) a voice command keeps its action pressed.
var press_duration := 0.1

var mic: GAVSMicCapture

var _backend: GAVSSpeechBackend = null
var _listening := false
## Loaded command set (from Project Settings > GAVS > Commands > Command Set).
var command_set: GAVSVoiceCommandSet
## action (StringName) -> Array of normalized phrases (String)
var _commands := {}


func _ready() -> void:
	mic = GAVSMicCapture.new()
	mic.name = "MicCapture"
	add_child(mic)
	mic.audio_chunk.connect(_on_audio_chunk)
	var loaded := Settings.load_command_set()
	if loaded != null:
		load_command_set(loaded)


# --- Backend -----------------------------------------------------------------

func set_backend(backend: GAVSSpeechBackend) -> void:
	if _backend != null:
		stop_listening()
		_backend.partial_result.disconnect(_on_partial_result)
		_backend.final_result.disconnect(_on_final_result)
		_backend.error.disconnect(_on_backend_error)
		_backend.shutdown()
	_backend = backend
	if _backend != null:
		_backend.partial_result.connect(_on_partial_result)
		_backend.final_result.connect(_on_final_result)
		_backend.error.connect(_on_backend_error)
		_backend.set_command_phrases(get_all_phrases())


func get_backend() -> GAVSSpeechBackend:
	return _backend


# --- Listening ---------------------------------------------------------------

func is_listening() -> bool:
	return _listening


func start_listening() -> void:
	if _listening:
		return
	if _backend == null:
		set_backend(GAVSVoskBackend.new()) # Default backend.
	if not _backend.initialize():
		error.emit("GAVS: speech backend could not be initialized.")
		return
	mic.target_sample_rate = _backend.get_sample_rate()
	if _backend.needs_microphone() and not mic.start():
		error.emit("GAVS: microphone could not be started.")
		return
	_listening = true
	listening_changed.emit(true)


func stop_listening() -> void:
	if not _listening:
		return
	mic.stop()
	_listening = false
	listening_changed.emit(false)


# --- Voice commands ----------------------------------------------------------

## Replaces all commands with the ones of the given set.
func load_command_set(cmd_set: GAVSVoiceCommandSet) -> void:
	command_set = cmd_set
	_commands.clear()
	if cmd_set == null:
		_update_backend_phrases()
		return
	for command in cmd_set.commands:
		if command != null:
			add_command(command.action, command.text)
	_update_backend_phrases()


## Links a spoken word or phrase to an input action (in addition to existing
## links). The action must exist in the Input Map.
func add_command(action: StringName, text: String) -> void:
	var phrase := _normalize(text)
	if action == &"" or phrase.is_empty():
		return
	if not _commands.has(action):
		_commands[action] = []
	if not (_commands[action] as Array).has(phrase):
		_commands[action].append(phrase)
		_update_backend_phrases()


## All phrases of all commands.
func get_all_phrases() -> PackedStringArray:
	var all := PackedStringArray()
	for action: StringName in _commands:
		for phrase: String in _commands[action]:
			if not all.has(phrase):
				all.append(phrase)
	return all


## Handles text as if it had been recognized by the backend (final result).
## Useful for testing, chat input or accessibility.
func submit_text(text: String) -> void:
	_on_final_result(text)


## Phrases currently linked to an action.
func get_command_phrases(action: StringName) -> Array:
	return _commands.get(action, [])


func remove_command(action: StringName) -> void:
	_commands.erase(action)
	_update_backend_phrases()


func _update_backend_phrases() -> void:
	if _backend != null:
		_backend.set_command_phrases(get_all_phrases())


## Finds every command whose phrase occurs in text and presses its action.
## Returns the triggered actions. Called automatically for every final result.
func process_text(text: String) -> Array[StringName]:
	var triggered: Array[StringName] = []
	var words := " %s " % _normalize(text)
	for action: StringName in _commands:
		for phrase: String in _commands[action]:
			if phrase != "" and words.contains(" %s " % phrase):
				trigger_action(action)
				command_triggered.emit(action, text)
				triggered.append(action)
				break
	return triggered


## Presses an input action like a key would: pressed now, released after
## press_duration seconds.
func trigger_action(action: StringName) -> void:
	if not InputMap.has_action(action):
		error.emit("GAVS: input action '%s' does not exist." % action)
		return
	_send_action(action, true)
	await get_tree().create_timer(press_duration, true, false, true).timeout
	_send_action(action, false)


func _send_action(action: StringName, pressed: bool) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = pressed
	event.strength = 1.0 if pressed else 0.0
	Input.parse_input_event(event)


static func _normalize(text: String) -> String:
	var out := ""
	for c in text.to_lower():
		# Keep letters (incl. umlauts) and digits, everything else becomes a space.
		if c == " " or c.is_valid_identifier() or c.is_valid_int():
			out += c
		else:
			out += " "
	return " ".join(out.split(" ", false))


# --- Callbacks ---------------------------------------------------------------

func _on_audio_chunk(samples: PackedFloat32Array) -> void:
	if _listening and _backend != null:
		_backend.push_audio(samples)


func _on_partial_result(text: String) -> void:
	partial_result.emit(text)


func _on_final_result(text: String) -> void:
	final_result.emit(text)
	text_processed.emit(text, process_text(text))


func _on_backend_error(message: String) -> void:
	error.emit(message)
