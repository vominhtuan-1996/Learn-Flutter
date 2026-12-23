import 'dart:io' show pid;

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:integration_test/integration_test.dart';
import 'package:learnflutter/core/utils/utils_helper.dart';
import 'package:learnflutter/features/native_bridge/libc.dart';
import 'package:learnflutter/features/native_bridge/native_bridge_screen.dart';
import 'package:learnflutter/features/pdf_export/pdf_export_screen.dart';
import 'package:learnflutter/features/security_demo/certificate_pin.dart';
import 'package:learnflutter/features/test_screen/catalog/demo_catalog.dart';
import 'package:learnflutter/features/test_screen/test_screen.dart';
import 'package:learnflutter/main.dart' as app;
import 'package:local_auth/local_auth.dart';
import 'package:pdf/pdf.dart';
import 'package:printing/printing.dart';

/// Runs the real app on a device. Use `flutter run`, which leaves the installed app and its data
/// alone; `flutter test integration_test` uninstalls the app when it is done.
///
///     fvm flutter run -t integration_test/app_test.dart -d <device>
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  Future<void> run(WidgetTester tester, int milliseconds) async {
    for (var i = 0; i < milliseconds; i += 100) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  testWidgets('starts, and every new demo opens and closes', (tester) async {
    final (onError, onPlatformError) =
        (FlutterError.onError, tester.platformDispatcher.onError);
    app.main();
    for (var i = 0; i < 300 && find.byType(TestScreen).evaluate().isEmpty; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    // main() took over the error handlers; the test needs its own to notice failures.
    FlutterError.onError = onError;
    tester.platformDispatcher.onError = onPlatformError;
    expect(find.byType(TestScreen), findsOneWidget);

    final navigator = UtilsHelper.navigatorKey.currentState!;
    final home = tester.element(find.byType(TestScreen));
    final items = {
      for (final group in demoCatalog)
        for (final item in group.items) item.title: item,
    };
    for (final title in [
      'Bảo mật', 'Form Validation', 'Giọng nói', 'Nhập OTP nâng cao', 'Kéo lên tải thêm', //
      'Giọt nước làm mới', 'Ghi chú offline', 'Xuất PDF', 'go_router', 'Bloc + get_it', 'RxDart', //
      'Isolate', 'Cầu nối native', 'Tác vụ nền', 'WebView', 'Widget hiện đại', 'Bố cục thích ứng', //
      'Hiệu ứng loading',
    ]) {
      final item = items[title]!;
      if (item.route case final route?) {
        navigator.pushNamed(route);
      } else {
        item.onTap!(home);
      }
      await run(tester, 1200);
      expect(navigator.canPop(), isTrue, reason: title);
      expect(tester.takeException(), isNull, reason: title);
      debugPrint('OPENED $title');
      navigator.popUntil((route) => route.isFirst);
      await run(tester, 500);
      expect(tester.takeException(), isNull, reason: 'leaving $title');
    }

    navigator.pushNamed('learnflutter://open/router/product/3');
    await run(tester, 800);
    expect(find.text('Đường dẫn: /product/3'), findsOneWidget);
    navigator.popUntil((route) => route.isFirst);
    await run(tester, 500);
  });

  testWidgets('the native side answers', (tester) async {
    final battery = await NativeBridgeScreen.battery.receiveBroadcastStream().first as Map;
    expect(battery['percent'], inInclusiveRange(0, 100));
    expect(Libc.getpid(), pid);
    expect(Libc.sorted([3, 200, 1]), [1, 3, 200]);

    const storage = FlutterSecureStorage();
    await storage.write(key: 'integration_test', value: 'bí mật');
    expect(await storage.read(key: 'integration_test'), 'bí mật');
    await storage.delete(key: 'integration_test');
    expect(await storage.read(key: 'integration_test'), isNull);

    debugPrint('BIOMETRICS ${await LocalAuthentication().getAvailableBiometrics()}');
    debugPrint('NETWORK ${await Connectivity().checkConnectivity()}');
    debugPrint('VIETNAMESE VOICE ${await FlutterTts().isLanguageAvailable('vi-VN')}');
  });

  // Needs the internet.
  testWidgets('pins certificates and makes a PDF in Vietnamese', (tester) async {
    await tester.runAsync(() async {
      const host = 'example.com';
      final right = pinnedDio({await readFingerprint(host)});
      expect((await right.get<String>('https://$host')).statusCode, 200);
      final wrong = pinnedDio({'0' * 64});
      await expectLater(wrong.get<String>('https://$host'), throwsException);
      right.close();
      wrong.close();

      final bytes =
          await buildInvoice(PdfPageFormat.a4, font: await PdfGoogleFonts.robotoRegular());
      expect(String.fromCharCodes(bytes.take(5)), '%PDF-');
    });
  });
}
