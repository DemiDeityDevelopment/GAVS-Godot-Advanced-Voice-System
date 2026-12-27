#include "gavs_vosk.h"
#include "vosk_loader.h"

#include <godot_cpp/core/class_db.hpp>
#include <godot_cpp/variant/utility_functions.hpp>

#include <algorithm>

using namespace godot;

void GAVSVosk::_bind_methods() {
	ClassDB::bind_static_method("GAVSVosk", D_METHOD("load_library", "absolute_path"), &GAVSVosk::load_library);
	ClassDB::bind_static_method("GAVSVosk", D_METHOD("is_library_loaded"), &GAVSVosk::is_library_loaded);
	ClassDB::bind_static_method("GAVSVosk", D_METHOD("set_log_level", "level"), &GAVSVosk::set_log_level);

	ClassDB::bind_method(D_METHOD("load_model", "absolute_path"), &GAVSVosk::load_model);
	ClassDB::bind_method(D_METHOD("is_model_loaded"), &GAVSVosk::is_model_loaded);
	ClassDB::bind_method(D_METHOD("has_word", "word"), &GAVSVosk::has_word);
	ClassDB::bind_method(D_METHOD("start", "sample_rate", "grammar_json"), &GAVSVosk::start);
	ClassDB::bind_method(D_METHOD("set_grammar", "grammar_json"), &GAVSVosk::set_grammar);
	ClassDB::bind_method(D_METHOD("accept_audio", "samples"), &GAVSVosk::accept_audio);
	ClassDB::bind_method(D_METHOD("get_result"), &GAVSVosk::get_result);
	ClassDB::bind_method(D_METHOD("get_partial_result"), &GAVSVosk::get_partial_result);
	ClassDB::bind_method(D_METHOD("get_final_result"), &GAVSVosk::get_final_result);
	ClassDB::bind_method(D_METHOD("reset"), &GAVSVosk::reset);
}

bool GAVSVosk::load_library(const String &p_absolute_path) {
	const char *error = nullptr;
#ifdef _WIN32
	// LoadLibraryEx with an altered search path needs backslashes.
	const String native_path = p_absolute_path.replace("/", "\\");
#else
	const String native_path = p_absolute_path;
#endif
	const gavs::VoskApi *api = gavs::load_vosk(native_path.utf8().get_data(), native_path.wide_string().get_data(), &error);
	if (!api) {
		UtilityFunctions::push_error("GAVS: ", error ? error : "unknown error", " (", p_absolute_path, ")");
		return false;
	}
	return true;
}

bool GAVSVosk::is_library_loaded() {
	return gavs::get_vosk() != nullptr;
}

void GAVSVosk::set_log_level(int p_level) {
	if (const gavs::VoskApi *api = gavs::get_vosk()) {
		api->set_log_level(p_level);
	}
}

bool GAVSVosk::load_model(const String &p_absolute_path) {
	const gavs::VoskApi *api = gavs::get_vosk();
	ERR_FAIL_NULL_V_MSG(api, false, "GAVS: Vosk library not loaded.");
	free_recognizer();
	free_model();
	model = api->model_new(p_absolute_path.utf8().get_data());
	if (!model) {
		UtilityFunctions::push_error("GAVS: could not load Vosk model: ", p_absolute_path);
		return false;
	}
	return true;
}

bool GAVSVosk::is_model_loaded() const {
	return model != nullptr;
}

bool GAVSVosk::has_word(const String &p_word) const {
	const gavs::VoskApi *api = gavs::get_vosk();
	if (!api || !model) {
		return false;
	}
	return api->model_find_word(model, p_word.utf8().get_data()) >= 0;
}

bool GAVSVosk::start(float p_sample_rate, const String &p_grammar_json) {
	const gavs::VoskApi *api = gavs::get_vosk();
	ERR_FAIL_NULL_V_MSG(api, false, "GAVS: Vosk library not loaded.");
	ERR_FAIL_NULL_V_MSG(model, false, "GAVS: no Vosk model loaded.");
	free_recognizer();
	if (p_grammar_json.is_empty()) {
		recognizer = api->recognizer_new(model, p_sample_rate);
	} else {
		recognizer = api->recognizer_new_grm(model, p_sample_rate, p_grammar_json.utf8().get_data());
	}
	if (recognizer) {
		api->recognizer_set_words(recognizer, 1); // Per-word confidence in results.
	}
	return recognizer != nullptr;
}

void GAVSVosk::set_grammar(const String &p_grammar_json) {
	const gavs::VoskApi *api = gavs::get_vosk();
	if (api && recognizer) {
		api->recognizer_set_grm(recognizer, p_grammar_json.utf8().get_data());
	}
}

bool GAVSVosk::accept_audio(const PackedFloat32Array &p_samples) {
	const gavs::VoskApi *api = gavs::get_vosk();
	if (!api || !recognizer || p_samples.is_empty()) {
		return false;
	}
	const int64_t count = p_samples.size();
	buffer.resize(count);
	const float *src = p_samples.ptr();
	for (int64_t i = 0; i < count; i++) {
		buffer[i] = static_cast<short>(std::clamp(src[i], -1.0f, 1.0f) * 32767.0f);
	}
	return api->recognizer_accept_waveform_s(recognizer, buffer.data(), static_cast<int>(count)) == 1;
}

String GAVSVosk::get_result() {
	const gavs::VoskApi *api = gavs::get_vosk();
	return (api && recognizer) ? String::utf8(api->recognizer_result(recognizer)) : String();
}

String GAVSVosk::get_partial_result() {
	const gavs::VoskApi *api = gavs::get_vosk();
	return (api && recognizer) ? String::utf8(api->recognizer_partial_result(recognizer)) : String();
}

String GAVSVosk::get_final_result() {
	const gavs::VoskApi *api = gavs::get_vosk();
	return (api && recognizer) ? String::utf8(api->recognizer_final_result(recognizer)) : String();
}

void GAVSVosk::reset() {
	const gavs::VoskApi *api = gavs::get_vosk();
	if (api && recognizer) {
		api->recognizer_reset(recognizer);
	}
}

void GAVSVosk::free_recognizer() {
	const gavs::VoskApi *api = gavs::get_vosk();
	if (api && recognizer) {
		api->recognizer_free(recognizer);
	}
	recognizer = nullptr;
}

void GAVSVosk::free_model() {
	const gavs::VoskApi *api = gavs::get_vosk();
	if (api && model) {
		api->model_free(model);
	}
	model = nullptr;
}

GAVSVosk::~GAVSVosk() {
	free_recognizer();
	free_model();
}
