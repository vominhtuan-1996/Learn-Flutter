import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:learnflutter/core/engines/engine_dialog/widgets/dialog_feedback.dart';

class AppRecipient {
  const AppRecipient({
    required this.name,
    required this.accountNumber,
    required this.bankName,
    this.isFavorite = false,
  });

  final String name;
  final String accountNumber;
  final String bankName;
  final bool isFavorite;

  AppRecipient copyWith({bool? isFavorite}) => AppRecipient(
        name: name,
        accountNumber: accountNumber,
        bankName: bankName,
        isFavorite: isFavorite ?? this.isFavorite,
      );
}

/// Dialog chọn người nhận:
/// - Tìm theo tên / số tài khoản, **không phân biệt dấu** ("nguyen" khớp "Nguyễn").
/// - Hàng "Gần đây" dạng avatar, nhóm Yêu thích + Tất cả (A→Z).
/// - Vuốt một dòng để bật/tắt yêu thích.
///
/// Trả về người nhận đã chọn, hoặc `null` khi huỷ.
class AppRecipientPickerDialog extends StatefulWidget {
  const AppRecipientPickerDialog({
    super.key,
    required this.recipients,
    this.recent = const [],
    this.title = 'Chọn người nhận',
    this.searchHint = 'Tìm tên hoặc số tài khoản',
    this.onFavoriteChanged,
    this.accentColor = const Color(0xFF2563EB),
    this.haptics = true,
  });

  final List<AppRecipient> recipients;
  final List<AppRecipient> recent;
  final String title;
  final String searchHint;

  /// Lưu trạng thái yêu thích (vd gọi API). Dialog cập nhật UI ngay.
  final void Function(AppRecipient recipient, bool favorite)? onFavoriteChanged;
  final Color accentColor;
  final bool haptics;

  @override
  State<AppRecipientPickerDialog> createState() =>
      _AppRecipientPickerDialogState();
}

class _AppRecipientPickerDialogState extends State<AppRecipientPickerDialog> {
  late List<AppRecipient> _all = [...widget.recipients]
    ..sort((a, b) => foldVietnamese(a.name).compareTo(foldVietnamese(b.name)));
  String _query = '';

  List<AppRecipient> get _filtered {
    final q = foldVietnamese(_query.trim());
    if (q.isEmpty) return _all;
    final digits = _query.replaceAll(RegExp(r'\D'), '');
    return _all
        .where((r) =>
            foldVietnamese(r.name).contains(q) ||
            foldVietnamese(r.bankName).contains(q) ||
            (digits.isNotEmpty &&
                r.accountNumber.replaceAll(RegExp(r'\D'), '').contains(digits)))
        .toList();
  }

  void _toggleFavorite(AppRecipient r) {
    final fav = !r.isFavorite;
    setState(() {
      _all = [
        for (final x in _all)
          x.accountNumber == r.accountNumber ? x.copyWith(isFavorite: fav) : x,
      ];
    });
    DialogFeedback.haptic(DialogHaptic.selection, enabled: widget.haptics);
    widget.onFavoriteChanged?.call(r, fav);
  }

  void _pick(AppRecipient r) {
    DialogFeedback.haptic(DialogHaptic.light, enabled: widget.haptics);
    Navigator.of(context).pop(r);
  }

