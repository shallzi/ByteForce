class_name VoiceBank

const DIR := "res://assets/audio/voice/"
const EXTENSIONS := ["ogg", "mp3", "wav"]
const FALLBACK_LANGUAGES := ["ru", "en"]
const READING_SPEED := 15.0
const MIN_TIME := 1.8


static func stream(line: String, language := "") -> AudioStream:
	if language.is_empty():
		language = TranslationServer.get_locale().get_slice("_", 0)
	var languages: Array = [language]
	for fallback: String in FALLBACK_LANGUAGES:
		if not languages.has(fallback):
			languages.append(fallback)
	for code: String in languages:
		for extension: String in EXTENSIONS:
			var path := "%s%s/%s.%s" % [DIR, code, line, extension]
			if ResourceLoader.exists(path):
				return load(path)
	return null


static func reading_time(text: String) -> float:
	return maxf(MIN_TIME, text.length() / READING_SPEED + 0.5)

