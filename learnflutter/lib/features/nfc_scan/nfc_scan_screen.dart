import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:nfc_manager/ndef_record.dart';
import 'package:nfc_manager/nfc_manager.dart';
import 'package:nfc_manager/nfc_manager_android.dart';
import 'package:nfc_manager/nfc_manager_ios.dart';

/// Quét thẻ NFC: đọc UID, loại tag và nội dung NDEF (Text / URI / khác).
/// ponytail: state cục bộ trong StatefulWidget — 1 màn, không cần Cubit.
class NfcScanScreen extends StatefulWidget {
  const NfcScanScreen({super.key});

  @override
  State<NfcScanScreen> createState() => _NfcScanScreenState();
}

class _NfcScanScreenState extends State<NfcScanScreen> {
  NfcAvailability? _availability;
  bool _scanning = false;
  final List<NfcScanResult> _results = [];

  /// Đang chờ chạm thẻ để ghi (khác null) — dùng chung session với đọc.
  NdefMessage? _pendingWrite;
  bool _writeUrl = false;
  final _writeController = TextEditingController();

  @override
  void initState() {
    super.initState();
    NfcManager.instance.checkAvailability().then(
      (a) {
        if (mounted) setState(() => _availability = a);
      },
      // Plugin native chưa đăng ký (hot restart sau khi thêm plugin) / máy không NFC -> coi như không hỗ trợ.
      onError: (Object e) {
        debugPrint('[NFC] checkAvailability lỗi: $e');
        if (mounted) setState(() => _availability = NfcAvailability.unsupported);
      },
    );
  }

  @override
  void dispose() {
    if (_scanning) NfcManager.instance.stopSession();
    _writeController.dispose();
    super.dispose();
  }

  Future<void> _start() async {
    setState(() => _scanning = true);
    try {
      await NfcManager.instance.startSession(
        pollingOptions: {NfcPollingOption.iso14443, NfcPollingOption.iso15693},
        alertMessageIos: 'Đưa thẻ NFC lại gần đầu iPhone',
        onDiscovered: (tag) async {
          final result = await NfcScanResult.read(tag);
          HapticFeedback.mediumImpact();
          if (mounted) setState(() => _results.insert(0, result));
          // iOS: mỗi session chỉ đọc 1 thẻ rồi đóng sheet hệ thống. Android: quét liên tục tới khi bấm Dừng.
          if (Platform.isIOS) await _stop(alert: 'Đã đọc ${result.uid}');
        },
        onSessionErrorIos: (e) {
          // Người dùng bấm Huỷ trên sheet hệ thống cũng vào đây.
          if (mounted) setState(() => _scanning = false);
        },
      );
    } catch (e) {
      if (mounted) {
        setState(() => _scanning = false);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Không mở được phiên NFC: $e')));
      }
    }
  }

  Future<void> _startWrite() async {
    final input = _writeController.text.trim();
    if (input.isEmpty) return;
    FocusScope.of(context).unfocus();
    final message =
        NdefMessage(records: [_writeUrl ? NfcScanResult.uriRecord(input) : NfcScanResult.textRecord(input)]);
    if (_scanning) await _stop();
    setState(() {
      _pendingWrite = message;
      _scanning = true;
    });
    try {
      await NfcManager.instance.startSession(
        pollingOptions: {NfcPollingOption.iso14443, NfcPollingOption.iso15693},
        alertMessageIos: 'Chạm thẻ để ghi dữ liệu',
        onDiscovered: (tag) async {
          try {
            await NfcScanResult.write(tag, message);
            HapticFeedback.heavyImpact();
            await _finishWrite(ok: 'Đã ghi thẻ');
          } catch (e) {
            await _finishWrite(error: '$e');
          }
        },
        onSessionErrorIos: (e) {
          if (mounted) setState(() => _scanning = false);
          _pendingWrite = null;
        },
      );
    } catch (e) {
      await _finishWrite(error: 'Không mở được phiên NFC: $e');
    }
  }

