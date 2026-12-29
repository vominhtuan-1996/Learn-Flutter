import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:learnflutter/core/services/local_notification/custom_notification_service.dart';
import 'package:learnflutter/core/services/local_notification/local_notification_widget.dart';
import 'package:learnflutter/features/test_screen/widgets/notification_customizer.dart';

void main() {
  final logs = <String>[];
  setUp(logs.clear);
  tearDown(LocalNotificationOverlay.dismiss);

  Future<void> pumpCustomizer(WidgetTester tester, {ThemeData? theme}) async {
    tester.view.physicalSize = const Size(400, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final title = TextEditingController(text: 'Tiêu đề');
    final body = TextEditingController(text: 'Nội dung');
    addTearDown(title.dispose);
    addTearDown(body.dispose);
    await tester.pumpWidget(MaterialApp(
      theme: theme,
      home: Scaffold(
        body: SingleChildScrollView(
          child: NotificationCustomizer(title: title, body: body, onLog: logs.add, onSent: (_) {}),
        ),
      ),
    ));
  }

  Future<void> showBanner(WidgetTester tester) async {
    await tester.tap(find.text('Hiện trong app'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
  }

  testWidgets('preview follows the choices', (tester) async {
    await pumpCustomizer(tester);
    NotificationCard card() => tester.widget(find.byType(NotificationCard));
    expect(card().actionLabel, NotifType.info.action);

    await tester.tap(find.text('Cảnh báo'));
    await tester.tap(find.text('Viền'));
    await tester.pump();
    expect(card().color, NotifType.warning.color);
    expect(card().style, NotifBannerStyle.outlined);

    await tester.tap(find.byTooltip('Màu 2'));
    await tester.enterText(find.byType(TextField), 'Mở ngay');
    await tester.pump();
    expect(card().color, NotificationCustomizer.colors[1]);
    expect(card().actionLabel, 'Mở ngay');
  });

  testWidgets('banner leaves by itself, but waits while it is held', (tester) async {
    await pumpCustomizer(tester);
    await showBanner(tester);
    expect(find.byType(NotificationCard), findsNWidgets(2));

    final hold = await tester.startGesture(tester.getCenter(find.byTooltip('Đóng')));
    await tester.pump(const Duration(seconds: 10));
    expect(find.byTooltip('Đóng'), findsOneWidget);
    await hold.cancel();
    await tester.pump();
    await tester.pump(const Duration(seconds: 4));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Đóng'), findsNothing);
  });

  testWidgets('banner that stays goes with a swipe or its button', (tester) async {
    await pumpCustomizer(tester);
    await tester.tap(find.text('Không'));
    await tester.tap(find.text('Dưới'));
    await tester.pump();
    await showBanner(tester);
    await tester.pump(const Duration(minutes: 1));
    expect(find.byTooltip('Đóng'), findsOneWidget);
    expect(tester.getCenter(find.byTooltip('Đóng')).dy, greaterThan(1000));
    await tester.fling(find.byType(Dismissible), const Offset(0, 200), 1000);
    await tester.pumpAndSettle();
    expect(find.byTooltip('Đóng'), findsNothing);

    await showBanner(tester);
    await tester.tap(find.widgetWithText(TextButton, 'Xem').last);
    await tester.pumpAndSettle();
    expect(find.byTooltip('Đóng'), findsNothing);
    expect(logs, ['Bấm nút Xem']);
  });

  testWidgets('a new banner replaces the old one', (tester) async {
    await pumpCustomizer(tester);
    await showBanner(tester);
    await showBanner(tester);
    expect(find.byTooltip('Đóng'), findsOneWidget);
  });

  testWidgets('every kind and style fits, light and dark, with large text', (tester) async {
    for (final brightness in Brightness.values) {
      for (final type in NotifType.values) {
        for (final style in NotifBannerStyle.values) {
          await tester.pumpWidget(MaterialApp(
            theme: ThemeData(brightness: brightness),
            home: MediaQuery(
              data: const MediaQueryData(size: Size(320, 600), textScaler: TextScaler.linear(2)),
              child: Scaffold(
                body: NotificationCard(
                  title: 'Tiêu đề rất dài ' * 5,
                  body: 'Nội dung rất dài ' * 20,
                  icon: type.icon,
                  color: type.color,
                  style: style,
                  actionLabel: type.action,
                  onClose: () {},
                ),
              ),
            ),
          ));
          expect(tester.takeException(), isNull, reason: '$brightness $type $style');
        }
      }
    }
  });
}
