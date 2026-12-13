import 'package:flutter/material.dart';
import 'package:invoice_store/models/invoice_model.dart';
import 'package:invoice_store/backend/services/storage_service.dart';
import 'package:invoice_store/frontend/widgets/receipt_modal.dart';

class HistoryScreen extends StatefulWidget {
  final List<InvoiceModel> invoices;
  final Function(int index) onDeleteInvoice;

  const HistoryScreen({
    super.key,
    required this.invoices,
    required this.onDeleteInvoice,
  });

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  String _searchQuery = '';
  String _filterPayment = 'Semua';

  void _confirmDelete(BuildContext context, InvoiceModel inv, int originalIdx) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: const Text(
          'Hapus Riwayat Pesanan?',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: Color(0xFF5C3A52),
          ),
        ),
        content: Text(
          'Pesanan ${inv.orderCode} (${inv.customerName}) akan dihapus permanen dari riwayat.',
          style: const TextStyle(fontSize: 13, color: Color(0xFF7A6574)),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text(
              'Batal',
              style: TextStyle(color: Color(0xFF8E7A88)),
            ),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              widget.onDeleteInvoice(originalIdx);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('Pesanan ${inv.orderCode} berhasil dihapus'),
                ),
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFA64468),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final filtered = widget.invoices
        .where((inv) {
          final matchesQuery =
              inv.orderCode.toLowerCase().contains(
                _searchQuery.toLowerCase(),
              ) ||
              inv.invoiceNo.toLowerCase().contains(
                _searchQuery.toLowerCase(),
              ) ||
              inv.customerName.toLowerCase().contains(
                _searchQuery.toLowerCase(),
              );

          bool matchesPay = true;
          if (_filterPayment == 'QRIS') {
            matchesPay = inv.paymentMethod.contains('QRIS');
          } else if (_filterPayment == 'Transfer') {
            matchesPay = inv.paymentMethod.contains('Transfer');
          } else if (_filterPayment == 'E-Wallet') {
            matchesPay = [
              'DANA',
              'GoPay',
              'OVO',
              'ShopeePay',
            ].contains(inv.paymentMethod);
          }

          return matchesQuery && matchesPay;
        })
        .toList()
        .reversed
        .toList();

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Riwayat Pembelian',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: Color(0xFF5C3A52),
            ),
          ),
          const Text(
            'Pesanan terurut otomatis dari ORD-001 dan seterusnya.',
            style: TextStyle(fontSize: 12, color: Color(0xFF8E7A88)),
          ),
          const SizedBox(height: 12),

          // Pencarian & Filter Pembayaran
          Row(
            children: [
              Expanded(
                flex: 3,
                child: TextField(
                  onChanged: (val) => setState(() => _searchQuery = val),
                  style: const TextStyle(fontSize: 12),
                  decoration: InputDecoration(
                    hintText: 'Cari ORD-001 / Nama...',
                    prefixIcon: const Icon(
                      Icons.search,
                      size: 18,
                      color: Color(0xFFA64468),
                    ),
                    filled: true,
                    fillColor: Colors.white,
                    contentPadding: const EdgeInsets.symmetric(vertical: 0),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: Color(0xFFE5D5DD)),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                flex: 2,
                child: DropdownButtonFormField<String>(
                  initialValue: _filterPayment,
                  isExpanded: true,
                  style: const TextStyle(
                    fontSize: 12,
                    color: Color(0xFF5C3A52),
                  ),
                  decoration: InputDecoration(
                    filled: true,
                    fillColor: Colors.white,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 10),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: Color(0xFFE5D5DD)),
                    ),
                  ),
                  items: ['Semua', 'QRIS', 'Transfer', 'E-Wallet']
                      .map((f) => DropdownMenuItem(value: f, child: Text(f)))
                      .toList(),
                  onChanged: (val) => setState(() => _filterPayment = val!),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Daftar Riwayat Order
          Expanded(
            child: filtered.isEmpty
                ? const Center(
                    child: Text(
                      'Belum ada riwayat transaksi.',
                      style: TextStyle(color: Color(0xFF8E7A88)),
                    ),
                  )
                : ListView.builder(
                    itemCount: filtered.length,
                    itemBuilder: (context, idx) {
                      final inv = filtered[idx];
                      final originalIdx = widget.invoices.indexWhere(
                        (e) => e.orderCode == inv.orderCode,
                      );
                      return Container(
                        margin: const EdgeInsets.only(bottom: 10),
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: const Color(0xFFEFE2E8)),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Row(
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 3,
                                      ),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFEAE4F7),
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Text(
                                        inv.orderCode,
                                        style: const TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.bold,
                                          color: Color(0xFF5B4B8A),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      inv.invoiceNo,
                                      style: const TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.bold,
                                        color: Color(0xFF5C3A52),
                                      ),
                                    ),
                                  ],
                                ),
                                Row(
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 4,
                                      ),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFE2F2E5),
                                        borderRadius: BorderRadius.circular(20),
                                      ),
                                      child: const Text(
                                        'Lunas',
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.bold,
                                          color: Color(0xFF2E7D44),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    InkWell(
                                      onTap: () => _confirmDelete(
                                        context,
                                        inv,
                                        originalIdx,
                                      ),
                                      borderRadius: BorderRadius.circular(8),
                                      child: const Padding(
                                        padding: EdgeInsets.all(4),
                                        child: Icon(
                                          Icons.delete_outline,
                                          size: 19,
                                          color: Color(0xFFA64468),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Text(
                              '${inv.customerName} • ${StorageService.formatTanggalIndo(inv.date)}',
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF5C3A52),
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              inv.items
                                  .map(
                                    (i) =>
                                        '${i.name} (${i.duration}) ×${i.qty}',
                                  )
                                  .join(', '),
                              style: const TextStyle(
                                fontSize: 11,
                                color: Color(0xFF8E7A88),
                              ),
                            ),
                            const Divider(height: 18, color: Color(0xFFF5EBF0)),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Via: ${inv.paymentMethod}',
                                      style: const TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                        color: Color(0xFFA64468),
                                      ),
                                    ),
                                    Text(
                                      StorageService.formatRupiah(inv.total),
                                      style: const TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.bold,
                                        color: Color(0xFF5C3A52),
                                      ),
                                    ),
                                  ],
                                ),
                                ElevatedButton.icon(
                                  onPressed: () => showDialog(
                                    context: context,
                                    builder: (_) => ReceiptModal(invoice: inv),
                                  ),
                                  icon: const Icon(
                                    Icons.receipt_long,
                                    size: 15,
                                  ),
                                  label: const Text(
                                    'Lihat Struk',
                                    style: TextStyle(fontSize: 11),
                                  ),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: const Color(0xFFF9E4EC),
                                    foregroundColor: const Color(0xFFA64468),
                                    elevation: 0,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
