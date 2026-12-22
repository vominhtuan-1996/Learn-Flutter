import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:learnflutter/features/match_entry/models/player_model.dart';
import 'package:learnflutter/features/match_entry/constants/match_entry_colors.dart';

class PlayerSlotCard extends StatelessWidget {
  final PlayerModel? player;
  final VoidCallback onEmpty;
  final Function(PlayerModel) onRemove;
  final bool isRightSlot;

  const PlayerSlotCard({
    Key? key,
    this.player,
    required this.onEmpty,
    required this.onRemove,
    this.isRightSlot = false,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final isFilled = player != null;

    return Container(
      decoration: BoxDecoration(
        border: Border.all(
          color: isFilled ? MatchEntryColors.borderDefault : MatchEntryColors.borderDefault.withOpacity(0.5),
          width: isFilled ? 1.5 : 1.5,
          style: isFilled ? BorderStyle.solid : BorderStyle.solid,
        ),
        borderRadius: BorderRadius.circular(12),
        color: isFilled ? MatchEntryColors.surfaceElevated : Colors.transparent,
      ),
      child: InkWell(
        onTap: !isFilled ? onEmpty : null,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: isFilled
              ? _FilledSlot(
                  player: player!,
                  isRight: isRightSlot,
                  onRemove: onRemove,
                )
              : _EmptySlot(isRight: isRightSlot),
        ),
      ),
    );
  }
}

class _EmptySlot extends StatelessWidget {
  final bool isRight;

  const _EmptySlot({required this.isRight});

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: isRight ? CrossAxisAlignment.end : CrossAxisAlignment.start,
      children: [
        Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: MatchEntryColors.surfaceElevated,
            border: Border.all(color: MatchEntryColors.borderDefault),
          ),
          child: const Icon(
            Icons.add,
            color: MatchEntryColors.textSecondary,
            size: 18,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Chọn cầu thủ',
          style: TextStyle(
            fontSize: 13,
            color: MatchEntryColors.textSecondary,
          ),
        ),
      ],
    );
  }
}

class _FilledSlot extends StatelessWidget {
  final PlayerModel player;
  final bool isRight;
  final Function(PlayerModel) onRemove;

  const _FilledSlot({
    required this.player,
    required this.isRight,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    final align = isRight ? CrossAxisAlignment.end : CrossAxisAlignment.start;
    return Stack(
      children: [
        // Column thay Row: slot chỉ ~120px trên mobile, Row làm tên còn ~12px.
        SizedBox(
          width: double.infinity,
          child: Column(
            crossAxisAlignment: align,
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    colors: [MatchEntryColors.limePrimary, MatchEntryColors.rustAccent],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
                child: Center(
                  child: Text(
                    player.initials,
                    style: GoogleFonts.bebasNeue(fontSize: 22, color: MatchEntryColors.navyBg),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Text(
                player.name,
                style: GoogleFonts.bebasNeue(fontSize: 24, height: 0.95),
                textAlign: isRight ? TextAlign.right : TextAlign.left,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                runSpacing: 2,
                alignment: isRight ? WrapAlignment.end : WrapAlignment.start,
                children: [
                  _MetaTag('Hạt giống ${_padSeed(player.seed)}'),
                  _MetaTag(player.country),
                  _MetaTag(player.handedness),
                  _MetaTag('${player.age}t'),
                ],
              ),
            ],
          ),
        ),
        // Nút xoá ở góc đối diện avatar để không đè lên nhau.
        Positioned(
          top: 0,
          right: isRight ? null : 0,
          left: isRight ? 0 : null,
          child: GestureDetector(
            onTap: () => onRemove(player),
            child: Container(
              width: 28,
              height: 28,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: MatchEntryColors.surfaceElevated,
                border: Border.all(color: MatchEntryColors.borderDefault),
              ),
              child: const Icon(Icons.close, size: 14, color: MatchEntryColors.textSecondary),
            ),
          ),
        ),
      ],
    );
  }

  String _padSeed(int seed) => seed.toString().padLeft(2, '0');
}

class _MetaTag extends StatelessWidget {
  final String text;

  const _MetaTag(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: GoogleFonts.jetBrainsMono(
        fontSize: 10.5,
        letterSpacing: 0.1,
        color: MatchEntryColors.textSecondary,
      ),
    );
  }
}
