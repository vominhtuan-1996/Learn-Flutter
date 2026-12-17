# LuxuryCardStack

Bộ thẻ xoay vòng: ném thẻ trên cùng theo hướng bất kỳ, thẻ bay ra rồi luồn về sau cùng. Thả khi chưa đủ ngưỡng thì thẻ bật về bằng lò xo.

```dart
import 'package:learnflutter/shared/widgets/display/luxury_card_stack/luxury_card_stack.dart';

LuxuryCardStackView(
  items: cards,
  cardBuilder: (context, item, index) => MyCard(item),
  onCardTap: (index) => openDetail(index),
  onSwipeEnd: (index) => debugPrint('Thẻ $index đã ra sau'),
)
```

## `LuxuryCardStackView<T>`

| Tham số | Mặc định | Ý nghĩa |
|---|---|---|
| `items` | bắt buộc | Dữ liệu kiểu bất kỳ. Widget không sửa danh sách này |
| `cardBuilder` | bắt buộc | Vẽ một thẻ. `index` là vị trí trong `items`, không đổi khi thẻ di chuyển |
| `controller` | tự tạo | Điều khiển từ ngoài. Nơi tạo phải tự `dispose` |
| `visibleCount` | `3` | Số thẻ nhìn thấy |
| `cardSize` | rộng 80%, tỉ lệ 1.6 | Kích thước thẻ |
| `onSwipeEnd` | `null` | Chỉ số thẻ vừa ra sau do người dùng ném |
| `onCardTap` | `null` | Chỉ số thẻ trên cùng vừa được chạm |

Ném thẻ khi kéo quá 110px hoặc nhanh hơn 800px/giây.

## `LuxuryCardStackController`

| Thành phần | Mục đích |
|---|---|
| `next()` / `previous()` | Chuyển thẻ có hiệu ứng, `previous` là `next` chạy ngược |
| `jumpTo(index)` | Đưa thẻ lên trên ngay, không hiệu ứng |
| `turns` | Số thẻ đã ra sau. Thẻ trên cùng là `turns % items.length` |

## Kết hợp Hero

Bọc `Hero` bên trong `cardBuilder`, mỗi thẻ một tag. Nếu màn chi tiết cho vuốt sang thẻ khác, gọi `controller.jumpTo(index)` mỗi khi đổi trang để Hero bay về đúng thẻ trên cùng.

Demo: `lib/features/component_demos/luxury_card_stack_test_screen.dart`

## `LuxuryCardWidget`, `LuxuryCardItem`

Thẻ mẫu dùng `Image.asset`, không bắt buộc.
