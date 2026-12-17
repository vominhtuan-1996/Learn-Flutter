import 'dart:async';

import 'package:learnflutter/core/cubit/base_cubit.dart';
import 'package:learnflutter/shared/widgets/feedback/base_loading_screen/state/base_loading_state.dart';

/// Shows the app-wide loading overlay while work is running.
class BaseLoadingCubit extends BaseCubit<BaseLoadingState> {
  BaseLoadingCubit() : super(BaseLoadingState());

  int _running = 0;

  /// Goes up on [dissmissLoading], so work started before it no longer counts.
  int _session = 0;

  /// Covers the app until [func] is done, or until all work is done when several run at once.
  ///
  /// The overlay stays for at least [minimum], so that quick work does not make it flash.
  /// Errors go to [onFailed], or to the bloc observer without one.
  Future<void> showLoading({
    String? message,
    required Function() func,
    Function(Object error)? onFailed,
    Function(dynamic e)? onSuccess,
    Duration minimum = const Duration(milliseconds: 500),
  }) async {
    final session = _session;
    _running++;
    emit(BaseLoadingState(isLoading: true, message: message));
    final minimumShown = Future<void>.delayed(minimum);
    final dynamic result;
    try {
      result = await func();
      await minimumShown;
    } catch (error, stackTrace) {
      _finish(session);
      onFailed != null ? onFailed(error) : addError(error, stackTrace);
      return;
    }
    _finish(session);
    onSuccess?.call(result);
  }

  void _finish(int session) {
    if (session == _session && --_running == 0) _hide();
  }

  /// Hides the overlay now, even if work is still running.
  void dissmissLoading() {
    _session++;
    _running = 0;
    _hide();
  }

  void _hide() {
    if (!isClosed) emit(BaseLoadingState(isLoading: false));
  }
}
