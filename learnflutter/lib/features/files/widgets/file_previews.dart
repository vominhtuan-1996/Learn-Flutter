import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:learnflutter/core/utils/path_drawing/src/parse_path.dart';
import 'package:learnflutter/features/files/gpx_track.dart';
import 'package:learnflutter/features/files/widgets/self_drawing_path.dart';
import 'package:xml/xml.dart';

/// Loads something from a file and shows it, or why it could not be shown.
class FileContent<T> extends StatefulWidget {
  const FileContent({super.key, required this.load, required this.builder});

  final Future<T> Function() load;
  final Widget Function(BuildContext context, T content) builder;

  @override
  State<FileContent<T>> createState() => _FileContentState<T>();
}

class _FileContentState<T> extends State<FileContent<T>> {
  late final Future<T> _content = widget.load();

  @override
  Widget build(BuildContext context) => FutureBuilder(
        future: _content,
        builder: (context, snapshot) {
          if (snapshot.hasError) return PreviewProblem(snapshot.error!);
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
          return widget.builder(context, snapshot.requireData);
        },
      );
}

class PreviewProblem extends StatelessWidget {
  const PreviewProblem(this.error, {super.key});

  final Object error;

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.broken_image_rounded,
                  size: 48, color: Theme.of(context).colorScheme.error),
              const SizedBox(height: 12),
              Text(
                switch (error) {
                  FormatException(:final message) => 'File không đúng định dạng: $message',
                  FileSystemException() => 'Không đọc được file',
                  _ => 'Không xem được file này',
                },
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      );
}

class TextPreview extends StatelessWidget {
  const TextPreview(this.file, {super.key});

  static const int _maxBytes = 64 * 1024;

  final File file;

  Future<String> _read() async {
    final bytes = <int>[];
    await for (final part in file.openRead(0, _maxBytes)) {
      bytes.addAll(part);
    }
    // The cut may go through the middle of a letter.
    final text = utf8.decode(bytes, allowMalformed: true);
    return bytes.length < _maxBytes ? text : '$text\n\n… (chỉ hiện 64 KB đầu)';
  }

  @override
  Widget build(BuildContext context) => FileContent(
        load: _read,
        builder: (_, text) => SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: SizedBox(
            width: double.infinity,
            child: SelectableText(text.isEmpty ? '(File trống)' : text),
          ),
        ),
      );
}

class SvgPreview extends StatelessWidget {
  const SvgPreview(this.file, {super.key});

  final File file;

  @override
  Widget build(BuildContext context) => FileContent(
        load: file.readAsString,
        builder: (context, source) {
          final SvgOutline? outline;
          try {
            outline = SvgOutline.parse(source);
          } on Object catch (error) {
            return PreviewProblem(error);
          }
          final picture = SvgPicture.string(source);
          return Padding(
            padding: const EdgeInsets.all(24),
            child: Center(
              child: outline == null
                  ? SizedBox.expand(child: picture)
                  : SizedBox.expand(
                      child: SelfDrawingPath(
                        size: outline.size,
                        paths: outline.paths,
                        color: Theme.of(context).colorScheme.primary,
                        strokeWidth: outline.size.longestSide / 120,
                        finished: picture,
                      ),
                    ),
            ),
          );
        },
      );
}

/// The lines of a drawing.
class SvgOutline {
  const SvgOutline(this.size, this.paths);

  /// Null when the lines alone would not look like the drawing.
  static SvgOutline? parse(String source) {
    final root = XmlDocument.parse(source).rootElement;
    if (root.name.local != 'svg') throw const FormatException('không phải SVG');
    final box = root.getAttribute('viewBox')?.trim().split(RegExp(r'[\s,]+')).map(double.tryParse);
    if (box == null || box.length != 4 || box.contains(null)) return null;
    final [left, top, width, height] = box.cast<double>().toList();
    if (width <= 0 || height <= 0) return null;
    // Moved or turned parts would be drawn in the wrong place.
    final elements = root.descendantElements;
    if (elements.any((element) => element.getAttribute('transform') != null)) return null;
    final paths = [
      for (final element in elements)
        if (element.name.local == 'path')
          if (element.getAttribute('d') case final data? when data.trim().isNotEmpty)
            parseSvgPathData(data).shift(Offset(-left, -top)),
    ];
    return paths.isEmpty ? null : SvgOutline(Size(width, height), paths);
  }

  final Size size;
  final List<Path> paths;
}

class TrackPreview extends StatelessWidget {
  const TrackPreview(this.file, {super.key});

  static const _area = Size(320, 320);

  final File file;

  @override
  Widget build(BuildContext context) => FileContent(
        load: () async => GpxTrack.parse(await file.readAsString()),
        builder: (context, track) => Column(
          children: [
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(40),
                child: SizedBox.expand(
                  child: SelfDrawingPath(
                    size: _area,
                    paths: [track.pathIn(_area)],
                    color: const Color(0xFF0D9488),
                    strokeWidth: 5,
                  ),
                ),
              ),
            ),
            Text(
              '${track.kilometers.toStringAsFixed(2).replaceFirst('.', ',')} km',
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            Text('${track.points.length} điểm ghi'),
            const SizedBox(height: 32),
          ],
        ),
      );
}
