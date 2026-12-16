import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:learnflutter/app/theme/app_colors.dart';

/// Thanh đánh giá sao: chạm hoặc **kéo ngang** để chọn (hỗ trợ nửa sao),
/// sao vừa chọn nảy nhẹ; screen reader đọc / chỉnh được bằng thao tác tăng/giảm.
class RatingBar extends StatefulWidget {
  final double rating;
  final int maxRating;
  final ValueChanged<double>? onRatingChanged;
  final bool readOnly;
  final double size;
  final Color? color;
  final bool halfStarEnabled;

  const RatingBar({
    super.key,
    this.rating = 0,
    this.maxRating = 5,
    this.onRatingChanged,
    this.readOnly = false,
    this.size = 32,
    this.color,
    this.halfStarEnabled = false,
  });

  @override
  State<RatingBar> createState() => _RatingBarState();
}

class _RatingBarState extends State<RatingBar> {
  late double _rating;

  @override
  void initState() {
    super.initState();
    _rating = widget.rating;
  }

  @override
  void didUpdateWidget(RatingBar old) {
    super.didUpdateWidget(old);
    if (old.rating != widget.rating) _rating = widget.rating;
  }

  double get _step => widget.halfStarEnabled ? 0.5 : 1;

  /// Rating for a horizontal position across the whole bar.
  double _ratingAt(double dx) {
    final raw = (dx / widget.size).clamp(0.0, widget.maxRating.toDouble());
    final snapped = widget.halfStarEnabled ? (raw * 2).ceil() / 2 : raw.ceilToDouble();
    return snapped.clamp(_step, widget.maxRating.toDouble());
  }

  void _set(double r) {
    if (widget.readOnly || r == _rating) return;
    setState(() => _rating = r);
    HapticFeedback.selectionClick();
    widget.onRatingChanged?.call(r);
  }

  IconData _iconFor(int index) {
    if (_rating >= index + 1) return Icons.star_rounded;
    if (_rating >= index + 0.5) return Icons.star_half_rounded;
    return Icons.star_outline_rounded;
  }

  @override
  Widget build(BuildContext context) {
    final starColor = widget.color ?? AppColors.orange;
    final label = '${_rating % 1 == 0 ? _rating.toInt() : _rating} trên ${widget.maxRating} sao';

    return Semantics(
      label: 'Đánh giá',
      value: label,
      slider: !widget.readOnly,
      increasedValue: widget.readOnly ? null : '${(_rating + _step).clamp(0, widget.maxRating)}',
      decreasedValue: widget.readOnly ? null : '${(_rating - _step).clamp(_step, widget.maxRating)}',
      onIncrease: widget.readOnly
          ? null
          : () => _set((_rating + _step).clamp(_step, widget.maxRating.toDouble())),
      onDecrease: widget.readOnly
          ? null
          : () => _set((_rating - _step).clamp(_step, widget.maxRating.toDouble())),
      excludeSemantics: true,
      child: GestureDetector(
        onTapUp: widget.readOnly ? null : (d) => _set(_ratingAt(d.localPosition.dx)),
        onHorizontalDragUpdate:
            widget.readOnly ? null : (d) => _set(_ratingAt(d.localPosition.dx)),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: List.generate(widget.maxRating, (i) {
            final lit = _rating > i;
            return AnimatedScale(
              // The highest lit star pops slightly.
              scale: lit && _rating <= i + 1 ? 1.15 : 1,
              duration: const Duration(milliseconds: 180),
              curve: Curves.easeOutBack,
              child: Icon(_iconFor(i), size: widget.size, color: starColor),
            );
          }),
        ),
      ),
    );
  }
}