  @override
  Widget build(BuildContext context) {
    final text = DialogSurface.text(context);
    final muted = DialogSurface.muted(context);
    final list = _filtered;
    final favorites = list.where((r) => r.isFavorite).toList();
    final searching = _query.trim().isNotEmpty;

    return DialogSurface(
      onClose: () => Navigator.of(context).pop(),
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 12),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.7,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.title,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: text,
              ),
            ),
            const SizedBox(height: 14),
            TextField(
              onChanged: (v) => setState(() => _query = v),
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: widget.searchHint,
                prefixIcon: const Icon(Icons.search_rounded),
                isDense: true,
                filled: true,
                fillColor: muted.withValues(alpha: 0.08),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
            if (!searching && widget.recent.isNotEmpty) ...[
              const SizedBox(height: 16),
              _sectionLabel('Gần đây', muted),
              const SizedBox(height: 8),
              SizedBox(
                height: 78,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: widget.recent.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 14),
                  itemBuilder: (_, i) {
                    final r = widget.recent[i];
                    return InkWell(
                      onTap: () => _pick(r),
                      borderRadius: BorderRadius.circular(12),
                      child: SizedBox(
                        width: 60,
                        child: Column(
                          children: [
                            RecipientAvatar(name: r.name, size: 48),
                            const SizedBox(height: 6),
                            Text(
                              _shortName(r.name),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(fontSize: 11, color: text),
                            ),
                          ],
                        ),
                      ),
                    )
                        .animate(delay: (40 * i).ms)
                        .fadeIn(duration: 220.ms)
                        .scaleXY(begin: 0.7, curve: Curves.easeOutBack);
                  },
                ),
              ),
            ],
            const SizedBox(height: 8),
            Flexible(
              child: list.isEmpty
                  ? _empty(muted)
                  : ListView(
                      shrinkWrap: true,
                      children: [
                        if (!searching && favorites.isNotEmpty) ...[
                          _sectionLabel('Yêu thích', muted),
                          for (final r in favorites) _row(r, text, muted),
                          const SizedBox(height: 8),
                        ],
                        _sectionLabel(
                          searching ? 'Kết quả (${list.length})' : 'Tất cả',
                          muted,
                        ),
                        for (final r in list) _row(r, text, muted),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _sectionLabel(String s, Color muted) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Text(
          s.toUpperCase(),
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.6,
            color: muted,
          ),
        ),
      );

  Widget _row(AppRecipient r, Color text, Color muted) {
    return Dismissible(
      key: ValueKey('${r.accountNumber}-${r.isFavorite}'),
      direction: DismissDirection.endToStart,
      // Swipe toggles favorite; the row never actually leaves.
      confirmDismiss: (_) async {
        _toggleFavorite(r);
        return false;
      },
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        decoration: BoxDecoration(
          color: const Color(0xFFF59E0B).withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(
          r.isFavorite ? Icons.star_outline_rounded : Icons.star_rounded,
          color: const Color(0xFFF59E0B),
        ),
      ),
      child: ListTile(
        onTap: () => _pick(r),
        contentPadding: const EdgeInsets.symmetric(horizontal: 4),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        leading: RecipientAvatar(name: r.name, size: 42),
        title: Text(
          r.name,
          style: TextStyle(fontWeight: FontWeight.w600, color: text),
        ),
        subtitle: Row(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
              decoration: BoxDecoration(
                color: widget.accentColor.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                r.bankName,
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                  color: widget.accentColor,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              maskAccount(r.accountNumber),
              style: TextStyle(fontSize: 12, color: muted),
            ),
          ],
        ),
        trailing: AnimatedSwitcher(
          duration: const Duration(milliseconds: 250),
          transitionBuilder: (c, a) => ScaleTransition(scale: a, child: c),
          child: Icon(
            r.isFavorite ? Icons.star_rounded : Icons.star_outline_rounded,
            key: ValueKey(r.isFavorite),
            color: r.isFavorite
                ? const Color(0xFFF59E0B)
                : muted.withValues(alpha: 0.4),
            semanticLabel: r.isFavorite ? 'Bỏ yêu thích' : 'Yêu thích',
          ),
        ),
      ),
    );
  }

  Widget _empty(Color muted) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 32),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.person_search_rounded,
                  size: 48, color: muted.withValues(alpha: 0.5)),
              const SizedBox(height: 10),
              Text(
                'Không tìm thấy người nhận',
                style: TextStyle(color: muted),
              ),
            ],
          ),
        ),
      );

  static String _shortName(String name) {
    final parts = name.trim().split(RegExp(r'\s+'));
    return parts.length <= 1 ? name : parts.last;
  }
}

/// Avatar chữ cái đầu, màu gradient ổn định theo tên.
class RecipientAvatar extends StatelessWidget {
  const RecipientAvatar({super.key, required this.name, this.size = 40});

  final String name;
  final double size;

  static const _palette = [
    [Color(0xFF6366F1), Color(0xFF8B5CF6)],
    [Color(0xFF0EA5E9), Color(0xFF2563EB)],
    [Color(0xFF10B981), Color(0xFF059669)],
    [Color(0xFFF59E0B), Color(0xFFEA580C)],
    [Color(0xFFEC4899), Color(0xFFDB2777)],
    [Color(0xFF14B8A6), Color(0xFF0D9488)],
  ];

  @override
  Widget build(BuildContext context) {
    final parts = name.trim().split(RegExp(r'\s+'));
    final initials = parts.length == 1
        ? parts.first.characters.take(2).toString()
        : '${parts[parts.length - 2].characters.first}${parts.last.characters.first}';
    final colors = _palette[name.hashCode.abs() % _palette.length];
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: colors,
        ),
      ),
      child: Text(
        initials.toUpperCase(),
        style: TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w700,
          fontSize: size * 0.36,
        ),
      ),
    );
  }
}

/// `0123456789` → `•••• 6789`.
String maskAccount(String account) {
  final digits = account.replaceAll(RegExp(r'\s'), '');
  if (digits.length <= 4) return digits;
  return '•••• ${digits.substring(digits.length - 4)}';
}

/// Lowercase + bỏ dấu tiếng Việt để tìm kiếm: `Nguyễn Đức` → `nguyen duc`.
String foldVietnamese(String s) {
  const groups = {
    'a': 'àáạảãâầấậẩẫăằắặẳẵ',
    'e': 'èéẹẻẽêềếệểễ',
    'i': 'ìíịỉĩ',
    'o': 'òóọỏõôồốộổỗơờớợởỡ',
    'u': 'ùúụủũưừứựửữ',
    'y': 'ỳýỵỷỹ',
    'd': 'đ',
  };
  final buf = StringBuffer();
  for (final ch in s.toLowerCase().characters) {
    var out = ch;
    for (final e in groups.entries) {
      if (e.value.contains(ch)) {
        out = e.key;
        break;
      }
    }
    buf.write(out);
  }
  return buf.toString();
}
