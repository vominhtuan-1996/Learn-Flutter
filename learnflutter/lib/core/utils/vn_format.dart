import 'dart:math' as math;

import 'package:flutter/widgets.dart' show StringCharacters;

/// Helpers định dạng / xử lý chuỗi cho tiền tệ & tiếng Việt, dùng chung toàn app.

/// `1250000.4` → `1.250.000` (dấu chấm hàng nghìn, không lẻ).
String formatAmount(num v) => v
    .round()
    .toString()
    .replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => '.');

/// Đọc số tiền VND bằng chữ: `1250000` → `Một triệu hai trăm năm mươi nghìn đồng`.
String readVndAmount(int amount) {
  if (amount == 0) return 'Không đồng';
  if (amount < 0) {
    final words = readVndAmount(-amount);
    return 'Âm ${words[0].toLowerCase()}${words.substring(1)}';
  }
  const units = ['', 'nghìn', 'triệu', 'tỷ', 'nghìn tỷ', 'triệu tỷ'];
  final groups = <int>[];
  for (var n = amount; n > 0; n ~/= 1000) {
    groups.add(n % 1000);
  }
  final parts = <String>[];
  for (var i = groups.length - 1; i >= 0; i--) {
    if (groups[i] == 0) continue;
    // Non-leading groups read their hundreds even when zero: "không trăm lẻ năm".
    parts.add(_readTriple(groups[i], full: i != groups.length - 1));
    if (units[i].isNotEmpty) parts.add(units[i]);
  }
  final s = '${parts.join(' ')} đồng';
  return s[0].toUpperCase() + s.substring(1);
}

const _digitWords = [
  'không', 'một', 'hai', 'ba', 'bốn', 'năm', 'sáu', 'bảy', 'tám', 'chín', //
];

String _readTriple(int n, {required bool full}) {
  final h = n ~/ 100, t = n ~/ 10 % 10, u = n % 10;
  final w = <String>[];
  if (h > 0 || full) w.add('${_digitWords[h]} trăm');
  if (t == 0) {
    if (u > 0 && w.isNotEmpty) w.add('lẻ');
  } else if (t == 1) {
    w.add('mười');
  } else {
    w.add('${_digitWords[t]} mươi');
  }
  if (u > 0) {
    if (u == 1 && t > 1) {
      w.add('mốt');
    } else if (u == 5 && t > 0) {
      w.add('lăm');
    } else {
      w.add(_digitWords[u]);
    }
  }
  return w.join(' ');
}

/// Lowercase + bỏ dấu tiếng Việt để tìm kiếm: `Nguyễn Đức` → `nguyen duc`.
String foldVietnamese(String s) {
  const groups = {
    'a': 'àáạảãâầấậẩẫăằắặẳẵ',
    'e': 'èéẹẻẽêềếệểễ',
    'i': 'ìíịỉĩ',
    'o': 'òóọỏõôồốộổỗơờớợởỡ',
    'u': 'ùúụủũưừứựửữ',
    'y': 'ỳýỵỷỹ',
    'd': 'đ',
  };
  final buf = StringBuffer();
  for (final ch in s.toLowerCase().characters) {
    var out = ch;
    for (final e in groups.entries) {
      if (e.value.contains(ch)) {
        out = e.key;
        break;
      }
    }
    buf.write(out);
  }
  return buf.toString();
}

/// `0123456789` → `•••• 6789`.
String maskAccount(String account) {
  final digits = account.replaceAll(RegExp(r'\s'), '');
  if (digits.length <= 4) return digits;
  return '•••• ${digits.substring(digits.length - 4)}';
}

/// `4111111111111111` → `•••• •••• •••• 1111`.
String maskCardNumber(String number) {
  final d = number.replaceAll(RegExp(r'\D'), '');
  if (d.length < 4) return d;
  return '•••• •••• •••• ${d.substring(d.length - 4)}';
}

/// `4111111111111111` → `4111 1111 1111 1111`.
String groupCardNumber(String number) {
  final d = number.replaceAll(RegExp(r'\D'), '');
  return [
    for (var i = 0; i < d.length; i += 4) d.substring(i, math.min(i + 4, d.length)),
  ].join(' ');
}

/// Initials for avatars: last two words, grapheme-safe (emoji, combined marks).
/// `Nguyễn Văn An` → `VA`, `An` → `AN`, `` → `?`.
String initialsOf(String name) {
  final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
  if (parts.isEmpty) return '?';
  if (parts.length == 1) return parts.first.characters.take(2).toString().toUpperCase();
  return '${parts[parts.length - 2].characters.first}${parts.last.characters.first}'
      .toUpperCase();
}
