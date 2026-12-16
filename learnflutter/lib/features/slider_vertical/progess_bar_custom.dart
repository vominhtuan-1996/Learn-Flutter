import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';

/// Lightweight slider drawn by its own [RenderBox]: a track, an active
/// segment and a pill thumb, horizontal or vertical (bottom = [min]).
///
/// [value] is applied whenever the parent passes a new one; between
/// rebuilds the bar keeps the value the user dragged to, so it also works
/// without the parent calling setState.
class ProgressBar extends LeafRenderObjectWidget {
  const ProgressBar({
    super.key,
    required this.value,
    required this.barColor,
    required this.thumbColor,
    this.min = 0,
    this.max = 100,
    this.axis = Axis.horizontal,
    this.divisions,
    this.thumbSize = 20.0,
    this.strokeWidth = 8,
    this.strokeCap = StrokeCap.round,
    this.showLabel = true,
    this.labelStyle = const TextStyle(
        color: Colors.black, fontWeight: FontWeight.bold, fontSize: 16),
    this.labelBackground,
    this.labelFormatter,
    this.jumpOnTap = true,
    this.haptics = false,
    this.semanticLabel = 'Progress bar',
    this.onChanged,
    this.onChangeEnd,
  })  : assert(max > min, 'max phải lớn hơn min'),
        assert(divisions == null || divisions > 0);

  final double value;
  final double min;
  final double max;
  final Axis axis;

  /// Snap to this many equal steps; null = continuous.
  final int? divisions;
  final Color barColor;
  final Color thumbColor;
  final double thumbSize;
  final double strokeWidth;
  final StrokeCap strokeCap;
  final bool showLabel;
  final TextStyle labelStyle;

  /// Pill behind the label; null = plain text.
  final Color? labelBackground;
  final String Function(double value)? labelFormatter;

  /// true: touching the track moves the thumb there.
  /// false: the thumb only moves by the drag distance.
  final bool jumpOnTap;

  /// Selection click on every step (or at the ends when continuous).
  final bool haptics;
  final String semanticLabel;
  final ValueChanged<double>? onChanged;
  final ValueChanged<double>? onChangeEnd;

  @override
  RenderProgressBar createRenderObject(BuildContext context) =>
      RenderProgressBar(
        value: value,
        min: min,
        max: max,
        axis: axis,
        divisions: divisions,
        barColor: barColor,
        thumbColor: thumbColor,
        thumbSize: thumbSize,
        strokeWidth: strokeWidth,
        strokeCap: strokeCap,
        showLabel: showLabel,
        labelStyle: labelStyle,
        labelBackground: labelBackground,
        labelFormatter: labelFormatter,
        jumpOnTap: jumpOnTap,
        haptics: haptics,
        semanticLabel: semanticLabel,
        onChanged: onChanged,
        onChangeEnd: onChangeEnd,
      );

  @override
  void updateRenderObject(
      BuildContext context, RenderProgressBar renderObject) {
    renderObject
      ..min = min
      ..max = max
      ..divisions = divisions
      ..value = value
      ..axis = axis
      ..barColor = barColor
      ..thumbColor = thumbColor
      ..thumbSize = thumbSize
      ..strokeWidth = strokeWidth
      ..strokeCap = strokeCap
      ..showLabel = showLabel
      ..labelStyle = labelStyle
      ..labelBackground = labelBackground
      ..labelFormatter = labelFormatter
      ..jumpOnTap = jumpOnTap
      ..haptics = haptics
      ..semanticLabel = semanticLabel
      ..onChanged = onChanged
      ..onChangeEnd = onChangeEnd;
  }

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(DoubleProperty('value', value))
      ..add(DoubleProperty('min', min))
      ..add(DoubleProperty('max', max))
      ..add(EnumProperty<Axis>('axis', axis))
      ..add(IntProperty('divisions', divisions));
  }
}

