#include "vosk_loader.h"

#include <cstdio>

#ifdef _WIN32
#ifndef WIN32_LEAN_AND_MEAN
#define WIN32_LEAN_AND_MEAN
#endif
#ifndef NOMINMAX
#define NOMINMAX
#endif
#include <windows.h>
#else
#include <dlfcn.h>
#endif

namespace gavs {

static VoskApi g_api;
static bool g_loaded = false;

template <typename T>
static bool resolve(void *lib, const char *name, T &r_fn) {
#ifdef _WIN32
	r_fn = reinterpret_cast<T>(reinterpret_cast<void *>(GetProcAddress(static_cast<HMODULE>(lib), name)));
#else
	r_fn = reinterpret_cast<T>(dlsym(lib, name));
#endif
	return r_fn != nullptr;
}

const VoskApi *load_vosk(const char *utf8_path, const wchar_t *wide_path, const char **r_error) {
	if (g_loaded) {
		return &g_api;
	}
#ifdef _WIN32
	(void)utf8_path;
	// Altered search path: dependencies (libstdc++ etc.) are found next to libvosk.dll.
	void *lib = LoadLibraryExW(wide_path, nullptr, LOAD_WITH_ALTERED_SEARCH_PATH);
#else
	(void)wide_path;
	void *lib = dlopen(utf8_path, RTLD_NOW | RTLD_LOCAL);
#endif
	if (!lib) {
#ifdef _WIN32
		static char message[96];
		snprintf(message, sizeof(message), "could not load the Vosk library (Windows error %lu)", GetLastError());
		*r_error = message;
#else
		*r_error = dlerror();
#endif
		return nullptr;
	}
	VoskApi api;
	bool ok = true;
	ok &= resolve(lib, "vosk_model_new", api.model_new);
	ok &= resolve(lib, "vosk_model_free", api.model_free);
	ok &= resolve(lib, "vosk_model_find_word", api.model_find_word);
	ok &= resolve(lib, "vosk_recognizer_new", api.recognizer_new);
	ok &= resolve(lib, "vosk_recognizer_new_grm", api.recognizer_new_grm);
	ok &= resolve(lib, "vosk_recognizer_set_grm", api.recognizer_set_grm);
	ok &= resolve(lib, "vosk_recognizer_set_words", api.recognizer_set_words);
	ok &= resolve(lib, "vosk_recognizer_accept_waveform_s", api.recognizer_accept_waveform_s);
	ok &= resolve(lib, "vosk_recognizer_result", api.recognizer_result);
	ok &= resolve(lib, "vosk_recognizer_partial_result", api.recognizer_partial_result);
	ok &= resolve(lib, "vosk_recognizer_final_result", api.recognizer_final_result);
	ok &= resolve(lib, "vosk_recognizer_reset", api.recognizer_reset);
	ok &= resolve(lib, "vosk_recognizer_free", api.recognizer_free);
	ok &= resolve(lib, "vosk_set_log_level", api.set_log_level);
	if (!ok) {
		*r_error = "the Vosk library is missing functions (wrong version?)";
		return nullptr;
	}
	g_api = api;
	g_loaded = true;
	return &g_api;
}

const VoskApi *get_vosk() {
	return g_loaded ? &g_api : nullptr;
}

} // namespace gavs
