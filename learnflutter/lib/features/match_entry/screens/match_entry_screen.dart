import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:learnflutter/features/match_entry/cubit/match_entry_cubit.dart';
import 'package:learnflutter/features/match_entry/widgets/player_slot_card.dart';
import 'package:learnflutter/features/match_entry/widgets/player_combo_dropdown.dart';
import 'package:learnflutter/features/match_entry/widgets/match_preview_card.dart';
import 'package:learnflutter/features/match_entry/widgets/validation_summary_card.dart';
import 'package:learnflutter/features/match_entry/widgets/mini_court_widget.dart';
import 'package:learnflutter/features/match_entry/constants/match_entry_colors.dart';

const double kMobileBreak = 768;
const double kTabletBreak = 1100;

class MatchEntryScreen extends StatefulWidget {
  const MatchEntryScreen({Key? key}) : super(key: key);

  @override
  State<MatchEntryScreen> createState() => _MatchEntryScreenState();
}

class _MatchEntryScreenState extends State<MatchEntryScreen> {
  bool _showPreviewSheet = false;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => MatchEntryCubit(),
      child: BlocConsumer<MatchEntryCubit, MatchEntryState>(
        listenWhen: (a, b) => a.isPublished != b.isPublished || a.publishError != b.publishError,
        listener: (context, state) {
          final msg =
              state.isPublished ? 'Đã công bố: ${state.playerA?.name} vs ${state.playerB?.name}' : state.publishError;
          if (msg == null) return;
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(SnackBar(behavior: SnackBarBehavior.floating, content: Text(msg)));
        },
        builder: (context, state) {
          return Scaffold(
            appBar: AppBar(
              title: const Text('Lên lịch trận đấu'),
              centerTitle: false,
              elevation: 1,
            ),
            body: LayoutBuilder(
              builder: (context, constraints) {
                final isMobile = constraints.maxWidth <= kMobileBreak;
                final isTablet = constraints.maxWidth <= kTabletBreak && !isMobile;
                final isDesktop = !isMobile && !isTablet;

                if (isDesktop) {
                  return _DesktopLayout(state: state);
                } else if (isTablet) {
                  return _TabletLayout(state: state);
                } else {
                  return _MobileLayout(
                    state: state,
                    showPreviewSheet: _showPreviewSheet,
                    onTogglePreview: () => setState(() => _showPreviewSheet = !_showPreviewSheet),
                  );
                }
              },
            ),
          );
        },
      ),
    );
  }
}

class _DesktopLayout extends StatelessWidget {
  final MatchEntryState state;

  const _DesktopLayout({required this.state});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        // Form column (left)
        Expanded(
          flex: 135,
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(32),
            child: _FormContent(state: state),
          ),
        ),
        // Preview column (right, sticky)
        Expanded(
          flex: 85,
          child: Container(
            color: Colors.grey[50],
            padding: const EdgeInsets.all(24),
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _PreviewHeader(),
                  const SizedBox(height: 16),
                  MatchPreviewCard(state: state),
                  const SizedBox(height: 20),
                  ValidationSummaryCard(state: state),
                  const SizedBox(height: 40),
                  MiniCourtWidget(label: state.court.split(' · ')[0]),
                  const SizedBox(height: 24),
                  _SubmitBar(state: state),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _TabletLayout extends StatelessWidget {
  final MatchEntryState state;

  const _TabletLayout({required this.state});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(28),
      child: Column(
        children: [
          _FormContent(state: state),
          const SizedBox(height: 40),
          _PreviewHeader(),
          const SizedBox(height: 16),
          MatchPreviewCard(state: state),
          const SizedBox(height: 20),
          ValidationSummaryCard(state: state),
          const SizedBox(height: 40),
          MiniCourtWidget(label: state.court.split(' · ')[0]),
          const SizedBox(height: 24),
          SafeArea(top: false, child: _SubmitBar(state: state)),
        ],
      ),
    );
  }
}

class _MobileLayout extends StatelessWidget {
  final MatchEntryState state;
  final bool showPreviewSheet;
  final VoidCallback onTogglePreview;

