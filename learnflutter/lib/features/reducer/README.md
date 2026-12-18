# Reducer demo — Tài liệu kỹ thuật

Demo quản lý state kiểu Redux bằng `useReducer` của `flutter_hooks`: một **reducer thuần**
nhận `(state, action)` và trả state mới, màn hình chỉ `dispatch` action.
Hướng dẫn dùng và mở rộng: [USER_GUIDE.md](USER_GUIDE.md).

## Thành phần

| File | Vai trò |
| --- | --- |
| `counter_reducer.dart` | `CounterConfig`, `CounterAction` (sealed), `CounterState`, `counterReducer()`. Không phụ thuộc Flutter UI → test thuần Dart. |
| `reducer_screen.dart` | `ReducerScreen` (`HookWidget`) — nối reducer vào UI qua `useReducer`. |

Route: `Routes.reducerScreen`. Danh mục demo: nhóm **Network & Data** → **Reducer Screen**.
Test: `test/modules/reducer/`.

## Luồng dữ liệu

```text
UI (onPressed) ──dispatch(action)──▶ useReducer ──▶ counterReducer(state, action, config)
      ▲                                                        │
      └──────────── rebuild khi state mới != state cũ ◀────────┘
```

`useReducer` chỉ rebuild khi reducer trả về object khác (so sánh `==`). Vì vậy reducer trả về
**đúng instance cũ** khi action không làm đổi gì (chạm biên, Undo khi rỗng) để tránh rebuild thừa
và tránh tạo bước undo rỗng.

## API

### `CounterConfig`

| Thuộc tính | Mặc định | Ý nghĩa |
| --- | --- | --- |
| `min`, `max` | `-100`, `100` | Biên giá trị. Mọi kết quả bị kẹp (`clamp`) vào khoảng này. |
| `initialValue` | `0` | Giá trị ban đầu và đích của `Reset`. Phải nằm trong `min..max`. |
| `historyLimit` | `20` | Số bước undo tối đa; bước cũ nhất bị bỏ khi vượt. `0` = tắt undo. |
| `logLimit` | `10` | Số action gần nhất giữ trong `state.log`. `0` = tắt nhật ký. |

Các ràng buộc trên được kiểm bằng `assert` (báo lỗi ở debug).

### `CounterAction` (sealed)

| Action | Payload | Hiệu ứng |
| --- | --- | --- |
| `Increment([step = 1])` | `step > 0` | `value + step`, kẹp biên |
| `Decrement([step = 1])` | `step > 0` | `value - step`, kẹp biên |
| `SetValue(value)` | `int` | đặt thẳng, kẹp biên |
| `Reset()` | – | về `initialValue` |
| `Undo()` | – | lùi một bước lịch sử |
| `Redo()` | – | tiến lại một bước đã undo |

`sealed` buộc `switch` trong reducer xử lý đủ mọi action: thêm action mới mà quên xử lý → lỗi biên dịch.

### `CounterState`

| Thuộc tính | Ý nghĩa |
| --- | --- |
| `value` | giá trị hiện tại |
| `past` | ngăn xếp undo (cũ → mới) |
| `future` | ngăn xếp redo (gần → xa) |
| `log` | các action gần nhất đã làm đổi state (cũ → mới) |
| `canUndo`, `canRedo` | tiện cho bật/tắt nút |

State và action dùng `Equatable` để so sánh theo giá trị (dùng trong test và khi log).

### `counterReducer`

```dart
CounterState counterReducer(
  CounterState state,
  CounterAction action, {
  CounterConfig config = const CounterConfig(),
});
```

Quy tắc:

- Action làm đổi giá trị → đẩy giá trị cũ vào `past`, **xoá `future`** (nhánh redo cũ mất), ghi `log`.
- Kết quả bằng giá trị hiện tại (vd `Increment` khi đã ở `max`) → trả nguyên `state`, không ghi gì.
- `Undo`/`Redo` khi ngăn xếp rỗng → trả nguyên `state`.
- `Undo`/`Redo` có ghi vào `log` nhưng không tạo bước lịch sử mới.

## Màn hình demo

Cấu hình demo: `min -50`, `max 50`, `historyLimit 20`, `logLimit 10`. Màn hình có:

- Chọn bước nhảy ±1 / ±5 / ±10 (`useState`), nút −/+ tự tắt khi chạm biên.
- Undo / Redo kèm số bước còn lại, Reset (tắt khi đang ở giá trị ban đầu).
- Ô nhập "Đặt giá trị": chỉ cho gõ số nguyên (có dấu âm), số không hợp lệ hiện lỗi, số ngoài biên bị kẹp.
- Nhật ký action mới nhất ở trên.

## Test

```bash
fvm flutter test test/modules/reducer
```

- `counter_reducer_test.dart`: cộng/trừ theo bước, kẹp biên, trả instance cũ khi không đổi, reset,
  undo/redo, xoá redo sau thay đổi mới, undo/redo rỗng, `historyLimit`, `logLimit`, tắt lịch sử.
- `reducer_screen_test.dart`: chọn bước rồi tăng và undo; nhập số ngoài biên bị kẹp, nhập sai hiện lỗi.

## Thay đổi so với bản cũ

- Bỏ `enum Actions` (trùng tên widget `Actions` của Flutter) và reducer nhận `dynamic`.
- Bỏ `showLoading` + `print` quanh nút add và nút "File Picker" không làm gì.
- Thêm action có payload, biên min/max, undo/redo, nhật ký, nhập giá trị.
