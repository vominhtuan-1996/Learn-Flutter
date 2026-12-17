import 'package:flutter/material.dart';

/* ============================================================================
 * 🛠 WIDGET MAINTENANCE RULES & FUTURE DIRECTIONS (Quy tắc bảo trì Widget)
 * ============================================================================
 * 
 * 1. TÍNH TÁI SỬ DỤNG (High Reusability):
 *    - QUY TẮC: Các thuộc tính như `Duration`, `Color`, `Curve` nên được truyền qua 
 *      Constructor thay vì hardcode. Điều này giúp Widget linh hoạt hơn.
 * 
 * 2. TỐI ƯU REBUILD (AnimatedBuilder Optimization):
 *    - QUY TẮC: Luôn sử dụng `AnimatedBuilder` để chỉ vẽ lại những phần thực sự 
 *      thay đổi (như kích thước, màu sắc). Tránh gọi `setState` cho toàn bộ widget 
 *      lớn nếu chỉ có một icon đang chuyển động.
 * 
 * 3. QUẢN LÝ TÀI NGUYÊN (Resource Disposal):
 *    - QUY TẮC: Bắt buộc phải có `_animationController.dispose()`. Các widget 
 *      animation lặp lại (repeat) nếu không được dispose sẽ chạy ngầm vĩnh viễn.
 * 
 * 4. HỖ TRỢ ACCESSIBILITY (Screen Reader Support):
 *    - ĐỊNH HƯỚNG: Bổ sung nhãn `semanticLabel` cho các icon đang animation để 
 *      người khiếm thị vẫn hiểu được trạng thái (VD: "Đang xoay", "Đã thích").
 * 
 * 5. TƯƠNG THÍCH THEME (Theme Integration):
 *    - ĐỊNH HƯỚNG: Màu sắc mặc định nên lấy từ `Theme.of(context).primaryColor` 
 *      thay vì `Colors.red` để tự động khớp với brand của ứng dụng.
 * ============================================================================
 */

class IconAnimationWidget extends StatefulWidget {
  const IconAnimationWidget({super.key, this.isRotate = false, this.icon = Icons.favorite_sharp});

  /// true: swings left and right. false: heartbeat.
  final bool isRotate;
  final IconData icon;

  @override
  State<IconAnimationWidget> createState() => IconAnimationWidgetState();
}

class IconAnimationWidgetState extends State<IconAnimationWidget>
    with SingleTickerProviderStateMixin {
  static const double _size = 48;

  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 600),
  )..repeat(reverse: true);

  late final Animation<double> _curve =
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final icon = Icon(widget.icon, size: _size, color: Colors.red);
    return Center(
      widthFactor: 1,
      heightFactor: 1,
      child: widget.isRotate
          ? RotationTransition(turns: Tween(begin: -0.05, end: 0.05).animate(_curve), child: icon)
          : ScaleTransition(scale: Tween(begin: 0.7, end: 1.0).animate(_curve), child: icon),
    );
  }
}
