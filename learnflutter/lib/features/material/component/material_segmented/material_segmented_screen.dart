import 'dart:math' as math;

import 'package:animated_segmented_tab_control/animated_segmented_tab_control.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:learnflutter/shared/widgets/feedback/base_loading_screen/base_loading.dart';
import 'package:learnflutter/core/animation/widget/list_view_animation.dart';
import 'package:learnflutter/core/utils/extension/extension_context.dart';

/// How the indicator travels to a tapped tab.
///
/// The control asks for the tab under a rounded position, so a curve may overshoot by a quarter
/// of a tab at most over the whole bar. [Curves.elasticOut] would make it throw.
enum SegmentedMotion {
  smooth('Êm', Curves.ease),
  spring('Nảy', Curves.easeOutBack),
  bounce('Dội lại', Curves.bounceOut),
  snappy('Dứt khoát', Curves.easeInOutCubicEmphasized);

  const SegmentedMotion(this.label, this.curve);
  final String label;
  final Curve curve;
}

enum SegmentedSpeed {
  fast('Nhanh', 200),
  normal('Vừa', 300),
  slow('Chậm', 800);

  const SegmentedSpeed(this.label, this.milliseconds);
  final String label;
  final int milliseconds;
}

enum SegmentedIndicator {
  solid('Đơn sắc'),
  gradient('Chuyển màu'),
  glow('Phát sáng'),
  outline('Viền');

  const SegmentedIndicator(this.label);
  final String label;
}

enum SegmentedPageEffect {
  slide('Trượt'),
  fade('Mờ dần'),
  zoom('Thu phóng'),
  cube('Khối 3D');

  const SegmentedPageEffect(this.label);
  final String label;
}

/// Lets the curve and the duration change: the control always calls a plain [animateTo].
class _MotionTabController extends TabController {
  _MotionTabController({required super.length, required super.vsync});

  SegmentedMotion motion = SegmentedMotion.smooth;
  SegmentedSpeed speed = SegmentedSpeed.normal;

  /// The pages follow this one.
  @override
  Duration get animationDuration => Duration(milliseconds: speed.milliseconds);

  @override
  void animateTo(int value, {Duration? duration, Curve curve = Curves.ease}) =>
      super.animateTo(value, duration: duration ?? animationDuration, curve: motion.curve);
}

class MaterialSegmentedScreen extends StatefulWidget {
  const MaterialSegmentedScreen({super.key});
  @override
  State<MaterialSegmentedScreen> createState() => MaterialSegmentedScreenState();
}

