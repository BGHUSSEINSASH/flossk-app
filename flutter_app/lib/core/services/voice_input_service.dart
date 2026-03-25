import 'package:flutter/foundation.dart';
import 'package:speech_to_text/speech_to_text.dart';
import 'package:speech_to_text/speech_recognition_result.dart';

/// Singleton service that wraps [SpeechToText] for Arabic voice input.
class VoiceInputService {
  static final VoiceInputService _instance = VoiceInputService._internal();
  factory VoiceInputService() => _instance;
  VoiceInputService._internal();

  final SpeechToText _speech = SpeechToText();
  bool _initialized = false;
  bool _listening = false;

  bool get isListening => _listening;
  bool get isAvailable => _speech.isAvailable;

  /// Initialises the speech engine once. Returns [true] if available.
  Future<bool> initialize() async {
    if (_initialized) return _speech.isAvailable;
    _initialized = await _speech.initialize(
      onError: (err) => debugPrint('[Voice] error: ${err.errorMsg}'),
      onStatus: (s) => debugPrint('[Voice] status: $s'),
    );
    return _initialized && _speech.isAvailable;
  }

  /// Starts listening and calls [onResult] with every partial / final word.
  /// [onFinal] is called once recognition ends with the final string.
  Future<void> startListening({
    required void Function(String text) onResult,
    void Function(String text)? onFinal,
    String localeId = 'ar-SA',
  }) async {
    final ok = await initialize();
    if (!ok) {
      debugPrint(
          '[Voice] Speech recognition not available on this device/browser');
      return;
    }
    _listening = true;
    await _speech.listen(
      onResult: (SpeechRecognitionResult result) {
        onResult(result.recognizedWords);
        if (result.finalResult) {
          _listening = false;
          onFinal?.call(result.recognizedWords);
        }
      },
      localeId: localeId,
      listenFor: const Duration(seconds: 30),
      pauseFor: const Duration(seconds: 5),
      listenOptions:
          SpeechListenOptions(cancelOnError: false, partialResults: true),
    );
  }

  Future<void> stopListening() async {
    await _speech.stop();
    _listening = false;
  }

  Future<void> cancelListening() async {
    await _speech.cancel();
    _listening = false;
  }

  /// Attempts to parse an Arabic / Western spoken number into a [double].
  /// Fallback: returns null if unparseable.
  static double? parseSpokenNumber(String text) {
    // 1. Replace Arabic-Indic digits ٠١٢٣٤٥٦٧٨٩ with western
    String cleaned = text
        .replaceAll('٠', '0')
        .replaceAll('١', '1')
        .replaceAll('٢', '2')
        .replaceAll('٣', '3')
        .replaceAll('٤', '4')
        .replaceAll('٥', '5')
        .replaceAll('٦', '6')
        .replaceAll('٧', '7')
        .replaceAll('٨', '8')
        .replaceAll('٩', '9');
    // 2. Try direct parse (e.g. "150" or "١٥٠")
    final direct =
        double.tryParse(cleaned.trim().replaceAll(RegExp(r'[^\d.]'), ''));
    if (direct != null) return direct;
    // 3. Word-to-number map for common Arabic amounts
    final words = <String, double>{
      'صفر': 0,
      'عشرة': 10,
      'عشر': 10,
      'عشرون': 20,
      'عشرين': 20,
      'ثلاثون': 30,
      'ثلاثين': 30,
      'أربعون': 40,
      'أربعين': 40,
      'خمسون': 50,
      'خمسين': 50,
      'ستون': 60,
      'ستين': 60,
      'سبعون': 70,
      'سبعين': 70,
      'ثمانون': 80,
      'ثمانين': 80,
      'تسعون': 90,
      'تسعين': 90,
      'مئة': 100,
      'مائة': 100,
      'مئتان': 200,
      'مئتين': 200,
      'ثلاثمئة': 300,
      'أربعمئة': 400,
      'خمسمئة': 500,
      'ستمئة': 600,
      'سبعمئة': 700,
      'ثمانمئة': 800,
      'تسعمئة': 900,
      'ألف': 1000,
      'ألفان': 2000,
      'ألفين': 2000,
      'خمسة': 5,
      'خمس': 5,
      'عشرة آلاف': 10000,
      'خمسة آلاف': 5000,
      'ثلاثة آلاف': 3000,
      'أربعة آلاف': 4000,
      'ستة آلاف': 6000,
      'سبعة آلاف': 7000,
      'ثمانية آلاف': 8000,
      'تسعة آلاف': 9000,
      'عشرين ألف': 20000,
      'ثلاثين ألف': 30000,
      'أربعين ألف': 40000,
      'خمسين ألف': 50000,
      'مئة ألف': 100000,
      'مليون': 1000000,
      'نص مليون': 500000,
      'نصف مليون': 500000,
      'ربع مليون': 250000,
    };
    double total = 0;
    for (final entry in words.entries) {
      if (cleaned.contains(entry.key)) {
        total += entry.value;
      }
    }
    return total > 0 ? total : null;
  }
}
