import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

const _items = [('Áo thun', 2, 150000), ('Balo', 1, 420000), ('Tai nghe', 1, 890000)];

/// An invoice. The fonts must have Vietnamese letters, which the built-in ones of PDF lack.
Future<Uint8List> buildInvoice(PdfPageFormat format, {required pw.Font font, pw.Font? bold}) {
  final total = _items.fold(0, (sum, item) => sum + item.$2 * item.$3);
  final document = pw.Document(theme: pw.ThemeData.withFont(base: font, bold: bold ?? font));
  document.addPage(
    pw.MultiPage(
      pageFormat: format,
      footer: (context) => pw.Text('Trang ${context.pageNumber}/${context.pagesCount}'),
      build: (_) => [
        pw.Header(text: 'Hoá đơn bán hàng'),
        pw.TableHelper.fromTextArray(
          headers: ['Sản phẩm', 'Số lượng', 'Đơn giá', 'Thành tiền'],
          data: [
            for (final (name, count, price) in _items) [name, '$count', '$price đ', '${count * price} đ'],
          ],
        ),
        pw.SizedBox(height: 12),
        pw.Text('Tổng cộng: $total đ', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
      ],
    ),
  );
  return document.save();
}

/// Preview, print and share a PDF.
class PdfExportScreen extends StatelessWidget {
  const PdfExportScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Xuất PDF')),
        body: PdfPreview(
          canDebug: false,
          pdfFileName: 'hoa-don.pdf',
          // Downloaded once, then cached.
          build: (format) async => buildInvoice(
            format,
            font: await PdfGoogleFonts.robotoRegular(),
            bold: await PdfGoogleFonts.robotoBold(),
          ),
          onError: (_, error) => Center(child: Text('Không tạo được PDF, cần mạng để tải font.\n$error')),
        ),
      );
}