  const _MobileLayout({
    required this.state,
    required this.showPreviewSheet,
    required this.onTogglePreview,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Expanded(
          child: LayoutBuilder(
            builder: (context, constraints) => Stack(
              children: [
                SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 16 + _kSheetPeek),
                  child: _FormContent(state: state),
                ),
                AnimatedPositioned(
                  duration: const Duration(milliseconds: 300),
                  curve: Curves.easeOut,
                  left: 0,
                  right: 0,
                  bottom: 0,
                  height: showPreviewSheet ? constraints.maxHeight * 0.85 : _kSheetPeek,
                  child: _PreviewSheet(state: state, open: showPreviewSheet, onToggle: onTogglePreview),
                ),
              ],
            ),
          ),
        ),
        // Submit bar nằm dưới sheet thay vì đè lên nó.
        Material(
          color: Colors.white,
          child: SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
              child: _SubmitBar(state: state),
            ),
          ),
        ),
      ],
    );
  }
}

const double _kSheetPeek = 64;

class _PreviewSheet extends StatelessWidget {
  final MatchEntryState state;
  final bool open;
  final VoidCallback onToggle;

  const _PreviewSheet({required this.state, required this.open, required this.onToggle});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      // Toggle 1 lần khi thả tay — onVerticalDragUpdate cũ toggle liên tục trong lúc kéo.
      onVerticalDragEnd: (d) {
        final v = d.primaryVelocity ?? 0;
        if ((v < -200 && !open) || (v > 200 && open)) onToggle();
      },
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(18)),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.1), blurRadius: 20)],
        ),
        child: Column(
          children: [
            InkWell(
              onTap: onToggle,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(18)),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                child: Column(
                  children: [
                    Container(
                      width: 36,
                      height: 4,
                      decoration: BoxDecoration(
                        color: MatchEntryColors.borderDefault,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Xem trước trực tiếp',
                          style: GoogleFonts.jetBrainsMono(fontSize: 11, color: MatchEntryColors.textSecondary),
                        ),
                        Text(
                          open ? '▾ tap để đóng' : '▴ tap để mở',
                          style: GoogleFonts.jetBrainsMono(fontSize: 9.5, color: MatchEntryColors.textTertiary),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            if (open)
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                  child: Column(
                    children: [
                      MatchPreviewCard(state: state),
                      const SizedBox(height: 20),
                      ValidationSummaryCard(state: state),
                      const SizedBox(height: 20),
                      MiniCourtWidget(label: state.court.split(' · ')[0]),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _FormContent extends StatelessWidget {
  final MatchEntryState state;

  const _FormContent({required this.state});

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<MatchEntryCubit>();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Section 1: Player Picker
        _FormSection(
          title: 'Chọn Cầu Thủ',
          children: [
            Row(
              children: [
                Expanded(
                  child: PlayerSlotCard(
                    player: state.playerA,
                    onEmpty: () => _showPlayerPicker(context, cubit, 'A'),
                    onRemove: (_) => cubit.clearPlayerA(),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Text(
                    'vs',
                    style: GoogleFonts.fraunces(
                      fontSize: 48,
                      fontStyle: FontStyle.italic,
                      fontWeight: FontWeight.w500,
                      color: MatchEntryColors.limePrimary,
                      height: 0.9,
                    ),
                  ),
                ),
                Expanded(
                  child: PlayerSlotCard(
                    player: state.playerB,
                    onEmpty: () => _showPlayerPicker(context, cubit, 'B'),
                    onRemove: (_) => cubit.clearPlayerB(),
                    isRightSlot: true,
                  ),
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 20),
        // Section 2: Match Details
        _FormSection(
          title: 'Chi Tiết Trận',
          children: [
            // Discipline
            Text(
              'Nội Dung',
              style: Theme.of(context).textTheme.labelMedium,
            ),
            const SizedBox(height: 8),
            _SegmentedControl(
              options: [
                ('MS', 'Đơn nam'),
                ('WS', 'Đơn nữ'),
                ('MD', 'Đôi nam'),
                ('WD', 'Đôi nữ'),
                ('XD', 'Đôi nam nữ'),
              ],
              selected: state.discipline,
              onSelected: (value) => cubit.setDiscipline(value),
            ),
            const SizedBox(height: 20),
            // Best-of & Points
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Best Of',
                        style: Theme.of(context).textTheme.labelMedium,
                      ),
                      const SizedBox(height: 8),
                      _SegmentedControl(
                        options: [
                          ('3', 'Bo3'),
                          ('5', 'Bo5'),
                        ],
                        selected: state.bestOf.toString(),
                        onSelected: (value) => cubit.setBestOf(int.parse(value)),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Điểm/Hiệp',
                        style: Theme.of(context).textTheme.labelMedium,
                      ),
                      const SizedBox(height: 8),
                      _SegmentedControl(
                        options: [
                          ('21', '21'),
                          ('30', '30'),
                        ],
                        selected: state.pointsPerSet.toString(),
                        onSelected: (value) => cubit.setPointsPerSet(int.parse(value)),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            // Round & Court
            Row(
              children: [
                Expanded(
                  child: _FormField(
                    label: 'Vòng Đấu',
                    value: state.round,
                    onChanged: (v) => cubit.setRound(v),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: _FormField(
                    label: 'Sân',
                    value: state.court,
                    onChanged: (v) => cubit.setCourt(v),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            // Date, Time, Duration
            Row(
              children: [
                Expanded(
                  child: _FormField(
                    label: 'Ngày',
                    value: _formatDate(state.matchDate),
                    onTap: () async {
                      final now = DateTime.now();
                      final picked = await showDatePicker(
                        context: context,
                        initialDate: state.matchDate,
                        firstDate: DateTime(now.year, now.month, now.day),
                        lastDate: now.add(const Duration(days: 365)),
                      );
                      if (picked != null) cubit.setMatchDate(picked);
                    },
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: _FormField(
                    label: 'Giờ',
                    value: _formatTime(state.matchTime),
                    onTap: () async {
                      final picked = await showTimePicker(context: context, initialTime: state.matchTime);
                      if (picked != null) cubit.setMatchTime(picked);
                    },
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: _FormField(
                    label: 'Dự Tính',
                    value: state.estimatedDuration,
                    onChanged: (v) => cubit.setEstimatedDuration(v),
                  ),
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 20),
        // Section 3: Settings
        _FormSection(
          title: 'Cài Đặt',
          children: [
            _ToggleRow(
              label: 'Tính điểm trực tiếp',
              value: state.liveScoring,
              onChanged: (_) => context.read<MatchEntryCubit>().toggleLiveScoring(),
            ),
            _ToggleRow(
              label: 'Yêu cầu media',
              value: state.mediaRequest,
              onChanged: (_) => context.read<MatchEntryCubit>().toggleMediaRequest(),
            ),
            _ToggleRow(
              label: 'Thông báo lên lịch',
              value: state.scheduledNotification,
              onChanged: (_) => context.read<MatchEntryCubit>().toggleScheduledNotification(),
            ),
            const SizedBox(height: 20),
            _FormField(
              label: 'Ghi chú (tuỳ chọn)',
              value: state.notes,
              maxLines: 3,
              onChanged: cubit.setNotes,
            ),
          ],
        ),
      ],
    );
  }

  void _showPlayerPicker(
    BuildContext context,
    MatchEntryCubit cubit,
    String side,
  ) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) => Padding(
        padding: EdgeInsets.fromLTRB(16, 16, 16, 16 + MediaQuery.of(sheetContext).viewInsets.bottom),
        child: PlayerComboDropdown(
          players: MatchEntryCubit.players,
          excludePlayerId: side == 'A' ? state.playerB?.id : state.playerA?.id,
          onSelect: (player) {
            if (side == 'A') {
              cubit.selectPlayerA(player);
            } else {
              cubit.selectPlayerB(player);
            }
            Navigator.pop(context);
          },
        ),
      ),
    );
  }

  String _formatDate(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';

  String _formatTime(TimeOfDay time) =>
      '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
}

class _FormSection extends StatelessWidget {
  final String title;
  final List<Widget> children;

  const _FormSection({
    required this.title,
    required this.children,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: MatchEntryColors.surfaceElevated,
            border: Border.all(color: MatchEntryColors.borderDefault),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: children,
          ),
        ),
      ],
    );
  }
}

class _FormField extends StatefulWidget {
  final String label;
  final String value;
  final ValueChanged<String>? onChanged;

  /// Có onTap thì field chỉ đọc (dùng cho date/time picker).
  final VoidCallback? onTap;
  final int maxLines;

  const _FormField({
    required this.label,
    required this.value,
    this.onChanged,
    this.onTap,
    this.maxLines = 1,
  });

  @override
  State<_FormField> createState() => _FormFieldState();
}

class _FormFieldState extends State<_FormField> {
  late final TextEditingController _controller = TextEditingController(text: widget.value);

  @override
  void didUpdateWidget(covariant _FormField old) {
    super.didUpdateWidget(old);
    // Chỉ sync khi state đổi từ ngoài (picker, Huỷ) — không ghi đè lúc đang gõ.
    if (widget.value != _controller.text) _controller.text = widget.value;
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(widget.label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500)),
        const SizedBox(height: 6),
        TextField(
          controller: _controller,
          onChanged: widget.onChanged,
          readOnly: widget.onTap != null,
          onTap: widget.onTap,
          maxLines: widget.maxLines,
          style: const TextStyle(fontSize: 13.5),
          decoration: InputDecoration(
            isDense: true,
            contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
          ),
        ),
      ],
    );
  }
}

class _SegmentedControl extends StatelessWidget {
  final List<(String, String)> options;
  final String selected;
  final Function(String) onSelected;

  const _SegmentedControl({
    required this.options,
    required this.selected,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: MatchEntryColors.borderSubtle,
        border: Border.all(color: MatchEntryColors.borderDefault),
        borderRadius: BorderRadius.circular(8),
      ),
      padding: const EdgeInsets.all(3),
      child: Row(
        children: options.map((option) {
          final (value, label) = option;
          final isSelected = selected == value;
          return Expanded(
            child: GestureDetector(
              onTap: () => onSelected(value),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  vertical: 8,
                  horizontal: 6,
                ),
                decoration: BoxDecoration(
                  color: isSelected ? MatchEntryColors.surfaceElevated : Colors.transparent,
                  border: isSelected ? Border.all(color: MatchEntryColors.borderDefault) : null,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Center(
                  child: Text(
                    label,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w500,
                      color: isSelected ? MatchEntryColors.navyBg : MatchEntryColors.textSecondary,
                    ),
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _ToggleRow extends StatelessWidget {
  final String label;
  final bool value;
  final Function(bool) onChanged;

  const _ToggleRow({
    required this.label,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label),
          Transform.scale(
            scale: 0.8,
            child: Switch(
              value: value,
              onChanged: onChanged,
            ),
          ),
        ],
      ),
    );
  }
}

class _SubmitBar extends StatelessWidget {
  final MatchEntryState state;

  static final _compact = TextButton.styleFrom(
    padding: const EdgeInsets.symmetric(horizontal: 8),
    minimumSize: const Size(0, 36),
    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
  );

  const _SubmitBar({required this.state});

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<MatchEntryCubit>();
    final isValid = state.isFormValid;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: MatchEntryColors.surfaceElevated,
        border: Border.all(color: MatchEntryColors.borderDefault),
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 16,
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Row(
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: isValid ? MatchEntryColors.successGreen : MatchEntryColors.warningYellow,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        isValid ? 'Đã sẵn sàng' : 'Thiếu ${state.validationIssues.length} trường',
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 12,
                        ),
                      ),
                      Text(
                        state.isPublished ? 'Đã công bố' : 'Bản nháp',
                        style: const TextStyle(
                          fontSize: 10,
                          color: MatchEntryColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Row(
            children: [
              TextButton(
                style: _compact,
                onPressed: state.isPublishing ? null : cubit.cancel,
                child: const Text('Huỷ'),
              ),
              TextButton(
                style: _compact,
                onPressed: cubit.saveDraft,
                child: const Text('Lưu nháp'),
              ),
              const SizedBox(width: 4),
              ElevatedButton(
                onPressed: isValid && !state.isPublishing ? cubit.publishMatch : null,
                child: state.isPublishing
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Công bố →'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PreviewHeader extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          'Xem trước trực tiếp',
          style: GoogleFonts.jetBrainsMono(
            fontSize: 11,
            letterSpacing: 0.16,
            color: MatchEntryColors.textSecondary,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
        Row(
          children: [
            Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: MatchEntryColors.limePrimary,
                boxShadow: [
                  BoxShadow(
                    color: MatchEntryColors.limePrimary.withOpacity(0.25),
                    blurRadius: 4,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 6),
            Text(
              'Cập nhật theo thao tác',
              style: GoogleFonts.jetBrainsMono(
                fontSize: 9.5,
                letterSpacing: 0.16,
                color: MatchEntryColors.limePrimary,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
      ],
    );
  }
}
