import 'package:flutter/material.dart';
import 'package:invoice_store/models/product_model.dart';
import 'package:invoice_store/models/invoice_model.dart';
import 'package:invoice_store/backend/services/storage_service.dart';
import 'package:invoice_store/frontend/widgets/receipt_paper.dart';
import 'package:invoice_store/frontend/widgets/receipt_modal.dart';

class _OrderRowInput {
  String productId;
  String duration;
  int qty;

  _OrderRowInput({
    required this.productId,
    required this.duration,
    required this.qty,
  });
}

class CreateInvoiceScreen extends StatefulWidget {
  final List<ProductModel> products;
  final List<InvoiceModel> invoices;
  final List<DraftModel> drafts;
  final Future<InvoiceModel> Function(InvoiceModel, {String? fromDraftId})
  onSaveInvoice;
  final Function(DraftModel) onSaveDraft;
  final Function(String) onDeleteDraft;

  const CreateInvoiceScreen({
    super.key,
    required this.products,
    required this.invoices,
    required this.drafts,
    required this.onSaveInvoice,
    required this.onSaveDraft,
    required this.onDeleteDraft,
  });

  @override
  State<CreateInvoiceScreen> createState() => _CreateInvoiceScreenState();
}

class _CreateInvoiceScreenState extends State<CreateInvoiceScreen> {
  final GlobalKey _liveReceiptKey = GlobalKey();
  final _nameController = TextEditingController();
  final _contactController = TextEditingController();
  final _noteController = TextEditingController(
    text: "Terima kasih sudah belanja Lianna Store yaa! Selamat Menggunakan Aplikasinya ♡",
  );

  late String _selectedDate;
  String _selectedPayment = 'QRIS';
  String _selectedContactType = 'WhatsApp';
  String? _activeDraftId;
  int _formResetCounter = 0;
  bool _isSubmitting = false;
  bool _isExportingPreview = false;
  final List<_OrderRowInput> _rows = [];

  final List<String> _paymentOptions = [
    'QRIS',
    'Transfer BCA',
    'Transfer Mandiri',
    'Transfer BNI',
    'Transfer BRI',
    'DANA',
    'GoPay',
    'OVO',
    'ShopeePay',
  ];

  bool get _isFormValid =>
      !_isSubmitting &&
      _nameController.text.trim().isNotEmpty &&
      _contactController.text.trim().isNotEmpty &&
      _rows.isNotEmpty &&
      widget.products.isNotEmpty &&
      _rows.every(
        (row) => _getProduct(row.productId).prices.containsKey(row.duration),
      );

