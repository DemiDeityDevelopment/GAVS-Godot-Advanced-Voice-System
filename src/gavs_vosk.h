// GAVSVosk: thin Godot wrapper around one Vosk model + recognizer.
#pragma once

#include <godot_cpp/classes/ref_counted.hpp>
#include <godot_cpp/variant/packed_float32_array.hpp>
#include <godot_cpp/variant/string.hpp>

#include <vector>

struct VoskModel;
struct VoskRecognizer;

namespace godot {

class GAVSVosk : public RefCounted {
	GDCLASS(GAVSVosk, RefCounted)

	VoskModel *model = nullptr;
	VoskRecognizer *recognizer = nullptr;
	std::vector<short> buffer;

	void free_recognizer();
	void free_model();

protected:
	static void _bind_methods();

public:
	static bool load_library(const String &p_absolute_path);
	static bool is_library_loaded();
	static void set_log_level(int p_level);

	bool load_model(const String &p_absolute_path);
	bool is_model_loaded() const;
	bool has_word(const String &p_word) const;

	bool start(float p_sample_rate, const String &p_grammar_json);
	void set_grammar(const String &p_grammar_json);
	bool accept_audio(const PackedFloat32Array &p_samples);
	String get_result();
	String get_partial_result();
	String get_final_result();
	void reset();

	~GAVSVosk();
};

} // namespace godot
