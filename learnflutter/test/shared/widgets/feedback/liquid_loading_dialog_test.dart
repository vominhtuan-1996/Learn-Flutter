import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:learnflutter/shared/widgets/feedback/liquid_loading_dialog.dart';

Future<BuildContext> _host(WidgetTester tester) async {
  late BuildContext ctx;
  await tester.pumpWidget(MaterialApp(home: Builder(builder: (c) {
    ctx = c;
    return const Scaffold();
  })));
  return ctx;
}

void main() {
  testWidgets('mở, đổi lời nhắn, đóng; nút back không đóng được', (tester) async {
    final ctx = await _host(tester);
    final h = LiquidLoadingDialog.show(ctx, message: 'Đang tải');
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Đang tải'), findsOneWidget);
    expect(find.byType(LiquidLoader), findsOneWidget);

    h.message.value = 'Sắp xong…';
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Sắp xong…'), findsOneWidget);

    await tester.binding.handlePopRoute(); // back hệ thống
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(LiquidLoader), findsOneWidget);

    h.close();
    h.close(); // gọi lại không lỗi
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(LiquidLoader), findsNothing);
    expect(h.isOpen, isFalse);
  });

  testWidgets('nút Huỷ đóng dialog và gọi onCancel', (tester) async {
    final ctx = await _host(tester);
    var cancelled = false;
    LiquidLoadingDialog.show(ctx, message: 'x', onCancel: () => cancelled = true);
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.text('Huỷ'));
    await tester.pump(const Duration(milliseconds: 400));
    expect(cancelled, isTrue);
    expect(find.byType(LiquidLoader), findsNothing);
  });

  testWidgets('during trả kết quả, và vẫn đóng dialog khi tác vụ lỗi', (tester) async {
    final ctx = await _host(tester);
    final ok = LiquidLoadingDialog.during(ctx, Future.delayed(const Duration(milliseconds: 100), () => 42));
    await tester.pump(const Duration(milliseconds: 400));
    expect(await ok, 42);
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(LiquidLoader), findsNothing);

    // Gắn kỳ vọng ngay để lỗi không bị coi là chưa được xử lý.
    final failing = expectLater(LiquidLoadingDialog.during<int>(ctx, Future.error(StateError('mạng lỗi'))), throwsStateError);
    await tester.pump(const Duration(milliseconds: 400));
    await failing;
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(LiquidLoader), findsNothing);
  });
}
