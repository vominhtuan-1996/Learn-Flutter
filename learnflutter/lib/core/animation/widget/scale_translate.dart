import 'package:flutter/material.dart';
import 'package:learnflutter/core/utils/device_dimension.dart';

/* ============================================================================
 * 🛠 WIDGET MAINTENANCE RULES & FUTURE DIRECTIONS (Quy tắc bảo trì Widget)
 * ============================================================================
 * 
 * 1. KIỂM TRA TRẠNG THÁI (PageController Safety):
 *    - QUY TẮC: Luôn kiểm tra `pageController.position.haveDimensions` trước khi 
 *      truy cập vào thuộc tính `page`. Nếu không, ứng dụng sẽ crash khi 
 *      `PageController` chưa được gắn (attach) vào bất kỳ PageView nào.
 * 
 * 2. HIỆU NĂNG TRANSFORM (Efficient Transformations):
 *    - QUY TẮC: Sử dụng `Transform` để thực hiện các biến đổi về Scale và Rotation 
 *      vì nó được thực hiện ở mức layer vẽ, không làm thay đổi layout của các 
 *      widget xung quanh, giúp tối ưu hiệu năng.
 * 
 * 3. TÍNH LINH HOẠT (Custom Transformation Logic):
 *    - ĐỊNH HƯỚNG: Trong tương lai, có thể cung cấp một `transformationBuilder` 
 *      (callback) để người dùng tự định nghĩa logic biến đổi (Fade, 3D Flip, 
 *      v.v.) dựa trên giá trị `value` thay vì hardcode `scale` và `rotateY`.
 * ============================================================================
 */

class ScaleTranslateBuilder extends StatelessWidget {
  const ScaleTranslateBuilder({
    super.key,
    required this.index,
    required this.pageController,
    required this.child,
  });

  static const double _minScale = 0.8;

  final int index;
  final PageController pageController;
  final Widget child;

  /// Distance from the centered page: 0 = centered, -1/1 = one page away.
  double get _offset {
    final ready = pageController.hasClients && pageController.position.haveDimensions;
    final page = ready ? pageController.page! : pageController.initialPage.toDouble();
    return (page - index).clamp(-1.0, 1.0);
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: pageController,
      builder: (context, child) {
        final offset = _offset;
        final scale = 1 - (1 - _minScale) * offset.abs();
        return Padding(
          padding: EdgeInsets.all(DeviceDimension.padding / 2),
          child: Transform(
            alignment: Alignment.center,
            transform: Matrix4.identity()
              ..setEntry(3, 2, 0.001)
              ..rotateY(offset * 0.2)
              ..scale(scale),
            child: child,
          ),
        );
      },
      child: child,
    );
  }
}
