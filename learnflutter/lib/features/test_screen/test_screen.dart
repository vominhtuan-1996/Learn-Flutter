import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localization/flutter_localization.dart';
import 'package:learnflutter/app/localization/app_local_translate.dart';
import 'package:learnflutter/features/share_extension/cubit/share_extension_cubit.dart';
import 'package:learnflutter/features/test_screen/catalog/demo_catalog.dart';
import 'package:learnflutter/features/test_screen/widgets/demo_catalog_view.dart';
import 'package:learnflutter/shared/widgets/feedback/base_loading_screen/base_loading.dart';
import 'package:learnflutter/shared/widgets/routes/route.dart';

/// Entry point to every demo. Add new demos in `catalog/demo_catalog.dart`.
class TestScreen extends StatefulWidget {
  const TestScreen({super.key});

  @override
  State<TestScreen> createState() => _TestScreenState();
}

class _TestScreenState extends State<TestScreen> {
  StreamSubscription<ShareExtensionState>? _shareSubscription;

  @override
  void initState() {
    super.initState();
    // Auto-navigate to ShareExtensionScreen when app opened via Android share intent
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final cubit = context.read<ShareExtensionCubit>();
      _openShareIfLoaded(cubit.state);
      _shareSubscription = cubit.stream.listen(_openShareIfLoaded);
    });
  }

  void _openShareIfLoaded(ShareExtensionState state) {
    if (mounted && state.status == ShareExtensionStatus.loaded) {
      Navigator.of(context).pushNamed(Routes.shareExtension);
    }
  }

  @override
  void dispose() {
    _shareSubscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BaseLoading(
      isLoading: false,
      appBar: AppBar(
          title: Text(AppLocaleTranslate.testScreenTitle.getString(context))),
      child: DemoCatalogView(groups: demoCatalog),
    );
  }
}
