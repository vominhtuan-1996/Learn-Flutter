import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localization/flutter_localization.dart';
import 'package:learnflutter/shared/widgets/feedback/base_loading_screen/cubit/base_loading_cubit.dart';
import 'package:learnflutter/shared/widgets/feedback/base_loading_screen/state/base_loading_state.dart';
import 'package:learnflutter/core/utils/dialog_utils.dart';
import 'package:learnflutter/core/utils/extension/extension_context.dart';
import 'package:learnflutter/app/localization/app_local_translate.dart';

/// BaseLoading là một widget bao bọc (wrapper) cung cấp khả năng hiển thị trạng thái đang tải (loading) toàn màn hình.
/// Nó tích hợp chặt chẽ với BLoC để quản lý trạng thái tải và thông điệp hiển thị một cách tập trung.
/// Widget này cho phép các trang con giữ nguyên cấu trúc Scaffold trong khi vẫn hỗ trợ lớp phủ loading đồng nhất.
class BaseLoading extends StatefulWidget {
  const BaseLoading({
    super.key,
    this.isLoading = false,
    this.message = '',
    required this.child,
    this.appBar,
    this.floatingActionButton,
    this.drawer,
    this.bottomNavigationBar,
    this.floatingActionButtonLocation,
  });

  /// Cờ xác định xem lớp phủ loading có đang được hiển thị hay không.
  final bool isLoading;

  /// Thông điệp tùy chỉnh hiển thị kèm theo hiệu ứng loading.
  final String? message;

  /// Nội dung chính của trang web hoặc màn hình.
  final Widget child;

  /// Thanh ứng dụng tùy chỉnh cho màn hình.
  final PreferredSizeWidget? appBar;

  /// Nút hành động nổi tùy chỉnh.
  final Widget? floatingActionButton;

  /// Ngăn kéo (drawer) tùy chỉnh cho màn hình.
  final Widget? drawer;

  /// Thanh điều hướng dưới cùng tùy chỉnh.
  final Widget? bottomNavigationBar;

  /// Vị trí của nút hành động nổi.
  final FloatingActionButtonLocation? floatingActionButtonLocation;

  @override
  State<BaseLoading> createState() => BaseLoadingScreenState();
}

/// BaseLoadingScreenState quản lý việc tính toán kích thước và hiển thị lớp phủ loading.
/// Nó sử dụng các tiện ích đo lường văn bản để điều chỉnh kích thước hộp thoại loading sao cho phù hợp với nội dung thông điệp.
/// Trạng thái này đảm bảo rằng các hiệu ứng chuyển cảnh và UI không bị giật lag khi chuyển đổi giữa các trạng thái tải.
class BaseLoadingScreenState extends State<BaseLoading> {
  @override
  Widget build(BuildContext context) {
    return BlocBuilder<BaseLoadingCubit, BaseLoadingState>(
      builder: (context, state) {
        final String displayMessage =
            state.message ?? AppLocaleTranslate.loadingData.getString(context);

        return Stack(
          clipBehavior: Clip.none,
          children: [
            Scaffold(
              extendBody: true,
              appBar: widget.appBar ??
                  AppBar(
                    leading: Builder(
                      builder: (BuildContext context) {
                        return IconButton(
                          icon: const Icon(Icons.arrow_back_ios),
                          onPressed: () {
                            DialogUtils.dismissPopup(context);
                          },
                          tooltip: MaterialLocalizations.of(context).backButtonTooltip,
                        );
                      },
                    ),
                  ),
              body: SizedBox(
                width: context.mediaQuery.size.width,
                height: context.mediaQuery.size.height,
                child: widget.child,
              ),
              floatingActionButton: widget.floatingActionButton,
              drawer: widget.drawer,
              extendBodyBehindAppBar: false,
              bottomNavigationBar: widget.bottomNavigationBar,
              floatingActionButtonLocation: widget.floatingActionButtonLocation,
            ),
            Positioned.fill(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 200),
                child: state.isLoading ?? false
                    ? _LoadingOverlay(message: displayMessage)
                    : const SizedBox(),
              ),
            ),
          ],
        );
      },
    );
  }
}

/// Blocks the screen and says what is going on.
class _LoadingOverlay extends StatelessWidget {
  const _LoadingOverlay({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) => Stack(
        children: [
          const ModalBarrier(dismissible: false, color: Colors.black45),
          Center(
            child: Container(
              constraints: const BoxConstraints(maxWidth: 280),
              margin: const EdgeInsets.all(24),
              padding: const EdgeInsets.fromLTRB(24, 16, 24, 20),
              decoration: BoxDecoration(
                // White in both themes: so is the background of the animation.
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 24)],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Image.asset('assets/images/loading_mobimap_rii.gif', height: 84),
                  if (message.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    DefaultTextStyle(
                      style: context.textTheme.bodyLarge!.copyWith(color: Colors.black87),
                      textAlign: TextAlign.center,
                      child: Text(message),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      );
}