  Future<void> _finishWrite({String? ok, String? error}) async {
    _pendingWrite = null;
    if (Platform.isIOS && error != null) {
      await NfcManager.instance.stopSession(errorMessageIos: error);
    } else {
      await NfcManager.instance.stopSession(alertMessageIos: ok);
    }
    if (!mounted) return;
    setState(() => _scanning = false);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: error != null ? Colors.red.shade700 : Colors.green.shade700,
        content: Text(error ?? ok!),
      ),
    );
  }

  Future<void> _stop({String? alert}) async {
    _pendingWrite = null;
    await NfcManager.instance.stopSession(alertMessageIos: alert);
    if (mounted) setState(() => _scanning = false);
  }

  @override
  Widget build(BuildContext context) {
    final enabled = _availability == NfcAvailability.enabled;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Quét NFC'),
        actions: [
          if (_results.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.delete_outline),
              tooltip: 'Xoá lịch sử',
              onPressed: () => setState(_results.clear),
            ),
        ],
      ),
      floatingActionButton: enabled && _pendingWrite == null
          ? FloatingActionButton.extended(
              onPressed: _scanning ? _stop : _start,
              icon: Icon(_scanning ? Icons.stop : Icons.nfc),
              label: Text(_scanning ? 'Dừng' : 'Quét thẻ'),
            )
          : null,
      body: _availability == NfcAvailability.enabled
          ? Column(
              children: [
                _writePanel(),
                const Divider(height: 1),
                Expanded(child: _readBody()),
              ],
            )
          : _readBody(),
    );
  }

  Widget _writePanel() {
    final writing = _pendingWrite != null;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SegmentedButton<bool>(
            segments: const [
              ButtonSegment(value: false, icon: Icon(Icons.text_fields), label: Text('Text')),
              ButtonSegment(value: true, icon: Icon(Icons.link), label: Text('URL')),
            ],
            selected: {_writeUrl},
            onSelectionChanged: writing ? null : (v) => setState(() => _writeUrl = v.first),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _writeController,
                  enabled: !writing,
                  keyboardType: _writeUrl ? TextInputType.url : TextInputType.text,
                  decoration: InputDecoration(
                    isDense: true,
                    border: const OutlineInputBorder(),
                    hintText: _writeUrl ? 'https://example.com' : 'Nội dung ghi vào thẻ',
                  ),
                  onSubmitted: (_) => _startWrite(),
                ),
              ),
              const SizedBox(width: 8),
              writing
                  ? OutlinedButton.icon(onPressed: _stop, icon: const Icon(Icons.close), label: const Text('Huỷ'))
                  : FilledButton.icon(onPressed: _startWrite, icon: const Icon(Icons.edit), label: const Text('Ghi')),
            ],
          ),
          if (writing) ...[
            const SizedBox(height: 8),
            const LinearProgressIndicator(),
            const SizedBox(height: 4),
            const Text('Chạm thẻ vào mặt sau máy để ghi...', textAlign: TextAlign.center),
          ],
        ],
      ),
    );
  }

  Widget _readBody() {
    return switch (_availability) {
      null => const Center(child: CircularProgressIndicator()),
      NfcAvailability.unsupported => const _Message(Icons.block, 'Thiết bị không hỗ trợ NFC'),
      NfcAvailability.disabled => const _Message(Icons.nfc, 'NFC đang tắt — bật trong Cài đặt rồi mở lại màn này'),
      NfcAvailability.enabled when _results.isEmpty => _Message(
          Icons.contactless_outlined,
          _scanning ? 'Đưa thẻ lại gần mặt sau máy...' : 'Bấm "Quét thẻ" để bắt đầu',
        ),
      NfcAvailability.enabled => ListView.separated(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
          itemCount: _results.length,
          separatorBuilder: (_, __) => const SizedBox(height: 12),
          itemBuilder: (_, i) => _ResultCard(_results[i]),
        ),
    };
  }
}

class _Message extends StatelessWidget {
  final IconData icon;
  final String text;
  const _Message(this.icon, this.text);

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 64, color: Colors.grey),
              const SizedBox(height: 16),
              Text(text, textAlign: TextAlign.center),
            ],
          ),
        ),
      );
}

