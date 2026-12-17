import 'dart:io';

import 'package:flutter/material.dart';
import 'package:learnflutter/features/files/file_kind.dart';
import 'package:path/path.dart' as p;

class FileTile extends StatelessWidget {
  const FileTile(
      {super.key, required this.entity, required this.subtitle, this.onTap, this.trailing});

  final FileSystemEntity entity;
  final String subtitle;
  final VoidCallback? onTap;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final kind = FileKind.of(entity);
    final icon = Icon(kind.icon, color: kind.color);
    return ListTile(
      leading: Container(
        width: 44,
        height: 44,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: kind.color.withValues(alpha: 0.14),
          borderRadius: BorderRadius.circular(12),
        ),
        child: kind == FileKind.image
            ? Image.file(
                File(entity.path),
                fit: BoxFit.cover,
                cacheWidth: 132,
                errorBuilder: (_, __, ___) => icon,
              )
            : icon,
      ),
      title: Text(p.basename(entity.path), maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: Text(subtitle, maxLines: 1, overflow: TextOverflow.ellipsis),
      trailing: trailing,
      onTap: onTap,
    );
  }
}
