import 'dart:math' as math;

import 'package:excel/excel.dart';

/// Why a formula has no value, in the words of Excel.
class SheetError implements Exception {
  const SheetError(this.code);

  static const divisionByZero = SheetError('#DIV/0!');
  static const unknownName = SheetError('#NAME?');
  static const wrongValue = SheetError('#VALUE!');
  static const badSyntax = SheetError('#ERROR!');
  static const circular = SheetError('#CIRC!');

  final String code;
}

/// Cells as typed, where a formula starts with "=", and what they come to.
class SheetData {
  SheetData([Map<(int, int), String>? cells]) : _cells = {...?cells};

  /// Throws when [bytes] is not a workbook.
  factory SheetData.decode(List<int> bytes) {
    final tables = Excel.decodeBytes(bytes).tables;
    final cells = <(int, int), String>{};
    final rows = tables.isEmpty ? const <List<Data?>>[] : tables.values.first.rows;
    for (final (row, line) in rows.indexed) {
      for (final (column, cell) in line.indexed) {
        final text = switch (cell?.value) {
          null => '',
          FormulaCellValue(:final formula) => formula.startsWith('=') ? formula : '=$formula',
          final value => value.toString(),
        };
        if (text.isNotEmpty) cells[(row, column)] = text;
      }
    }
    return SheetData(cells);
  }

  /// A small bill, to have something to play with.
  factory SheetData.sample() => SheetData({
        for (final (row, line) in const [
          ['Món', 'Giá', 'Số lượng', 'Tiền'],
          ['Cà phê sữa', '29000', '2', '=B2*C2'],
          ['Bánh mì', '25000', '3', '=B3*C3'],
          ['Trà đào', '35000', '1', '=B4*C4'],
          ['Tổng', '', '=SUM(C2:C4)', '=SUM(D2:D4)'],
          ['Giảm giá', '', '', '=IF(D5>150000, D5*10%, 0)'],
          ['Phải trả', '', '', '=ROUND(D5-D6, 0)'],
        ].indexed)
          for (final (column, text) in line.indexed)
            if (text.isNotEmpty) (row, column): text,
      });

  final Map<(int, int), String> _cells;
  final Map<(int, int), Object?> _values = {};
  final Set<(int, int)> _running = {};

  int get rows => _cells.keys.fold(0, (most, cell) => math.max(most, cell.$1 + 1));

  int get columns => _cells.keys.fold(0, (most, cell) => math.max(most, cell.$2 + 1));

  /// What has been typed into the cell.
  String textAt(int row, int column) => _cells[(row, column)] ?? '';

  void setText(int row, int column, String text) {
    text.isEmpty ? _cells.remove((row, column)) : _cells[(row, column)] = text;
    _values.clear();
  }

  /// What the cell shows.
  String displayAt(int row, int column) {
    try {
      return display(valueAt(row, column));
    } on SheetError catch (error) {
      return error.code;
    }
  }

  static String display(Object? value) => switch (value) {
        null => '',
        true => 'TRUE',
        false => 'FALSE',
        final double number when number == number.truncateToDouble() && number.abs() < 1e15 =>
          number.toInt().toString(),
        // Takes off what is only left over from binary fractions.
        final double number => double.parse(number.toStringAsPrecision(12)).toString(),
        _ => '$value',
      };

  /// A [double], [String], [bool], or null for an empty cell. Throws [SheetError].
  Object? valueAt(int row, int column) {
    final cell = (row, column);
    if (_values.containsKey(cell)) return _values[cell];
    final text = textAt(row, column);
    if (!text.startsWith('=')) {
      return _values[cell] = text.isEmpty ? null : double.tryParse(text) ?? text;
    }
    if (!_running.add(cell)) throw SheetError.circular;
    try {
      return _values[cell] = _Formula(text.substring(1), this).evaluate();
    } finally {
      _running.remove(cell);
    }
  }

  List<int> encode() {
    final book = Excel.createExcel();
    final sheet = book[book.getDefaultSheet()!];
    for (final MapEntry(key: (row, column), value: text) in _cells.entries) {
      final number = double.tryParse(text);
      sheet.updateCell(
        CellIndex.indexByColumnRow(columnIndex: column, rowIndex: row),
        text.startsWith('=')
            ? FormulaCellValue(text.substring(1))
            : number != null
                ? DoubleCellValue(number)
                : TextCellValue(text),
      );
    }
    return book.encode()!;
  }

