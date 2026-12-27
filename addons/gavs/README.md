# GAVS - Godot Advanced Voice System

Voice input plugin for Godot 4. Spoken phrases press Input Map actions, so a
game reacts to a voice command exactly like to a key press. Speech is
recognized offline with Vosk, through GAVS's own GDExtension (no other plugin
needed). Work in progress: Windows x86_64 only for now.

## Installation

1. Copy `addons/gavs/` into your project's `addons/` folder.
2. Enable "GAVS - Godot Advanced Voice System" under Project > Project Settings > Plugins.

Enabling the plugin
- registers the singleton `GAVSListener`,
- adds the project setting **GAVS > Commands > Command Set** (path of a `GAVSVoiceCommandSet` resource, default `res://addons/gavs/default_voice_commands.tres`),
- adds every input action used in that command set to the Input Map (no key bound),
- turns on microphone input (`audio/driver/enable_input`).

Disabling it removes the singleton and every voice action that still has no key bound.

## Voice commands

Commands are resources:

- `GAVSVoiceCommand`: one input `action` + one `text` (e.g. `voice_doom` + "doom")
- `GAVSVoiceCommandSet`: `commands`, an array of `GAVSVoiceCommand`

To use your own: create a new `GAVSVoiceCommandSet` resource (FileSystem > New Resource),
add commands, then select it in Project Settings > GAVS > Commands > Command Set.
For several words per action, add one command per word. The text has to be
spoken as whole word(s); case and punctuation are ignored.

Use the actions like any other input action:

```gdscript
func _unhandled_input(event):
    if event.is_action_pressed("voice_doom"):
        cast_doom()
```

Start listening (uses the Vosk backend by default):

```gdscript
GAVSListener.start_listening()
```

Vosk settings (Project Settings > GAVS > Vosk):
- `model_path`: folder of the Vosk model (default: small German model in `models/`)
- `only_command_words`: only listen for the command words (fast, fewer false triggers); off = free speech
- `min_confidence`: words below this confidence become `[unk]`

Typed text can be handled like speech with `GAVSListener.submit_text("Doom!")`.

Testing without speech recognition:

```gdscript
var backend := GAVSTextBackend.new()
GAVSListener.set_backend(backend)
GAVSListener.start_listening()
backend.simulate("Doom!")   # presses voice_doom for 0.1 s
```

Signals of `GAVSListener`: `partial_result`, `final_result`, `text_processed(text, triggered_actions)`,
`command_triggered(action, text)`, `listening_changed`, `error`.

## Structure

- `plugin.cfg`, `plugin.gd`: editor plugin (autoload, setting, input actions, mic setting)
- `default_voice_commands.tres`: default command set
- `resources/voice_command.gd`, `resources/voice_command_set.gd`: command resources
- `runtime/gavs_listener.gd`: singleton `GAVSListener` (signals, listening, text -> action)
- `runtime/gavs_settings.gd`: project setting names, loads the command set
- `runtime/capture/mic_capture.gd`: `GAVSMicCapture`, microphone to 16 kHz mono
- `runtime/backends/speech_backend.gd`: `GAVSSpeechBackend`, base class for backends
- `runtime/backends/vosk_backend.gd`: `GAVSVoskBackend`, offline recognition with Vosk
- `bin/gavs.gdextension`, `bin/windows/`: GDExtension `GAVSVosk` (source in `src/` of the repository) and the Vosk library
- `models/`: Vosk models (not in git)
- `runtime/backends/text_backend.gd`: `GAVSTextBackend`, test backend (typed text instead of speech)

## Building the GDExtension

From the repository root (needs Python, SCons and a C++ compiler; godot-cpp tag
`godot-4.5-stable` in `thirdparty/godot-cpp`):

```
scons platform=windows target=template_debug
scons platform=windows target=template_release
```

Then copy `libvosk.dll` and its runtime DLLs from the Vosk release
(vosk-win64-0.3.45) into `addons/gavs/bin/windows/`, and a model from
https://alphacephei.com/vosk/models into `addons/gavs/models/`.

## License

MIT, see `LICENSE`. Third-party components: see `THIRD_PARTY_NOTICES.md`.
