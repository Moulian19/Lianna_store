import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:image/image.dart' as img;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:share_plus/share_plus.dart';
import 'package:invoice_store/models/invoice_model.dart';
import 'package:invoice_store/backend/services/storage_service.dart';
import 'package:invoice_store/frontend/widgets/receipt_paper.dart';

class ReceiptExporter {
  /// Mengunduh PDF ukuran kertas struk potret (80mm) dengan tinggi proporsional
  static Future<void> downloadPdf(
    BuildContext context,
    InvoiceModel inv,
  ) async {
    final pdf = pw.Document();
    final fontRegular = pw.Font.courier();
    final fontBold = pw.Font.courierBold();
    final fontSansBold = pw.Font.helveticaBold();

    // Hitung tinggi kertas dalam milimeter sesuai jumlah item agar bentuknya potret
    final double paperHeightMm = 148.0 + (inv.items.length * 14.0);
    final receiptFormat = PdfPageFormat(
      80 * PdfPageFormat.mm,
      paperHeightMm * PdfPageFormat.mm,
      marginAll: 4 * PdfPageFormat.mm,
    );

    final roseColor = PdfColor.fromHex('#A64468');
    final darkInk = PdfColor.fromHex('#5C3A52');
    final mutedInk = PdfColor.fromHex('#8E7A88');
    final greenInk = PdfColor.fromHex('#2E7D32');
    final paperBg = PdfColor.fromHex('#FFFDF7');

    pw.Widget pdfDashedLine() {
      return pw.Container(
        margin: const pw.EdgeInsets.symmetric(vertical: 7),
        decoration: pw.BoxDecoration(
          border: pw.Border(
            bottom: pw.BorderSide(
              color: PdfColor.fromHex('#DCC9D3'),
              width: 0.8,
              style: pw.BorderStyle.dashed,
            ),
          ),
        ),
      );
    }

    pw.Widget pdfMetaRow(
      String label,
      String value, {
      bool isBold = false,
      PdfColor? valueColor,
    }) {
      return pw.Padding(
        padding: const pw.EdgeInsets.only(bottom: 3),
        child: pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            pw.Text(
              label,
              style: pw.TextStyle(
                font: fontRegular,
                fontSize: 8.5,
                color: mutedInk,
              ),
            ),
            pw.SizedBox(width: 8),
            pw.Expanded(
              child: pw.Text(
                value,
                textAlign: pw.TextAlign.right,
                style: pw.TextStyle(
                  font: isBold ? fontBold : fontRegular,
                  fontSize: 8.5,
                  color: valueColor ?? darkInk,
                ),
              ),
            ),
          ],
        ),
      );
    }

    pdf.addPage(
      pw.Page(
        pageFormat: receiptFormat,
        build: (pw.Context ctx) {
          final isPaid = inv.status == 'Lunas';

          return pw.Container(
            color: paperBg,
            padding: const pw.EdgeInsets.symmetric(
              horizontal: 10,
              vertical: 12,
            ),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.stretch,
              children: [
                pw.Center(
                  child: pw.Text(
                    'Lianna Store',
                    style: pw.TextStyle(
                      font: fontSansBold,
                      fontSize: 15,
                      color: roseColor,
                    ),
                  ),
                ),
                pw.SizedBox(height: 2),
                pw.Center(
                  child: pw.Text(
                    'STRUK PEMBAYARAN',
                    style: pw.TextStyle(
                      font: fontBold,
                      fontSize: 8,
                      letterSpacing: 1.5,
                      color: roseColor,
                    ),
                  ),
                ),
                pw.SizedBox(height: 1.5),
                pw.Center(
                  child: pw.Text(
                    inv.invoiceNo,
                    style: pw.TextStyle(
                      font: fontRegular,
                      fontSize: 8,
                      color: mutedInk,
                    ),
                  ),
                ),

                pdfDashedLine(),

                pdfMetaRow(
                  'Tanggal',
                  StorageService.formatTanggalIndo(inv.date),
                ),
                pdfMetaRow('Pelanggan', inv.customerName, isBold: true),
                pdfMetaRow(
                  inv.contactType == 'USN' ? 'USN' : 'WhatsApp',
                  inv.whatsapp.trim().isEmpty
                      ? '-'
                      : inv.contactType == 'USN'
                      ? inv.whatsapp
                      : StorageService.maskWhatsApp(inv.whatsapp),
                ),
                pdfMetaRow('Bayar via', inv.paymentMethod),
                pdfMetaRow(
                  'Status',
                  inv.status.toUpperCase(),
                  isBold: true,
                  valueColor: isPaid ? greenInk : roseColor,
                ),

                pdfDashedLine(),

                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Text(
                      'APLIKASI / DURASI',
                      style: pw.TextStyle(
                        font: fontBold,
                        fontSize: 7.5,
                        color: mutedInk,
                      ),
                    ),
                    pw.Text(
                      'JUMLAH',
                      style: pw.TextStyle(
                        font: fontBold,
                        fontSize: 7.5,
                        color: mutedInk,
                      ),
                    ),
                  ],
                ),
                pw.SizedBox(height: 5),

                ...inv.items.map((item) {
                  return pw.Padding(
                    padding: const pw.EdgeInsets.only(bottom: 6),
                    child: pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Row(
                          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                          children: [
                            pw.Expanded(
                              child: pw.Text(
                                item.name,
                                style: pw.TextStyle(
                                  font: fontBold,
                                  fontSize: 9,
                                  color: darkInk,
                                ),
                              ),
                            ),
                            pw.Text(
                              StorageService.formatRupiah(item.subtotal),
                              style: pw.TextStyle(
                                font: fontRegular,
                                fontSize: 9,
                                color: darkInk,
                              ),
                            ),
                          ],
                        ),
                        pw.SizedBox(height: 1.5),
                        pw.Text(
                          '${item.duration} x${item.qty}',
                          style: pw.TextStyle(
                            font: fontRegular,
                            fontSize: 8,
                            color: mutedInk,
                          ),
                        ),
                      ],
                    ),
                  );
                }),

                pdfDashedLine(),

                pdfMetaRow(
                  'Subtotal',
                  StorageService.formatRupiah(inv.subtotal),
                ),
                if (inv.discount > 0)
                  pdfMetaRow(
                    'Diskon',
                    '-${StorageService.formatRupiah(inv.discount)}',
                    valueColor: greenInk,
                  ),
                if (inv.adminFee > 0)
                  pdfMetaRow(
                    'Biaya admin',
                    '+${StorageService.formatRupiah(inv.adminFee)}',
                  ),

                pw.SizedBox(height: 6),
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Text(
                      'TOTAL DIBAYAR',
                      style: pw.TextStyle(
                        font: fontBold,
                        fontSize: 9,
                        color: roseColor,
                      ),
                    ),
                    pw.Text(
                      StorageService.formatRupiah(inv.total),
                      style: pw.TextStyle(
                        font: fontSansBold,
                        fontSize: 13,
                        color: roseColor,
                      ),
                    ),
                  ],
                ),

                pdfDashedLine(),

                if (inv.note.trim().isNotEmpty) ...[
                  pw.Text(
                    inv.note.trim(),
                    textAlign: pw.TextAlign.center,
                    style: pw.TextStyle(
                      font: fontRegular,
                      fontSize: 7.5,
                      color: roseColor,
                    ),
                  ),
                  pw.SizedBox(height: 6),
                ],
                pw.Center(
                  child: pw.Text(
                    'Simpan struk ini sebagai bukti pembayaran.',
                    style: pw.TextStyle(
                      font: fontRegular,
                      fontSize: 7,
                      color: mutedInk,
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );

    final pdfBytes = await pdf.save();
    final safeName = inv.customerName.trim().replaceAll(
      RegExp(r'[^a-zA-Z0-9]'),
      '_',
    );
    await Printing.sharePdf(
      bytes: pdfBytes,
      filename:
          'Struk_${inv.invoiceNo}_${safeName.isEmpty ? "Pelanggan" : safeName}.pdf',
    );
  }

  /// Menangkap widget ReceiptPaper sebagai gambar JPG asli dan membagikannya ke WhatsApp
  static Future<void> shareJpgToWhatsApp(
    BuildContext context,
    InvoiceModel inv,
    GlobalKey receiptBoundaryKey,
  ) async {
    await Future.delayed(const Duration(milliseconds: 60));
    final boundary =
        receiptBoundaryKey.currentContext?.findRenderObject()
            as RenderRepaintBoundary?;
    if (boundary == null) {
      throw Exception('Pratinjau struk belum siap dirender.');
    }

    final ui.Image image = await boundary.toImage(pixelRatio: 3.0);
    final ByteData? byteData = await image.toByteData(
      format: ui.ImageByteFormat.png,
    );
    if (byteData == null) {
      throw Exception('Gagal mengonversi gambar struk.');
    }

    final pngBytes = byteData.buffer.asUint8List();
    final decoded = img.decodePng(pngBytes);
    if (decoded == null) {
      throw Exception('Gagal memproses piksel gambar JPG.');
    }

    final jpgBytes = Uint8List.fromList(img.encodeJpg(decoded, quality: 95));
    final safeName = inv.customerName.trim().replaceAll(
      RegExp(r'[^a-zA-Z0-9]'),
      '_',
    );
    final fileName =
        'Struk_${inv.invoiceNo}_${safeName.isEmpty ? "Pelanggan" : safeName}.jpg';

    final xFile = XFile.fromData(
      jpgBytes,
      mimeType: 'image/jpeg',
      name: fileName,
    );

    final caption =
        'Halo Kak ${inv.customerName}, berikut struk pembayaran *${inv.invoiceNo}* dari *Lianna Store* yaa ♡';

    if (kIsWeb) {
      // Pada Web/Chrome: unduh file JPG asli ke komputer + salin teks agar lampiran gambar langsung siap ditempel di WhatsApp
      await xFile.saveTo(fileName);
      await Clipboard.setData(ClipboardData(text: caption));
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            duration: const Duration(seconds: 5),
            backgroundColor: const Color(0xFF5C3A52),
            content: Text(
              'Gambar $fileName berhasil diunduh & pesan disalin! Tinggal lampirkan/tempel gambar di chat WhatsApp.',
            ),
          ),
        );
      }
    } else {
      // Pada Android/iOS: lampirkan langsung file JPG asli ke menu berbagi WhatsApp
      await SharePlus.instance.share(
        ShareParams(files: [xFile], text: caption),
      );
    }
  }
}

