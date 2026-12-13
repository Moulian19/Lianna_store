import 'package:flutter/material.dart';
import 'package:invoice_store/models/product_model.dart';
import 'package:invoice_store/models/invoice_model.dart';
import 'package:invoice_store/backend/services/storage_service.dart';
import 'package:invoice_store/frontend/screens/login_screen.dart';
import 'package:invoice_store/frontend/screens/create_invoice_screen.dart';
import 'package:invoice_store/frontend/screens/catalog_screen.dart';
import 'package:invoice_store/frontend/screens/history_screen.dart';
import 'package:invoice_store/frontend/screens/profile_screen.dart';
import 'package:invoice_store/frontend/screens/testimonials_screen.dart';
import 'package:invoice_store/backend/services/supabase_config.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SupabaseConfig.initialize();
  runApp(const LiasStoreAdminApp());
}

class LiasStoreAdminApp extends StatelessWidget {
  const LiasStoreAdminApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Lianna Store — Admin Kasir',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        scaffoldBackgroundColor: const Color(0xFFFAF6F2),
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFFA64468),
          primary: const Color(0xFFA64468),
        ),
        useMaterial3: true,
      ),
      home: const AuthGate(),
    );
  }
}

class AuthGate extends StatefulWidget {
  const AuthGate({super.key});

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  bool _isChecking = true;
  bool _isLoggedIn = false;

  @override
  void initState() {
    super.initState();
    _checkSession();
  }

  Future<void> _checkSession() async {
    final loggedIn = await StorageService.isLoggedIn();
    setState(() {
      _isLoggedIn = loggedIn;
      _isChecking = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_isChecking) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    if (!_isLoggedIn) {
      return LoginScreen(
        onLoginSuccess: () => setState(() => _isLoggedIn = true),
      );
    }

    return MainNavigationScreen(
      onLogout: () async {
        await StorageService.logout();
        setState(() => _isLoggedIn = false);
      },
    );
  }
}

class MainNavigationScreen extends StatefulWidget {
  final VoidCallback onLogout;

  const MainNavigationScreen({super.key, required this.onLogout});

  @override
  State<MainNavigationScreen> createState() => _MainNavigationScreenState();
}

class _MainNavigationScreenState extends State<MainNavigationScreen> {
  int _currentIndex = 0;
  String _adminName = 'Lia';
  List<String> _categories = [];
  List<ProductModel> _products = [];
  List<InvoiceModel> _invoices = [];
  List<DraftModel> _drafts = [];
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadAllData();
  }

  Future<void> _loadAllData() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final name = await StorageService.getAdminName();
      final prods = await StorageService.getProducts();
      final cats = await StorageService.getCategories(prods);
      final invs = await StorageService.getInvoices();
      final drafts = await StorageService.getDrafts();