  bool get _canSaveDraft =>
      _nameController.text.trim().isNotEmpty ||
      _contactController.text.trim().isNotEmpty ||
      _rows.isNotEmpty;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _selectedDate =
        '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
    _initDefaultRows();
  }

  void _initDefaultRows() {
    _rows.clear();
  }

  String _firstDuration(ProductModel product) =>
      product.prices.isEmpty ? '' : product.prices.keys.first;

  ProductModel _getProduct(String id) {
    return widget.products.firstWhere(
      (p) => p.id == id,
      orElse: () => widget.products.first,
    );
  }

  int get _subtotal {
    int sum = 0;
    for (final row in _rows) {
      if (widget.products.isEmpty) break;
      final prod = _getProduct(row.productId);
      final price = prod.prices[row.duration] ?? 0;
      sum += price * row.qty;
    }
    return sum;
  }

  int get _totalPayable => _subtotal;

  /// Membuat objek InvoiceModel langsung dari input saat ini untuk Live Preview
  InvoiceModel _buildDraftPreviewInvoice() {
    final orderCode = StorageService.generateNextOrderCode(widget.invoices);
    final invoiceNo = StorageService.generateNextInvoiceNo(widget.invoices);

    final items = widget.products.isEmpty
        ? <InvoiceItem>[]
        : _rows.map((row) {
            final prod = _getProduct(row.productId);
            final price = prod.prices[row.duration] ?? 0;
            return InvoiceItem(
              name: prod.name,
              duration: row.duration,
              qty: row.qty,
              price: price,
            );
          }).toList();

    return InvoiceModel(
      orderCode: orderCode,
      invoiceNo: invoiceNo,
      customerName: _nameController.text.trim(),
      whatsapp: _contactController.text.trim(),
      contactType: _selectedContactType,
      date: _selectedDate,
      paymentMethod: _selectedPayment,
      items: items,
      subtotal: _subtotal,
      discount: 0,
      adminFee: 0,
      total: _totalPayable,
      status: 'Lunas',
      note: _noteController.text.trim(),
    );
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime.tryParse(_selectedDate) ?? DateTime.now(),
      firstDate: DateTime(2024),
      lastDate: DateTime(2030),
    );
    if (picked != null) {
      setState(() {
        _selectedDate =
            '${picked.year}-${picked.month.toString().padLeft(2, '0')}-${picked.day.toString().padLeft(2, '0')}';
      });
    }
  }

  void _saveAsDraft() {
    if (!_canSaveDraft) return;
    final draft = DraftModel(
      id: _activeDraftId ?? 'draft_${DateTime.now().millisecondsSinceEpoch}',
      customerName: _nameController.text.trim().isEmpty
          ? 'Tanpa Nama'
          : _nameController.text.trim(),
      whatsapp: _contactController.text.trim(),
      contactType: _selectedContactType,
      date: _selectedDate,
      paymentMethod: _selectedPayment,
      rows: _rows
          .map(
            (r) => {
              'productId': r.productId,
              'duration': r.duration,
              'qty': r.qty,
            },
          )
          .toList(),
      discount: 0,
      adminFee: 0,
      status: 'Lunas',
      note: _noteController.text.trim(),
      totalEstimate: _totalPayable,
    );

    widget.onSaveDraft(draft);
    _resetForm();

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Pesanan disimpan ke Draf! Bisa dilanjutkan kapan saja.'),
      ),
    );
  }

  void _loadDraftIntoForm(DraftModel draft) {
    setState(() {
      _activeDraftId = draft.id;
      _nameController.text = draft.customerName == 'Tanpa Nama'
          ? ''
          : draft.customerName;
      _contactController.text = draft.whatsapp;
      _selectedContactType = ['WhatsApp', 'USN'].contains(draft.contactType)
          ? draft.contactType
          : 'WhatsApp';
      _selectedDate = draft.date;
      _selectedPayment = _paymentOptions.contains(draft.paymentMethod)
          ? draft.paymentMethod
          : _paymentOptions.first;
      _noteController.text = draft.note;

      _rows.clear();
      for (final r in draft.rows) {
        final pid = r['productId'].toString();
        if (widget.products.any((p) => p.id == pid)) {
          final product = _getProduct(pid);
          final savedDuration = r['duration'].toString();
          _rows.add(
            _OrderRowInput(
              productId: pid,
              duration: product.prices.containsKey(savedDuration)
                  ? savedDuration
                  : _firstDuration(product),
              qty: int.tryParse(r['qty'].toString()) ?? 1,
            ),
          );
        }
      }
      if (_rows.isEmpty) _initDefaultRows();
      _formResetCounter++;
    });
  }

  void _resetForm() {
    final now = DateTime.now();
    setState(() {
      _activeDraftId = null;
      _nameController.clear();
      _contactController.clear();
      _selectedPayment = 'QRIS';
      _selectedContactType = 'WhatsApp';
      _selectedDate =
          '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
      _initDefaultRows();
      _formResetCounter++;
    });
  }

  @override
  void dispose() {
    _nameController.dispose();
    _contactController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  void _openDraftsSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFFFAF6F2),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (_) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          return Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Daftar Draf Pesanan',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF5C3A52),
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Pilih draf untuk melanjutkan pengisian invoice.',
                  style: TextStyle(fontSize: 12, color: Color(0xFF8E7A88)),
                ),
                const SizedBox(height: 12),
                if (widget.drafts.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 24),
                    child: Center(child: Text('Tidak ada draf tersimpan.')),
                  )
                else
                  Flexible(
                    child: ListView.builder(
                      shrinkWrap: true,
                      itemCount: widget.drafts.length,
                      itemBuilder: (_, i) {
                        final d = widget.drafts[i];
                        return Container(
                          margin: const EdgeInsets.only(bottom: 8),
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: const Color(0xFFEFE2E8)),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      d.customerName,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 13,
                                        color: Color(0xFF5C3A52),
                                      ),
                                    ),
                                    Text(
                                      '${d.rows.length} item • Est. ${StorageService.formatRupiah(d.totalEstimate)}',
                                      style: const TextStyle(
                                        fontSize: 11,
                                        color: Color(0xFF8E7A88),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              ElevatedButton(
                                onPressed: () {
                                  Navigator.pop(ctx);
                                  _loadDraftIntoForm(d);
                                },
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: const Color(0xFFA64468),
                                  foregroundColor: Colors.white,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 8,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                ),
                                child: const Text(
                                  'Lanjutkan',
                                  style: TextStyle(fontSize: 11),
                                ),
                              ),
                              IconButton(
                                icon: const Icon(
                                  Icons.delete_outline,
                                  size: 18,
                                  color: Color(0xFFA64468),
                                ),
                                onPressed: () {
                                  widget.onDeleteDraft(d.id);
                                  setSheetState(() {});
                                },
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
        },
      ),
    );
  }

  Future<void> _submitOrder() async {
    if (!_isFormValid) return;

    setState(() => _isSubmitting = true);
    try {
      final newInvoice = _buildDraftPreviewInvoice();
      final completedDraftId = _activeDraftId;
      final savedInvoice = await widget.onSaveInvoice(
        newInvoice,
        fromDraftId: completedDraftId,
      );

      if (mounted) {
        showDialog(
          context: context,
          builder: (_) => ReceiptModal(invoice: savedInvoice),
        );
      }

      _resetForm();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Gagal menyimpan invoice: $e')));
      }
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  Future<void> _downloadPreviewPdf() async {
    if (!_isFormValid || _isExportingPreview) return;
    setState(() => _isExportingPreview = true);
    try {
      await ReceiptExporter.downloadPdf(context, _buildDraftPreviewInvoice());
    } finally {
      if (mounted) setState(() => _isExportingPreview = false);
    }
  }

  Future<void> _sharePreviewJpg() async {
    if (!_isFormValid || _isExportingPreview) return;
    setState(() => _isExportingPreview = true);
    try {
      await ReceiptExporter.shareJpgToWhatsApp(
        context,
        _buildDraftPreviewInvoice(),
        _liveReceiptKey,
      );
    } finally {
      if (mounted) setState(() => _isExportingPreview = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_rows.isEmpty && widget.products.isNotEmpty) {
      _initDefaultRows();
    }

    final previewInvoice = _buildDraftPreviewInvoice();

    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= 920;

        return SingleChildScrollView(
          padding: EdgeInsets.symmetric(
            horizontal: isWide ? 28 : 16,
            vertical: 20,
          ),
          child: isWide
              ? Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      flex: 6,
                      child: _buildFormColumn(previewInvoice.invoiceNo, isWide),
                    ),
                    const SizedBox(width: 28),
                    SizedBox(
                      width: 396,
                      child: _buildPreviewColumn(previewInvoice),
                    ),
                  ],
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _buildFormColumn(previewInvoice.invoiceNo, isWide),
                    const SizedBox(height: 24),
                    _buildPreviewColumn(previewInvoice),
                  ],
                ),
        );
      },
    );
  }

  Widget _buildFormColumn(String nextInvoiceNo, bool isWide) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Buat invoice',
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.bold,
            color: Color(0xFF5C3A52),
          ),
        ),
        const SizedBox(height: 2),
        const Text(
          'Isi detail pesanan, lalu periksa struk sebelum dibagikan.',
          style: TextStyle(fontSize: 12.5, color: Color(0xFF8E7A88)),
        ),

        // Banner Draf Tersimpan
        if (widget.drafts.isNotEmpty || _activeDraftId != null) ...[
          const SizedBox(height: 12),
          Row(
            children: [
              if (widget.drafts.isNotEmpty)
                Expanded(
                  child: InkWell(
                    onTap: _openDraftsSheet,
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFEAE4F7),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              const Icon(
                                Icons.edit_note,
                                size: 18,
                                color: Color(0xFF5B4B8A),
                              ),
                              const SizedBox(width: 6),
                              Text(
                                'Draf Tersimpan (${widget.drafts.length})',
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF5B4B8A),
                                ),
                              ),
                            ],
                          ),
                          const Text(
                            'Buka Draf >',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFFA64468),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              if (_activeDraftId != null) ...[
                const SizedBox(width: 8),
                TextButton(
                  onPressed: _resetForm,
                  style: TextButton.styleFrom(
                    backgroundColor: const Color(0xFFF9E4EC),
                    foregroundColor: const Color(0xFFA64468),
                  ),
                  child: const Text(
                    'Form Baru',
                    style: TextStyle(fontSize: 11.5),
                  ),
                ),
              ],
            ],
          ),
        ],
        const SizedBox(height: 16),

        // 01 DETAIL PESANAN
        _buildCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                '01 Detail pesanan',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF5C3A52),
                ),
              ),
              const SizedBox(height: 14),
              if (isWide)
                Row(
                  children: [
                    Expanded(
                      child: _buildTextField(
                        'Nama pelanggan',
                        _nameController,
                        hint: 'Contoh: Nadia Putri',
                        onChanged: (_) => setState(() {}),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(child: _buildCustomerContactField()),
                  ],
                )
              else ...[
                _buildTextField(
                  'Nama pelanggan',
                  _nameController,
                  hint: 'Contoh: Nadia Putri',
                  onChanged: (_) => setState(() {}),
                ),
                const SizedBox(height: 10),
                _buildCustomerContactField(),
              ],
              const SizedBox(height: 12),
              if (isWide)
                Row(
                  children: [
                    Expanded(child: _buildInvoiceNumberField(nextInvoiceNo)),
                    const SizedBox(width: 10),
                    Expanded(flex: 2, child: _buildInvoiceDateField()),
                    const SizedBox(width: 10),
                    Expanded(flex: 2, child: _buildPaymentField()),
                  ],
                )
              else
                Column(
                  children: [
                    _buildInvoiceNumberField(nextInvoiceNo),
                    const SizedBox(height: 10),
                    _buildInvoiceDateField(),
                    const SizedBox(height: 10),
                    _buildPaymentField(),
                  ],
                ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // 02 PILIH APLIKASI & DURASI
        _buildCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (isWide)
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _buildProductSectionTitle(),
                    _buildAutomaticPriceBadge(),
                  ],
                )
              else
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildProductSectionTitle(),
                    const SizedBox(height: 8),
                    _buildAutomaticPriceBadge(),
                  ],
                ),
              const SizedBox(height: 14),
              if (widget.products.isEmpty)
                const Text('Belum ada produk. Tambahkan di Kategori & harga.')
              else ...[
                if (isWide)
                  const Padding(
                    padding: EdgeInsets.only(bottom: 6),
                    child: Row(
                      children: [
                        Expanded(
                          flex: 4,
                          child: Text(
                            'Aplikasi',
                            style: TextStyle(
                              fontSize: 11,
                              color: Color(0xFF8E7A88),
                            ),
                          ),
                        ),
                        SizedBox(width: 8),
                        Expanded(
                          flex: 3,
                          child: Text(
                            'Durasi',
                            style: TextStyle(
                              fontSize: 11,
                              color: Color(0xFF8E7A88),
                            ),
                          ),
                        ),
                        SizedBox(width: 8),
                        SizedBox(
                          width: 56,
                          child: Text(
                            'Qty',
                            style: TextStyle(
                              fontSize: 11,
                              color: Color(0xFF8E7A88),
                            ),
                          ),
                        ),
                        SizedBox(width: 8),
                        Expanded(
                          flex: 3,
                          child: Text(
                            'Harga',
                            style: TextStyle(
                              fontSize: 11,
                              color: Color(0xFF8E7A88),
                            ),
                          ),
                        ),
                        SizedBox(width: 32),
                      ],
                    ),
                  ),
                ...List.generate(_rows.length, (idx) {
                  final row = _rows[idx];
                  final prod = _getProduct(row.productId);
                  return _buildOrderRow(row, idx, prod, isWide);
                }),
              ],
              const SizedBox(height: 4),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  onPressed: widget.products.isEmpty
                      ? null
                      : () => setState(
                          () => _rows.add(
                            _OrderRowInput(
                              productId: widget.products.first.id,
                              duration: _firstDuration(widget.products.first),
                              qty: 1,
                            ),
                          ),
                        ),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFFA64468),
                    side: const BorderSide(color: Color(0xFFE5D5DD)),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text(
                    '+ Tambah aplikasi',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // 03 CATATAN UNTUK PELANGGAN
        _buildCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                '03 Catatan untuk pelanggan',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF5C3A52),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _noteController,
                maxLines: 2,
                onChanged: (_) => setState(() {}),
                style: const TextStyle(
                  fontSize: 12.5,
                  color: Color(0xFF5C3A52),
                ),
                decoration: _inputDecoration(),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),

        // TOMBOL AKSI BAWAH
        Row(
          children: [
            Expanded(
              child: ElevatedButton(
                onPressed: _canSaveDraft ? _saveAsDraft : null,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFE5DEF4),
                  foregroundColor: const Color(0xFF5B4B8A),
                  disabledBackgroundColor: const Color(0xFFEDE8EC),
                  disabledForegroundColor: const Color(0xFFB3A4AF),
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: const Text(
                  'Simpan draf',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: ElevatedButton(
                onPressed: _isFormValid ? _submitOrder : null,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFA64468),
                  foregroundColor: Colors.white,
                  disabledBackgroundColor: const Color(0xFFE3CCD6),
                  disabledForegroundColor: Colors.white70,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: Text(
                  _isSubmitting ? 'Menyimpan...' : 'Buat struk',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildProductSectionTitle() {
    return const Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '02 Pilih aplikasi & durasi',
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.bold,
            color: Color(0xFF5C3A52),
          ),
        ),
        SizedBox(height: 2),
        Text(
          'Harga mengikuti paket yang dipilih.',
          style: TextStyle(fontSize: 11.5, color: Color(0xFF8E7A88)),
        ),
      ],
    );
  }

  Widget _buildAutomaticPriceBadge() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: const Color(0xFFEAE4F7),
        borderRadius: BorderRadius.circular(14),
      ),
      child: const Text(
        'Harga otomatis',
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.bold,
          color: Color(0xFF695994),
        ),
      ),
    );
  }

  Widget _buildOrderRow(
    _OrderRowInput row,
    int index,
    ProductModel product,
    bool isWide,
  ) {
    final subtotal = (product.prices[row.duration] ?? 0) * row.qty;
    final productField = DropdownButtonFormField<String>(
      key: ValueKey('prod_${_formResetCounter}_${index}_${product.id}'),
      initialValue: product.id,
      isExpanded: true,
      decoration: _inputDecoration(),
      style: const TextStyle(fontSize: 12.5, color: Color(0xFF5C3A52)),
      items: widget.products
          .map(
            (item) => DropdownMenuItem(value: item.id, child: Text(item.name)),
          )
          .toList(),
      onChanged: (value) {
        if (value == null) return;
        final selectedProduct = _getProduct(value);
        setState(() {
          row.productId = value;
          row.duration = _firstDuration(selectedProduct);
        });
      },
    );
    final durationField = product.prices.isEmpty
        ? const Text(
            'Tambahkan harga paket pada katalog.',
            style: TextStyle(fontSize: 12, color: Color(0xFF8E7A88)),
          )
        : DropdownButtonFormField<String>(
            key: ValueKey('dur_${_formResetCounter}_${index}_${row.duration}'),
            initialValue: row.duration,
            isExpanded: true,
            decoration: _inputDecoration(),
            style: const TextStyle(fontSize: 12.5, color: Color(0xFF5C3A52)),
            items: product.prices.keys
                .map(
                  (duration) =>
                      DropdownMenuItem(value: duration, child: Text(duration)),
                )
                .toList(),
            onChanged: (value) {
              if (value != null) setState(() => row.duration = value);
            },
          );
    final qtyControl = Container(
      width: 76,
      padding: const EdgeInsets.symmetric(vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: const Color(0xFFE5D5DD)),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          InkWell(
            onTap: row.qty > 1 ? () => setState(() => row.qty--) : null,
            child: Icon(
              Icons.remove,
              size: 15,
              color: row.qty > 1
                  ? const Color(0xFFA64468)
                  : const Color(0xFFD5C2CC),
            ),
          ),
          Text(
            '${row.qty}',
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: Color(0xFF5C3A52),
            ),
          ),
          InkWell(
            onTap: () => setState(() => row.qty++),
            child: const Icon(Icons.add, size: 15, color: Color(0xFFA64468)),
          ),
        ],
      ),
    );
    final removeButton = _rows.length > 1
        ? IconButton(
            padding: EdgeInsets.zero,
            icon: const Icon(Icons.close, size: 18, color: Color(0xFFA64468)),
            onPressed: () => setState(() => _rows.removeAt(index)),
            tooltip: 'Hapus aplikasi dari pesanan',
          )
        : const SizedBox(width: 32);

    if (isWide) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Row(
          children: [
            Expanded(flex: 4, child: productField),
            const SizedBox(width: 8),
            Expanded(flex: 3, child: durationField),
            const SizedBox(width: 8),
            qtyControl,
            const SizedBox(width: 8),
            Expanded(
              flex: 3,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 11,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFFAF6F8),
                  border: Border.all(color: const Color(0xFFE5D5DD)),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  StorageService.formatRupiah(subtotal),
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF5C3A52),
                  ),
                ),
              ),
            ),
            SizedBox(width: 32, child: removeButton),
          ],
        ),
      );
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFFAF6F8),
        border: Border.all(color: const Color(0xFFE5D5DD)),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: productField),
              const SizedBox(width: 4),
              removeButton,
            ],
          ),
          const SizedBox(height: 8),
          durationField,
          const SizedBox(height: 8),
          Row(
            children: [
              const Text(
                'Qty',
                style: TextStyle(fontSize: 12, color: Color(0xFF8E7A88)),
              ),
              const SizedBox(width: 8),
              qtyControl,
              const Spacer(),
              Flexible(
                child: Text(
                  StorageService.formatRupiah(subtotal),
                  textAlign: TextAlign.end,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF5C3A52),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildInvoiceNumberField(String invoiceNo) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Nomor invoice',
          style: TextStyle(fontSize: 11, color: Color(0xFF8E7A88)),
        ),
        const SizedBox(height: 4),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
          decoration: BoxDecoration(
            color: const Color(0xFFFAF6F8),
            border: Border.all(color: const Color(0xFFE5D5DD)),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            invoiceNo,
            style: const TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: Color(0xFF5C3A52),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildInvoiceDateField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Tanggal transaksi',
          style: TextStyle(fontSize: 11, color: Color(0xFF8E7A88)),
        ),
        const SizedBox(height: 4),
        InkWell(
          onTap: _pickDate,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
            decoration: BoxDecoration(
              color: Colors.white,
              border: Border.all(color: const Color(0xFFE5D5DD)),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(
                  child: Text(
                    StorageService.formatTanggalIndo(_selectedDate),
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: Color(0xFF5C3A52),
                    ),
                  ),
                ),
                const Icon(
                  Icons.calendar_today_outlined,
                  size: 14,
                  color: Color(0xFFA64468),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildPaymentField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Metode bayar',
          style: TextStyle(fontSize: 11, color: Color(0xFF8E7A88)),
        ),
        const SizedBox(height: 4),
        DropdownButtonFormField<String>(
          key: ValueKey('pay_$_formResetCounter'),
          initialValue: _selectedPayment,
          isExpanded: true,
          decoration: _inputDecoration(),
          style: const TextStyle(fontSize: 12.5, color: Color(0xFF5C3A52)),
          items: _paymentOptions
              .map(
                (method) =>
                    DropdownMenuItem(value: method, child: Text(method)),
              )
              .toList(),
          onChanged: (value) {
            if (value != null) setState(() => _selectedPayment = value);
          },
        ),
      ],
    );
  }

  Widget _buildCustomerContactField() {
    final isWhatsApp = _selectedContactType == 'WhatsApp';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Expanded(
              child: Text(
                'Kontak pelanggan',
                style: TextStyle(fontSize: 11, color: Color(0xFF8E7A88)),
              ),
            ),
            SizedBox(
              width: 130,
              child: DropdownButtonFormField<String>(
                key: ValueKey('contact_$_formResetCounter'),
                initialValue: _selectedContactType,
                isExpanded: true,
                decoration: _inputDecoration(),
                style: const TextStyle(fontSize: 12, color: Color(0xFF5C3A52)),
                items: const [
                  DropdownMenuItem(value: 'WhatsApp', child: Text('WhatsApp')),
                  DropdownMenuItem(value: 'USN', child: Text('USN')),
                ],
                onChanged: (value) {
                  if (value == null) return;
                  setState(() {
                    _selectedContactType = value;
                    _contactController.clear();
                  });
                },
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        TextField(
          controller: _contactController,
          keyboardType: isWhatsApp ? TextInputType.phone : TextInputType.text,
          onChanged: (_) => setState(() {}),
          style: const TextStyle(fontSize: 13, color: Color(0xFF5C3A52)),
          decoration: _inputDecoration(
            hint: isWhatsApp ? 'Contoh: 081234567890' : 'Contoh: @username',
          ),
        ),
      ],
    );
  }

  Widget _buildPreviewColumn(InvoiceModel previewInvoice) {
    final canExport = _isFormValid && !_isExportingPreview;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Pratinjau struk',
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.bold,
            color: Color(0xFF5C3A52),
          ),
        ),
        const SizedBox(height: 2),
        const Text(
          'Tampilan kertas yang diterima pelanggan',
          style: TextStyle(fontSize: 12, color: Color(0xFF8E7A88)),
        ),
        const SizedBox(height: 14),

        // Bingkai Pink Lembut Pembungkus Kertas Struk
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: const Color(0xFFF6DCE8),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Center(
            child: RepaintBoundary(
              key: _liveReceiptKey,
              child: ReceiptPaper(invoice: previewInvoice),
            ),
          ),
        ),
        const SizedBox(height: 16),

        // Tombol Unduh PDF (terkunci sampai data pembeli diisi)
        SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: canExport ? _downloadPreviewPdf : null,
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFA64468),
              foregroundColor: Colors.white,
              disabledBackgroundColor: const Color(0xFFE3CCD6),
              disabledForegroundColor: Colors.white70,
              elevation: 0,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            child: const Text(
              'Unduh PDF',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
            ),
          ),
        ),
        const SizedBox(height: 4),
        Padding(
          padding: const EdgeInsets.only(left: 4),
          child: Text(
            _isFormValid
                ? 'Hanya kertas struk • tanpa tampilan aplikasi'
                : 'Isi nama dan kontak pelanggan terlebih dahulu',
            style: const TextStyle(fontSize: 11, color: Color(0xFF8E7A88)),
          ),
        ),
        const SizedBox(height: 12),

        // Tombol Kirim JPG ke WhatsApp (terkunci sampai data pembeli diisi)
        SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: canExport ? _sharePreviewJpg : null,
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFD9EEDB),
              foregroundColor: const Color(0xFF235C2B),
              disabledBackgroundColor: const Color(0xFFE8EFE9),
              disabledForegroundColor: const Color(0xFFA3B8A6),
              elevation: 0,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            child: Text(
              _isExportingPreview
                  ? 'Menyiapkan JPG...'
                  : 'Kirim JPG ke WhatsApp',
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
            ),
          ),
        ),
        const SizedBox(height: 4),
        Padding(
          padding: const EdgeInsets.only(left: 4),
          child: Text(
            _isFormValid
                ? 'Gambar JPG • siap dibagikan ke pelanggan'
                : 'Isi nama dan kontak pelanggan terlebih dahulu',
            style: const TextStyle(fontSize: 11, color: Color(0xFF8E7A88)),
          ),
        ),
      ],
    );
  }

  Widget _buildCard({required Widget child}) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFEFE2E8)),
      ),
      child: child,
    );
  }

  Widget _buildTextField(
    String label,
    TextEditingController controller, {
    String? hint,
    TextInputType keyboardType = TextInputType.text,
    Function(String)? onChanged,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 11, color: Color(0xFF8E7A88)),
        ),
        const SizedBox(height: 4),
        TextField(
          controller: controller,
          keyboardType: keyboardType,
          onChanged: onChanged,
          style: const TextStyle(fontSize: 13, color: Color(0xFF5C3A52)),
          decoration: _inputDecoration(hint: hint),
        ),
      ],
    );
  }

  InputDecoration _inputDecoration({String? hint}) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(fontSize: 12, color: Color(0xFFBBA8B5)),
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
      filled: true,
      fillColor: Colors.white,
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFFE5D5DD)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFFA64468)),
      ),
    );
  }
}
