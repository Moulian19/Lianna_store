import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:invoice_store/models/product_model.dart';
import 'package:invoice_store/models/testimonial_model.dart';
import 'package:invoice_store/backend/services/storage_service.dart';

class StorefrontScreen extends StatefulWidget {
  const StorefrontScreen({super.key});

  @override
  State<StorefrontScreen> createState() => _StorefrontScreenState();
}

class _StorefrontScreenState extends State<StorefrontScreen> {
  final _catalogKey = GlobalKey();
  final _testimoniKey = GlobalKey();

  List<ProductModel> _products = [];
  List<TestimonialModel> _testimonials = [];
  List<String> _categories = ['Streaming', 'Musik', 'Desain'];
  String _selectedCategory = 'Semua aplikasi';
  String? _selectedPackage;
  bool _isLoading = true;
  bool _isLoadingTestimonials = true;
  String? _testimonialError;

  static const Color _bgCream = Color(0xFFFAF6F2);
  static const Color _inkDark = Color(0xFF5C3A52);
  static const Color _inkMuted = Color(0xFF8E7A88);
  static const Color _accentRose = Color(0xFFA64468);
  static const Color _pinkCard = Color(0xFFF6DCE8);
  static const Color _borderSoft = Color(0xFFE5D5DD);
  static const Color _cardBorder = Color(0xFFEFE2E8);
  static const Color _lavenderSoft = Color(0xFFEAE4F7);
  static const Color _lavenderText = Color(0xFF5B4B8A);

  static const Map<String, String> _defaultDescriptions = {
    'netflix': 'Film & serial favorit, kapan saja.',
    'spotify': 'Musik nonstop, tanpa iklan.',
    'youtube premium': 'Tonton bebas iklan, lebih nyaman.',
    'canva pro': 'Dari ide jadi karya yang memukau.',
    'capcut pro': 'Edit video lebih kreatif dan praktis.',
    'disney+ hotstar': 'Cerita seru untuk waktu santaimu.',
  };

  @override
  void initState() {
    super.initState();
    _loadCatalog();
    _loadTestimonials();
  }

  Future<void> _loadCatalog() async {
    setState(() => _isLoading = true);
    try {
      final prods = await StorageService.getProducts();
      final cats = await StorageService.getCategories(prods);
      if (!mounted) return;
      setState(() {
        _products = prods;
        _categories = cats.where((c) => c != 'Lainnya').toList();
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _products = StorageService.defaultProducts;
        _isLoading = false;
      });
    }
  }

  Future<void> _loadTestimonials() async {
    setState(() {
      _isLoadingTestimonials = true;
      _testimonialError = null;
    });
    try {
      final testimonials = await StorageService.getTestimonials();
      if (!mounted) return;
      setState(() {
        _testimonials = testimonials;
        _isLoadingTestimonials = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _testimonialError = error.toString();
        _isLoadingTestimonials = false;
      });
    }
  }

  void _scrollToSection(GlobalKey key) {
    final ctx = key.currentContext;
    if (ctx != null) {
      Scrollable.ensureVisible(
        ctx,
        duration: const Duration(milliseconds: 450),
        curve: Curves.easeInOut,
      );
    }
  }