  /// "A" for 0, "Z" for 25, "AA" for 26.
  static String columnName(int column) {
    var name = '';
    for (var rest = column + 1; rest > 0; rest = (rest - 1) ~/ 26) {
      name = String.fromCharCode(65 + (rest - 1) % 26) + name;
    }
    return name;
  }
}

/// Reads a formula from left to right and works it out on the way.
class _Formula {
  _Formula(String source, this._sheet)
      : _tokens = [
          for (final match in _token.allMatches(source))
            if (match[0]!.trim().isNotEmpty) match[0]!,
        ];

  /// Numbers, text, names, and signs. The last part catches what does not belong in a formula.
  static final _token = RegExp(
    r'\d+(?:\.\d+)?(?:[eE][+-]?\d+)?|"(?:[^"]|"")*"|\$?[A-Za-z]+\$?\d+|[A-Za-z]+|<=|>=|<>|\s+|.',
  );
  static final _cell = RegExp(r'^\$?([A-Za-z]{1,3})\$?([1-9]\d{0,6})$');

  static const int _maxRange = 100000;

  final SheetData _sheet;
  final List<String> _tokens;
  int _next = 0;

  String? get _peek => _next < _tokens.length ? _tokens[_next] : null;

  bool _take(String token) {
    if (_peek != token) return false;
    _next++;
    return true;
  }

  void _expect(String token) {
    if (!_take(token)) throw SheetError.badSyntax;
  }

  Object? evaluate() {
    final value = _single(_comparison());
    if (_peek != null) throw SheetError.badSyntax;
    return value;
  }

  static Object? _single(Object? value) => value is List ? throw SheetError.wrongValue : value;

  static double _number(Object? value) => switch (_single(value)) {
        null => 0,
        final double number => number,
        final bool flag => flag ? 1 : 0,
        final text => double.tryParse('$text') ?? (throw SheetError.wrongValue),
      };

  static bool _truth(Object? value) => value is bool ? value : _number(value) != 0;

  Object? _comparison() {
    var left = _joined();
    while (const {'=', '<>', '<', '>', '<=', '>='}.contains(_peek)) {
      final sign = _tokens[_next++];
      final order = _compare(_single(left), _single(_joined()));
      left = switch (sign) {
        '=' => order == 0,
        '<>' => order != 0,
        '<' => order < 0,
        '>' => order > 0,
        '<=' => order <= 0,
        _ => order >= 0,
      };
    }
    return left;
  }

  static int _compare(Object? a, Object? b) {
    if (a is String || b is String) {
      return SheetData.display(a).toLowerCase().compareTo(SheetData.display(b).toLowerCase());
    }
    return _number(a).compareTo(_number(b));
  }

  Object? _joined() {
    var left = _sum();
    while (_take('&')) {
      left = SheetData.display(_single(left)) + SheetData.display(_single(_sum()));
    }
    return left;
  }

  Object? _sum() {
    var left = _product();
    while (_peek == '+' || _peek == '-') {
      final isPlus = _tokens[_next++] == '+';
      final right = _number(_product());
      left = _number(left) + (isPlus ? right : -right);
    }
    return left;
  }

  Object? _product() {
    var left = _power();
    while (_peek == '*' || _peek == '/') {
      final isTimes = _tokens[_next++] == '*';
      final right = _number(_power());
      if (!isTimes && right == 0) throw SheetError.divisionByZero;
      left = isTimes ? _number(left) * right : _number(left) / right;
    }
    return left;
  }

  Object? _power() {
    var left = _signed();
    while (_take('^')) {
      left = math.pow(_number(left), _number(_signed())).toDouble();
    }
    return left;
  }

  Object? _signed() {
    if (_take('-')) return -_number(_signed());
    if (_take('+')) return _number(_signed());
    var value = _atom();
    while (_take('%')) {
      value = _number(value) / 100;
    }
    return value;
  }

