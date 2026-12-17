import 'package:flutter/material.dart';
import 'package:learnflutter/core/constants/app_assets.dart';
import 'package:learnflutter/core/global/func_global.dart';
import 'package:learnflutter/core/utils/image_helper.dart';
import 'package:learnflutter/shared/widgets/display/app_text.dart';
import 'package:lottie/lottie.dart';

/// Trạng thái rỗng: minh hoạ (ảnh mặc định hoặc Lottie), tiêu đề, mô tả và nút hành động.
class EmptyWidget extends StatelessWidget {
  const EmptyWidget({
    super.key,
    this.message,
    this.title,
    this.actionLabel,
    this.onAction,
    this.lottieAsset,
    this.illustration,
  });

  /// Description line (default: "Không tìm thấy kết quả phù hợp").
  final String? message;
  final String? title;

  /// Shown when both [actionLabel] and [onAction] are set, e.g. "Thử lại".
  final String? actionLabel;
  final VoidCallback? onAction;

  /// Lottie animation instead of the default image.
  final String? lottieAsset;

  /// Any widget instead of the default image (wins over [lottieAsset]).
  final Widget? illustration;

  @override
  Widget build(BuildContext context) {
    final colors = getThemeBloc(context).state.tokens.colors;
    final art = illustration ??
        (lottieAsset != null
            ? Lottie.asset(lottieAsset!, width: 160, height: 160, repeat: true)
            : ImageHelper.loadFromAsset(AppAssets.icEmpty));

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        art,
        if (title != null) ...[
          const SizedBox(height: 12),
          AppText(
            title!,
            color: colors.onSurface,
            fontSize: 17,
            weight: FontWeight.w700,
            textAlign: TextAlign.center,
          ),
        ],
        const SizedBox(height: 6),
        AppText(
          message ?? 'Không tìm thấy kết quả phù hợp',
          color: colors.onSurface.withValues(alpha: title != null ? 0.7 : 1),
          textAlign: TextAlign.center,
        ),
        if (actionLabel != null && onAction != null) ...[
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: onAction,
            icon: const Icon(Icons.refresh_rounded, size: 18),
            label: Text(actionLabel!),
            style: FilledButton.styleFrom(
              backgroundColor: colors.primary,
              foregroundColor: colors.onPrimary,
              shape: const StadiumBorder(),
            ),
          ),
        ],
      ],
    );
  }
}