class RenderProgressBar extends RenderBox {
  RenderProgressBar({
    required double value,
    required double min,
    required double max,
    required Axis axis,
    required int? divisions,
    required Color barColor,
    required Color thumbColor,
    required double thumbSize,
    required double strokeWidth,
    required StrokeCap strokeCap,
    required bool showLabel,
    required TextStyle labelStyle,
    required Color? labelBackground,
    required String Function(double)? labelFormatter,
    required this.jumpOnTap,
    required this.haptics,
    required String semanticLabel,
    this.onChanged,
    this.onChangeEnd,
  })  : _min = min,
        _max = max,
        _axis = axis,
        _divisions = divisions,
        _barColor = barColor,
        _thumbColor = thumbColor,
        _thumbSize = thumbSize,
        _strokeWidth = strokeWidth,
        _strokeCap = strokeCap,
        _showLabel = showLabel,
        _labelStyle = labelStyle,
        _labelBackground = labelBackground,
        _labelFormatter = labelFormatter,
        _semanticLabel = semanticLabel,
        _externalValue = value {
    _fraction = _snap(_toFraction(value));
    _buildRecognizer();
  }

  static const _labelGap = 6.0;
  static const _labelPadding = EdgeInsets.symmetric(horizontal: 6, vertical: 2);
  static const _fallbackLength = 200.0;
  static const _semanticStep = 0.05;

  late DragGestureRecognizer _drag;

  /// Separate tap recognizer: inside a scroll view a plain tap would
  /// otherwise be won by the scrollable's drag recognizer.
  late final TapGestureRecognizer _tap = TapGestureRecognizer()
    ..onTapUp = (details) {
      if (!jumpOnTap) return;
      _jumpTo(details.localPosition);
      onChangeEnd?.call(currentValue);
    };
  final TextPainter _label = TextPainter(textDirection: TextDirection.ltr);
  String? _labelText;

  /// Position of the thumb, 0..1 from [min] to [max].
  double _fraction = 0;
  double _externalValue;

  bool jumpOnTap;
  bool haptics;
  ValueChanged<double>? onChanged;
  ValueChanged<double>? onChangeEnd;

  double get currentValue => _min + _fraction * (_max - _min);

  // ---- properties -------------------------------------------------------

  double get value => currentValue;
  set value(double v) {
    // Only an actually new value from the parent overrides the dragged one.
    if (v == _externalValue) return;
    _externalValue = v;
    _fraction = _snap(_toFraction(v));
    markNeedsPaint();
    markNeedsSemanticsUpdate();
  }

  double _min;
  set min(double v) {
    if (v == _min) return;
    _min = v;
    _fraction = _snap(_toFraction(_externalValue));
    markNeedsLayout();
  }

  double _max;
  set max(double v) {
    if (v == _max) return;
    _max = v;
    _fraction = _snap(_toFraction(_externalValue));
    markNeedsLayout();
  }

  Axis _axis;
  set axis(Axis v) {
    if (v == _axis) return;
    _axis = v;
    _drag.dispose();
    _buildRecognizer();
    markNeedsLayout();
  }

  int? _divisions;
  set divisions(int? v) {
    if (v == _divisions) return;
    _divisions = v;
    _fraction = _snap(_fraction);
    markNeedsPaint();
  }

  Color _barColor;
  set barColor(Color v) {
    if (v == _barColor) return;
    _barColor = v;
    markNeedsPaint();
  }

  Color _thumbColor;
  set thumbColor(Color v) {
    if (v == _thumbColor) return;
    _thumbColor = v;
    markNeedsPaint();
  }

  double _thumbSize;
  set thumbSize(double v) {
    if (v == _thumbSize) return;
    _thumbSize = v;
    markNeedsLayout();
  }

  double _strokeWidth;
  set strokeWidth(double v) {
    if (v == _strokeWidth) return;
    _strokeWidth = v;
    markNeedsLayout();
  }

  StrokeCap _strokeCap;
  set strokeCap(StrokeCap v) {
    if (v == _strokeCap) return;
    _strokeCap = v;
    markNeedsPaint();
  }

  bool _showLabel;
  set showLabel(bool v) {
    if (v == _showLabel) return;
    _showLabel = v;
    markNeedsLayout();
  }

  TextStyle _labelStyle;
  set labelStyle(TextStyle v) {
    if (v == _labelStyle) return;
    _labelStyle = v;
    _labelText = null;
    markNeedsLayout();
  }

  Color? _labelBackground;
  set labelBackground(Color? v) {
    if (v == _labelBackground) return;
    _labelBackground = v;
    markNeedsPaint();
  }

