# Isolate module — Tài liệu kỹ thuật

Module đẩy tác vụ nặng (parse JSON lớn, tính toán CPU) ra khỏi luồng UI để không rớt frame.
Hướng dẫn dùng từng bước, công thức mẫu và xử lý sự cố: xem [USER_GUIDE.md](USER_GUIDE.md).

## Thành phần

| File | Vai trò |
| --- | --- |
| `app_isolate_handler.dart` | `AppIsolateHandler` (singleton) — chạy một hàm trong Isolate mới qua `Isolate.run`, trả `Future<T>`. Dùng cho tác vụ một lần. |
| `json_parse.dart` | `parseJson<T>()` — parse một **mảng JSON** trong Isolate riêng, trả `Stream<T>`, có tuỳ chọn nâng cao (mapper, batch, timeout). |
| `api_service.dart` | `ApiService` — GET đơn giản bằng `package:http`, trả body dạng chuỗi (dùng cho màn hình demo). |

Màn hình demo: `lib/main_isolate.dart` (`IsolateJsonParsingScreen`), route `Routes.isolateParseScreen`.
Các demo Isolate khác (truyền dữ liệu, tiến trình vô hạn, so sánh hiệu năng): `lib/features/isolate/`.

## Chọn API nào

| Nhu cầu | Dùng |
| --- | --- |
| Tính toán một lần, trả một kết quả (decode JSON object, map list lớn, tính fib) | `AppIsolateHandler().compute(...)` |
| Mảng JSON lớn, muốn nhận từng phần tử / map sang model trong Isolate / cần timeout có kill Isolate | `parseJson<T>(...)` |
| Worker chạy lâu, giao tiếp 2 chiều liên tục | Tự viết `Isolate.spawn` + `SendPort` (xem `lib/features/isolate/infinite_process_page.dart`) |

## API

### `AppIsolateHandler`

```dart
Future<T> compute<T>(FutureOr<T> Function() computation, {String? debugName});
Future<T> parseJson<T>(T Function() parseTask, {String? debugName}); // alias của compute
```

- Chạy `computation` bằng `Isolate.run`; Isolate tự huỷ khi xong. Lỗi bên trong được ném lại nguyên vẹn ở luồng gọi.
- `debugName`: tên Isolate trong DevTools.
- Web: chạy trực tiếp trên luồng chính (Web không có `dart:isolate`).
- Không có timeout: `Isolate.run` không kill được từ bên ngoài. Cần huỷ giữa chừng thì dùng `parseJson` hoặc tự `Isolate.spawn`.

### `parseJson<T>`

```dart
Stream<T> parseJson<T>(
  String rawJson, {
  JsonItemMapper<T>? mapper,      // T Function(dynamic item), chạy trong Isolate
  int batchSize = 1,              // >= 1
  Duration? timeout,              // hạn tổng
  String debugName = 'parseJson',
});
```

| Tuỳ chọn | Mặc định | Ý nghĩa |
| --- | --- | --- |
| `mapper` | `null` | Map từng phần tử thành model **trong Isolate** (vd `Post.fromJson`). Không có thì phần tử được ép `as T`. |
| `batchSize` | `1` | Số phần tử gom vào một message gửi về luồng chính. Stream vẫn phát từng phần tử, đúng thứ tự. |
| `timeout` | `null` | Hạn cho toàn bộ quá trình. Quá hạn: Isolate bị kill, Stream báo `TimeoutException`. |
| `debugName` | `'parseJson'` | Tên Isolate trong DevTools. |

Lỗi của Stream:

| Tình huống | Lỗi |
| --- | --- |
| `batchSize < 1` | `ArgumentError` (trước khi spawn Isolate) |
| JSON hỏng, gốc không phải mảng, `mapper` ném lỗi | `RemoteError` (message + stack trace từ Isolate) |
| Quá `timeout` | `TimeoutException` |

Vòng đời: `ReceivePort` luôn được đóng và Isolate bị kill (`Isolate.immediate`) khi Stream kết thúc, gặp lỗi, quá hạn, hoặc người nghe huỷ sớm (`.first`, `.take(n)`, `subscription.cancel()`).

## Giao thức message (`parseJson`)

Isolate → luồng chính, qua một `ReceivePort`:

```text
_ParseBatch(items)   0..n lần   (mỗi lô tối đa batchSize phần tử, đã map)
_ParseDone           1 lần       kết thúc bình thường
_ParseFailed(e, st)  thay cho Done khi có lỗi
_ParseTimedOut       do Timer ở luồng chính tự gửi vào cổng khi quá timeout
```

Dùng class riêng làm tín hiệu (không dùng `null`) để phần tử `null` trong mảng JSON không làm Stream dừng sớm.

## Giới hạn và lưu ý

- Chỉ nhận **mảng** ở gốc JSON. Object gốc (`{...}`) → dùng `AppIsolateHandler().compute(() => jsonDecode(raw))`.
- Toàn bộ chuỗi được `jsonDecode` một lần trong Isolate: đây không phải streaming parser, RAM đỉnh vẫn ≈ kích thước JSON đã decode. Lợi ích là không block UI và nhận kết quả dần.
- Dữ liệu gửi qua Isolate bị **sao chép**. Model trả về từ `mapper` phải gửi được qua `SendPort` (không chứa `dart:ui`, `BuildContext`, socket, ...).
- `mapper` là closure thì mọi biến nó bắt cũng bị sao chép sang Isolate; ưu tiên hàm top-level/static hoặc constructor `fromJson`.
- `timeout` trên Web bị bỏ qua (parse chạy đồng bộ trên luồng chính).
- `batchSize` lớn giảm số message nhưng tăng độ trễ phần tử đầu tiên. Với vài trăm phần tử, `1` vẫn ổn; với hàng chục nghìn, thử 100–500 và đo bằng DevTools.

## Test

```bash
fvm flutter test test/core/services/isolate/json_parse_test.dart
```

Bao phủ: thứ tự phần tử, phần tử `null`, mảng rỗng, JSON hỏng, gốc không phải mảng, huỷ sớm, `mapper`, `batchSize` lẻ và không hợp lệ, `mapper` ném lỗi, quá `timeout` và xong trước `timeout`.
