import 'package:flutter/material.dart';
import 'package:learnflutter/core/engines/engine_bottom_sheet/models/bottom_sheet_config.dart';
import 'package:learnflutter/core/engines/engine_bottom_sheet/widgets/bottom_sheet_action_list.dart';
import 'package:learnflutter/core/engines/engine_dialog/models/dialog_config.dart';

/// Khung layout nền tảng cho Bottom Sheets trong hệ thống.
///
/// Hỗ trợ:
/// 1. **Dark Mode**: Tự động chuyển đổi màu nền Slate/White tối ưu.
/// 2. **Tablet & Landscape**: Giới hạn kích thước `maxWidth: 480` ở trung tâm đáy màn hình.
/// 3. **Drag Handle & Gestures**: Hiển thị thanh kéo tinh xảo.
/// 4. **Header & Badge**: Tích hợp icon badge trạng thái chuẩn màu DialogColorToken.
/// 5. **Realtime Height**: Gọi [onHeightChanged] mỗi khi chiều cao widget thay đổi.
/// 6. **Drag nhiều nấc**: khi có [scrollController] (từ [DraggableScrollableSheet]), sheet
///    lấp đầy chiều cao được cấp và nội dung cuộn bằng controller đó.
class BottomSheetBaseWidget extends StatefulWidget {
  final AppBottomSheetConfig config;

  /// Callback trả về chiều cao thực tế (logical pixels) mỗi khi layout thay đổi.
  final ValueChanged<double>? onHeightChanged;

  /// Controller do [DraggableScrollableSheet] cấp; `null` = sheet ôm vừa nội dung.
  final ScrollController? scrollController;

  const BottomSheetBaseWidget({
    super.key,
    required this.config,
    this.onHeightChanged,
    this.scrollController,
  });

  @override
  State<BottomSheetBaseWidget> createState() => _BottomSheetBaseWidgetState();
}

class _BottomSheetBaseWidgetState extends State<BottomSheetBaseWidget> {
  final _containerKey = GlobalKey();
  double _lastHeight = 0;

  void _measureHeight() {
    final renderBox =
        _containerKey.currentContext?.findRenderObject() as RenderBox?;
    if (renderBox == null) return;
    final height = renderBox.size.height;
    if (height != _lastHeight) {
      _lastHeight = height;
      widget.onHeightChanged?.call(height);
    }
  }

  @override
  Widget build(BuildContext context) {
    WidgetsBinding.instance.addPostFrameCallback((_) => _measureHeight());
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final config = widget.config;

    // Tokens màu động hỗ trợ Dark Mode
    final surfaceBg = isDark ? const Color(0xFF1E293B) : Colors.white;
    final titleColor = isDark ? Colors.white : const Color(0xFF111827);
    final subtitleColor =
        isDark ? const Color(0xFF94A3B8) : const Color(0xFF4B5563);
    final dividerColor =
        isDark ? const Color(0xFF334155) : const Color(0xFFF3F4F6);
    final dragHandleColor =
        isDark ? const Color(0xFF475569) : const Color(0xFFE5E7EB);

    // Xây dựng Header
    Widget? headerSection;
    if (config.title.isNotEmpty) {
      Widget? leadingIcon;
      if (config.type != null) {
        final type = config.type!;
        leadingIcon = Container(
          width: 32,
          height: 32,
          margin: const EdgeInsets.only(right: 12),
          decoration: BoxDecoration(
            color: type.backgroundColor,
            shape: BoxShape.circle,
          ),
          alignment: Alignment.center,
          child: Icon(
            type.icon,
            color: type.borderColor,
            size: 18,
          ),
        );
      }

      headerSection = Padding(
        padding: const EdgeInsets.only(bottom: 16),
        child: Row(
          children: [
            if (leadingIcon != null) leadingIcon,
            Expanded(
              child: Text(
                config.title,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: titleColor,
                ),
              ),
            ),
          ],
        ),
      );
    }

