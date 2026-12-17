import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localization/flutter_localization.dart';
import 'package:learnflutter/app/localization/app_local_translate.dart';
import 'package:learnflutter/shared/widgets/inputs/search_bar/page/search_bar_builder.dart';

class CupertinoSwitchDemo extends StatefulWidget {
  const CupertinoSwitchDemo({super.key});

  @override
  State<CupertinoSwitchDemo> createState() => _CupertinoSwitchDemoState();
}

class _CupertinoSwitchDemoState extends State<CupertinoSwitchDemo> {
  bool _value = true;

  @override
  Widget build(BuildContext context) => CupertinoSwitch(
      value: _value, onChanged: (value) => setState(() => _value = value));
}

class SearchBarDemo extends StatefulWidget {
  const SearchBarDemo({super.key});

  @override
  State<SearchBarDemo> createState() => _SearchBarDemoState();
}

class _SearchBarDemoState extends State<SearchBarDemo> {
  // Disposed by SearchBarBuilder.
  final _controller = SearchController();

  Future<List<dynamic>> _fetchSuggestions(String query) async {
    await Future.delayed(const Duration(seconds: 1));
    return List<String>.generate(10, (index) => 'Suggestion $index for $query');
  }

  @override
  Widget build(BuildContext context) => SearchBarBuilder(
        searchController: _controller,
        childBuilder: (context, data) => ListTile(title: Text(data)),
        getSuggestions: _fetchSuggestions,
      );
}

void showActionSheetDemo(BuildContext context) {
  showCupertinoModalPopup<void>(
    context: context,
    builder: (context) => CupertinoActionSheet(
      title: Text(AppLocaleTranslate.actionSheetTitle.getString(context)),
      message: Text(AppLocaleTranslate.actionSheetMessage.getString(context)),
      actions: [
        CupertinoActionSheetAction(
          isDefaultAction: true,
          onPressed: () => Navigator.pop(context),
          child: Text(AppLocaleTranslate.actionSheetDefault.getString(context)),
        ),
        CupertinoActionSheetAction(
          onPressed: () => Navigator.pop(context),
          child: Text(AppLocaleTranslate.actionSheetAction.getString(context)),
        ),
        CupertinoActionSheetAction(
          isDestructiveAction: true,
          onPressed: () => Navigator.pop(context),
          child: Text(
              AppLocaleTranslate.actionSheetDestructive.getString(context)),
        ),
      ],
    ),
  );
}

void showAlertDialogDemo(BuildContext context) {
  showCupertinoModalPopup<void>(
    context: context,
    builder: (context) => CupertinoAlertDialog(
      title: Text(AppLocaleTranslate.alertDialogTitle.getString(context)),
      content: Text(AppLocaleTranslate.alertDialogContent.getString(context)),
      actions: [
        CupertinoDialogAction(
          isDefaultAction: true,
          onPressed: () => Navigator.pop(context),
          child: Text(AppLocaleTranslate.no.getString(context)),
        ),
        CupertinoDialogAction(
          isDestructiveAction: true,
          onPressed: () => Navigator.pop(context),
          child: Text(AppLocaleTranslate.yes.getString(context)),
        ),
      ],
    ),
  );
}
