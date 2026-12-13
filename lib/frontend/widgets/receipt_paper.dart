import 'package:flutter/material.dart';
import 'package:invoice_store/models/invoice_model.dart';
import 'package:invoice_store/backend/services/storage_service.dart';

class ReceiptPaper extends StatelessWidget {
  final InvoiceModel invoice;

  const ReceiptPaper({super.key, required this.invoice});

  static const Color paperCream = Color(0xFFFFFDF7);
  static const Color inkDark = Color(0xFF5C3A52);
  static const Color inkMuted = Color(0xFF8E7A88);
  static const Color accentRose = Color(0xFFA64468);
  static const Color statusGreen = Color(0xFF2E7D32);

  @override
  Widget build(BuildContext context) {
    final isPaid = invoice.status == 'Lunas';

    return LayoutBuilder(
      builder: (context, constraints) {
        final paperWidth = constraints.maxWidth.isFinite
            ? constraints.maxWidth.clamp(0.0, 360.0)
            : 360.0;
        return Container(
          width: paperWidth,
          padding: EdgeInsets.symmetric(
            horizontal: paperWidth < 320 ? 16 : 24,
            vertical: 26,
          ),
          decoration: BoxDecoration(
            color: paperCream,
            borderRadius: BorderRadius.circular(4),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF5C3A52).withValues(alpha: 0.08),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Header Toko
              const Text(
                'Lianna Store',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: accentRose,
                  letterSpacing: 0.3,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'STRUK PEMBAYARAN',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: 'monospace',
                  fontSize: 10.5,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 2.0,
                  color: accentRose,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                invoice.invoiceNo,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontFamily: 'monospace',
                  fontSize: 11,
                  color: inkMuted,
                ),
              ),

              _buildDashedDivider(),

              // Metadata Transaksi
              _infoRow(
                'Tanggal',
                StorageService.formatTanggalIndo(invoice.date),
              ),
              _infoRow(
                'Pelanggan',
                invoice.customerName.trim().isEmpty
                    ? '-'
                    : invoice.customerName.trim(),
                isBold: true,
              ),
              _infoRow(
                invoice.contactType == 'USN' ? 'USN' : 'WhatsApp',
                invoice.whatsapp.trim().isEmpty
                    ? '-'
                    : invoice.contactType == 'USN'
                    ? invoice.whatsapp
                    : StorageService.maskWhatsApp(invoice.whatsapp),
              ),
              _infoRow('Bayar via', invoice.paymentMethod),
              _infoRow(
                'Status',
                invoice.status.toUpperCase(),
                isBold: true,
                valueColor: isPaid ? statusGreen : accentRose,
              ),

              _buildDashedDivider(),

              // Header Kolom Item
              const Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'APLIKASI / DURASI',
                    style: TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      color: inkMuted,
                    ),
                  ),
                  Text(
                    'JUMLAH',
                    style: TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      color: inkMuted,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),

              // Daftar Item Pesanan
              if (invoice.items.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 8),
                  child: Text(
                    'Belum ada aplikasi dipilih',
                    style: TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 11,
                      color: inkMuted,
                    ),
                  ),
                )
              else
                ...invoice.items.map((item) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Text(
                                item.name,
                                style: const TextStyle(
                                  fontFamily: 'monospace',
                                  fontSize: 13,
                                  fontWeight: FontWeight.bold,
                                  color: inkDark,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              StorageService.formatRupiah(item.subtotal),
                              style: const TextStyle(
                                fontFamily: 'monospace',
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                                color: inkDark,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${item.duration} ×${item.qty}',
                          style: const TextStyle(
                            fontFamily: 'monospace',
                            fontSize: 11,
                            color: inkMuted,
                          ),
                        ),
                      ],
                    ),
                  );
                }),

              _buildDashedDivider(),

              // Ringkasan Biaya
              _infoRow(
                'Subtotal',
                StorageService.formatRupiah(invoice.subtotal),
              ),
              if (invoice.discount > 0)
                _infoRow(
                  'Diskon',
                  '-${StorageService.formatRupiah(invoice.discount)}',
                  valueColor: statusGreen,
                ),
              if (invoice.adminFee > 0)
                _infoRow(
                  'Biaya admin',
                  '+${StorageService.formatRupiah(invoice.adminFee)}',
                ),

              const SizedBox(height: 12),

              // Total Dibayar
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  const Text(
                    'TOTAL DIBAYAR',
                    style: TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: accentRose,
                    ),
                  ),
                  Flexible(
                    child: Text(
                      StorageService.formatRupiah(invoice.total),
                      textAlign: TextAlign.end,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: accentRose,
                      ),
                    ),
                  ),
                ],
              ),
              _buildDashedDivider(),

              // Catatan Pelanggan & Footer
              if (invoice.note.trim().isNotEmpty) ...[
                Text(
                  invoice.note.trim(),
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 11,
                    height: 1.45,
                    color: accentRose,
                  ),
                ),
                const SizedBox(height: 12),
              ],
              const Text(
                'Simpan struk ini sebagai bukti pembayaran.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: 'monospace',
                  fontSize: 9.5,
                  color: inkMuted,
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildDashedDivider() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: LayoutBuilder(
        builder: (context, constraints) {
          const dashWidth = 5.0;
          const dashSpace = 4.0;
          final count = (constraints.constrainWidth() / (dashWidth + dashSpace))
              .floor();
          return Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: List.generate(
              count,
              (_) => Container(
                width: dashWidth,
                height: 1,
                color: const Color(0xFFDCC9D3),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _infoRow(
    String label,
    String value, {
    bool isBold = false,
    Color? valueColor,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 5),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontFamily: 'monospace',
              fontSize: 11,
              color: inkMuted,
            ),
          ),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.right,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: 'monospace',
                fontSize: 11.5,
                fontWeight: isBold ? FontWeight.bold : FontWeight.w500,
                color: valueColor ?? inkDark,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