    // Xây dựng Body Content
    Widget bodySection = const SizedBox.shrink();
    if (config.contentWidget != null) {
      bodySection = config.contentWidget!;
    } else if (config.subtitle != null) {
      bodySection = Text(
        config.subtitle!,
        style: TextStyle(
          fontSize: 14,
          color: subtitleColor,
          height: 1.5,
        ),
      );
    }

    // Xây dựng Footer Actions (Nút Xác nhận / Hủy)
    Widget? footerSection;
    final showConfirm = config.confirmText != null;
    final showCancel = config.cancelText != null;

    if (showConfirm || showCancel) {
      final typeColor = config.type?.buttonColor ?? const Color(0xFF3B82F6);

      footerSection = Padding(
        padding: const EdgeInsets.only(top: 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (showConfirm)
              ElevatedButton(
                onPressed: () {
                  Navigator.of(context).pop();
                  config.onConfirm?.call();
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: typeColor,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: Text(
                  config.confirmText!,
                  style: const TextStyle(
                      fontSize: 14, fontWeight: FontWeight.bold),
                ),
              ),
            if (showConfirm && showCancel) const SizedBox(height: 10),
            if (showCancel)
              OutlinedButton(
                onPressed: () {
                  Navigator.of(context).pop();
                  config.onCancel?.call();
                },
                style: OutlinedButton.styleFrom(
                  foregroundColor: subtitleColor,
                  side: BorderSide(
                    color: isDark
                        ? const Color(0xFF334155)
                        : const Color(0xFFE5E7EB),
                  ),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: Text(
                  config.cancelText!,
                  style: const TextStyle(
                      fontSize: 14, fontWeight: FontWeight.w600),
                ),
              ),
          ],
        ),
      );
    }

    final isDraggable = widget.scrollController != null;
    // Chừa vùng thanh home (iPhone X trở lên); về 0 khi bàn phím đang mở.
    final bottomInset = MediaQuery.paddingOf(context).bottom;

    // Wrap toàn bộ trong ConstrainedBox để hỗ trợ Tablet responsive
    return SafeArea(
      bottom: false,
      child: Align(
        alignment: Alignment.bottomCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: Container(
            key: _containerKey,
            // Chế độ kéo: lấp đầy chiều cao DraggableScrollableSheet cấp để nền phủ hết sheet.
            height: isDraggable ? double.infinity : null,
            padding: EdgeInsets.fromLTRB(20, 8, 20, 20 + bottomInset),
            decoration: BoxDecoration(
              color: surfaceBg,
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(24)),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: isDark ? 0.4 : 0.08),
                  blurRadius: 20,
                  offset: const Offset(0, -4),
                ),
              ],
            ),
            child: SingleChildScrollView(
              controller: widget.scrollController,
              // Always-scrollable để vẫn kéo đổi chiều cao được khi nội dung ngắn hơn sheet.
              physics: isDraggable
                  ? const AlwaysScrollableScrollPhysics(
                      parent: ClampingScrollPhysics())
                  : const ClampingScrollPhysics(),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Drag Handle
                  if (config.showDragHandle)
                    Center(
                      child: Container(
                        width: 38,
                        height: 5,
                        margin: const EdgeInsets.only(bottom: 18),
                        decoration: BoxDecoration(
                          color: dragHandleColor,
                          borderRadius: BorderRadius.circular(2.5),
                        ),
                      ),
                    ),

                  // Header Title
                  if (headerSection != null) headerSection,

                  // Body Content
                  bodySection,

                  // List actions (nếu có)
                  if (config.actions != null && config.actions!.isNotEmpty) ...[
                    if (headerSection != null || config.subtitle != null) ...[
                      const SizedBox(height: 12),
                      Divider(color: dividerColor, height: 1),
                      const SizedBox(height: 8),
                    ],
                    BottomSheetActionList(items: config.actions!),
                  ],

                  // Footer buttons
                  if (footerSection != null) footerSection,
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
