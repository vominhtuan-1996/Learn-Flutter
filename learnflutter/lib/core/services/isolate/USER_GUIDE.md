# Isolate module — Hướng dẫn sử dụng

Hướng dẫn từng bước dùng module Isolate trong LearnFlutter. Chi tiết API, giao thức và giới hạn: [README.md](README.md).

## 1. Xem demo trong app

1. Chạy app: `fvm flutter run -t lib/main.dart` (đo hiệu năng thì dùng `--profile` trên máy thật).
2. Mở danh mục demo → nhóm **Network & Data** → **Isolate Parse Data**.
3. Màn hình tải 100 bài viết từ `jsonplaceholder.typicode.com/posts`, parse trong Isolate `posts-parser` (lô 20 phần tử, timeout 10 giây), rồi hiện danh sách có hiệu ứng trượt.
4. Bấm nút ⟳ để tải lại. Mất mạng hoặc quá hạn → màn hình hiện `Error: ...`.

Muốn thấy Isolate chạy: mở DevTools → tab **CPU Profiler** hoặc **Memory**, tìm Isolate tên `posts-parser`.

## 2. Parse một mảng JSON thành danh sách

```dart
import 'package:learnflutter/core/services/isolate/json_parse.dart';

final items = await parseJson<dynamic>(rawJson).toList();
```

## 3. Parse thẳng ra model (chạy `fromJson` trong Isolate)

```dart
class Post {
  final int id;
  final String title;
  const Post(this.id, this.title);

  // Hàm static/top-level: an toàn nhất để chạy trong Isolate.
  static Post fromJson(dynamic json) {
    final map = json as Map<String, dynamic>;
    return Post(map['id'] as int, map['title'] as String);
  }
}

final posts = await parseJson<Post>(rawJson, mapper: Post.fromJson).toList();
```

Luồng chính nhận `Post` đã dựng sẵn, không phải duyệt `Map` thêm lần nữa.

## 4. Mảng lớn: gửi theo lô

```dart
final stream = parseJson<Post>(
  rawJson,
  mapper: Post.fromJson,
  batchSize: 200, // 200 phần tử / message thay vì 1
);
```

Cách chọn `batchSize`:

| Số phần tử | Gợi ý |
| --- | --- |
| < 1.000 | để mặc định `1` |
| 1.000 – 50.000 | 100 – 500 |
| Cần hiện phần tử đầu thật nhanh | giữ nhỏ (1 – 20) |

Đo trước/sau bằng DevTools ở chế độ `--profile`, đừng đoán.

## 5. Đặt hạn và xử lý lỗi

```dart
try {
  final posts = await parseJson<Post>(
    rawJson,
    mapper: Post.fromJson,
    timeout: const Duration(seconds: 5),
    debugName: 'feed-parser',
  ).toList();
} on TimeoutException {
  // Quá 5 giây: Isolate đã bị kill.
} on RemoteError catch (e) {
  // JSON hỏng, gốc không phải mảng, hoặc fromJson ném lỗi. e.stackTrace là stack trong Isolate.
}
```

## 6. Hiện dần từng phần tử lên UI

```dart
final _items = <Post>[];
StreamSubscription<Post>? _sub;

void _load(String rawJson) {
  _sub?.cancel();
  _items.clear();
  _sub = parseJson<Post>(rawJson, mapper: Post.fromJson, batchSize: 50).listen(
    (post) => setState(() => _items.add(post)),
    onError: (Object e) => setState(() => _error = e),
  );
}

@override
void dispose() {
  _sub?.cancel(); // huỷ subscription → Isolate bị kill, cổng được đóng
  super.dispose();
}
```

Luôn `cancel()` trong `dispose()`. Gọi `setState` cho từng phần tử chỉ hợp với danh sách vừa phải; mảng rất lớn thì gom theo lô hoặc dùng `.toList()`.

## 7. Tác vụ một lần: `AppIsolateHandler`

```dart
import 'package:learnflutter/core/services/isolate/app_isolate_handler.dart';

// JSON gốc là object, không phải mảng
final config = await AppIsolateHandler().compute(
  () => jsonDecode(rawJson) as Map<String, dynamic>,
  debugName: 'config-decode',
);

// Tính toán nặng
final result = await AppIsolateHandler().compute(() => fib(40));
```

## 8. Sự cố thường gặp

| Triệu chứng | Nguyên nhân / cách xử lý |
| --- | --- |
| `RemoteError: FormatException: Expected a JSON array` | Gốc JSON là object. Lấy mảng con trước, hoặc dùng `AppIsolateHandler().compute`. |
| `Illegal argument in isolate message` (dạng `RemoteError` nếu do giá trị `mapper` trả về; ném ngay khi gọi nếu do biến closure `mapper` bắt) | Object không gửi được qua Isolate: `BuildContext`, widget, `dart:ui` Image, socket... Trả về model thuần dữ liệu, dùng hàm static/top-level. |
| `type 'X' is not a subtype of type 'Y'` khi không có `mapper` | `T` không khớp dữ liệu thô. Dùng `parseJson<dynamic>` hoặc truyền `mapper`. |
| `ArgumentError: batchSize must be >= 1` | Truyền `batchSize` từ 1 trở lên. |
| `TimeoutException` dù JSON nhỏ | `timeout` quá ngắn so với `mapper`, hoặc máy đang chạy debug (chậm hơn profile/release nhiều lần). |
| UI vẫn giật | Việc nặng nằm ngoài Isolate (vd `setState` từng phần tử với hàng chục nghìn item, hoặc dựng widget nặng). Tăng `batchSize`, gom rồi `setState` một lần, đo bằng DevTools. |

## 9. Kiểm tra sau khi sửa module

```bash
fvm flutter test test/core/services/isolate/json_parse_test.dart
fvm flutter analyze lib/core/services/isolate
```
