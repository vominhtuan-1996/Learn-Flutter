import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:learnflutter/features/nfc_scan/nfc_scan_screen.dart';
import 'package:nfc_manager/ndef_record.dart';

NdefRecord _wk(String type, List<int> payload) => NdefRecord(
      typeNameFormat: TypeNameFormat.wellKnown,
      type: Uint8List.fromList(utf8.encode(type)),
      identifier: Uint8List(0),
      payload: Uint8List.fromList(payload),
    );

void main() {
  test('Text UTF-8 bỏ mã ngôn ngữ', () {
    expect(
        NfcScanResult.describeRecord(_wk('T', [2, ...utf8.encode('vi'), ...utf8.encode('Xin chào')])), '📝 Xin chào');
  });

  test('Text UTF-16 big-endian', () {
    expect(NfcScanResult.describeRecord(_wk('T', [0x82, ...utf8.encode('en'), 0x00, 0x48, 0x00, 0x69])), '📝 Hi');
  });

  test('URI ghép prefix', () {
    expect(NfcScanResult.describeRecord(_wk('U', [0x04, ...utf8.encode('example.com')])), '🔗 https://example.com');
  });

  test('hex UID', () {
    expect(NfcScanResult.hex(Uint8List.fromList([0x04, 0xa1, 0xff])), '04:A1:FF');
  });

  test('textRecord/uriRecord giải mã lại đúng (round-trip)', () {
    expect(NfcScanResult.describeRecord(NfcScanResult.textRecord('Xin chào')), '📝 Xin chào');
    expect(NfcScanResult.uriRecord('https://www.example.com').payload.first, 0x02); // prefix dài nhất
    expect(
        NfcScanResult.describeRecord(NfcScanResult.uriRecord('https://www.example.com')), '🔗 https://www.example.com');
    expect(NfcScanResult.describeRecord(NfcScanResult.uriRecord('abc')), '🔗 abc');
  });
}
