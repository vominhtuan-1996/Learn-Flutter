import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:learnflutter/core/services/local_notification/custom_notification_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const channel = MethodChannel('com.learnflutter/custom_notification');
  final service = CustomNotificationService.instance;

  Future<void> sendFromNative(String method, Map<String, Object> args) =>
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.handlePlatformMessage(
        channel.name,
        channel.codec.encodeMethodCall(MethodCall(method, args)),
        (_) {},
      );

  test('should emit the event when native reports a result', () async {
    final event = service.events.first;
    await sendFromNative('onEvent', {'id': 8000, 'kind': 'reply', 'value': 'Xin chào'});
    expect(await event, (id: 8000, kind: 'reply', value: 'Xin chào'));
  });

  test('should deliver one event to every listener', () async {
    final first = service.events.first;
    final second = service.events.first;
    await sendFromNative('onEvent', {'id': 1, 'kind': 'vote', 'value': '0'});
    expect((await first).value, '0');
    expect((await second).value, '0');
  });

  test('should ignore other methods from native', () async {
    final events = <NotifEvent>[];
    final sub = service.events.listen(events.add);
    await sendFromNative('somethingElse', {'id': 1, 'kind': 'vote', 'value': '0'});
    await pumpEventQueue();
    expect(events, isEmpty);
    await sub.cancel();
  });
}
