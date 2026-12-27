class_name GAVSMicCapture
extends Node
## Records the default microphone and hands out mono audio at a fixed sample
## rate (16 kHz by default), ready for a speech-to-text backend.
##
## How it works: an AudioStreamPlayer plays an AudioStreamMicrophone into a
## muted bus that carries an AudioEffectCapture. Every frame the captured
## stereo samples are mixed to mono, resampled and emitted with audio_chunk.
## Requires the project setting audio/driver/enable_input = true (the GAVS
## plugin sets it when it is enabled).

## Mono samples (-1.0 .. 1.0) at target_sample_rate.
signal audio_chunk(samples: PackedFloat32Array)

const BUS_NAME := "GAVSCapture"

@export var target_sample_rate := 16000

## Loudness of the last chunk (peak, 0.0 .. 1.0). Handy for level meters.
var level := 0.0

var _player: AudioStreamPlayer
var _capture: AudioEffectCapture
var _resample_pos := 0.0
var _last_sample := 0.0


func is_capturing() -> bool:
	return _player != null and _player.playing


func start() -> bool:
	if is_capturing():
		return true
	if not ProjectSettings.get_setting("audio/driver/enable_input", false):
		push_error("GAVS: microphone input is disabled. Enable 'audio/driver/enable_input' in the project settings.")
		return false
	_capture = _ensure_bus()
	_capture.clear_buffer()
	if _player == null:
		_player = AudioStreamPlayer.new()
		_player.stream = AudioStreamMicrophone.new()
		_player.bus = BUS_NAME
		add_child(_player)
	_resample_pos = 0.0
	_player.play()
	return true


func stop() -> void:
	if _player != null:
		_player.stop()
	level = 0.0


func _process(_delta: float) -> void:
	if not is_capturing():
		return
	var frames := _capture.get_frames_available()
	if frames <= 0:
		return
	var stereo := _capture.get_buffer(frames)
	var chunk := _to_mono_resampled(stereo, AudioServer.get_mix_rate())
	if not chunk.is_empty():
		audio_chunk.emit(chunk)


func _to_mono_resampled(stereo: PackedVector2Array, source_rate: float) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	var step := source_rate / float(target_sample_rate)
	var peak := 0.0
	# Linear interpolation between the previous and the current input sample.
	# _resample_pos is the position of the next output sample relative to the
	# start of this buffer; the remainder is carried over to the next call.
	var count := stereo.size()
	while _resample_pos < count:
		var i := int(_resample_pos)
		var t := _resample_pos - i
		var a := _last_sample if i == 0 else _mono(stereo[i - 1])
		var b := _mono(stereo[i])
		var s := lerpf(a, b, t)
		out.append(s)
		peak = maxf(peak, absf(s))
		_resample_pos += step
	_resample_pos -= count
	if count > 0:
		_last_sample = _mono(stereo[count - 1])
	level = peak
	return out


static func _mono(frame: Vector2) -> float:
	return (frame.x + frame.y) * 0.5


func _ensure_bus() -> AudioEffectCapture:
	var idx := AudioServer.get_bus_index(BUS_NAME)
	if idx == -1:
		idx = AudioServer.bus_count
		AudioServer.add_bus(idx)
		AudioServer.set_bus_name(idx, BUS_NAME)
		AudioServer.set_bus_mute(idx, true) # Do not play the mic back.
	for e in AudioServer.get_bus_effect_count(idx):
		var effect := AudioServer.get_bus_effect(idx, e)
		if effect is AudioEffectCapture:
			return effect
	var capture := AudioEffectCapture.new()
	AudioServer.add_bus_effect(idx, capture)
	return capture
