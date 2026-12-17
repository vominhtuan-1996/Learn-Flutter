import 'package:flutter/material.dart';

/* ============================================================================
 * 🛠 WIDGET MAINTENANCE RULES & FUTURE DIRECTIONS (Quy trì bảo trì Widget)
 * ============================================================================
 * 
 * 1. TỐI ƯU VẼ (Repaint Optimization):
 *    - QUY TẮC: Với các animation chạy liên tục và có nhiều layer đè lên nhau 
 *      như Ripple, luôn bọc bằng `RepaintBoundary`. Điều này giúp Flutter tách 
 *      phần animation này thành một layer riêng, tránh repaint lại toàn bộ 
 *      các thành phần tĩnh khác trên màn hình.
 * 
 * 2. CẤU HÌNH LINH HOẠT (Customizable Ripples):
 *    - ĐỊNH HƯỚNG: Chuyển các giá trị hardcode (50, 100, 150...) và số lượng 
 *      vòng tròn thành tham số để người dùng có thể điều chỉnh độ rộng và 
 *      mật độ của Ripple.
 * 
 * 3. QUẢN LÝ TRẠNG THÁI (Auto-start Control):
 *    - ĐỊNH HƯỚNG: Thêm thuộc tính `animate` (bool) để cho phép dừng/chạy 
 *      animation từ bên ngoài (ví dụ: chỉ chạy khi Widget đang hiển thị).
 * 
 * 4. TƯƠNG THÍCH THEME:
 *    - QUY TẮC: Màu sắc mặc định nên lấy từ `ThemeData` để đảm bảo tính nhất quán.
 * ============================================================================
 */

class RippleAnimationWidget extends StatefulWidget {
  const RippleAnimationWidget({super.key, this.size = 160, this.color = Colors.red});

  final double size;
  final Color color;

  @override
  State<RippleAnimationWidget> createState() => RippleAnimationWidgetState();
}

class RippleAnimationWidgetState extends State<RippleAnimationWidget>
    with SingleTickerProviderStateMixin {
  static const int _waveCount = 3;

  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2400),
  )..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: SizedBox.square(
        dimension: widget.size,
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, _) => Stack(
            alignment: Alignment.center,
            children: [for (var i = 0; i < _waveCount; i++) _buildWave(i / _waveCount)],
          ),
        ),
      ),
    );
  }

  /// One circle growing from the center and fading out, [phase] cycles ahead.
  Widget _buildWave(double phase) {
    final progress = (_controller.value + phase) % 1;
    return Container(
      width: widget.size * progress,
      height: widget.size * progress,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: widget.color.withValues(alpha: 0.5 * (1 - progress)),
      ),
    );
  }
}
