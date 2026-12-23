import 'dart:ffi';
import 'dart:typed_data';

/// Functions of the C library, called without a channel and without waiting.
/// It is part of every Android and iOS process, so there is nothing to build or ship.
abstract final class Libc {
  static final _process = DynamicLibrary.process();

  static final int Function() getpid =
      _process.lookupFunction<Int32 Function(), int Function()>('getpid');

  static final void Function(Pointer<Uint8>, int, int, Pointer<NativeFunction<_Compare>>) _qsort =
      _process.lookupFunction<
          Void Function(Pointer<Uint8>, Size, Size, Pointer<NativeFunction<_Compare>>),
          void Function(
              Pointer<Uint8>, int, int, Pointer<NativeFunction<_Compare>>)>('qsort');
  static final _malloc = _process
      .lookupFunction<Pointer<Uint8> Function(Size), Pointer<Uint8> Function(int)>('malloc');
  static final _free = _process
      .lookupFunction<Void Function(Pointer<Uint8>), void Function(Pointer<Uint8>)>('free');

  static int _compare(Pointer<Uint8> a, Pointer<Uint8> b) => a.value - b.value;

  /// Sorts with C's `qsort`, which calls back into Dart to compare.
  static Uint8List sorted(List<int> bytes) {
    if (bytes.isEmpty) return Uint8List(0);
    final memory = _malloc(bytes.length); // Dart does not manage this: free it.
    try {
      memory.asTypedList(bytes.length).setAll(0, bytes);
      _qsort(memory, bytes.length, 1, Pointer.fromFunction<_Compare>(_compare, 0));
      return Uint8List.fromList(memory.asTypedList(bytes.length));
    } finally {
      _free(memory);
    }
  }
}

typedef _Compare = Int32 Function(Pointer<Uint8>, Pointer<Uint8>);
