@tool
extends EditorPlugin
## GAVS - Godot Advanced Voice System
## Editor entry point. When the plugin is enabled it
##   * registers the runtime singleton "GAVSListener",
##   * adds the project setting gavs/commands/command_set,
##   * adds every input action used by that command set to the Input Map
##     (without any key bound),
##   * turns on microphone input (audio/driver/enable_input).
## When it is disabled, the singleton is removed again and every voice action
## that still has no event bound is removed from the Input Map.

const AUTOLOAD_NAME := "GAVSListener"
const AUTOLOAD_PATH := "res://addons/gavs/runtime/gavs_listener.gd"
## Autoload names used by older versions of GAVS, removed when found.
const LEGACY_AUTOLOAD_NAMES: Array[String] = ["GAVS"]
const Settings := preload("res://addons/gavs/runtime/gavs_settings.gd")


func _enter_tree() -> void:
	var changed := _register_settings()
	if _add_missing_actions() or changed:
		_save_project_settings()
	if not ProjectSettings.settings_changed.is_connected(_on_settings_changed):
		ProjectSettings.settings_changed.connect(_on_settings_changed)


func _exit_tree() -> void:
	if ProjectSettings.settings_changed.is_connected(_on_settings_changed):
		ProjectSettings.settings_changed.disconnect(_on_settings_changed)


func _enable_plugin() -> void:
	_remove_legacy_autoloads()
	add_autoload_singleton(AUTOLOAD_NAME, AUTOLOAD_PATH)
	_register_settings()
	_add_missing_actions()
	ProjectSettings.set_setting("audio/driver/enable_input", true)
	_save_project_settings()


func _disable_plugin() -> void:
	_remove_legacy_autoloads()
	remove_autoload_singleton(AUTOLOAD_NAME)
	var cmd_set := Settings.load_command_set()
	if cmd_set != null:
		for action in cmd_set.get_actions():
			_remove_input_action_if_unused(action)
	_save_project_settings()


## Adds the GAVS settings. Returns true if a value was added (needs saving).
func _register_settings() -> bool:
	var added := _register_setting(Settings.COMMAND_SET, Settings.DEFAULT_COMMAND_SET, PROPERTY_HINT_FILE, "*.tres,*.res")
	added = _register_setting(Settings.VOSK_MODEL_PATH, Settings.DEFAULT_VOSK_MODEL_PATH, PROPERTY_HINT_DIR, "") or added
	added = _register_setting(Settings.VOSK_COMMAND_GRAMMAR, Settings.DEFAULT_VOSK_COMMAND_GRAMMAR, PROPERTY_HINT_NONE, "") or added
	added = _register_setting(Settings.VOSK_MIN_CONFIDENCE, Settings.DEFAULT_VOSK_MIN_CONFIDENCE, PROPERTY_HINT_RANGE, "0,1,0.01") or added
	return added


# No set_initial_value() on purpose: Godot only writes settings that differ
# from their initial value, and the GAVS paths should always be visible in
# project.godot under [gavs].
func _register_setting(name: String, default: Variant, hint: int, hint_string: String) -> bool:
	var added := false
	if not ProjectSettings.has_setting(name):
		ProjectSettings.set_setting(name, default)
		added = true
	ProjectSettings.set_as_basic(name, true)
	ProjectSettings.add_property_info({
		"name": name,
		"type": typeof(default),
		"hint": hint,
		"hint_string": hint_string,
	})
	return added


## Adds every action of the configured command set that is not in the Input
## Map yet. Returns true if something was added.
func _add_missing_actions() -> bool:
	var cmd_set := Settings.load_command_set()
	if cmd_set == null:
		return false
	var added := false
	for action in cmd_set.get_actions():
		var key := "input/%s" % action
		if not ProjectSettings.has_setting(key):
			ProjectSettings.set_setting(key, {"deadzone": 0.2, "events": []})
			added = true
	return added


func _on_settings_changed() -> void:
	# The user may have picked a different command set.
	if _add_missing_actions():
		_save_project_settings()


func _remove_legacy_autoloads() -> void:
	for legacy in LEGACY_AUTOLOAD_NAMES:
		if ProjectSettings.has_setting("autoload/%s" % legacy):
			remove_autoload_singleton(legacy)


func _remove_input_action_if_unused(action: StringName) -> void:
	var key := "input/%s" % action
	if not ProjectSettings.has_setting(key):
		return
	var value: Variant = ProjectSettings.get_setting(key)
	if value is Dictionary and (value.get("events", []) as Array).is_empty():
		ProjectSettings.set_setting(key, null)


func _save_project_settings() -> void:
	var err := ProjectSettings.save()
	if err != OK:
		push_error("GAVS: could not save project settings (error %d)." % err)