  Future<void> _openWhatsApp() async {
    final phone = await StorageService.getStoreWhatsApp();
    final message = _selectedPackage != null
        ? 'Halo admin Lianna Store, saya mau pesan paket *$_selectedPackage*. Apakah stoknya masih tersedia?'
        : 'Halo admin Lianna Store, saya mau tanya stok dan order paket aplikasi premium.';

    final uri = Uri.parse(
      'https://wa.me/$phone?text=${Uri.encodeComponent(message)}',
    );

    if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          backgroundColor: _inkDark,
          content: Text('Gagal membuka WhatsApp. Silakan coba lagi.'),
        ),
      );
    }
  }

  int get _lowestMonthlyPrice {
    int? minPrice;
    for (final p in _products) {
      for (final price in p.prices.values) {
        if (minPrice == null || price < minPrice) {
          minPrice = price;
        }
      }
    }
    return minPrice ?? 15000;
  }

  List<ProductModel> get _filteredProducts {
    if (_selectedCategory == 'Semua aplikasi') return _products;
    return _products
        .where(
          (p) => p.category.toLowerCase() == _selectedCategory.toLowerCase(),
        )
        .toList();
  }

  String _getDescription(ProductModel product) {
    final key = product.name.trim().toLowerCase();
    return _defaultDescriptions[key] ??
        'Akses aplikasi ${product.category.toLowerCase()} praktis & bergaransi.';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bgCream,
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(68),
        child: _buildTopNavbar(),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildHeroSection(),
                  _buildCatalogSection(),
                  const Divider(height: 1, color: Color(0xFFF0E4EA)),
                  _buildTestimonialSection(),
                  _buildFooter(),
                ],
              ),
            ),
    );
  }

  // --- 1. TOP NAVBAR ---
  Widget _buildTopNavbar() {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: Color(0xFFF3E6EC))),
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1120),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final isWide = constraints.maxWidth >= 900;
                return Row(
                  children: [
                    const Text(
                      'Lianna Store',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: _inkDark,
                      ),
                    ),
                    const Spacer(),
                    if (isWide) ...[
                      _navLink('Katalog', () => _scrollToSection(_catalogKey)),
                      const SizedBox(width: 24),
                      _navLink(
                        'Testimoni',
                        () => _scrollToSection(_testimoniKey),
                      ),
                      const SizedBox(width: 28),
                    ],
                    ElevatedButton.icon(
                      onPressed: _openWhatsApp,
                      icon: const Icon(
                        Icons.chat_bubble_outline_rounded,
                        size: 16,
                      ),
                      label: Text(
                        _selectedPackage != null
                            ? 'Pesan Sekarang (1)'
                            : 'Pesan Sekarang',
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _accentRose,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 13,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(11),
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget _navLink(String label, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
        child: Text(
          label,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: _inkDark,
          ),
        ),
      ),
    );
  }

  // --- 2. HERO SECTION ---
  Widget _buildHeroSection() {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1120),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 38, 20, 26),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final isWide = constraints.maxWidth >= 820;

              final leftContent = Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'KATALOG PRODUK',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1.1,
                      color: _accentRose,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Aplikasi favorit,\npilih paketmu di sini.',
                    style: TextStyle(
                      fontSize: isWide ? 36 : 28,
                      height: 1.2,
                      fontWeight: FontWeight.bold,
                      color: _inkDark,
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Pilih aplikasi dan durasi yang sesuai, lalu klik Pesan Sekarang di bagian atas untuk terhubung ke WhatsApp admin.',
                    style: TextStyle(
                      fontSize: 13.5,
                      height: 1.5,
                      color: _inkMuted,
                    ),
                  ),
                  const SizedBox(height: 20),
                  ElevatedButton(
                    onPressed: () => _scrollToSection(_catalogKey),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _accentRose,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 22,
                        vertical: 14,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(11),
                      ),
                    ),
                    child: const Text(
                      'Lihat katalog',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              );

              final rightHighlightCard = Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: _pinkCard,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Pilihan mulai dari',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: _inkDark,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        Text(
                          StorageService.formatRupiah(_lowestMonthlyPrice),
                          style: const TextStyle(
                            fontSize: 30,
                            fontWeight: FontWeight.bold,
                            color: _accentRose,
                          ),
                        ),
                        const SizedBox(width: 8),
                        const Text(
                          '/ bulan',
                          style: TextStyle(fontSize: 12.5, color: _inkMuted),
                        ),
                      ],
                    ),
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 16),
                      child: Divider(height: 1, color: Color(0xFFE7C5D6)),
                    ),
                    Text(
                      '${_products.length} aplikasi favorit',
                      style: const TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.bold,
                        color: _inkDark,
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Pilihan durasi 1, 3, dan 6 bulan.\nTanyakan stok sebelum pembayaran.',
                      style: TextStyle(
                        fontSize: 12,
                        height: 1.5,
                        color: _inkMuted,
                      ),
                    ),
                  ],
                ),
              );

              if (isWide) {
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(flex: 6, child: leftContent),
                    const SizedBox(width: 36),
                    SizedBox(width: 340, child: rightHighlightCard),
                  ],
                );
              }

              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  leftContent,
                  const SizedBox(height: 22),
                  rightHighlightCard,
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  // --- 3. KATALOG PRODUK ---
  Widget _buildCatalogSection() {
    final filterTabs = ['Semua aplikasi', ..._categories];
    final items = _filteredProducts;

    return Container(
      key: _catalogKey,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1120),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 44),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Temukan aplikasi pilihanmu',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: _inkDark,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Klik salah satu paket untuk memilih, lalu tekan Pesan Sekarang di bagian atas.',
                  style: TextStyle(fontSize: 12.5, color: _inkMuted),
                ),
                const SizedBox(height: 18),

                Row(
                  children: [
                    Expanded(
                      child: SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: filterTabs.map((cat) {
                            final isSelected = _selectedCategory == cat;
                            return Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: InkWell(
                                onTap: () =>
                                    setState(() => _selectedCategory = cat),
                                borderRadius: BorderRadius.circular(10),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 15,
                                    vertical: 8,
                                  ),
                                  decoration: BoxDecoration(
                                    color: isSelected
                                        ? _lavenderSoft
                                        : Colors.white,
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(
                                      color: isSelected
                                          ? const Color(0xFFD6CBEF)
                                          : _borderSoft,
                                    ),
                                  ),
                                  child: Text(
                                    cat,
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: isSelected
                                          ? FontWeight.bold
                                          : FontWeight.w500,
                                      color: isSelected
                                          ? _lavenderText
                                          : _inkDark,
                                    ),
                                  ),
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Text(
                      '${items.length} produk',
                      style: const TextStyle(fontSize: 12, color: _inkMuted),
                    ),
                  ],
                ),

                if (_selectedPackage != null) ...[
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 9,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFCE4EC),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFF3C6D8)),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.check_circle_rounded,
                          size: 16,
                          color: _accentRose,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Paket dipilih: $_selectedPackage — klik "Pesan Sekarang" di atas untuk chat admin.',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: _inkDark,
                            ),
                          ),
                        ),
                        InkWell(
                          onTap: () => setState(() => _selectedPackage = null),
                          child: const Text(
                            'Reset',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.bold,
                              color: _accentRose,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 18),

                LayoutBuilder(
                  builder: (context, constraints) {
                    int crossAxisCount = 1;
                    if (constraints.maxWidth >= 920) {
                      crossAxisCount = 3;
                    } else if (constraints.maxWidth >= 600) {
                      crossAxisCount = 2;
                    }

                    const spacing = 16.0;
                    final cardWidth =
                        (constraints.maxWidth -
                            (spacing * (crossAxisCount - 1))) /
                        crossAxisCount;

                    return Wrap(
                      spacing: spacing,
                      runSpacing: spacing,
                      children: items
                          .map(
                            (product) => SizedBox(
                              width: cardWidth,
                              child: _buildProductCard(product),
                            ),
                          )
                          .toList(),
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildProductCard(ProductModel product) {
    final entries = product.prices.entries.toList();

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            product.category,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.bold,
              color: _accentRose,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            product.name,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: _inkDark,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            _getDescription(product),
            style: const TextStyle(fontSize: 11.5, color: _inkMuted),
          ),
          const SizedBox(height: 14),

          if (product.imageUrl.trim().isNotEmpty) ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: AspectRatio(
                aspectRatio: 16 / 9,
                child: Image.network(
                  product.imageUrl.trim(),
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) => Container(
                    color: const Color(0xFFF8F1F5),
                    alignment: Alignment.center,
                    child: const Icon(
                      Icons.broken_image_outlined,
                      color: _inkMuted,
                      size: 32,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 14),
          ],

          ...List.generate(entries.length, (idx) {
            final entry = entries[idx];
            final packageLabel = '${product.name} (${entry.key})';
            final isPicked = _selectedPackage == packageLabel;
            final isFirstRow = idx == 0 && _selectedPackage == null;

            return Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: InkWell(
                onTap: () {
                  setState(() {
                    _selectedPackage = isPicked ? null : packageLabel;
                  });
                },
                borderRadius: BorderRadius.circular(9),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 11,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: isPicked
                        ? const Color(0xFFFCE4EC)
                        : (isFirstRow
                              ? const Color(0xFFF8F1F5)
                              : Colors.transparent),
                    borderRadius: BorderRadius.circular(9),
                    border: isPicked
                        ? Border.all(color: _accentRose, width: 1)
                        : null,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        entry.key,
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: (isPicked || isFirstRow)
                              ? FontWeight.bold
                              : FontWeight.w500,
                          color: isPicked ? _accentRose : _inkDark,
                        ),
                      ),
                      Text(
                        StorageService.formatRupiah(entry.value),
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.bold,
                          color: isPicked ? _accentRose : _inkDark,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }),
        ],
      ),
    );
  }

  // --- 4. TESTIMONI PELANGGAN ---
  Widget _buildTestimonialSection() {
    return Container(
      key: _testimoniKey,
      color: Colors.white,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1120),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 40),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Cerita dari pelanggan',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: _inkDark,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Testimoni & bukti transaksi pelanggan.',
                  style: TextStyle(fontSize: 12.5, color: _inkMuted),
                ),
                const SizedBox(height: 20),

                if (_isLoadingTestimonials)
                  const Center(child: CircularProgressIndicator())
                else if (_testimonialError != null)
                  Center(
                    child: Column(
                      children: [
                        const Text(
                          'Testimoni belum dapat dimuat.',
                          style: TextStyle(fontSize: 12.5, color: _inkMuted),
                        ),
                        if (kDebugMode)
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            child: Text(
                              _testimonialError!,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 11,
                                color: _inkMuted,
                              ),
                            ),
                          ),
                        TextButton(
                          onPressed: _loadTestimonials,
                          child: const Text('Coba lagi'),
                        ),
                      ],
                    ),
                  )
                else if (_testimonials.isEmpty)
                  Container(
                    height: 185,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: _bgCream,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: const Color(0xFFE8DCE2)),
                    ),
                    child: const Text(
                      'Testimoni akan segera hadir.',
                      style: TextStyle(fontSize: 12.5, color: _inkMuted),
                    ),
                  )
                else
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final columns = constraints.maxWidth >= 760 ? 3 : 1;
                      final spacing = 16.0;
                      final cardWidth =
                          (constraints.maxWidth - spacing * (columns - 1)) /
                          columns;
                      return Wrap(
                        spacing: spacing,
                        runSpacing: spacing,
                        children: _testimonials
                            .map(
                              (testimonial) => Container(
                                width: cardWidth,
                                height: 220,
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: _bgCream,
                                  borderRadius: BorderRadius.circular(18),
                                  border: Border.all(
                                    color: const Color(0xFFE8DCE2),
                                  ),
                                ),
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(12),
                                  child: Image.network(
                                    testimonial.imageUrl,
                                    fit: BoxFit.contain,
                                    errorBuilder:
                                        (context, error, stackTrace) =>
                                            const Center(
                                              child: Text(
                                                'Gambar tidak dapat dimuat.',
                                                style: TextStyle(
                                                  fontSize: 12,
                                                  color: _inkMuted,
                                                ),
                                              ),
                                            ),
                                  ),
                                ),
                              ),
                            )
                            .toList(),
                      );
                    },
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // --- 5. FOOTER ---
  Widget _buildFooter() {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: Color(0xFFF3E6EC))),
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1120),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
            child: Row(
              children: [
                const Text(
                  'Lianna Store',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: _inkDark,
                  ),
                ),
                const Spacer(),
                TextButton(
                  onPressed: () => _scrollToSection(_catalogKey),
                  child: const Text(
                    'Katalog',
                    style: TextStyle(fontSize: 12, color: _inkMuted),
                  ),
                ),
                TextButton(
                  onPressed: () => _scrollToSection(_testimoniKey),
                  child: const Text(
                    'Testimoni',
                    style: TextStyle(fontSize: 12, color: _inkMuted),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
