import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:speech_to_text/speech_to_text.dart';

import 'app_state.dart';

/// The phone's own speech recognition and text-to-speech.
class Voice {
  final _stt = SpeechToText();
  final _tts = FlutterTts();

  bool _sttReady = false;
  bool _ttsReady = false;
  VoidCallback? _onDone;
  void Function(String message)? _onError;

  // ---------- Speech to text ----------

  /// Starts listening. Returns false when speech recognition isn't available
  /// or the microphone permission was refused.
  Future<bool> listen({
    required void Function(String words, bool isFinal) onWords,
    required VoidCallback onDone,
    required void Function(String message) onError,
  }) async {
    _onDone = onDone;
    _onError = onError;
    try {
      _sttReady = _sttReady ||
          await _stt.initialize(
            onStatus: (status) {
              if (status == 'done') _onDone?.call();
            },
            onError: (e) => _onError?.call(_describe(e.errorMsg)),
          );
      if (!_sttReady) return false;
      await _stt.listen(
        onResult: (r) => onWords(r.recognizedWords, r.finalResult),
        listenOptions: SpeechListenOptions(
          localeId: kIsWeb ? 'en-US' : 'en_US',
          listenFor: const Duration(seconds: 60),
          pauseFor: const Duration(seconds: 3),
          partialResults: true,
          cancelOnError: true,
        ),
      );
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<void> stopListening() => _stt.stop();
  Future<void> cancelListening() => _stt.cancel();

  String _describe(String code) {
    if (code.contains('permission')) return 'Microphone access is blocked. Allow it in your phone settings.';
    if (code.contains('no_match') || code.contains('speech_timeout') || code.contains('no-speech')) {
      return "I didn't hear anything. Tap the mic and try again.";
    }
    if (code.contains('network')) return 'Speech recognition needs an internet connection.';
    if (code.contains('audio')) return 'The microphone is not available right now.';
    return 'Speech recognition failed. Please try again.';
  }

  // ---------- Text to speech ----------

  /// Reads [text] aloud and completes when it has finished (or was stopped).
  Future<void> speak(String text) async {
    try {
      if (!_ttsReady) {
        await _tts.setLanguage('en-US');
        await _tts.awaitSpeakCompletion(true);
        _ttsReady = true;
      }
      await _tts.stop();
      // flutter_tts treats 0.5 as normal speed on phones and 1.0 on the web.
      await _tts.setSpeechRate(kIsWeb ? appState.rate : appState.rate * 0.5);
      await _tts.speak(text);
    } catch (_) {
      // No voice installed or audio busy: the text is still on screen.
    }
  }

  Future<void> stopSpeaking() async {
    try {
      await _tts.stop();
    } catch (_) {}
  }
}

final voice = Voice();
