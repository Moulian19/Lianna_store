import 'dart:async';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:invoice_store/models/testimonial_model.dart';
import 'package:invoice_store/backend/services/storage_service.dart';
import 'package:invoice_store/backend/services/supabase_config.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class TestimonialsScreen extends StatefulWidget {
  const TestimonialsScreen({super.key});

  @override
  State<TestimonialsScreen> createState() => _TestimonialsScreenState();
}

class _TestimonialsScreenState extends State<TestimonialsScreen> {
  final _imagePicker = ImagePicker();
  final _newPasswordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  StreamSubscription<AuthState>? _authSubscription;
  List<TestimonialModel> _testimonials = [];
  bool _isLoading = true;
  bool _isSaving = false;
  bool _isSupabaseSignedIn = false;
  bool _isPasswordRecovery = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _isSupabaseSignedIn = StorageService.isSupabaseAdminSignedIn();
    if (SupabaseConfig.isConfigured) {
      _authSubscription = Supabase.instance.client.auth.onAuthStateChange
          .listen((authState) {
            if (!mounted ||
                authState.event != AuthChangeEvent.passwordRecovery) {
              return;
            }
            setState(() {
              _isPasswordRecovery = true;
              _errorMessage = null;
            });
          });
      _loadTestimonials();
    } else {
      _isLoading = false;
      _errorMessage = 'Supabase belum dikonfigurasi untuk aplikasi ini.';
    }
  }

  @override
  void dispose() {
    _authSubscription?.cancel();
    _newPasswordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _loadTestimonials() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      final testimonials = await StorageService.getTestimonials();
      if (!mounted) return;
      setState(() {
        _testimonials = testimonials;
        _isLoading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _errorMessage = error.toString();
        _isLoading = false;
      });
    }
  }

  Future<void> _pickAndUploadImage() async {
    if (_isSaving) return;
    final image = await _imagePicker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 85,
      maxWidth: 1600,
    );
    if (image == null || !mounted) return;

    setState(() {
      _isSaving = true;
      _errorMessage = null;
    });
    try {
      final created = await StorageService.uploadTestimonialImage(image);
      if (!mounted) return;
      setState(() {
        _testimonials.insert(0, created);
        _isSaving = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _errorMessage = error.toString();
        _isSaving = false;
      });
    }
  }

  Future<void> _saveNewPassword() async {
    final password = _newPasswordController.text;
    if (password.length < 8) {
      setState(() => _errorMessage = 'Kata sandi minimal 8 karakter.');
      return;
    }
    if (password != _confirmPasswordController.text) {
      setState(() => _errorMessage = 'Konfirmasi kata sandi tidak cocok.');
      return;
    }

    setState(() {
      _isSaving = true;
      _errorMessage = null;
    });
    try {
      await StorageService.updateSupabaseAdminPassword(password);
      if (!mounted) return;
      setState(() {
        _isPasswordRecovery = false;
        _isSupabaseSignedIn = true;
        _isSaving = false;
        _newPasswordController.clear();
        _confirmPasswordController.clear();
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Kata sandi berhasil diperbarui.')),
      );
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _errorMessage = error.toString();
        _isSaving = false;
      });
    }
  }

  Future<void> _deleteTestimonial(TestimonialModel testimonial) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus testimoni?'),
        content: const Text('Screenshot ini akan dihapus dari storefront.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text(
              'Hapus',
              style: TextStyle(color: Color(0xFFA64468)),
            ),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    try {
      await StorageService.deleteTestimonial(testimonial.id);
      if (!mounted) return;
      setState(() {
        _testimonials.removeWhere((item) => item.id == testimonial.id);
        _errorMessage = null;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() => _errorMessage = error.toString());
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: const Color(0xFFFAF6F2),
      child: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Kelola Testimoni',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF5C3A52),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          const Text(
            'Pilih screenshot dari perangkat. Gambar akan diunggah otomatis.',
            style: TextStyle(fontSize: 13, color: Color(0xFF8E7A88)),
          ),
          const SizedBox(height: 20),
          if (_isPasswordRecovery)
            _buildPasswordRecoveryForm()
          else if (!SupabaseConfig.isConfigured)
            const _SetupMessage(
              message: 'Tambahkan SUPABASE_URL dan SUPABASE_PUBLISHABLE_KEY saat menjalankan atau membangun aplikasi.',
            )
          else if (!_isSupabaseSignedIn)
            const _SetupMessage(
              message: 'Sesi admin berakhir. Keluar lalu masuk kembali untuk mengelola testimoni.',
            )
          else
            Align(
              alignment: Alignment.centerLeft,
              child: ElevatedButton.icon(
                onPressed: _isSaving ? null : _pickAndUploadImage,
                icon: _isSaving
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.add_photo_alternate_outlined),
                label: Text(_isSaving ? 'Mengunggah...' : 'Pilih gambar'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFA64468),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 14,
                  ),
                ),
              ),
            ),
          if (_errorMessage != null) ...[
            const SizedBox(height: 12),
            Text(
              _errorMessage!,
              style: const TextStyle(color: Color(0xFFA64468), fontSize: 12),
            ),
          ],
          const SizedBox(height: 20),
          if (_isLoading)
            const Center(child: CircularProgressIndicator())
          else if (_errorMessage != null && _testimonials.isEmpty)
            Center(
              child: TextButton.icon(
                onPressed: SupabaseConfig.isConfigured
                    ? _loadTestimonials
                    : null,
                icon: const Icon(Icons.refresh),
                label: const Text('Coba muat ulang'),
              ),
            )
          else if (_testimonials.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 36),
              child: Center(
                child: Text(
                  'Belum ada screenshot testimoni.',
                  style: TextStyle(color: Color(0xFF8E7A88)),
                ),
              ),
            )
          else
            LayoutBuilder(
              builder: (context, constraints) {
                final columns = constraints.maxWidth >= 900
                    ? 3
                    : constraints.maxWidth >= 560
                    ? 2
                    : 1;
                final width =
                    (constraints.maxWidth - (columns - 1) * 16) / columns;
                return Wrap(
                  spacing: 16,
                  runSpacing: 16,
                  children: _testimonials
                      .map(
                        (testimonial) => SizedBox(
                          width: width,
                          child: Card(
                            clipBehavior: Clip.antiAlias,
                            margin: EdgeInsets.zero,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                AspectRatio(
                                  aspectRatio: 16 / 9,
                                  child: Image.network(
                                    testimonial.imageUrl,
                                    fit: BoxFit.contain,
                                    errorBuilder:
                                        (context, error, stackTrace) =>
                                            const Center(
                                              child: Text(
                                                'Gambar tidak dapat dimuat',
                                              ),
                                            ),
                                  ),
                                ),
                                Align(
                                  alignment: Alignment.centerRight,
                                  child: IconButton(
                                    tooltip: 'Hapus testimoni',
                                    onPressed: () =>
                                        _deleteTestimonial(testimonial),
                                    icon: const Icon(
                                      Icons.delete_outline,
                                      color: Color(0xFFA64468),
                                    ),
                                  ),
                                ),
                              ],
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
    );
  }

  Widget _buildPasswordRecoveryForm() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Buat kata sandi baru',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: Color(0xFF5C3A52),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _newPasswordController,
              obscureText: true,
              decoration: const InputDecoration(labelText: 'Kata sandi baru'),
            ),
            TextField(
              controller: _confirmPasswordController,
              obscureText: true,
              decoration: const InputDecoration(
                labelText: 'Konfirmasi kata sandi baru',
              ),
            ),
            const SizedBox(height: 12),
            ElevatedButton(
              onPressed: _isSaving ? null : _saveNewPassword,
              child: Text(_isSaving ? 'Menyimpan...' : 'Simpan kata sandi'),
            ),
          ],
        ),
      ),
    );
  }
}

class _SetupMessage extends StatelessWidget {
  final String message;

  const _SetupMessage({required this.message});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFFCE4EC),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        message,
        style: const TextStyle(fontSize: 12, color: Color(0xFF5C3A52)),
      ),
    );
  }
}