class MaterialSegmentedScreenState extends State<MaterialSegmentedScreen>
    with SingleTickerProviderStateMixin {
  static final _colors = [Colors.red.shade200, Colors.blue.shade100, Colors.orange.shade200];
  static const _titles = ['ACCOUNT', 'HOME', 'NEW'];

  late final _tabs = _MotionTabController(length: _titles.length, vsync: this);
  int _index = 0;

  SegmentedIndicator _indicator = SegmentedIndicator.solid;
  SegmentedPageEffect _pageEffect = SegmentedPageEffect.slide;
  bool _isPill = false;
  bool _growsText = false;
  bool _tintsBar = false;
  bool _deepPress = false;
  bool _haptics = false;
  bool _showsOptions = false;

  @override
  void initState() {
    super.initState();
    _tabs.addListener(_onTab);
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  void _onTab() {
    if (_index == _tabs.index) return;
    if (_haptics) HapticFeedback.selectionClick();
    setState(() => _index = _tabs.index);
  }

  SegmentTab _tab(int index) {
    final color = _colors[index];
    final hue = HSLColor.fromColor(color);
    return SegmentTab(
      label: _titles[index],
      color: _indicator == SegmentedIndicator.outline ? color.withValues(alpha: 0.35) : color,
      gradient: _indicator == SegmentedIndicator.gradient
          ? LinearGradient(colors: [color, hue.withHue((hue.hue + 70) % 360).toColor()])
          : null,
      selectedTextColor: _indicator == SegmentedIndicator.outline ? Colors.black87 : null,
      backgroundColor: _tintsBar ? Color.lerp(color, Colors.white, 0.6) : null,
    );
  }

  Widget _bar() {
    final radius = BorderRadius.circular(_isPill ? 23 : 10);
    final color = _colors[_index];
    final textStyle = context.textTheme.bodyMedium;
    return SegmentedTabControl(
      controller: _tabs,
      tabTextColor: Colors.black45,
      selectedTabTextColor: Colors.white,
      squeezeIntensity: _deepPress ? 8 : 2,
      squeezeDuration: Duration(milliseconds: _deepPress ? 200 : 500),
      height: 45,
      tabPadding: const EdgeInsets.symmetric(horizontal: 8),
      // The bar clips the glow, so leave some room for it.
      indicatorPadding: _indicator == SegmentedIndicator.glow
          ? const EdgeInsets.symmetric(vertical: 6)
          : EdgeInsets.zero,
      textStyle: textStyle,
      selectedTextStyle:
          _growsText ? textStyle?.copyWith(fontSize: 17, fontWeight: FontWeight.w800) : textStyle,
      barDecoration: BoxDecoration(color: Colors.grey, borderRadius: radius),
      indicatorDecoration: BoxDecoration(
        color: Colors.white,
        borderRadius: radius,
        border: _indicator == SegmentedIndicator.outline
            ? Border.all(color: Colors.white, width: 2)
            : null,
        boxShadow: [
          if (_indicator == SegmentedIndicator.glow)
            BoxShadow(color: color, blurRadius: 12, spreadRadius: 3),
        ],
      ),
      tabs: [for (var i = 0; i < _titles.length; i++) _tab(i)],
    );
  }

  /// [child] moved by how far its tab is from the middle.
  Widget _page(int index, Widget child) => AnimatedBuilder(
        animation: _tabs.animation!,
        child: child,
        builder: (context, child) {
          final away = MediaQuery.disableAnimationsOf(context)
              ? 0.0
              : (_tabs.animation!.value - index).clamp(-1.0, 1.0);
          final (opacity, scale, turn) = switch (_pageEffect) {
            SegmentedPageEffect.slide => (1.0, 1.0, 0.0),
            SegmentedPageEffect.fade => (1 - away.abs(), 1.0, 0.0),
            SegmentedPageEffect.zoom => (1 - 0.5 * away.abs(), 1 - 0.25 * away.abs(), 0.0),
            SegmentedPageEffect.cube => (1.0, 1.0, away * math.pi / 3),
          };
          // Always the same widgets, so that the list keeps its state.
          return Opacity(
            opacity: opacity,
            child: Transform(
              // A cube turns on the edge that the two pages share.
              alignment: turn == 0
                  ? Alignment.center
                  : (turn > 0 ? Alignment.centerRight : Alignment.centerLeft),
              transform: Matrix4.identity()
                ..setEntry(3, 2, 0.001)
                ..rotateY(turn)
                ..scaleByDouble(scale, scale, 1, 1),
              child: child,
            ),
          );
        },
      );

  Widget _choices<T>(
          String title, Map<T, String> options, T selected, ValueChanged<T> onSelected) =>
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: context.textTheme.titleSmall),
          Wrap(
            spacing: 8,
            children: [
              for (final MapEntry(:key, :value) in options.entries)
                ChoiceChip(
                  label: Text(value),
                  selected: key == selected,
                  onSelected: (_) => setState(() => onSelected(key)),
                ),
            ],
          ),
          const SizedBox(height: 12),
        ],
      );

  Widget _switch(String title, bool value, ValueChanged<bool> onChanged) => SwitchListTile(
        contentPadding: EdgeInsets.zero,
        dense: true,
        title: Text(title),
        value: value,
        onChanged: (v) => setState(() => onChanged(v)),
      );

  /// Not modal: the tabs stay in reach while the options are open.
  Widget _options() => SizedBox(
        height: MediaQuery.sizeOf(context).height * 0.45,
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 4, 0),
            child: Row(
              children: [
                Expanded(child: Text('Hiệu ứng', style: context.textTheme.titleMedium)),
                IconButton(
                  tooltip: 'Đóng tuỳ chọn',
                  onPressed: () => setState(() => _showsOptions = false),
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
          ),
          Expanded(
              child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _choices('Chuyển động', {for (final v in SegmentedMotion.values) v: v.label},
                    _tabs.motion, (v) => _tabs.motion = v),
                _choices('Tốc độ', {for (final v in SegmentedSpeed.values) v: v.label}, _tabs.speed,
                    (v) => _tabs.speed = v),
                _choices('Ô đang chọn', {for (final v in SegmentedIndicator.values) v: v.label},
                    _indicator, (v) => _indicator = v),
                _choices('Chuyển trang', {for (final v in SegmentedPageEffect.values) v: v.label},
                    _pageEffect, (v) => _pageEffect = v),
                _switch('Bo tròn', _isPill, (v) => _isPill = v),
                _switch('Phóng to chữ đang chọn', _growsText, (v) => _growsText = v),
                _switch('Nền đổi màu theo tab', _tintsBar, (v) => _tintsBar = v),
                _switch('Lún sâu khi nhấn giữ', _deepPress, (v) => _deepPress = v),
                _switch('Rung nhẹ khi đổi tab', _haptics, (v) => _haptics = v),
              ],
            ),
          )),
        ]),
      );

  @override
  Widget build(BuildContext context) {
    return BaseLoading(
      isLoading: false,
      child: Scaffold(
        floatingActionButton: _showsOptions
            ? null
            : FloatingActionButton.small(
                tooltip: 'Tuỳ chọn hiệu ứng',
                onPressed: () => setState(() => _showsOptions = true),
                child: const Icon(Icons.tune),
              ),
        bottomSheet: _showsOptions ? _options() : null,
        body: SafeArea(
          child: Column(
            children: [
              // The bar and the pages move together; neither has to repaint the other.
              RepaintBoundary(child: SizedBox(height: 50, child: _bar())),
              Expanded(
                child: TabBarView(
                  physics: const BouncingScrollPhysics(),
                  controller: _tabs,
                  children: [
                    for (var i = 0; i < _titles.length; i++)
                      _page(i, SampleWidget(label: _titles[i], color: _colors[i])),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class SampleWidget extends StatefulWidget {
  const SampleWidget({
    super.key,
    required this.label,
    required this.color,
  });

  final String label;
  final Color color;

  @override
  State<SampleWidget> createState() => _SampleWidgetState();
}

class _SampleWidgetState extends State<SampleWidget> with AutomaticKeepAliveClientMixin {
  // ListViewAnimated starts over when it gets another list.
  static final _rows = List.filled(10, null);

  /// Without this, the rows come in again on every visit, while the tab is still sliding.
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return ListViewAnimated(
      fullData: _rows,
      itemBuilder: (context, index, animation) {
        final eased = animation.drive(CurveTween(curve: Curves.easeOutCubic));
        return FadeTransition(
          opacity: eased,
          child: SlideTransition(
            position: eased.drive(
              Tween(begin: const Offset(0.3, 0), end: Offset.zero),
            ),
            child: Container(
              alignment: Alignment.center,
              decoration: BoxDecoration(color: widget.color),
              child: Text(widget.label),
            ),
          ),
        );
      },
    );
  }
}
