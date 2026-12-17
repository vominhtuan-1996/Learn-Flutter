import 'dart:io';

import 'package:flutter/material.dart';
import 'package:path/path.dart' as p;

enum FileKind {
  folder(Icons.folder_rounded, Color(0xFFF59E0B)),
  image(Icons.image_rounded, Color(0xFFDB2777), ['png', 'jpg', 'jpeg', 'gif', 'webp', 'bmp']),
  svg(Icons.gesture_rounded, Color(0xFFEA580C), ['svg']),
  text(Icons.description_rounded, Color(0xFF2563EB), ['txt', 'md', 'json', 'csv', 'xml', 'log']),
  track(Icons.route_rounded, Color(0xFF0D9488), ['gpx']),
  sheet(Icons.table_chart_rounded, Color(0xFF16A34A), ['xlsx']),
  pdf(Icons.picture_as_pdf_rounded, Color(0xFFDC2626), ['pdf']),
  archive(Icons.folder_zip_rounded, Color(0xFF78716C), ['zip', 'rar', '7z', 'gz']),
  audio(Icons.audiotrack_rounded, Color(0xFF7C3AED), ['mp3', 'wav', 'm4a', 'aac']),
  video(Icons.movie_rounded, Color(0xFF4F46E5), ['mp4', 'mov', 'mkv', 'webm']),
  other(Icons.insert_drive_file_rounded, Color(0xFF64748B));

  const FileKind(this.icon, this.color, [this.extensions = const []]);

  final IconData icon;
  final Color color;
  final List<String> extensions;

  /// Can be shown inside the app.
  bool get hasPreview =>
      switch (this) { image || svg || text || track || sheet => true, _ => false };

  static FileKind of(FileSystemEntity entity) {
    if (entity is Directory) return folder;
    final extension = p.extension(entity.path).replaceFirst('.', '').toLowerCase();
    return values.firstWhere((kind) => kind.extensions.contains(extension), orElse: () => other);
  }
}

/// For example 1536 as "1,5 KB".
String formatBytes(int bytes) {
  if (bytes < 1024) return '$bytes B';
  const units = ['KB', 'MB', 'GB', 'TB'];
  var size = bytes / 1024;
  var unit = 0;
  while (size >= 1024 && unit < units.length - 1) {
    size /= 1024;
    unit++;
  }
  return '${size.toStringAsFixed(size < 10 ? 1 : 0).replaceFirst('.', ',')} ${units[unit]}';
}

String formatTime(DateTime time) {
  String two(int number) => '$number'.padLeft(2, '0');
  return '${two(time.day)}/${two(time.month)}/${time.year} ${two(time.hour)}:${two(time.minute)}';
}
