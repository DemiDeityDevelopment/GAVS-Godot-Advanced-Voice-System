# Third-party components

GAVS itself is MIT licensed (see LICENSE). It ships or uses:

| Component | Where | License |
|---|---|---|
| Vosk API 0.3.45 (alphacep) | `bin/windows/libvosk.dll` | Apache-2.0, https://github.com/alphacep/vosk-api |
| MinGW-w64 GCC runtime (libstdc++, libgcc, winpthread) | `bin/windows/*.dll` (shipped with Vosk) | GPLv3 with GCC Runtime Library Exception / MIT-style (winpthread) |
| Vosk model vosk-model-small-de-0.15 | `models/` | Apache-2.0, https://alphacephei.com/vosk/models |
| godot-cpp (godot-4.5-stable) | compiled into `libgavs.*` | MIT, https://github.com/godotengine/godot-cpp |
