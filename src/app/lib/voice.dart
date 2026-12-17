import 'package:speech_to_text/speech_to_text.dart';

/// Build-time switch. `flutter build apk --dart-define=VOICE=false` removes voice input completely
/// (the Settings row and the mic disappear). Voice uses the phone's own speech service, which is not Param 2.
const kVoiceBuild = bool.fromEnvironment('VOICE', defaultValue: true);

enum VoiceStart { ok, unavailable, denied }

/// Thin wrapper over the phone's speech recogniser. No audio is stored or sent by Verity;
/// only the recognised text comes back and goes into the text box.
class Voice {
  final _stt = SpeechToText();
  bool _ready = false;
  bool get listening => _stt.isListening;

  Future<VoiceStart> start(String langCode, void Function(String text, bool done) onText, void Function() onStop) async {
    if (!_ready) {
      _ready = await _stt.initialize(onStatus: (s) {
        if (s == 'done' || s == 'notListening') onStop();
      }, onError: (_) => onStop());
      if (!_ready) return VoiceStart.unavailable;
    }
    final locales = await _stt.locales();
    final id = _pick(locales, langCode);
    if (id == null) return VoiceStart.unavailable;
    await _stt.listen(
      listenOptions: SpeechListenOptions(partialResults: true, cancelOnError: true, localeId: id),
      onResult: (r) => onText(r.recognizedWords, r.finalResult),
    );
    return VoiceStart.ok;
  }

  Future<void> stop() => _stt.stop();

  /// Picks the phone's locale for the app language, preferring India (hi_IN). Returns null if the phone lacks it.
  static String? _pick(List<LocaleName> ls, String code) {
    final want = code == 'en' ? 'en' : code;
    final m = ls.where((l) => l.localeId.toLowerCase().replaceAll('-', '_').startsWith('${want}_')).toList();
    if (m.isEmpty) return null;
    return m.firstWhere((l) => l.localeId.toLowerCase().endsWith('_in'), orElse: () => m.first).localeId;
  }
}
