import 'dart:async';

// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:speech_to_text/speech_recognition_result.dart';
import 'package:speech_to_text/speech_to_text.dart';

/// Listens once with the phone's own speech recognition, in Uzbek where the
/// phone has it, and returns what was said (or null). Shows a small sheet
/// with what is heard so far and a button to stop.
Future<String?> listenForShopping(BuildContext context) {
  final fake = ShoppingVoice.fake;
  if (fake != null) return fake();
  return showModalBottomSheet<String>(
    context: context,
    showDragHandle: true,
    builder: (_) => const _VoiceSheet(),
  );
}

/// Lets tests stand in for the microphone.
class ShoppingVoice {
  static Future<String?> Function()? fake;
}

class _VoiceSheet extends StatefulWidget {
  const _VoiceSheet();

  @override
  State<_VoiceSheet> createState() => _VoiceSheetState();
}

class _VoiceSheetState extends State<_VoiceSheet> {
  final _speech = SpeechToText();
  String _heard = '';
  String? _problem;
  bool _listening = false;

  @override
  void initState() {
    super.initState();
    unawaited(_start());
  }

  @override
  void dispose() {
    unawaited(_speech.cancel());
    super.dispose();
  }

  Future<void> _start() async {
    final ok = await _speech.initialize(
      onError: (e) {
        if (mounted) {
          setState(() {
            _listening = false;
            _problem = e.errorMsg == 'error_no_match'
                ? 'Eshitilmadi. Yana urinib koʻring.'
                : 'Ovozni tanib boʻlmadi. Internet borligini tekshiring.';
          });
        }
      },
      onStatus: (s) {
        if (!mounted) return;
        if (s == 'done' || s == 'notListening') {
          setState(() => _listening = false);
        }
      },
    );
    if (!mounted) return;
    if (!ok) {
      setState(
        () => _problem =
            'Telefonda ovozni tanish yoʻq yoki mikrofonga ruxsat berilmagan.',
      );
      return;
    }
    final locales = await _speech.locales();
    final uz = locales
        .where((l) => l.localeId.toLowerCase().startsWith('uz'))
        .firstOrNull;
    if (!mounted) return;
    setState(() => _listening = true);
    await _speech.listen(
      listenOptions: SpeechListenOptions(
        localeId: uz?.localeId,
        listenFor: const Duration(seconds: 30),
        pauseFor: const Duration(seconds: 3),
        listenMode: ListenMode.dictation,
      ),
      onResult: (SpeechRecognitionResult r) {
        if (!mounted) return;
        setState(() => _heard = r.recognizedWords);
        if (r.finalResult && _heard.trim().isNotEmpty) {
          Navigator.pop(context, _heard);
        }
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              _listening ? Icons.mic_rounded : Icons.mic_none_rounded,
              size: 48,
              color: _listening ? scheme.primary : scheme.outline,
            ),
            const SizedBox(height: 12),
            Text(
              _problem ??
                  (_heard.isEmpty
                      ? 'Gapiring: "ikki kilo sabzi, uchta non"'
                      : _heard),
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 18,
                color: _problem != null ? scheme.error : null,
              ),
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Bekor qilish'),
                ),
                const SizedBox(width: 8),
                FilledButton(
                  onPressed: _heard.trim().isEmpty
                      ? null
                      : () async {
                          await _speech.stop();
                          if (context.mounted) Navigator.pop(context, _heard);
                        },
                  child: const Text('Qoʻshish'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
