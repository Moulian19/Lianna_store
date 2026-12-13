import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:invoice_store/models/product_model.dart';
import 'package:invoice_store/models/invoice_model.dart';
import 'package:invoice_store/models/testimonial_model.dart';
import 'package:invoice_store/backend/services/supabase_config.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class StorageService {
  // 1. TEMPEL URL MOCKAPI AKUN PERTAMA (untuk resource: products & invoices)
  static const String baseUrl =
      'https://6b0c5b8a4c1437f1e515395f.mockapi.io/api/v1/';

  // 2. TEMPEL URL MOCKAPI AKUN KEDUA (khusus untuk resource: users)
  static const String authBaseUrl =
      'https://6b0c60c44c1437f1e5154315.mockapi.io/api/v1/';

  static const String defaultStoreWhatsApp = '628997497787';

  static String get _cleanBaseUrl =>
      baseUrl.trim().replaceAll(RegExp(r'/+$'), '');
  static String get _cleanAuthUrl =>
      authBaseUrl.trim().replaceAll(RegExp(r'/+$'), '');

  static const String _keyCategories = 'lias_categories';
  static const String _keyDrafts = 'lias_drafts';
  static const String _keyUserPhone = 'lias_user_phone';
  static const String _keyRememberedEmail = 'lias_remembered_email';

  static final List<String> defaultCategories = [
    'Streaming',
    'Musik',
    'Desain',
    'Lainnya',
  ];

  static final List<ProductModel> defaultProducts = [
    ProductModel(
      id: '1',
      name: 'Netflix',
      category: 'Streaming',
      prices: {'1 bulan': 39000, '3 bulan': 105000, '6 bulan': 199000},
    ),
    ProductModel(
      id: '2',
      name: 'Disney+ Hotstar',
      category: 'Streaming',
      prices: {'1 bulan': 39000, '3 bulan': 109000, '6 bulan': 209000},
    ),
    ProductModel(
      id: '3',
      name: 'YouTube Premium',
      category: 'Streaming',
      prices: {'1 bulan': 29000, '3 bulan': 79000, '6 bulan': 149000},
    ),
    ProductModel(
      id: '4',
      name: 'Spotify',
      category: 'Musik',
      prices: {'1 bulan': 25000, '3 bulan': 69000, '6 bulan': 129000},
    ),
    ProductModel(
      id: '5',
      name: 'Canva Pro',
      category: 'Desain',
      prices: {'1 bulan': 15000, '3 bulan': 39000, '6 bulan': 69000},
    ),
    ProductModel(
      id: '6',
      name: 'CapCut Pro',
      category: 'Desain',
      prices: {'1 bulan': 35000, '3 bulan': 95000, '6 bulan': 179000},
    ),
  ];

  // --- SESI ADMIN, PROFIL & LOGOUT (SUPABASE AUTH) ---
  static Future<bool> isLoggedIn() async {
    return isSupabaseAdminSignedIn();
  }

  static Future<String> getAdminName() async {
    final name = _supabaseClient.auth.currentUser?.userMetadata?['full_name'];
    return name is String && name.trim().isNotEmpty ? name.trim() : 'Lia';
  }

  static Future<String?> getRememberedEmail() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_keyRememberedEmail);
  }

  static Future<String> getStoreWhatsApp() async {
    final prefs = await SharedPreferences.getInstance();
    String raw = prefs.getString(_keyUserPhone) ?? '';

    if (raw.trim().isEmpty) {
      try {
        final response = await http.get(Uri.parse('$_cleanAuthUrl/users'));
        if (response.statusCode == 200) {
          final List users = jsonDecode(response.body);
          for (final u in users) {
            final phone = u['phone']?.toString().trim() ?? '';
            if (phone.isNotEmpty) {
              raw = phone;
              break;
            }
          }
        }
      } catch (_) {}
    }

    final digits = raw.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.isEmpty) return defaultStoreWhatsApp;
    if (digits.startsWith('0')) return '62${digits.substring(1)}';
    return digits;
  }

  static Future<Map<String, dynamic>> getUserProfile() async {
    final prefs = await SharedPreferences.getInstance();
    final user = _supabaseClient.auth.currentUser;
    if (user == null) {
      throw StateError('Login admin terlebih dahulu.');
    }

    final metadata = user.userMetadata ?? const <String, dynamic>{};
    final storedPhone = prefs.getString(_keyUserPhone) ?? '';
    final name = metadata['full_name']?.toString() ?? '';
    final phone = metadata['phone']?.toString() ?? storedPhone;
    final tagline =
        metadata['tagline']?.toString() ?? 'admin kasir • digital apps';

    return {
      'id': user.id,
      'name': name,
      'email': user.email ?? '',
      'phone': phone,
      'bio': tagline,
      'tagline': tagline,
    };
  }

  static Future<void> updateUserProfile({
    required String fullName,
    required String email,
    String phone = '',
    String bio = '',
    String? tagline,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final cleanName = fullName.trim();
    final cleanEmail = email.trim().toLowerCase();
    final cleanPhone = phone.trim();
    final rawBio = tagline ?? bio;
    final cleanBio = rawBio.trim().isEmpty
        ? 'admin kasir • digital apps'
        : rawBio.trim();
    final user = _supabaseClient.auth.currentUser;
    if (user == null) {
      throw StateError('Login admin terlebih dahulu.');
    }

    await _supabaseClient.auth.updateUser(
      UserAttributes(
        email: cleanEmail == user.email?.toLowerCase() ? null : cleanEmail,
        data: {
          'full_name': cleanName,
          'phone': cleanPhone,
          'tagline': cleanBio,
        },
      ),
    );

    await prefs.setString(_keyUserPhone, cleanPhone);
    if (prefs.containsKey(_keyRememberedEmail)) {
      await prefs.setString(_keyRememberedEmail, cleanEmail);
    }
  }

  static Future<void> changeUserPassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    final user = _supabaseClient.auth.currentUser;
    final email = user?.email;
    if (user == null || email == null) {
      throw StateError('Login admin terlebih dahulu.');
    }
    await _supabaseClient.auth.signInWithPassword(
      email: email,
      password: currentPassword,
    );
    await updateSupabaseAdminPassword(newPassword);
  }

  static Future<void> logout() async {
    await signOutSupabaseAdmin();
  }

  // --- KATEGORI ---
  static Future<List<String>> getCategories(List<ProductModel> products) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_keyCategories);
    final saved = raw != null
        ? List<String>.from(jsonDecode(raw))
        : List<String>.from(defaultCategories);

    for (final p in products) {
      if (!saved.contains(p.category)) {
        saved.add(p.category);
      }
    }
    return saved;
  }

  static Future<void> saveCategories(List<String> categories) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyCategories, jsonEncode(categories));
  }

  // --- PRODUK (CRUD KE MOCKAPI AKUN 1) ---
  static Future<List<ProductModel>> getProducts() async {
    final response = await http.get(Uri.parse('$_cleanBaseUrl/products'));
    if (response.statusCode == 200) {
      final List decoded = jsonDecode(response.body);

      if (decoded.isEmpty) {
        final List<ProductModel> seeded = [];
        for (final prod in defaultProducts) {
          final created = await addProduct(prod);
          seeded.add(created);
        }
        return seeded;
      }

      return decoded.map((e) => ProductModel.fromJson(e)).toList();
    }
    throw Exception('Gagal mengambil data produk (${response.statusCode})');
  }

  static Future<ProductModel> addProduct(ProductModel product) async {
    final response = await http.post(
      Uri.parse('$_cleanBaseUrl/products'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode(product.toJson()),
    );
    if (response.statusCode == 201 || response.statusCode == 200) {
      return ProductModel.fromJson(jsonDecode(response.body));
    }
    throw Exception('Gagal menambah produk');
  }

  static Future<ProductModel> updateProduct(ProductModel product) async {
    final response = await http.put(
      Uri.parse('$_cleanBaseUrl/products/${product.id}'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode(product.toJson()),
    );
    if (response.statusCode == 200) {
      return ProductModel.fromJson(jsonDecode(response.body));
    }
    throw Exception('Gagal memperbarui produk');
  }

  static Future<void> deleteProduct(String id) async {
    final response = await http.delete(
      Uri.parse('$_cleanBaseUrl/products/$id'),
    );
    if (response.statusCode != 200 && response.statusCode != 204) {
      throw Exception('Gagal menghapus produk');
    }
  }

  static const String _testimonialBucket = 'testimonials';

  static SupabaseClient get _supabaseClient {
    if (!SupabaseConfig.isConfigured) {
      throw StateError(
        'Supabase belum dikonfigurasi. Jalankan aplikasi dengan SUPABASE_URL dan SUPABASE_PUBLISHABLE_KEY.',
      );
    }
    return Supabase.instance.client;
  }

  static bool isSupabaseAdminSignedIn() =>
      SupabaseConfig.isConfigured &&
      Supabase.instance.client.auth.currentSession != null;

  static Future<void> signInSupabaseAdmin({
    required String email,
    required String password,
    bool rememberMe = false,
  }) async {
    final cleanEmail = email.trim().toLowerCase();
    await _supabaseClient.auth.signInWithPassword(
      email: cleanEmail,
      password: password,
    );
    final prefs = await SharedPreferences.getInstance();
    if (rememberMe) {
      await prefs.setString(_keyRememberedEmail, cleanEmail);
    } else {
      await prefs.remove(_keyRememberedEmail);
    }
  }

  static Future<void> sendSupabaseAdminPasswordReset({
    required String email,
    required String redirectTo,
  }) async {
    await _supabaseClient.auth.resetPasswordForEmail(
      email.trim(),
      redirectTo: redirectTo,
    );
  }

  static Future<void> updateSupabaseAdminPassword(String password) async {
    await _supabaseClient.auth.updateUser(UserAttributes(password: password));
  }

  static Future<void> signOutSupabaseAdmin() async {
    await _supabaseClient.auth.signOut();
  }

  // --- TESTIMONI (SUPABASE STORAGE & DATABASE) ---
  static Future<List<TestimonialModel>> getTestimonials() async {
    final client = _supabaseClient;
    final rows = await client
        .from('testimonials')
        .select('id, image_path')
        .order('created_at', ascending: false);
    return rows.map((row) {
      final path = row['image_path'].toString();
      return TestimonialModel(
        id: row['id'].toString(),
        imagePath: path,
        imageUrl: client.storage.from(_testimonialBucket).getPublicUrl(path),
      );
    }).toList();
  }

  static Future<TestimonialModel> uploadTestimonialImage(XFile image) async {
    final client = _supabaseClient;
    if (!isSupabaseAdminSignedIn()) {
      throw StateError('Login admin Supabase terlebih dahulu.');
    }

    const supportedTypes = {
      'image/jpeg': 'jpg',
      'image/png': 'png',
      'image/webp': 'webp',
    };
    final extensionFromName = image.name.split('.').last.toLowerCase();
    final mimeType =
        image.mimeType?.toLowerCase() ??
        switch (extensionFromName) {
          'jpg' || 'jpeg' => 'image/jpeg',
          'png' => 'image/png',
          'webp' => 'image/webp',
          _ => null,
        };
    final extension = supportedTypes[mimeType];
    if (mimeType == null || extension == null) {
      throw const FormatException(
        'Pilih gambar berformat JPG, PNG, atau WEBP.',
      );
    }

    final bytes = await image.readAsBytes();
    if (bytes.length > 5 * 1024 * 1024) {
      throw const FormatException('Ukuran gambar maksimal 5 MB.');
    }

    final path = '${DateTime.now().toUtc().microsecondsSinceEpoch}.$extension';
    await client.storage
        .from(_testimonialBucket)
        .uploadBinary(
          path,
          bytes,
          fileOptions: FileOptions(
            contentType: mimeType,
            cacheControl: '3600',
            upsert: false,
          ),
        );

    try {
      final row = await client
          .from('testimonials')
          .insert({'image_path': path})
          .select('id, image_path')
          .single();
      return TestimonialModel(
        id: row['id'].toString(),
        imagePath: path,
        imageUrl: client.storage.from(_testimonialBucket).getPublicUrl(path),
      );
    } catch (error) {
      try {
        await client.storage.from(_testimonialBucket).remove([path]);
      } catch (cleanupError) {
        throw Exception(
          'Gagal menyimpan data testimoni ($error) dan gagal membersihkan file gambar ($cleanupError).',
        );
      }
      rethrow;
    }
  }

  static Future<void> deleteTestimonial(String id) async {
    final client = _supabaseClient;
    if (!isSupabaseAdminSignedIn()) {
      throw StateError('Login admin Supabase terlebih dahulu.');
    }
    final row = await client
        .from('testimonials')
        .select('image_path')
        .eq('id', id)
        .single();
    final path = row['image_path'].toString();
    await client.storage.from(_testimonialBucket).remove([path]);
    await client.from('testimonials').delete().eq('id', id);
  }

  // --- INVOICE & RIWAYAT ORDER (CRUD KE MOCKAPI AKUN 1) ---
  static Future<List<InvoiceModel>> getInvoices() async {
    final response = await http.get(Uri.parse('$_cleanBaseUrl/invoices'));
    if (response.statusCode == 200) {
      final List decoded = jsonDecode(response.body);
      return decoded.map((e) => InvoiceModel.fromJson(e)).toList();
    }
    throw Exception('Gagal mengambil riwayat invoice (${response.statusCode})');
  }

  static Future<InvoiceModel> createInvoice(InvoiceModel invoice) async {
    final response = await http.post(
      Uri.parse('$_cleanBaseUrl/invoices'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode(invoice.toJson()),
    );
    if (response.statusCode == 201 || response.statusCode == 200) {
      return InvoiceModel.fromJson(jsonDecode(response.body));
    }
    throw Exception('Gagal menyimpan invoice ke MockAPI');
  }

  static Future<void> updateInvoiceStatus(InvoiceModel invoice) async {
    if (invoice.id == null) return;
    final response = await http.put(
      Uri.parse('$_cleanBaseUrl/invoices/${invoice.id}'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode(invoice.toJson()),
    );
    if (response.statusCode != 200) {
      throw Exception('Gagal memperbarui status pembayaran');
    }
  }

  static Future<void> deleteInvoice(String id) async {
    final response = await http.delete(
      Uri.parse('$_cleanBaseUrl/invoices/$id'),
    );
    if (response.statusCode != 200 && response.statusCode != 204) {
      throw Exception('Gagal menghapus riwayat invoice');
    }
  }

  // --- DRAF LOKAL ---
  static Future<List<DraftModel>> getDrafts() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_keyDrafts);
    if (raw == null) return [];
    final List decoded = jsonDecode(raw);
    return decoded.map((e) => DraftModel.fromJson(e)).toList();
  }

  static Future<void> saveDrafts(List<DraftModel> drafts) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _keyDrafts,
      jsonEncode(drafts.map((e) => e.toJson()).toList()),
    );
  }

  // --- HELPER FORMAT & NOMOR URUT ---
  static String generateNextOrderCode(List<InvoiceModel> invoices) {
    int maxNum = 0;
    for (final inv in invoices) {
      final numPart = int.tryParse(inv.orderCode.replaceAll('ORD-', '')) ?? 0;
      if (numPart > maxNum) maxNum = numPart;
    }
    return 'ORD-${(maxNum + 1).toString().padLeft(3, '0')}';
  }

  static String generateNextInvoiceNo(List<InvoiceModel> invoices) {
    int maxNum = 127;
    for (final inv in invoices) {
      final numPart = int.tryParse(inv.invoiceNo.replaceAll('INV-', '')) ?? 127;
      if (numPart > maxNum) maxNum = numPart;
    }
    return 'INV-${(maxNum + 1).toString().padLeft(5, '0')}';
  }

  static String formatRupiah(int amount) {
    final str = amount.toString();
    final buffer = StringBuffer();
    int count = 0;
    for (int i = str.length - 1; i >= 0; i--) {
      buffer.write(str[i]);
      count++;
      if (count == 3 && i != 0) {
        buffer.write('.');
        count = 0;
      }
    }
    return 'Rp${buffer.toString().split('').reversed.join()}';
  }

  static String formatTanggalIndo(String isoDate) {
    try {
      final parts = isoDate.split('-');
      if (parts.length != 3) return isoDate;
      const bulan = [
        '',
        'Januari',
        'Februari',
        'Maret',
        'April',
        'Mei',
        'Juni',
        'Juli',
        'Agustus',
        'September',
        'Oktober',
        'November',
        'Desember',
      ];
      final day = int.parse(parts[2]);
      final month = bulan[int.parse(parts[1])];
      final year = parts[0];
      return '$day $month $year';
    } catch (_) {
      return isoDate;
    }
  }

  static String maskWhatsApp(String phone) {
    final clean = phone.trim();
    if (clean.length < 7) return clean.isEmpty ? '-' : clean;
    return '${clean.substring(0, 4)} •••• ${clean.substring(clean.length - 4)}';
  }
}
