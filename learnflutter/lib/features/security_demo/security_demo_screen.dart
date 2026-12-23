import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:learnflutter/features/security_demo/certificate_pin.dart';
import 'package:local_auth/local_auth.dart';

/// Encrypted storage behind a fingerprint or face, and certificate pinning.
class SecurityDemoScreen extends StatefulWidget {
  const SecurityDemoScreen({super.key});

  @override
  State<SecurityDemoScreen> createState() => _SecurityDemoScreenState();
}

class _SecurityDemoScreenState extends State<SecurityDemoScreen> {
  static const _storage = FlutterSecureStorage();
  static const _key = 'security_demo_secret';
  static const _host = 'example.com';

  final _auth = LocalAuthentication();
  final _secret = TextEditingController();
  String _stored = 'Chưa đọc';
  String _pinResult = 'Chưa thử';
  bool _isBusy = false;

  @override
  void dispose() {
    _secret.dispose();
    super.dispose();
  }

  Future<void> _run(Future<void> Function() work) async {
    setState(() => _isBusy = true);
    await work();
    if (mounted) setState(() => _isBusy = false);
  }

  Future<void> _save() => _run(() async {
        try {
          await _storage.write(key: _key, value: _secret.text);
          _secret.clear();
          _stored = 'Đã lưu, bấm Đọc để xem';
        } on PlatformException catch (e) {
          _stored = 'Không lưu được: ${e.message}';
        }
      });

  Future<void> _read() => _run(() async {
        try {
          final isOwner = await _auth.authenticate(
            localizedReason: 'Xác thực để xem dữ liệu đã mã hoá',
          );
          if (!isOwner) {
            _stored = 'Đã huỷ xác thực';
            return;
          }
          _stored = await _storage.read(key: _key) ?? 'Chưa lưu gì';
        } on LocalAuthException catch (e) {
          _stored = switch (e.code) {
            LocalAuthExceptionCode.noCredentialsSet ||
            LocalAuthExceptionCode.noBiometricsEnrolled =>
              'Máy chưa đặt khoá màn hình hoặc sinh trắc học',
            LocalAuthExceptionCode.userCanceled => 'Đã huỷ xác thực',
            _ => 'Không xác thực được: ${e.code.name}',
          };
        } on PlatformException catch (e) {
          _stored = 'Không đọc được: ${e.message}';
        }
      });

  Future<void> _connect({required bool isRightPin}) => _run(() async {
        try {
          final pin = isRightPin ? await readFingerprint(_host) : '0' * 64;
          final dio = pinnedDio({pin});
          try {
            final response = await dio.get<String>('https://$_host');
            _pinResult = 'Kết nối được (${response.statusCode}) với ghim ${pin.substring(0, 12)}…';
          } finally {
            dio.close();
          }
        } catch (e) {
          _pinResult = isRightPin ? 'Lỗi mạng: $e' : 'Đã chặn: chứng chỉ không khớp ghim';
        }
      });

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Bảo mật')),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (_isBusy) const LinearProgressIndicator(),
            Text('Lưu mã hoá + sinh trắc học', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            TextField(
              controller: _secret,
              decoration: const InputDecoration(
                labelText: 'Bí mật cần lưu',
                helperText: 'Android Keystore / iOS Keychain',
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: [
                FilledButton(onPressed: _isBusy ? null : _save, child: const Text('Lưu')),
                OutlinedButton.icon(
                  onPressed: _isBusy ? null : _read,
                  icon: const Icon(Icons.fingerprint),
                  label: const Text('Đọc'),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(_stored),
            const Divider(height: 40),
            Text('Ghim chứng chỉ ($_host)', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: [
                FilledButton(
                  onPressed: _isBusy ? null : () => _connect(isRightPin: true),
                  child: const Text('Ghim đúng'),
                ),
                OutlinedButton(
                  onPressed: _isBusy ? null : () => _connect(isRightPin: false),
                  child: const Text('Ghim sai'),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(_pinResult),
          ],
        ),
      );
}
