import 'package:flutter_test/flutter_test.dart';
import 'package:learnflutter/features/match_entry/cubit/match_entry_cubit.dart';

void main() {
  final a = MatchEntryCubit.players[0];
  final b = MatchEntryCubit.players[1];

  test('clearPlayerA/B thực sự xoá player', () {
    final cubit = MatchEntryCubit()
      ..selectPlayerA(a)
      ..selectPlayerB(b);
    cubit.clearPlayerA();
    expect(cubit.state.playerA, isNull);
    expect(cubit.state.playerB, b);
    cubit.clearPlayerB();
    expect(cubit.state.playerB, isNull);
  });

  test('publishMatch bỏ qua khi form chưa hợp lệ, công bố khi hợp lệ', () async {
    final cubit = MatchEntryCubit();
    await cubit.publishMatch();
    expect(cubit.state.isPublished, isFalse);

    cubit
      ..selectPlayerA(a)
      ..selectPlayerB(b);
    await cubit.publishMatch();
    expect(cubit.state.isPublished, isTrue);
    expect(cubit.state.isPublishing, isFalse);
  });
}
