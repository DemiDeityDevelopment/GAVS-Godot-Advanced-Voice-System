// Loads libvosk at runtime (no link-time dependency), so GAVS can report a
// clear error instead of failing to load when the library is missing.
#pragma once

struct VoskModel;
struct VoskRecognizer;

namespace gavs {

struct VoskApi {
	VoskModel *(*model_new)(const char *model_path) = nullptr;
	void (*model_free)(VoskModel *model) = nullptr;
	int (*model_find_word)(VoskModel *model, const char *word) = nullptr;
	VoskRecognizer *(*recognizer_new)(VoskModel *model, float sample_rate) = nullptr;
	VoskRecognizer *(*recognizer_new_grm)(VoskModel *model, float sample_rate, const char *grammar) = nullptr;
	void (*recognizer_set_words)(VoskRecognizer *recognizer, int words) = nullptr;
	void (*recognizer_set_grm)(VoskRecognizer *recognizer, const char *grammar) = nullptr;
	int (*recognizer_accept_waveform_s)(VoskRecognizer *recognizer, const short *data, int length) = nullptr;
	const char *(*recognizer_result)(VoskRecognizer *recognizer) = nullptr;
	const char *(*recognizer_partial_result)(VoskRecognizer *recognizer) = nullptr;
	const char *(*recognizer_final_result)(VoskRecognizer *recognizer) = nullptr;
	void (*recognizer_reset)(VoskRecognizer *recognizer) = nullptr;
	void (*recognizer_free)(VoskRecognizer *recognizer) = nullptr;
	void (*set_log_level)(int log_level) = nullptr;
};

// Returns the loaded API or nullptr. path is an absolute path to libvosk.
// The library is loaded once; later calls return the same API.
const VoskApi *load_vosk(const char *utf8_path, const wchar_t *wide_path, const char **r_error);
const VoskApi *get_vosk();

} // namespace gavs