      setState(() {
        _adminName = name;
        _products = prods;
        _categories = cats;
        _invoices = invs;
        _drafts = drafts;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _errorMessage = e.toString();
        _isLoading = false;
      });
    }
  }

  Future<InvoiceModel> _handleSaveInvoice(
    InvoiceModel newInvoice, {
    String? fromDraftId,
  }) async {
    final created = await StorageService.createInvoice(newInvoice);
    setState(() {
      _invoices.add(created);
      if (fromDraftId != null) {
        _drafts.removeWhere((d) => d.id == fromDraftId);
      }
    });
    if (fromDraftId != null) {
      await StorageService.saveDrafts(_drafts);
    }
    return created;
  }

  Future<void> _handleSaveDraft(DraftModel draft) async {
    setState(() {
      final idx = _drafts.indexWhere((d) => d.id == draft.id);
      if (idx != -1) {
        _drafts[idx] = draft;
      } else {
        _drafts.add(draft);
      }
    });
    await StorageService.saveDrafts(_drafts);
  }

  Future<void> _handleDeleteDraft(String draftId) async {
    setState(() {
      _drafts.removeWhere((d) => d.id == draftId);
    });
    await StorageService.saveDrafts(_drafts);
  }

  Future<void> _handleUpdateCategories(List<String> cats) async {
    setState(() => _categories = cats);
    await StorageService.saveCategories(_categories);
  }

  Future<void> _handleSaveProduct(
    ProductModel prod, {
    required bool isNew,
  }) async {
    if (isNew) {
      final created = await StorageService.addProduct(prod);
      setState(() => _products.add(created));
    } else {
      final updated = await StorageService.updateProduct(prod);
      setState(() {
        final idx = _products.indexWhere((p) => p.id == updated.id);
        if (idx != -1) _products[idx] = updated;
      });
    }
  }

  Future<void> _handleDeleteProduct(String id) async {
    await StorageService.deleteProduct(id);
    setState(() {
      _products.removeWhere((p) => p.id == id);
    });
  }

  Future<void> _handleDeleteInvoice(int index) async {
    final inv = _invoices[index];
    if (inv.id != null) {
      await StorageService.deleteInvoice(inv.id!);
    }
    setState(() {
      _invoices.removeAt(index);
    });
  }

  void _confirmLogout() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: const Text(
          'Logout dari Kasir?',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: Color(0xFF5C3A52),
          ),
        ),
        content: const Text(
          'Seluruh data di MockAPI tetap tersimpan aman dan akan dimuat ulang saat login kembali.',
          style: TextStyle(fontSize: 13, color: Color(0xFF7A6574)),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text(
              'Batal',
              style: TextStyle(color: Color(0xFF8E7A88)),
            ),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx);
              widget.onLogout();
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFA64468),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            child: const Text('Logout'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      CreateInvoiceScreen(
        products: _products,
        invoices: _invoices,
        drafts: _drafts,
        onSaveInvoice: _handleSaveInvoice,
        onSaveDraft: _handleSaveDraft,
        onDeleteDraft: _handleDeleteDraft,
      ),
      CatalogScreen(
        categories: _categories,
        products: _products,
        onUpdateCategories: _handleUpdateCategories,
        onSaveProduct: _handleSaveProduct,
        onDeleteProduct: _handleDeleteProduct,
      ),
      HistoryScreen(invoices: _invoices, onDeleteInvoice: _handleDeleteInvoice),
      const TestimonialsScreen(),
      ProfileScreen(
        totalProducts: _products.length,
        totalInvoices: _invoices.length,
        onProfileUpdated: (newAdminName) {
          setState(() {
            _adminName = newAdminName;
          });
        },
        onLogout: _confirmLogout,
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final isDesktop = constraints.maxWidth >= 760;

        return Scaffold(
          appBar: AppBar(
            backgroundColor: Colors.white,
            surfaceTintColor: Colors.white,
            elevation: 0,
            shape: const Border(bottom: BorderSide(color: Color(0xFFF3E6EC))),
            title: const Padding(
              padding: EdgeInsets.only(left: 4),
              child: Text(
                'Lianna Store',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 19,
                  color: Color(0xFF5C3A52),
                ),
              ),
            ),
            actions: [
              InkWell(
                onTap: () => setState(() => _currentIndex = 4),
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  margin: const EdgeInsets.only(right: 16),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFCE4EC),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    'Selamat Siang $_adminName!',
                    style: const TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFFA64468),
                    ),
                  ),
                ),
              ),
              if (!isDesktop)
                IconButton(
                  onPressed: _confirmLogout,
                  tooltip: 'Logout',
                  icon: const Icon(
                    Icons.logout_rounded,
                    size: 20,
                    color: Color(0xFFA64468),
                  ),
                ),
            ],
          ),
          body: _isLoading
              ? const Center(child: CircularProgressIndicator())
              : _errorMessage != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.cloud_off,
                          size: 48,
                          color: Color(0xFFA64468),
                        ),
                        const SizedBox(height: 12),
                        const Text(
                          'Gagal terhubung ke MockAPI',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                            color: Color(0xFF5C3A52),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          _errorMessage!,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 12,
                            color: Color(0xFF8E7A88),
                          ),
                        ),
                        const SizedBox(height: 16),
                        ElevatedButton(
                          onPressed: _loadAllData,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFFA64468),
                            foregroundColor: Colors.white,
                          ),
                          child: const Text('Coba Lagi'),
                        ),
                      ],
                    ),
                  ),
                )
              : isDesktop
              ? Row(
                  children: [
                    _buildLeftSidebar(),
                    Expanded(
                      child: IndexedStack(
                        index: _currentIndex,
                        children: pages,
                      ),
                    ),
                  ],
                )
              : IndexedStack(index: _currentIndex, children: pages),
          bottomNavigationBar: isDesktop
              ? null
              : NavigationBar(
                  selectedIndex: _currentIndex,
                  backgroundColor: const Color(0xFFFAF0F4),
                  indicatorColor: const Color(0xFFF7DCE6),
                  onDestinationSelected: (idx) =>
                      setState(() => _currentIndex = idx),
                  destinations: [
                    const NavigationDestination(
                      icon: Icon(Icons.receipt_outlined),
                      selectedIcon: Icon(
                        Icons.receipt,
                        color: Color(0xFFA64468),
                      ),
                      label: 'Buat invoice',
                    ),
                    const NavigationDestination(
                      icon: Icon(Icons.grid_view_outlined),
                      selectedIcon: Icon(
                        Icons.grid_view,
                        color: Color(0xFFA64468),
                      ),
                      label: 'Kategori & harga',
                    ),
                    NavigationDestination(
                      icon: _buildHistoryIcon(false),
                      selectedIcon: _buildHistoryIcon(true),
                      label: 'Riwayat',
                    ),
                    const NavigationDestination(
                      icon: Icon(Icons.reviews_outlined),
                      selectedIcon: Icon(
                        Icons.reviews,
                        color: Color(0xFFA64468),
                      ),
                      label: 'Testimoni',
                    ),
                    const NavigationDestination(
                      icon: Icon(Icons.person_outline),
                      selectedIcon: Icon(
                        Icons.person,
                        color: Color(0xFFA64468),
                      ),
                      label: 'Profil',
                    ),
                  ],
                ),
        );
      },
    );
  }

  Widget _buildLeftSidebar() {
    final isProfileActive = _currentIndex == 4;

    return Container(
      width: 215,
      color: const Color(0xFFF9ECF2),
      padding: const EdgeInsets.fromLTRB(14, 22, 14, 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(left: 12, bottom: 10),
            child: Text(
              'KELOLA TOKO',
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.bold,
                letterSpacing: 1.0,
                color: Color(0xFF8E7A88),
              ),
            ),
          ),
          _sidebarItem(index: 0, label: 'Buat invoice'),
          const SizedBox(height: 4),
          _sidebarItem(index: 1, label: 'Kategori & harga'),
          const SizedBox(height: 4),
          _sidebarItem(
            index: 2,
            label: 'Riwayat invoice',
            badgeCount: _invoices.length,
          ),
          const SizedBox(height: 4),
          _sidebarItem(index: 3, label: 'Kelola testimoni'),
          const SizedBox(height: 4),
          _sidebarItem(index: 4, label: 'Profil akun'),
          const Spacer(),

          InkWell(
            onTap: () => setState(() => _currentIndex = 4),
            borderRadius: BorderRadius.circular(24),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(24),
                border: isProfileActive
                    ? Border.all(color: const Color(0xFFA64468), width: 1.2)
                    : null,
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF5C3A52).withValues(alpha: 0.06),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Container(
                    width: 28,
                    height: 28,
                    decoration: const BoxDecoration(
                      color: Color(0xFF5C3A52),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.person,
                      size: 16,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          _adminName,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF5C3A52),
                          ),
                        ),
                        const Text(
                          'Admin Kasir',
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 10,
                            color: Color(0xFF8E7A88),
                          ),
                        ),
                      ],
                    ),
                  ),
                  InkWell(
                    onTap: _confirmLogout,
                    borderRadius: BorderRadius.circular(12),
                    child: const Padding(
                      padding: EdgeInsets.all(4),
                      child: Icon(
                        Icons.logout_rounded,
                        size: 15,
                        color: Color(0xFFA64468),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _sidebarItem({
    required int index,
    required String label,
    int badgeCount = 0,
  }) {
    final isSelected = _currentIndex == index;
    return InkWell(
      onTap: () => setState(() => _currentIndex = index),
      borderRadius: BorderRadius.circular(12),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFFF6DCE8) : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: 13,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                color: isSelected
                    ? const Color(0xFFA64468)
                    : const Color(0xFF6B5363),
              ),
            ),
            if (badgeCount > 0)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: const Color(0xFFA64468),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  '$badgeCount',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildHistoryIcon(bool isSelected) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Icon(Icons.history, color: isSelected ? const Color(0xFFA64468) : null),
        if (_invoices.isNotEmpty)
          Positioned(
            right: -8,
            top: -4,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
              decoration: BoxDecoration(
                color: const Color(0xFFA64468),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                '${_invoices.length}',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 9,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
      ],
    );
  }
}