class _ResultCard extends StatelessWidget {
  final NfcScanResult r;
  const _ResultCard(this.r);

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(child: SelectableText(r.uid, style: t.titleMedium?.copyWith(fontFamily: 'monospace'))),
                IconButton(
                  icon: const Icon(Icons.copy, size: 18),
                  tooltip: 'Copy UID',
                  onPressed: () => Clipboard.setData(ClipboardData(text: r.uid)),
                ),
              ],
            ),
            Text('${r.tech} · ${TimeOfDay.fromDateTime(r.time).format(context)}', style: t.bodySmall),
            const Divider(height: 24),
            if (r.records.isEmpty)
              Text('Không có dữ liệu NDEF', style: t.bodyMedium?.copyWith(color: Colors.grey))
            else
              for (final rec in r.records)
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: SelectableText(rec),
                ),
          ],
        ),
      ),
    );
  }
}

/// Kết quả 1 lần quét, gom từ API riêng của Android / iOS.
class NfcScanResult {
  final String uid;
  final String tech;
  final List<String> records;
  final DateTime time;

  NfcScanResult({required this.uid, required this.tech, required this.records, DateTime? time})
      : time = time ?? DateTime.now();

  static Future<NfcScanResult> read(NfcTag tag) async {
    Uint8List? id;
    String tech;
    NdefMessage? message;

    if (Platform.isAndroid) {
      final a = NfcTagAndroid.from(tag);
      id = a?.id;
      tech = a?.techList.map((e) => e.split('.').last).join(', ') ?? 'Không rõ';
      message = NdefAndroid.from(tag)?.cachedNdefMessage;
    } else {
      final mifare = MiFareIos.from(tag);
      final iso7816 = Iso7816Ios.from(tag);
      final iso15693 = Iso15693Ios.from(tag);
      final felica = FeliCaIos.from(tag);
      id = mifare?.identifier ?? iso7816?.identifier ?? iso15693?.identifier ?? felica?.currentIDm;
      tech = mifare != null
          ? 'MiFare ${mifare.mifareFamily.name}'
          : iso7816 != null
              ? 'ISO 7816'
              : iso15693 != null
                  ? 'ISO 15693'
                  : felica != null
                      ? 'FeliCa'
                      : 'NDEF';
      final ndef = NdefIos.from(tag);
      // cachedNdefMessage có thể null trên iOS dù thẻ có NDEF — đọc trực tiếp.
      message = ndef?.cachedNdefMessage ?? await ndef?.readNdef().catchError((_) => null);
    }

    return NfcScanResult(
      uid: id == null ? 'UID ẩn' : hex(id),
      tech: tech,
      records: message?.records.map(describeRecord).toList() ?? const [],
    );
  }

  /// Ghi [message] vào thẻ; ném lỗi tiếng Việt nếu thẻ không ghi được.
  static Future<void> write(NfcTag tag, NdefMessage message) async {
    final size = message.byteLength;
    if (Platform.isAndroid) {
      final ndef = NdefAndroid.from(tag);
      if (ndef != null) {
        if (!ndef.isWritable) throw 'Thẻ chỉ đọc (read-only)';
        if (size > ndef.maxSize) throw 'Dữ liệu $size byte vượt dung lượng thẻ ${ndef.maxSize} byte';
        return ndef.writeNdefMessage(message);
      }
      // Thẻ trắng chưa format NDEF.
      final formatable = NdefFormatableAndroid.from(tag);
      if (formatable != null) return formatable.format(message);
      throw 'Thẻ không hỗ trợ NDEF';
    }
    final ndef = NdefIos.from(tag);
    if (ndef == null) throw 'Thẻ không hỗ trợ NDEF';
    final status = await ndef.queryNdefStatus();
    switch (status.status) {
      case NdefStatusIos.notSupported:
        throw 'Thẻ không hỗ trợ NDEF';
      case NdefStatusIos.readOnly:
        throw 'Thẻ chỉ đọc (read-only)';
      case NdefStatusIos.readWrite:
        if (size > status.capacity) throw 'Dữ liệu $size byte vượt dung lượng thẻ ${status.capacity} byte';
        return ndef.writeNdef(message);
    }
  }

