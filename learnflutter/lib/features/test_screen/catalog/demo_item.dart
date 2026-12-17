import 'package:flutter/material.dart';
import 'package:flutter_localization/flutter_localization.dart';

/// One entry of the catalog: opens [route], runs [onTap], or shows [builder] inline.
class DemoItem {
  const DemoItem(
    this.title,
    this.description, {
    this.route,
    this.onTap,
    this.builder,
    this.keywords = '',
    this.localized = false,
  }) : assert(route != null || onTap != null || builder != null);

  final String title;
  final String description;
  final String? route;
  final void Function(BuildContext context)? onTap;
  final WidgetBuilder? builder;

  /// Extra search words that appear in neither title nor description.
  final String keywords;

  /// [title] is an `AppLocaleTranslate` key.
  final bool localized;

  String titleOf(BuildContext context) =>
      localized ? title.getString(context) : title;
}

class DemoGroup {
  const DemoGroup(this.title, this.icon, this.color,
      {required this.keywords, required this.items});

  final String title;
  final IconData icon;
  final Color color;

  /// Synonyms (vi/en) that match every item of the group.
  final String keywords;
  final List<DemoItem> items;
}

/// Keeps the items containing every word of [query], ignoring case and Vietnamese accents.
List<DemoGroup> searchDemos(
  List<DemoGroup> groups,
  String query, {
  String Function(DemoItem item)? titleOf,
}) {
  final words = foldVietnamese(query)
      .split(RegExp(r'\s+'))
      .where((w) => w.isNotEmpty)
      .toList();
  if (words.isEmpty) return groups;

  final result = <DemoGroup>[];
  for (final group in groups) {
    final items = group.items.where((item) {
      final title = titleOf?.call(item) ?? item.title;
      final text = foldVietnamese(
          '${group.title} ${group.keywords} $title ${item.description} ${item.keywords}');
      return words.every(text.contains);
    }).toList();
    if (items.isNotEmpty) {
      result.add(DemoGroup(group.title, group.icon, group.color,
          keywords: group.keywords, items: items));
    }
  }
  return result;
}

const _accents = {
  'a': 'àáảãạăằắẳẵặâầấẩẫậ',
  'e': 'èéẻẽẹêềếểễệ',
  'i': 'ìíỉĩị',
  'o': 'òóỏõọôồốổỗộơờớởỡợ',
  'u': 'ùúủũụưừứửữự',
  'y': 'ỳýỷỹỵ',
  'd': 'đ',
};

final Map<String, String> _foldMap = {
  for (final entry in _accents.entries)
    for (final char in entry.value.split('')) char: entry.key,
};

/// Lowercases and strips Vietnamese accents: "Bản đồ" -> "ban do".
String foldVietnamese(String text) =>
    text.toLowerCase().split('').map((char) => _foldMap[char] ?? char).join();
