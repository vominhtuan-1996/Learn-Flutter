# Hướng dẫn sử dụng module Animation

Module này cung cấp các Widget và Helper hỗ trợ tạo hiệu ứng chuyển động (Animation) đẹp mắt và mượt mà cho ứng dụng.

## Cấu trúc thư mục
- `lib/core/animation/animation_helper.dart`: Lớp Helper cung cấp các ví dụ mẫu và hàm khởi tạo nhanh các animation.
- `lib/core/animation/animation_screen.dart`: Màn hình demo tổng hợp các loại transition.
- `lib/core/animation/widget/`: Thư mục chứa các Widget animation riêng biệt (Icon, ListView, Ripple, v.v.).
- `lib/core/animation/core_anim/`: Các animation primitive dùng chung.
- `lib/core/animation/sliver_animation/`: Animation cho sliver / scroll-driven effects.
- `lib/core/animation/performance/`: Tiện ích đo và tối ưu hiệu năng animation.
- `lib/core/animation/hero_animation/hero_animation_screen.dart`: Demo Hero transition (`HeroGalleryScreen`), mỗi card giải thích một kỹ thuật.

## Các Widget Animation tiêu biểu

### 1. IconAnimationWidget
Hỗ trợ tạo hiệu ứng xoay (Rotate) hoặc nhịp tim (Heartbeat) cho bất kỳ IconData nào.
```dart
const IconAnimationWidget(
  isRotate: true,
  icon: Icons.notifications_active,
)
```

### 2. RippleAnimationWidget
Hiệu ứng vòng tròn lan tỏa thường dùng cho các nút bấm quan trọng hoặc trạng thái chờ.

### 3. ListViewAnimated
Hỗ trợ hiển thị danh sách với hiệu ứng trượt vào từng phần tử (Slide-in) cực kỳ chuyên nghiệp.

### 4. Hero Animation (`hero_animation/`)
Card bay sang màn chi tiết. Bốn điểm chính: cùng `tag`, đường bay cung tròn, bo góc đổi dần trong lúc bay, nội dung chữ vào sau.

```dart
Hero(
  tag: 'photo-42',
  createRectTween: (begin, end) => MaterialRectCenterArcTween(begin: begin, end: end),
  flightShuttleBuilder: ..., // nội suy bo góc theo animation
  child: ...,
)
```
Nâng cao (`hero_advanced_screen.dart`): chữ cùng bay (`TextStyle.lerp`), kéo để đóng (`opaque: false`), vuốt ảnh rồi bay về đúng thumbnail (`HeroMode`), mở card thành trang (container transform).

Táo bạo (`hero_bold_screen.dart`): vỡ mảnh rồi ghép lại (`CustomPainter`), lật thẻ 3D (`Matrix4`), xòe bộ bài lệch nhịp (`RectTween` + `Interval`), giọt thạch biến hình (`CustomClipper`).

Siêu thực (`hero_surreal_screen.dart`, `warp_route.dart`, `warp_painters.dart`): màn cũ bị hố đen hút, cháy, gợn sóng, cuộn như giấy, kéo giãn thành siêu không gian (fragment shader trong `shaders/`) hoặc vỡ kính, tan thành bụi, chui ra kiểu thần đèn (lưới tam giác `drawVertices`).

Xem demo tại `Routes.heroAnimationScreen`.

## Các quy tắc quan trọng (Maintenance Rules)

1. **Quản lý Vòng đời (Lifecycle):** 
   - Luôn gọi `_animationController.dispose()` trong hàm `dispose()` của StatefulWidget để tránh rò rỉ Ticker.
2. **Tối ưu hiệu năng:** 
   - Sử dụng `RepaintBoundary` cho các animation chạy liên tục để giảm tải cho việc vẽ lại giao diện.
3. **Implicit vs Explicit:** 
   - Ưu tiên dùng `AnimatedContainer` cho thay đổi đơn giản. Chỉ dùng `AnimationController` khi cần điều khiển phức tạp (lặp lại, đảo ngược).
4. **Motion Consistency:** 
   - Luôn sử dụng hằng số Curve và Duration từ theme chung để đảm bảo cảm giác chuyển động nhất quán.

## Định hướng phát triển
- Xây dựng thư viện các Page Transition mẫu (Slide, Fade, Scale).
- Hỗ trợ "Reduce Motion" để tự động tắt animation trên các thiết bị bật chế độ tiết kiệm hoặc hỗ trợ người khuyết tật.