  /// Record well-known Text: [status (độ dài mã ngôn ngữ, UTF-8)][lang][text].
  static NdefRecord textRecord(String text, {String lang = 'vi'}) {
    final l = ascii.encode(lang);
    return NdefRecord(
      typeNameFormat: TypeNameFormat.wellKnown,
      type: Uint8List.fromList([0x54]), // 'T'
      identifier: Uint8List(0),
      payload: Uint8List.fromList([l.length, ...l, ...utf8.encode(text)]),
    );
  }

  /// Record well-known URI: [mã prefix dài nhất khớp][phần còn lại].
  static NdefRecord uriRecord(String uri) {
    var code = 0;
    for (var i = 1; i < _uriPrefixes.length; i++) {
      if (uri.startsWith(_uriPrefixes[i]) && _uriPrefixes[i].length > _uriPrefixes[code].length) code = i;
    }
    return NdefRecord(
      typeNameFormat: TypeNameFormat.wellKnown,
      type: Uint8List.fromList([0x55]), // 'U'
      identifier: Uint8List(0),
      payload: Uint8List.fromList([code, ...utf8.encode(uri.substring(_uriPrefixes[code].length))]),
    );
  }

  static String hex(Uint8List bytes) => bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join(':').toUpperCase();

  /// Giải mã record NDEF well-known Text ('T') và URI ('U'); còn lại in kiểu + payload.
  static String describeRecord(NdefRecord r) {
    final type = utf8.decode(r.type, allowMalformed: true);
    final p = r.payload;
    if (r.typeNameFormat == TypeNameFormat.wellKnown && p.isNotEmpty) {
      if (type == 'T') {
        final langLen = p[0] & 0x3F;
        final utf16 = p[0] & 0x80 != 0;
        final body = p.sublist(1 + langLen);
        // UTF-16 theo spec NFC Forum là big-endian (BOM FF FE thì little-endian).
        final le = body.length >= 2 && body[0] == 0xFF && body[1] == 0xFE;
        final text = utf16
            ? String.fromCharCodes([
                for (var k = 0; k + 1 < body.length; k += 2)
                  le ? body[k] | body[k + 1] << 8 : body[k] << 8 | body[k + 1],
              ].where((c) => c != 0xFEFF))
            : utf8.decode(body, allowMalformed: true);
        return '📝 $text';
      }
      if (type == 'U') {
        final prefix = p[0] < _uriPrefixes.length ? _uriPrefixes[p[0]] : '';
        return '🔗 $prefix${utf8.decode(p.sublist(1), allowMalformed: true)}';
      }
    }
    if (r.typeNameFormat == TypeNameFormat.media) {
      return '📦 $type: ${utf8.decode(p, allowMalformed: true)}';
    }
    return '${r.typeNameFormat.name} $type: ${hex(p)}';
  }

  // NFC Forum URI RTD prefix table (0x00–0x23).
  static const _uriPrefixes = [
    '',
    'http://www.',
    'https://www.',
    'http://',
    'https://',
    'tel:',
    'mailto:',
    'ftp://anonymous:anonymous@',
    'ftp://ftp.',
    'ftps://',
    'sftp://',
    'smb://',
    'nfs://',
    'ftp://',
    'dav://',
    'news:',
    'telnet://',
    'imap:',
    'rtsp://',
    'urn:',
    'pop:',
    'sip:',
    'sips:',
    'tftp:',
    'btspp://',
    'btl2cap://',
    'btgoep://',
    'tcpobex://',
    'irdaobex://',
    'file://',
    'urn:epc:id:',
    'urn:epc:tag:',
    'urn:epc:pat:',
    'urn:epc:raw:',
    'urn:epc:',
    'urn:nfc:',
  ];
}
