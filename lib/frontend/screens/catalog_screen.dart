import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:invoice_store/models/product_model.dart';
import 'package:invoice_store/backend/services/storage_service.dart';

class _PricePackageInput {
  final TextEditingController durationController;
  final TextEditingController priceController;

  _PricePackageInput({String duration = '', String price = ''})
    : durationController = TextEditingController(text: duration),
      priceController = TextEditingController(text: price);

  void dispose() {
    durationController.dispose();
    priceController.dispose();
  }
}

class CatalogScreen extends StatefulWidget {
  final List<String> categories;
  final List<ProductModel> products;
  final Function(List<String>) onUpdateCategories;
  final Future<void> Function(ProductModel, {required bool isNew})
  onSaveProduct;
  final Future<void> Function(String id) onDeleteProduct;

  const CatalogScreen({
    super.key,
    required this.categories,
    required this.products,
    required this.onUpdateCategories,
    required this.onSaveProduct,
    required this.onDeleteProduct,
  });

  @override
  State<CatalogScreen> createState() => _CatalogScreenState();
}

class _CatalogScreenState extends State<CatalogScreen> {
  final _catController = TextEditingController();

  static const Color _inkDark = Color(0xFF5C3A52);
  static const Color _inkMuted = Color(0xFF8E7A88);
  static const Color _accentRose = Color(0xFFA64468);
  static const Color _borderSoft = Color(0xFFE5D5DD);
  static const Color _lavenderSoft = Color(0xFFE5DEF4);

  @override
  void dispose() {
    _catController.dispose();
    super.dispose();
  }

  void _addCategory() {
    final name = _catController.text.trim();
    if (name.isEmpty || widget.categories.contains(name)) return;
    final updatedCats = [...widget.categories, name];
    _catController.clear();
    widget.onUpdateCategories(updatedCats);
  }

  void _deleteCategory(String cat) {
    final updatedCats = widget.categories.where((c) => c != cat).toList();
    widget.onUpdateCategories(updatedCats);
  }