class ReceiptModal extends StatefulWidget {
  final InvoiceModel invoice;

  const ReceiptModal({super.key, required this.invoice});

  @override
  State<ReceiptModal> createState() => _ReceiptModalState();
}

class _ReceiptModalState extends State<ReceiptModal> {
  final GlobalKey _modalReceiptKey = GlobalKey();
  bool _isProcessing = false;

  Future<void> _handlePdf() async {
    if (_isProcessing) return;
    setState(() => _isProcessing = true);
    try {
      await ReceiptExporter.downloadPdf(context, widget.invoice);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Gagal mengunduh PDF: $e')));
      }
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  Future<void> _handleJpgWhatsApp() async {
    if (_isProcessing) return;
    setState(() => _isProcessing = true);
    try {
      await ReceiptExporter.shareJpgToWhatsApp(
        context,
        widget.invoice,
        _modalReceiptKey,
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal menyiapkan gambar JPG: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
      child: Container(
        constraints: const BoxConstraints(maxWidth: 420),
        decoration: BoxDecoration(
          color: const Color(0xFFFAF6F2),
          borderRadius: BorderRadius.circular(24),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 12, 6),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    '${widget.invoice.invoiceNo} — Kertas Struk',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF5C3A52),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(
                      Icons.close_rounded,
                      size: 20,
                      color: Color(0xFF8E7A88),
                    ),
                  ),
                ],
              ),
            ),

            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF6DCE8),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Center(
                    child: RepaintBoundary(
                      key: _modalReceiptKey,
                      child: ReceiptPaper(invoice: widget.invoice),
                    ),
                  ),
                ),
              ),
            ),

            Padding(
              padding: const EdgeInsets.fromLTRB(18, 10, 18, 18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  ElevatedButton(
                    onPressed: _isProcessing ? null : _handlePdf,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFA64468),
                      foregroundColor: Colors.white,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(vertical: 13),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: const Text(
                      'Unduh PDF',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  ElevatedButton(
                    onPressed: _isProcessing ? null : _handleJpgWhatsApp,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFD9EEDB),
                      foregroundColor: const Color(0xFF235C2B),
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(vertical: 13),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: Text(
                      _isProcessing
                          ? 'Menyiapkan Gambar JPG...'
                          : 'Kirim JPG ke WhatsApp',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
