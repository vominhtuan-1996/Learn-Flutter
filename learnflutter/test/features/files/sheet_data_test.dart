import 'package:flutter_test/flutter_test.dart';
import 'package:learnflutter/features/excel/sheet_data.dart';

void main() {
  /// The formula goes to D1, next to some cells it can use.
  String result(String formula) => SheetData({
        (0, 0): '10',
        (1, 0): '20.5',
        (2, 0): 'chữ',
        (0, 1): '3',
        (0, 2): '=1/0',
        (0, 3): formula,
      }).displayAt(0, 3);

  const cases = {
    '=A1+A2*2': '51',
    '=(A1+2)*B1': '36',
    '=-2^2': '4',
    '=2^-1': '0.5',
    '=0.1+0.2': '0.3',
    '=A1*10%': '1',
    '=SUM(A1:A3)': '30.5',
    '=sum(a1:b1, 5; 1)': '19',
    r'=$A$1+A$1': '20',
    '=AVERAGE(A1:B1)': '6.5',
    '=MIN(A1:B2)': '3',
    '=MAX(A1:B2)': '20.5',
    '=COUNT(A1:A9)': '2',
    '=ROUND(A2/3, 2)': '6.83',
    '=ABS(B1-A1)': '7',
    '=A9': '',
    '=A9+1': '1',
    '="a" & "b""c" & 1': 'ab"c1',
    '=CONCAT(A1:A3)': '1020.5chữ',
    '=IF(A1>B1, "lớn", "nhỏ")': 'lớn',
    '=IF(A1<>10, 1)': 'FALSE',
    '=IF(A1=10, 7, C1)': '7', // The error in C1 is not used.
    '=IF(FALSE, SUM(1,2), MAX(3,(4)))': '4',
    '=A3="CHỮ"': 'TRUE',
    '=1<=1': 'TRUE',
    '=C1+1': '#DIV/0!',
    '=AVERAGE(A8:A9)': '#DIV/0!',
    '=A3+1': '#VALUE!',
    '=SUM("x")': '#VALUE!',
    '=A1:A2': '#VALUE!',
    '=NOPE(1)': '#NAME?',
    '=hello': '#NAME?',
    '=D1': '#CIRC!',
    '=SUM(A1:D1)': '#DIV/0!',
    '=1+': '#ERROR!',
    '=(1': '#ERROR!',
    '=SUM(1': '#ERROR!',
    '=1 2': '#ERROR!',
    '=': '#ERROR!',
    '=IF(1': '#ERROR!',
    '=A1:': '#ERROR!',
    'không phải công thức': 'không phải công thức',
    '007': '7',
  };
  for (final MapEntry(key: formula, value: expected) in cases.entries) {
    test('$formula is "$expected"', () => expect(result(formula), expected));
  }

  test('a change reaches everything that depends on it', () {
    final sheet = SheetData.sample();
    expect(sheet.displayAt(4, 3), '168000');
    expect(sheet.displayAt(6, 3), '151200');
    sheet.setText(1, 2, '1');
    expect(sheet.displayAt(4, 3), '139000');
    expect(sheet.displayAt(6, 3), '139000');
  });

  test('two cells that need each other do not hang', () {
    final sheet = SheetData({(0, 0): '=B1', (0, 1): '=A1'});
    expect(sheet.displayAt(0, 0), '#CIRC!');
    sheet.setText(0, 1, '5');
    expect(sheet.displayAt(0, 0), '5');
  });

  test('columns are named as in Excel', () {
    expect([0, 25, 26, 701, 702].map(SheetData.columnName), ['A', 'Z', 'AA', 'ZZ', 'AAA']);
  });

  test('survives being saved and opened again', () {
    final before = SheetData.sample();
    final after = SheetData.decode(before.encode());
    expect((after.rows, after.columns), (before.rows, before.columns));
    for (var row = 0; row < before.rows; row++) {
      for (var column = 0; column < before.columns; column++) {
        expect(after.displayAt(row, column), before.displayAt(row, column));
        expect(
          after.textAt(row, column).startsWith('='),
          before.textAt(row, column).startsWith('='),
        );
      }
    }
  });
}