  String Function(double)? _labelFormatter;
  set labelFormatter(String Function(double)? v) {
    _labelFormatter = v;
    _labelText = null;
    markNeedsLayout();
  }

  String _semanticLabel;
  set semanticLabel(String v) {
    if (v == _semanticLabel) return;
    _semanticLabel = v;
    markNeedsSemanticsUpdate();
  }

  // ---- value math -------------------------------------------------------

  double _toFraction(double v) => ((v - _min) / (_max - _min)).clamp(0.0, 1.0);

  double _snap(double f) {
    final d = _divisions;
    return d == null ? f : (f * d).round() / d;
  }

  String _format(double v) => _labelFormatter?.call(v) ?? v.round().toString();

  bool get _vertical => _axis == Axis.vertical;
  double get _inset => _strokeWidth / 2;
  double get _length => (_vertical ? size.height : size.width) - 2 * _inset;

  /// Main-axis pixel position of a fraction, bottom-up when vertical.
  double _positionOf(double f) =>
      _vertical ? size.height - _inset - f * _length : _inset + f * _length;

  void _setFraction(double f, {bool notify = true}) {
    final next = _snap(f.clamp(0.0, 1.0));
    if (next == _fraction) return;
    final hitEnd = next == 0 || next == 1;
    if (haptics && (_divisions != null || hitEnd)) {
      HapticFeedback.selectionClick();
    }
    _fraction = next;
    if (notify) onChanged?.call(currentValue);
    markNeedsPaint();
    markNeedsSemanticsUpdate();
  }

  // ---- gestures ---------------------------------------------------------

  /// Unsnapped fraction while dragging, so small drags still add up.
  double _dragFraction = 0;

  void _buildRecognizer() {
    _drag = (_vertical
        ? VerticalDragGestureRecognizer()
        : HorizontalDragGestureRecognizer())
      ..onStart = (details) {
        _dragFraction = _fraction;
        if (jumpOnTap) _jumpTo(details.localPosition);
      }
      ..onUpdate = (details) {
        if (jumpOnTap) {
          _jumpTo(details.localPosition);
        } else {
          final delta = _vertical ? -details.delta.dy : details.delta.dx;
          _dragFraction = (_dragFraction + delta / _length).clamp(0.0, 1.0);
          _setFraction(_dragFraction);
        }
      }
      ..onEnd = (_) => onChangeEnd?.call(currentValue);
  }

  void _jumpTo(Offset local) {
    final along =
        _vertical ? size.height - _inset - local.dy : local.dx - _inset;
    _setFraction(along / _length);
  }

  @override
  bool hitTestSelf(Offset position) => true;

  @override
  void handleEvent(PointerEvent event, BoxHitTestEntry entry) {
    assert(debugHandleEvent(event, entry));
    if (event is PointerDownEvent && onChanged != null) {
      _drag.addPointer(event);
      _tap.addPointer(event);
    }
  }

  @override
  void dispose() {
    _drag.dispose();
    _tap.dispose();
    _label.dispose();
    super.dispose();
  }

  // ---- layout -----------------------------------------------------------

  /// Space the label needs across the track: its height when horizontal
  /// (label above), its widest possible width when vertical (label left).
  double get _labelExtent {
    if (!_showLabel) return 0;
    final probe = TextPainter(
      textDirection: TextDirection.ltr,
      text: TextSpan(
          style: _labelStyle,
          text: _format(_min).length >= _format(_max).length
              ? _format(_min)
              : _format(_max)),
    )..layout();
    final extent = _vertical
        ? probe.width + _labelPadding.horizontal
        : probe.height + _labelPadding.vertical;
    probe.dispose();
    return extent + _labelGap;
  }

  @override
  Size computeDryLayout(covariant BoxConstraints constraints) {
    final cross = _thumbSize + _labelExtent;
    final along = _vertical
        ? (constraints.hasBoundedHeight
            ? constraints.maxHeight
            : _fallbackLength)
        : (constraints.hasBoundedWidth
            ? constraints.maxWidth
            : _fallbackLength);
    return constraints
        .constrain(_vertical ? Size(cross, along) : Size(along, cross));
  }

