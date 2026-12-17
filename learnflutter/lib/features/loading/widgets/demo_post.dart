import 'package:flutter/material.dart';

/// A page of content, or its skeleton of exactly the same size.
class DemoPost extends StatelessWidget {
  const DemoPost({super.key, required this.isSkeleton});

  final bool isSkeleton;

  static const _places = [
    ('Hồ Xuân Hương', Icons.water_rounded, Color(0xFF0EA5E9)),
    ('Đồi chè Cầu Đất', Icons.grass_rounded, Color(0xFF16A34A)),
    ('Nhà ga Đà Lạt', Icons.train_rounded, Color(0xFFF97316)),
  ];

  Widget _slot(
    Widget child, {
    double? width,
    required double height,
    double radius = 6,
    Alignment alignment = Alignment.centerLeft,
  }) =>
      SizedBox(
        width: width,
        height: height,
        child: isSkeleton
            ? DecoratedBox(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(radius),
                ),
              )
            : FittedBox(fit: BoxFit.scaleDown, alignment: alignment, child: child),
      );

  Widget _row(IconData icon, Color color, String title, String subtitle) => Row(
        children: [
          _slot(
            CircleAvatar(
              radius: 24,
              backgroundColor: color,
              child: Icon(icon, color: Colors.white),
            ),
            width: 48,
            height: 48,
            radius: 24,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _slot(
                  Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                  width: 170,
                  height: 20,
                ),
                const SizedBox(height: 6),
                _slot(Text(subtitle), width: 110, height: 16),
              ],
            ),
          ),
        ],
      );

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            _row(Icons.person_rounded, const Color(0xFF7C3AED), 'Sổ tay du lịch', 'Vừa đăng'),
            const SizedBox(height: 16),
            if (isSkeleton)
              _slot(const SizedBox(), width: double.infinity, height: 170, radius: 18)
            else
              Container(
                height: 170,
                width: double.infinity,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(18),
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0xFFFDBA74), Color(0xFFDB2777), Color(0xFF4338CA)],
                  ),
                ),
                child: const Icon(Icons.landscape_rounded, size: 110, color: Colors.white70),
              ),
            const SizedBox(height: 14),
            _slot(
              const Text(
                'Ba ngày ở Đà Lạt',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
              ),
              width: 240,
              height: 26,
            ),
            for (final (title, icon, color) in _places) ...[
              const SizedBox(height: 16),
              _row(icon, color, title, 'Cách trung tâm 3 km'),
            ],
          ],
        ),
      );
}