  Future<void> _confirmDeleteCategory(
    String category,
    List<ProductModel> products,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus kategori?'),
        content: Text(
          products.isEmpty
              ? 'Kategori "$category" akan dihapus.'
              : 'Kategori "$category" dan ${products.length} aplikasi di dalamnya akan dihapus permanen.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Hapus', style: TextStyle(color: _accentRose)),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    try {
      for (final product in products) {
        await widget.onDeleteProduct(product.id);
      }
      _deleteCategory(category);
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal menghapus kategori: $error')),
      );
    }
  }

  void _openEditCategoryDialog(String oldCat) {
    final renameCtrl = TextEditingController(text: oldCat);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text(
          'Kelola Kategori',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: _inkDark,
          ),
        ),
        content: TextField(
          controller: renameCtrl,
          decoration: const InputDecoration(labelText: 'Nama Kategori'),
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              _confirmDeleteCategory(
                oldCat,
                widget.products.where((p) => p.category == oldCat).toList(),
              );
            },
            child: const Text(
              'Hapus Kategori',
              style: TextStyle(color: _accentRose),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal', style: TextStyle(color: _inkMuted)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: _accentRose,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            onPressed: () async {
              final newName = renameCtrl.text.trim();
              if (newName.isEmpty) return;
              Navigator.pop(ctx);

              if (newName != oldCat) {
                final updatedCats = widget.categories
                    .map((c) => c == oldCat ? newName : c)
                    .toList();
                widget.onUpdateCategories(updatedCats);

                for (final p in widget.products.where(
                  (p) => p.category == oldCat,
                )) {
                  await widget.onSaveProduct(
                    ProductModel(
                      id: p.id,
                      name: p.name,
                      category: newName,
                      prices: p.prices,
                      imageUrl: p.imageUrl,
                    ),
                    isNew: false,
                  );
                }
              }
            },
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
  }

  void _openProductDialog({ProductModel? existing, String? defaultCategory}) {
    final isEdit = existing != null;

    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final imageUrlCtrl = TextEditingController(text: existing?.imageUrl ?? '');
    final packages = existing == null
        ? <_PricePackageInput>[_PricePackageInput()]
        : existing.prices.entries
              .map(
                (entry) => _PricePackageInput(
                  duration: entry.key,
                  price: _ThousandDotFormatter.formatInt(entry.value),
                ),
              )
              .toList();
    if (packages.isEmpty) packages.add(_PricePackageInput());

    String selectedCat =
        existing?.category ??
        defaultCategory ??
        (widget.categories.isNotEmpty ? widget.categories.first : 'Lainnya');
    if (!widget.categories.contains(selectedCat) &&
        widget.categories.isNotEmpty) {
      selectedCat = widget.categories.first;
    }

    String? errorMessage;

    showDialog(
      context: context,
      barrierColor: const Color(0xFF3E2736).withValues(alpha: 0.35),
      builder: (dialogCtx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          return Dialog(
            backgroundColor: Colors.white,
            surfaceTintColor: Colors.white,
            insetPadding: const EdgeInsets.symmetric(
              horizontal: 20,
              vertical: 24,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(24),
            ),
            child: Container(
              constraints: const BoxConstraints(maxWidth: 530),
              padding: const EdgeInsets.fromLTRB(28, 24, 28, 26),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Header Modal (Judul + Subjudul + Tombol Tutup di Kanan Atas)
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                isEdit ? 'Ubah aplikasi' : 'Tambah aplikasi',
                                style: const TextStyle(
                                  fontSize: 22,
                                  fontWeight: FontWeight.bold,
                                  color: _inkDark,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                isEdit
                                    ? 'Perbarui informasi aplikasi dan harga paketnya.'
                                    : 'Lengkapi informasi aplikasi dan harga paketnya.',
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  color: _inkMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                        InkWell(
                          onTap: () => Navigator.pop(dialogCtx),
                          borderRadius: BorderRadius.circular(8),
                          child: const Padding(
                            padding: EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 4,
                            ),
                            child: Text(
                              'Tutup',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: _inkMuted,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 22),

                    // Bagian 1: Informasi aplikasi
                    const Text(
                      'Informasi aplikasi',
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.bold,
                        color: _inkDark,
                      ),
                    ),
                    const SizedBox(height: 12),

                    LayoutBuilder(
                      builder: (context, box) {
                        final isModalWide = box.maxWidth >= 400;
                        if (isModalWide) {
                          return Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: _buildDialogTextField(
                                  label: 'Nama aplikasi',
                                  controller: nameCtrl,
                                  hint: 'Contoh: Netflix',
                                  onChanged: (_) {
                                    if (errorMessage != null) {
                                      setDialogState(() => errorMessage = null);
                                    }
                                  },
                                ),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: _buildDialogCategoryDropdown(
                                  selectedCat: selectedCat,
                                  onChanged: (val) {
                                    if (val != null) {
                                      setDialogState(() => selectedCat = val);
                                    }
                                  },
                                ),
                              ),
                            ],
                          );
                        }
                        return Column(
                          children: [
                            _buildDialogTextField(
                              label: 'Nama aplikasi',
                              controller: nameCtrl,
                              hint: 'Contoh: Netflix',
                              onChanged: (_) {
                                if (errorMessage != null) {
                                  setDialogState(() => errorMessage = null);
                                }
                              },
                            ),
                            const SizedBox(height: 12),
                            _buildDialogCategoryDropdown(
                              selectedCat: selectedCat,
                              onChanged: (val) {
                                if (val != null) {
                                  setDialogState(() => selectedCat = val);
                                }
                              },
                            ),
                          ],
                        );
                      },
                    ),
                    const SizedBox(height: 22),

                    _buildDialogTextField(
                      label: 'URL gambar (opsional)',
                      controller: imageUrlCtrl,
                      hint: 'https://contoh.com/gambar-produk.jpg',
                      onChanged: (_) => setDialogState(() {}),
                    ),
                    if (imageUrlCtrl.text.trim().isNotEmpty) ...[
                      const SizedBox(height: 10),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: SizedBox(
                          width: double.infinity,
                          height: 150,
                          child: Image.network(
                            imageUrlCtrl.text.trim(),
                            fit: BoxFit.cover,
                            errorBuilder:
                                (context, error, stackTrace) => Container(
                                  color: const Color(0xFFF8F1F5),
                                  alignment: Alignment.center,
                                  child: const Text(
                                    'Gambar tidak dapat dimuat. Periksa URL.',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: _inkMuted,
                                    ),
                                  ),
                                ),
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 22),

                    // Bagian 2: Harga paket
                    const Text(
                      'Harga paket',
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.bold,
                        color: _inkDark,
                      ),
                    ),
                    const SizedBox(height: 3),
                    const Text(
                      'Atur harga untuk setiap durasi berlangganan.',
                      style: TextStyle(fontSize: 12, color: _inkMuted),
                    ),
                    const SizedBox(height: 12),

                    // Paket durasi dan harga yang dapat diatur per aplikasi.
                    Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: const Color(0xFFEFE2E8)),
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(13),
                        child: Column(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 12,
                              ),
                              color: _lavenderSoft,
                              child: const Row(
                                children: [
                                  Expanded(flex: 2, child: Text('Durasi')),
                                  Expanded(flex: 3, child: Text('Harga jual')),
                                  SizedBox(
                                    width: 40,
                                    child: Text(
                                      'Hapus',
                                      textAlign: TextAlign.center,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            ...List.generate(packages.length, (index) {
                              return Column(
                                children: [
                                  _buildPricePackageRow(
                                    package: packages[index],
                                    canRemove: packages.length > 1,
                                    onRemove: () {
                                      setDialogState(() {
                                        packages.removeAt(index).dispose();
                                      });
                                    },
                                  ),
                                  if (index < packages.length - 1)
                                    const Divider(
                                      height: 1,
                                      color: Color(0xFFF3E6EC),
                                    ),
                                ],
                              );
                            }),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    OutlinedButton.icon(
                      onPressed: () => setDialogState(
                        () => packages.add(_PricePackageInput()),
                      ),
                      icon: const Icon(Icons.add, size: 16),
                      label: const Text('Tambah durasi'),
                    ),
                    const SizedBox(height: 10),

                    const Text(
                      'Contoh durasi: 2 minggu, 1 bulan, atau 1 tahun.',
                      style: TextStyle(fontSize: 11, color: _inkMuted),
                    ),

                    if (errorMessage != null) ...[
                      const SizedBox(height: 10),
                      Text(
                        errorMessage!,
                        style: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: _accentRose,
                        ),
                      ),
                    ],
                    const SizedBox(height: 22),

                    // Tombol Aksi Kanan Bawah (Batal + Simpan)
                    Wrap(
                      alignment: WrapAlignment.end,
                      spacing: 10,
                      runSpacing: 8,
                      children: [
                        OutlinedButton(
                          onPressed: () => Navigator.pop(dialogCtx),
                          style: OutlinedButton.styleFrom(
                            backgroundColor: Colors.white,
                            foregroundColor: _inkDark,
                            side: const BorderSide(color: _borderSoft),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 24,
                              vertical: 13,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: const Text(
                            'Batal',
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        ElevatedButton(
                          onPressed: () async {
                            final name = nameCtrl.text.trim();
                            if (name.isEmpty) {
                              setDialogState(() {
                                errorMessage = 'Nama aplikasi wajib diisi terlebih dahulu.';
                              });
                              return;
                            }

                            final imageUrl = imageUrlCtrl.text.trim();
                            final parsedImageUrl = Uri.tryParse(imageUrl);
                            if (imageUrl.isNotEmpty &&
                                (parsedImageUrl == null ||
                                    !{'http', 'https'}.contains(
                                      parsedImageUrl.scheme,
                                    ) ||
                                    parsedImageUrl.host.isEmpty)) {
                              setDialogState(() {
                                errorMessage =
                                    'URL gambar harus diawali http:// atau https://.';
                              });
                              return;
                            }

                            final prices = <String, int>{};
                            for (final package in packages) {
                              final duration = package.durationController.text
                                  .trim();
                              final rawPrice = package.priceController.text
                                  .replaceAll('.', '')
                                  .trim();
                              final price = int.tryParse(rawPrice);
                              if (duration.isEmpty ||
                                  price == null ||
                                  prices.containsKey(duration)) {
                                setDialogState(() {
                                  errorMessage = 'Isi durasi dan harga dengan benar; durasi tidak boleh duplikat.';
                                });
                                return;
                              }
                              prices[duration] = price;
                            }
                            if (prices.isEmpty) {
                              setDialogState(() {
                                errorMessage = 'Tambahkan minimal satu durasi.';
                              });
                              return;
                            }

                            final productObj = ProductModel(
                              id: existing?.id ?? '',
                              name: name,
                              category: selectedCat,
                              prices: prices,
                              imageUrl: imageUrl,
                            );

                            Navigator.pop(dialogCtx);
                            await widget.onSaveProduct(
                              productObj,
                              isNew: !isEdit,
                            );
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: _accentRose,
                            foregroundColor: Colors.white,
                            elevation: 0,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 24,
                              vertical: 13,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: Text(
                            isEdit ? 'Simpan perubahan' : 'Simpan aplikasi',
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildDialogTextField({
    required String label,
    required TextEditingController controller,
    required String hint,
    Function(String)? onChanged,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w600,
            color: _inkDark,
          ),
        ),
        const SizedBox(height: 6),
        TextField(
          controller: controller,
          onChanged: onChanged,
          style: const TextStyle(fontSize: 13, color: _inkDark),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: const TextStyle(
              fontSize: 12.5,
              color: Color(0xFFBBA8B5),
            ),
            filled: true,
            fillColor: Colors.white,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 12,
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(color: _borderSoft),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(color: _accentRose, width: 1.2),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildDialogCategoryDropdown({
    required String selectedCat,
    required ValueChanged<String?> onChanged,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Kategori',
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w600,
            color: _inkDark,
          ),
        ),
        const SizedBox(height: 6),
        DropdownButtonFormField<String>(
          initialValue: selectedCat,
          isExpanded: true,
          icon: const Icon(
            Icons.keyboard_arrow_down_rounded,
            size: 20,
            color: _inkDark,
          ),
          style: const TextStyle(fontSize: 13, color: _inkDark),
          decoration: InputDecoration(
            filled: true,
            fillColor: Colors.white,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 11,
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(color: _borderSoft),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(color: _accentRose, width: 1.2),
            ),
          ),
          items: widget.categories
              .map((c) => DropdownMenuItem(value: c, child: Text(c)))
              .toList(),
          onChanged: onChanged,
        ),
      ],
    );
  }

  Widget _buildPricePackageRow({
    required _PricePackageInput package,
    required bool canRemove,
    required VoidCallback onRemove,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      child: Row(
        children: [
          Expanded(
            flex: 2,
            child: TextField(
              controller: package.durationController,
              style: const TextStyle(fontSize: 12, color: _inkDark),
              decoration: const InputDecoration(
                hintText: 'mis. 2 bulan',
                isDense: true,
                contentPadding: EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 10,
                ),
                border: OutlineInputBorder(),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            flex: 3,
            child: Container(
              height: 40,
              padding: const EdgeInsets.symmetric(horizontal: 8),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: _borderSoft),
              ),
              child: Row(
                children: [
                  const Text(
                    'Rp',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: _inkMuted,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: TextField(
                      controller: package.priceController,
                      textAlign: TextAlign.right,
                      keyboardType: TextInputType.number,
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                        _ThousandDotFormatter(),
                      ],
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: _inkDark,
                      ),
                      decoration: const InputDecoration(
                        hintText: '0',
                        border: InputBorder.none,
                        isDense: true,
                        contentPadding: EdgeInsets.zero,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          SizedBox(
            width: 40,
            child: IconButton(
              onPressed: canRemove ? onRemove : null,
              icon: const Icon(Icons.delete_outline, size: 18),
              color: _accentRose,
              disabledColor: _borderSoft,
              visualDensity: VisualDensity.compact,
              tooltip: 'Hapus durasi',
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= 780;

        return SingleChildScrollView(
          padding: EdgeInsets.symmetric(
            horizontal: isWide ? 28 : 16,
            vertical: 20,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Kelola Kategori & harga',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: _inkDark,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '${widget.categories.length} kategori  •  ${widget.products.length} aplikasi  •  ${widget.products.fold<int>(0, (total, product) => total + product.prices.length)} paket',
                style: const TextStyle(fontSize: 12.5, color: _inkMuted),
              ),
              const SizedBox(height: 18),

              // Kontainer Utama Kartu Kategori & Aplikasi
              Container(
                padding: EdgeInsets.all(isWide ? 22 : 14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: const Color(0xFFEFE2E8)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Kategori & aplikasi',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: _inkDark,
                      ),
                    ),
                    const SizedBox(height: 14),
                    if (widget.categories.isEmpty)
                      const Padding(
                        padding: EdgeInsets.only(bottom: 14),
                        child: Text(
                          'Buat kategori terlebih dahulu untuk menambahkan aplikasi.',
                          style: TextStyle(fontSize: 12, color: _inkMuted),
                        ),
                      ),

                    // Header Tabel Lavender
                    if (isWide)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                        decoration: BoxDecoration(
                          color: _lavenderSoft,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Row(
                          children: [
                            Expanded(
                              flex: 2,
                              child: Text(
                                'Kategori',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                  color: _inkDark,
                                ),
                              ),
                            ),
                            Expanded(
                              flex: 3,
                              child: Text(
                                'Aplikasi',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                  color: _inkDark,
                                ),
                              ),
                            ),
                            Expanded(
                              flex: 4,
                              child: Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    'Durasi',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                      color: _inkDark,
                                    ),
                                  ),
                                  Text(
                                    'Harga',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                      color: _inkDark,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            SizedBox(width: 24),
                            SizedBox(
                              width: 110,
                              child: Center(
                                child: Text(
                                  'Aksi aplikasi',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                    color: _inkDark,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),

                    // Baris per Kategori
                    ...widget.categories.map((category) {
                      final catProducts = widget.products
                          .where((p) => p.category == category)
                          .toList();

                      return Container(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        decoration: const BoxDecoration(
                          border: Border(
                            bottom: BorderSide(color: Color(0xFFF3E6EC)),
                          ),
                        ),
                        child: isWide
                            ? _buildWideCategoryRow(category, catProducts)
                            : _buildCompactCategoryCard(category, catProducts),
                      );
                    }),

                    const SizedBox(height: 16),

                    // Bar Tambah Kategori di Bawah
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: _lavenderSoft,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: isWide
                          ? Row(
                              children: [
                                const SizedBox(
                                  width: 140,
                                  child: Text(
                                    'Tambah kategori',
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.bold,
                                      color: _inkDark,
                                    ),
                                  ),
                                ),
                                Expanded(
                                  child: TextField(
                                    controller: _catController,
                                    style: const TextStyle(fontSize: 12.5),
                                    decoration: InputDecoration(
                                      hintText:
                                          'Contoh: Produktivitas, Edukasi...',
                                      hintStyle: const TextStyle(
                                        fontSize: 12,
                                        color: Color(0xFF9C8996),
                                      ),
                                      filled: true,
                                      fillColor: Colors.white,
                                      contentPadding:
                                          const EdgeInsets.symmetric(
                                            horizontal: 14,
                                            vertical: 10,
                                          ),
                                      border: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(10),
                                        borderSide: BorderSide.none,
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                ElevatedButton(
                                  onPressed: _addCategory,
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: _accentRose,
                                    foregroundColor: Colors.white,
                                    elevation: 0,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 18,
                                      vertical: 12,
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                  ),
                                  child: const Text(
                                    '+ Simpan kategori',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ],
                            )
                          : Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Tambah kategori',
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.bold,
                                    color: _inkDark,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Row(
                                  children: [
                                    Expanded(
                                      child: TextField(
                                        controller: _catController,
                                        style: const TextStyle(fontSize: 12),
                                        decoration: InputDecoration(
                                          hintText: 'Produktivitas...',
                                          filled: true,
                                          fillColor: Colors.white,
                                          contentPadding:
                                              const EdgeInsets.symmetric(
                                                horizontal: 12,
                                                vertical: 10,
                                              ),
                                          border: OutlineInputBorder(
                                            borderRadius: BorderRadius.circular(
                                              10,
                                            ),
                                            borderSide: BorderSide.none,
                                          ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    ElevatedButton(
                                      onPressed: _addCategory,
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: _accentRose,
                                        foregroundColor: Colors.white,
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(
                                            10,
                                          ),
                                        ),
                                      ),
                                      child: const Text('+ Simpan'),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildWideCategoryRow(
    String category,
    List<ProductModel> catProducts,
  ) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          flex: 2,
          child: Padding(
            padding: const EdgeInsets.only(left: 14, top: 6),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        category,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: _inkDark,
                        ),
                      ),
                    ),
                    PopupMenuButton<String>(
                      padding: EdgeInsets.zero,
                      iconSize: 18,
                      onSelected: (action) {
                        if (action == 'edit') {
                          _openEditCategoryDialog(category);
                        } else {
                          _confirmDeleteCategory(category, catProducts);
                        }
                      },
                      itemBuilder: (context) => const [
                        PopupMenuItem(value: 'edit', child: Text('Ubah')),
                        PopupMenuItem(value: 'delete', child: Text('Hapus')),
                      ],
                    ),
                  ],
                ),
                Text(
                  '${catProducts.length} aplikasi',
                  style: const TextStyle(fontSize: 11, color: _inkMuted),
                ),
              ],
            ),
          ),
        ),

        Expanded(
          flex: 8,
          child: Column(
            children: [
              Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  onPressed: () =>
                      _openProductDialog(defaultCategory: category),
                  icon: const Icon(Icons.add, size: 16),
                  label: const Text('Tambah aplikasi'),
                ),
              ),
              if (catProducts.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(12),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      'Belum ada aplikasi di kategori ini.',
                      style: TextStyle(fontSize: 12, color: _inkMuted),
                    ),
                  ),
                )
              else
                ...List.generate(catProducts.length, (i) {
                  final prod = catProducts[i];
                  final isLast = i == catProducts.length - 1;
                  return Container(
                    padding: EdgeInsets.only(bottom: isLast ? 0 : 14),
                    margin: EdgeInsets.only(bottom: isLast ? 0 : 14),
                    decoration: BoxDecoration(
                      border: isLast
                          ? null
                          : const Border(
                              bottom: BorderSide(color: Color(0xFFF6ECF1)),
                            ),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Expanded(
                          flex: 3,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 14,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFCEEF4),
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  prod.name,
                                  style: const TextStyle(
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.bold,
                                    color: _accentRose,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  '${prod.prices.length} pilihan paket',
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: _inkMuted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          flex: 4,
                          child: Column(
                            children: prod.prices.entries
                                .map(
                                  (entry) => _durationPriceLine(
                                    entry.key,
                                    entry.value,
                                    highlighted:
                                        entry.key == prod.prices.keys.first,
                                  ),
                                )
                                .toList(),
                          ),
                        ),
                        const SizedBox(width: 24),
                        SizedBox(
                          width: 110,
                          child: Column(
                            children: [
                              SizedBox(
                                width: 96,
                                child: ElevatedButton(
                                  onPressed: () =>
                                      _openProductDialog(existing: prod),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: const Color(0xFFFCE4EC),
                                    foregroundColor: _accentRose,
                                    elevation: 0,
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 8,
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                  ),
                                  child: const Text(
                                    'Ubah',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 6),
                              InkWell(
                                onTap: () => widget.onDeleteProduct(prod.id),
                                child: const Text(
                                  'Hapus',
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    color: _inkMuted,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  );
                }),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildCompactCategoryCard(
    String category,
    List<ProductModel> catProducts,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                '$category (${catProducts.length})',
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: _inkDark,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            IconButton(
              onPressed: () => _openProductDialog(defaultCategory: category),
              icon: const Icon(Icons.add_circle_outline),
              color: _accentRose,
              tooltip: 'Tambah aplikasi',
              visualDensity: VisualDensity.compact,
            ),
            PopupMenuButton<String>(
              onSelected: (action) {
                if (action == 'edit') {
                  _openEditCategoryDialog(category);
                } else {
                  _confirmDeleteCategory(category, catProducts);
                }
              },
              itemBuilder: (context) => const [
                PopupMenuItem(value: 'edit', child: Text('Ubah kategori')),
                PopupMenuItem(value: 'delete', child: Text('Hapus kategori')),
              ],
              icon: const Icon(Icons.more_vert),
              tooltip: 'Aksi kategori',
            ),
          ],
        ),
        const SizedBox(height: 10),
        if (catProducts.isEmpty)
          const Text(
            'Belum ada aplikasi di kategori ini.',
            style: TextStyle(fontSize: 12, color: _inkMuted),
          )
        else
          ...catProducts.map((prod) {
            return Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFFCEEF4),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        prod.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: _accentRose,
                        ),
                      ),
                      Row(
                        children: [
                          InkWell(
                            onTap: () => _openProductDialog(existing: prod),
                            child: const Text(
                              'Ubah',
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.bold,
                                color: _accentRose,
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          InkWell(
                            onTap: () => widget.onDeleteProduct(prod.id),
                            child: const Text(
                              'Hapus',
                              style: TextStyle(
                                fontSize: 11.5,
                                color: _inkMuted,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ...prod.prices.entries.map(
                    (entry) => _durationPriceLine(
                      entry.key,
                      entry.value,
                      highlighted: entry.key == prod.prices.keys.first,
                    ),
                  ),
                ],
              ),
            );
          }),
      ],
    );
  }

  Widget _durationPriceLine(
    String duration,
    int price, {
    bool highlighted = false,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: highlighted ? const Color(0xFFF3EEF9) : Colors.transparent,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Text(
              duration,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12,
                fontWeight: highlighted ? FontWeight.bold : FontWeight.normal,
                color: _inkDark,
              ),
            ),
          ),
          Text(
            StorageService.formatRupiah(price),
            style: const TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.bold,
              color: _inkDark,
            ),
          ),
        ],
      ),
    );
  }
}

/// Formatter otomatis pemisah ribuan titik (contoh: 39000 -> 39.000)
class _ThousandDotFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final digitsOnly = newValue.text.replaceAll(RegExp(r'[^0-9]'), '');
    if (digitsOnly.isEmpty) {
      return const TextEditingValue(
        text: '',
        selection: TextSelection.collapsed(offset: 0),
      );
    }

    final normalized = int.parse(digitsOnly).toString();
    final formatted = _formatDots(normalized);
    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }

  static String formatInt(int value) {
    return _formatDots(value.toString());
  }

  static String _formatDots(String digits) {
    final buffer = StringBuffer();
    int count = 0;
    for (int i = digits.length - 1; i >= 0; i--) {
      buffer.write(digits[i]);
      count++;
      if (count == 3 && i != 0) {
        buffer.write('.');
        count = 0;
      }
    }
    return buffer.toString().split('').reversed.join();
  }
}