  @override
  void performLayout() {
    size = computeDryLayout(constraints);
    _laidOutLabelExtent = _labelExtent;
  }

  /// [_labelExtent] measured at layout, so paint does not re-measure text.
  double _laidOutLabelExtent = 0;

  @override
  double computeMinIntrinsicWidth(double height) =>
      _vertical ? _thumbSize + _labelExtent : 100;
  @override
  double computeMaxIntrinsicWidth(double height) =>
      computeMinIntrinsicWidth(height);
  @override
  double computeMinIntrinsicHeight(double width) =>
      _vertical ? 100 : _thumbSize + _labelExtent;
  @override
  double computeMaxIntrinsicHeight(double width) =>
      computeMinIntrinsicHeight(width);

  // ---- paint ------------------------------------------------------------

  @override
  void paint(PaintingContext context, Offset offset) {
    final canvas = context.canvas;
    canvas.save();
    canvas.translate(offset.dx, offset.dy);

    final labelExtent = _laidOutLabelExtent;
    // Track centre line across the cross axis (label sits before it).
    final cross = labelExtent + _thumbSize / 2;
    Offset at(double main) =>
        _vertical ? Offset(cross, main) : Offset(main, cross);

    final start = at(_positionOf(0)),
        end = at(_positionOf(1)),
        thumb = at(_positionOf(_fraction));
    final track = Paint()
      ..strokeWidth = _strokeWidth
      ..strokeCap = _strokeCap;
    canvas.drawLine(
        start, end, track..color = _barColor.withValues(alpha: 0.3));
    canvas.drawLine(start, thumb, track..color = _barColor);

    // Pill thumb across the track: white outline, coloured core.
    final half =
        _vertical ? Offset(_thumbSize / 2, 0) : Offset(0, _thumbSize / 2);
    canvas.drawLine(
        thumb - half,
        thumb + half,
        Paint()
          ..color = Colors.white
          ..strokeWidth = _strokeWidth
          ..strokeCap = StrokeCap.round);
    canvas.drawLine(
        thumb - half * 0.6,
        thumb + half * 0.6,
        Paint()
          ..color = _thumbColor
          ..strokeWidth = _strokeWidth * 0.8
          ..strokeCap = _strokeCap);

    if (_showLabel) {
      final text = _format(currentValue);
      if (text != _labelText) {
        _labelText = text;
        _label
          ..text = TextSpan(text: text, style: _labelStyle)
          ..layout();
      }
      final box = Size(_label.width + _labelPadding.horizontal,
          _label.height + _labelPadding.vertical);
      var topLeft = _vertical
          ? Offset(
              labelExtent - _labelGap - box.width, thumb.dy - box.height / 2)
          : Offset(thumb.dx - box.width / 2, 0);
      // Keep the label inside the bar's own bounds.
      topLeft = Offset(
        topLeft.dx.clamp(0.0, size.width - box.width),
        topLeft.dy.clamp(0.0, size.height - box.height),
      );
      if (_labelBackground != null) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
              topLeft & box, Radius.circular(box.height / 2)),
          Paint()..color = _labelBackground!,
        );
      }
      _label.paint(canvas, topLeft + _labelPadding.topLeft);
    }
    canvas.restore();
  }

  @override
  bool get isRepaintBoundary => true;

  // ---- semantics --------------------------------------------------------

  double get _semanticUnit =>
      _divisions == null ? _semanticStep : 1 / _divisions!;

  @override
  void describeSemanticsConfiguration(SemanticsConfiguration config) {
    super.describeSemanticsConfiguration(config);
    config
      ..isSlider = true
      ..textDirection = TextDirection.ltr
      ..label = _semanticLabel
      ..value = _format(currentValue)
      ..increasedValue = _format(_min +
          _snap((_fraction + _semanticUnit).clamp(0.0, 1.0)) * (_max - _min))
      ..decreasedValue = _format(_min +
          _snap((_fraction - _semanticUnit).clamp(0.0, 1.0)) * (_max - _min));
    if (onChanged != null) {
      config.onIncrease = () => _setFraction(_fraction + _semanticUnit);
      config.onDecrease = () => _setFraction(_fraction - _semanticUnit);
    }
  }
}
