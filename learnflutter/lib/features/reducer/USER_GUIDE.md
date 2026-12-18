# Reducer demo — Hướng dẫn sử dụng

Chi tiết API và quy tắc reducer: [README.md](README.md).

## 1. Dùng màn hình demo

1. Chạy app: `fvm flutter run -t lib/main.dart`.
2. Mở danh mục demo → nhóm **Network & Data** → **Reducer Screen**.
3. Thao tác:

| Muốn | Làm |
| --- | --- |
| Đổi bước nhảy | Chọn **±1 / ±5 / ±10** |
| Tăng / giảm | Bấm **+** / **−** (tự mờ khi chạm giới hạn −50 / 50) |
| Quay lại / làm lại | **Undo** / **Redo** — số trong ngoặc là số bước còn lại |
| Về 0 | **Reset** |
| Đặt số bất kỳ | Gõ vào ô **Đặt giá trị** → **Set** hoặc Enter. Số ngoài −50…50 bị kẹp về biên. |

Nhật ký bên dưới hiện tối đa 10 action gần nhất, mới nhất ở trên.

Lưu ý: sau khi Undo rồi bấm +/−/Set/Reset, nhánh Redo cũ bị xoá (giống trình soạn thảo văn bản).

## 2. Dùng reducer trong màn hình khác

```dart
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:learnflutter/features/reducer/counter_reducer.dart';

const _config = CounterConfig(min: 0, max: 10, initialValue: 1);

class QuantityPicker extends HookWidget {
  const QuantityPicker({super.key});

  @override
  Widget build(BuildContext context) {
    final store = useReducer<CounterState, CounterAction>(
      (state, action) => counterReducer(state, action, config: _config),
      initialState: CounterState.initial(_config),
      initialAction: const Reset(), // không đổi gì vì state đã ở initialValue
    );

    return Row(children: [
      IconButton(
        icon: const Icon(Icons.remove),
        onPressed: () => store.dispatch(const Decrement()),
      ),
      Text('${store.state.value}'),
      IconButton(
        icon: const Icon(Icons.add),
        onPressed: () => store.dispatch(const Increment()),
      ),
    ]);
  }
}
```

Cấu hình gợi ý:

| Trường hợp | `CounterConfig` |
| --- | --- |
| Chọn số lượng giỏ hàng | `min: 1, max: 99, initialValue: 1, historyLimit: 0, logLimit: 0` |
| Bộ đếm có undo | mặc định |
| Debug luồng action | tăng `logLimit` rồi in `state.log` |

## 3. Thêm action mới

Ví dụ thêm `Double` (nhân đôi):

1. Trong `counter_reducer.dart`, khai báo action:

   ```dart
   class Double extends CounterAction {
     const Double();

     @override
     String toString() => 'Double';
   }
   ```

2. Chạy `fvm flutter analyze`: `switch` trong `counterReducer` báo thiếu case (nhờ `sealed`).
3. Thêm case:

   ```dart
   case Double():
     return _moveTo(state, state.value * 2, action, config);
   ```

   Dùng `_moveTo` để tự có kẹp biên, undo và nhật ký.
4. Thêm test vào `test/modules/reducer/counter_reducer_test.dart`.

## 4. Áp dụng mẫu cho state khác

Giữ ba nguyên tắc:

1. **Reducer thuần**: không gọi API, không `print`, không `setState` trong reducer. Side effect (gọi API, lưu file) làm ở UI/Cubit, xong thì `dispatch` action mang kết quả.
2. **State bất biến**: luôn tạo object mới; trả nguyên state cũ khi không có gì đổi.
3. **Action là dữ liệu**: dùng `sealed class` có payload thay vì `enum` + `dynamic`.

Khi state cần dùng chung nhiều màn hình hoặc có side effect phức tạp, chuyển sang Cubit (`flutter_bloc`) như các feature khác trong dự án; reducer thuần này vẫn dùng lại được bên trong Cubit (`emit(counterReducer(state, action))`).

## 5. Sự cố thường gặp

| Triệu chứng | Nguyên nhân / cách xử lý |
| --- | --- |
| Bấm nút nhưng UI không đổi | Đang ở biên min/max, hoặc Undo/Redo hết bước — reducer trả state cũ nên không rebuild. Đúng thiết kế. |
| Redo biến mất | Đã có thay đổi mới sau Undo; nhánh redo bị xoá. |
| `Failed assertion: min <= max` | `CounterConfig` sai biên, hoặc `initialValue` nằm ngoài `min..max`. |
| `Failed assertion: step > 0` | Truyền bước âm/0 cho `Increment`/`Decrement`; muốn giảm thì dùng `Decrement`. |
| Lỗi "The type 'CounterAction' is not exhaustively matched" | Thêm action mới mà chưa thêm case vào `counterReducer`. |

## 6. Kiểm tra sau khi sửa

```bash
fvm flutter test test/modules/reducer
fvm flutter analyze lib/features/reducer
```
