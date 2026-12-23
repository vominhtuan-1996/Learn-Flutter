import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:speech_to_text/speech_to_text.dart';

/// Text to speech and back, in Vietnamese.
class VoiceDemoScreen extends StatefulWidget {
  const VoiceDemoScreen({super.key});

  @override
  State<VoiceDemoScreen> createState() => _VoiceDemoScreenState();
}

class _VoiceDemoScreenState extends State<VoiceDemoScreen> {
  final _tts = FlutterTts();
  final _speech = SpeechToText();
  final _text = TextEditingController(text: 'Xin chào, đây là Flutter.');
  double _rate = 0.5;
  bool _isListening = false;
  String _status = '';

  @override
  void dispose() {
    _tts.stop();
    _speech.cancel();
    _text.dispose();
    super.dispose();
  }

  void _show(String status, {bool isListening = false}) {
    if (!mounted) return;
    setState(() {
      _status = status;
      _isListening = isListening;
    });
  }

  Future<void> _speak() async {
    final hasVietnamese = await _tts.isLanguageAvailable('vi-VN') == true;
    if (hasVietnamese) await _tts.setLanguage('vi-VN');
    await _tts.setSpeechRate(_rate);
    _show(hasVietnamese ? '' : 'Máy chưa có giọng tiếng Việt, dùng giọng mặc định');
    await _tts.speak(_text.text);
  }

  Future<void> _listen() async {
    if (_isListening) {
      await _speech.stop();
      return _show('');
    }
    await _tts.stop();
    try {
      final isReady = await _speech.initialize(
        onError: (error) => _show('Lỗi: ${error.errorMsg}'),
        onStatus: (status) {
          if (status == SpeechToText.doneStatus) _show('');
        },
      );
      if (!mounted) return;
      if (!isReady) return _show('Chưa được cấp quyền micro, hoặc máy không hỗ trợ');
      _show('Đang nghe…', isListening: true);
      await _speech.listen(
        onResult: (result) => _text.text = result.recognizedWords,
        listenOptions: SpeechListenOptions(localeId: 'vi_VN'),
      );
    } on PlatformException catch (e) {
      _show('Lỗi: ${e.message}');
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Giọng nói')),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextField(controller: _text, maxLines: 4),
            Row(
              children: [
                const Text('Tốc độ đọc'),
                Expanded(
                  child: Slider(value: _rate, onChanged: (value) => setState(() => _rate = value)),
                ),
              ],
            ),
            Wrap(
              spacing: 8,
              children: [
                FilledButton.icon(
                  onPressed: _speak,
                  icon: const Icon(Icons.volume_up),
                  label: const Text('Đọc'),
                ),
                OutlinedButton.icon(
                  onPressed: _listen,
                  icon: Icon(_isListening ? Icons.stop : Icons.mic),
                  label: Text(_isListening ? 'Dừng' : 'Nói'),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(_status),
          ],
        ),
      );
}