  Object? _atom() {
    final token = _peek ?? (throw SheetError.badSyntax);
    _next++;
    if (token == '(') {
      final value = _comparison();
      _expect(')');
      return value;
    }
    if (token.startsWith('"') && token.length > 1) {
      return token.substring(1, token.length - 1).replaceAll('""', '"');
    }
    if (double.tryParse(token) case final number?) return number;
    if (_take('(')) return _call(token.toUpperCase());
    if (_cell.hasMatch(token)) return _take(':') ? _range(token) : _at(token);
    return switch (token.toUpperCase()) {
      'TRUE' => true,
      'FALSE' => false,
      final name when name.contains(RegExp(r'^[A-Z]')) => throw SheetError.unknownName,
      _ => throw SheetError.badSyntax,
    };
  }

  static (int, int) _place(String name) {
    final match = _cell.firstMatch(name) ?? (throw SheetError.badSyntax);
    final column = match[1]!.toUpperCase().codeUnits.fold(0, (sum, unit) => sum * 26 + unit - 64);
    return (int.parse(match[2]!) - 1, column - 1);
  }

  Object? _at(String name) {
    final (row, column) = _place(name);
    return _sheet.valueAt(row, column);
  }

  List<Object?> _range(String from) {
    final (row1, column1) = _place(from);
    final (row2, column2) = _place(_peek ?? '');
    _next++;
    if (((row1 - row2).abs() + 1) * ((column1 - column2).abs() + 1) > _maxRange) {
      throw SheetError.wrongValue;
    }
    return [
      for (var row = math.min(row1, row2); row <= math.max(row1, row2); row++)
        for (var column = math.min(column1, column2);
            column <= math.max(column1, column2);
            column++)
          _sheet.valueAt(row, column),
    ];
  }

  Object? _call(String name) {
    if (name == 'IF') return _if();
    final arguments = <Object?>[];
    if (!_take(')')) {
      do {
        arguments.add(_comparison());
      } while (_take(',') || _take(';'));
      _expect(')');
    }
    // In a range, only the numbers count. Single values have to be numbers.
    final numbers = [
      for (final argument in arguments)
        if (argument is List) ...argument.whereType<double>() else _numberOrNaN(argument),
    ];
    double checked(double Function() work) =>
        numbers.any((number) => number.isNaN) ? throw SheetError.wrongValue : work();
    double sum() => numbers.fold(0, (total, number) => total + number);
    return switch (name) {
      'SUM' => checked(sum),
      'AVERAGE' =>
        numbers.isEmpty ? throw SheetError.divisionByZero : checked(() => sum() / numbers.length),
      'MIN' => checked(() => numbers.isEmpty ? 0 : numbers.reduce(math.min)),
      'MAX' => checked(() => numbers.isEmpty ? 0 : numbers.reduce(math.max)),
      'COUNT' => numbers.where((number) => !number.isNaN).length.toDouble(),
      'ABS' when numbers.length == 1 => checked(() => numbers.first.abs()),
      'ROUND' when numbers.length == 2 => checked(() {
          final scale = math.pow(10, numbers[1].truncate());
          return (numbers[0] * scale).roundToDouble() / scale;
        }),
      'CONCATENATE' || 'CONCAT' => [
          for (final argument in arguments)
            if (argument is List)
              ...argument.map(SheetData.display)
            else
              SheetData.display(argument),
        ].join(),
      'ABS' || 'ROUND' => throw SheetError.wrongValue,
      _ => throw SheetError.unknownName,
    };
  }

  static double _numberOrNaN(Object? value) {
    try {
      return _number(value);
    } on SheetError {
      return double.nan;
    }
  }

  /// An error in the branch that is not taken does not matter.
  Object? _if() {
    final isTrue = _truth(_comparison());
    Object? branch({required bool isTaken}) {
      if (isTaken) return _single(_comparison());
      _skip();
      return null;
    }

    if (!_take(',')) _expect(';');
    final yes = branch(isTaken: isTrue);
    if (_take(')')) return isTrue ? yes : false;
    if (!_take(',')) _expect(';');
    final no = branch(isTaken: !isTrue);
    _expect(')');
    return isTrue ? yes : no;
  }

  /// Passes over one argument.
  void _skip() {
    var depth = 0;
    while (true) {
      final token = _peek ?? (throw SheetError.badSyntax);
      if (depth == 0 && const {',', ';', ')'}.contains(token)) return;
      if (token == '(') depth++;
      if (token == ')') depth--;
      _next++;
    }
  }
}
