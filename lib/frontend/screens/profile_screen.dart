import 'package:flutter/material.dart';
import 'package:invoice_store/backend/services/storage_service.dart';

class ProfileScreen extends StatefulWidget {
  final int totalProducts;
  final int totalInvoices;
  final ValueChanged<String> onProfileUpdated;
  final VoidCallback onLogout;

  const ProfileScreen({
    super.key,
    required this.totalProducts,
    required this.totalInvoices,
    required this.onProfileUpdated,
    required this.onLogout,
  });

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _taglineController = TextEditingController();

  final _currentPassController = TextEditingController();
  final _newPassController = TextEditingController();
  final _confirmPassController = TextEditingController();

  bool _isLoadingProfile = true;
  bool _isSavingProfile = false;
  bool _isSavingPassword = false;

  bool _obscureCurrent = true;
  bool _obscureNew = true;
  bool _obscureConfirm = true;

  String? _profileError;
  String? _passwordError;
  String _loadedEmail = '';

  static const Color _inkDark = Color(0xFF5C3A52);
  static const Color _inkMuted = Color(0xFF8E7A88);
  static const Color _accentRose = Color(0xFFA64468);
  static const Color _borderSoft = Color(0xFFE5D5DD);
  static const Color _cardBorder = Color(0xFFEFE2E8);
  static const Color _lavenderSoft = Color(0xFFEAE4F7);
  static const Color _lavenderText = Color(0xFF5B4B8A);

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    setState(() => _isLoadingProfile = true);
    final data = await StorageService.getUserProfile();
    if (!mounted) return;
    setState(() {
      _nameController.text = data['name'] ?? '';
      _emailController.text = data['email'] ?? '';
      _loadedEmail = _emailController.text;
      _phoneController.text = data['phone'] ?? '';
      _taglineController.text =
          data['tagline'] ?? 'little premium shop • digital apps';
      _isLoadingProfile = false;
    });
  }

  Future<void> _saveProfile() async {
    final fullName = _nameController.text.trim();
    final email = _emailController.text.trim();

    if (fullName.isEmpty || email.isEmpty) {
      setState(() {
        _profileError = 'Nama lengkap dan email wajib diisi.';
      });
      return;
    }

    if (!email.contains('@') || !email.contains('.')) {
      setState(() => _profileError = 'Format email tidak valid.');
      return;
    }

    setState(() {
      _isSavingProfile = true;
      _profileError = null;
    });

    try {
      final emailChangeRequested =
          email.toLowerCase() != _loadedEmail.toLowerCase();
      await StorageService.updateUserProfile(
        fullName: fullName,
        email: email,
        phone: _phoneController.text.trim(),
        tagline: _taglineController.text.trim(),
      );

      widget.onProfileUpdated(fullName);

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: _inkDark,
          content: Text(
            emailChangeRequested
                ? 'Profil tersimpan. Konfirmasi perubahan email melalui inbox.'
                : 'Profil akun berhasil diperbarui!',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _profileError = e.toString().replaceFirst('Exception: ', '');
      });
    } finally {
      if (mounted) setState(() => _isSavingProfile = false);
    }
  }

  Future<void> _changePassword() async {
    final currentPass = _currentPassController.text;
    final newPass = _newPassController.text;
    final confirmPass = _confirmPassController.text;

    if (currentPass.isEmpty || newPass.isEmpty || confirmPass.isEmpty) {
      setState(() => _passwordError = 'Lengkapi seluruh kolom kata sandi.');
      return;
    }

    if (newPass.length < 8) {
      setState(() => _passwordError = 'Kata sandi baru minimal 8 karakter.');
      return;
    }

    if (newPass != confirmPass) {
      setState(
        () => _passwordError = 'Konfirmasi kata sandi baru tidak cocok.',
      );
      return;
    }

    setState(() {
      _isSavingPassword = true;
      _passwordError = null;
    });

    try {
      await StorageService.changeUserPassword(
        currentPassword: currentPass,
        newPassword: newPass,
      );

      if (!mounted) return;
      setState(() {
        _currentPassController.clear();
        _newPassController.clear();
        _confirmPassController.clear();
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          backgroundColor: _inkDark,
          content: Text('Kata sandi akun berhasil diubah!'),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _passwordError = e.toString().replaceFirst('Exception: ', '');
      });
    } finally {
      if (mounted) setState(() => _isSavingPassword = false);
    }
  }

  String get _initials {
    final name = _nameController.text.trim();
    if (name.isEmpty) return 'LS';
    final parts = name.split(RegExp(r'\s+'));
    if (parts.length == 1) {
      return parts.first.substring(0, 1).toUpperCase();
    }
    return '${parts.first[0]}${parts[1][0]}'.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoadingProfile) {
      return const Center(child: CircularProgressIndicator());
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= 900;

        return SingleChildScrollView(
          padding: EdgeInsets.symmetric(
            horizontal: isWide ? 28 : 16,
            vertical: 20,
          ),
          child: isWide
              ? Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(flex: 6, child: _buildFormsColumn(isWide)),
                    const SizedBox(width: 28),
                    SizedBox(width: 370, child: _buildSideSummaryColumn()),
                  ],
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _buildSideSummaryColumn(),
                    const SizedBox(height: 20),
                    _buildFormsColumn(isWide),
                  ],
                ),
        );
      },
    );
  }

  Widget _buildFormsColumn(bool isWide) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Profil akun & toko',
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.bold,
            color: _inkDark,
          ),
        ),
        const SizedBox(height: 2),
        const Text(
          'Kelola data pemilik akun, identitas toko, dan keamanan kata sandi.',
          style: TextStyle(fontSize: 12.5, color: _inkMuted),
        ),
        const SizedBox(height: 18),

        // 01 INFORMASI AKUN & TOKO
        _buildCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    '01 Informasi akun & toko',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: _inkDark,
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 11,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFD9EEDB),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Text(
                      'Terhubung Supabase',
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF235C2B),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              _buildTextField(
                label: 'Nama lengkap pemilik',
                controller: _nameController,
                hint: 'Contoh: Adelia',
                onChanged: (_) => setState(() => _profileError = null),
              ),
              const SizedBox(height: 12),

              if (isWide)
                Row(
                  children: [
                    Expanded(
                      child: _buildTextField(
                        label: 'Email akun terdaftar',
                        controller: _emailController,
                        hint: 'nama@email.com',
                        keyboardType: TextInputType.emailAddress,
                        onChanged: (_) => setState(() => _profileError = null),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _buildTextField(
                        label: 'WhatsApp admin toko (opsional)',
                        controller: _phoneController,
                        hint: 'Contoh: 081234567890',
                        keyboardType: TextInputType.phone,
                        onChanged: (_) => setState(() => _profileError = null),
                      ),
                    ),
                  ],
                )
              else ...[
                _buildTextField(
                  label: 'Email akun terdaftar',
                  controller: _emailController,
                  hint: 'nama@email.com',
                  keyboardType: TextInputType.emailAddress,
                  onChanged: (_) => setState(() => _profileError = null),
                ),
                const SizedBox(height: 12),
                _buildTextField(
                  label: 'WhatsApp admin toko (opsional)',
                  controller: _phoneController,
                  hint: 'Contoh: 081234567890',
                  keyboardType: TextInputType.phone,
                  onChanged: (_) => setState(() => _profileError = null),
                ),
              ],
              const SizedBox(height: 12),

              _buildTextField(
                label: 'Slogan / keterangan toko',
                controller: _taglineController,
                hint: 'little premium shop • digital apps',
                onChanged: (_) => setState(() => _profileError = null),
              ),

              if (_profileError != null) ...[
                const SizedBox(height: 12),
                Text(
                  _profileError!,
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: _accentRose,
                  ),
                ),
              ],
              const SizedBox(height: 18),

              Align(
                alignment: Alignment.centerRight,
                child: ElevatedButton(
                  onPressed: _isSavingProfile ? null : _saveProfile,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _accentRose,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 22,
                      vertical: 13,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: Text(
                    _isSavingProfile
                        ? 'Menyimpan...'
                        : 'Simpan perubahan profil',
                    style: const TextStyle(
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

        // 02 KEAMANAN & KATA SANDI
        _buildCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                '02 Keamanan & kata sandi',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: _inkDark,
                ),
              ),
              const SizedBox(height: 2),
              const Text(
                'Gunakan minimal 8 karakter untuk menjaga keamanan akun toko.',
                style: TextStyle(fontSize: 11.5, color: _inkMuted),
              ),
              const SizedBox(height: 16),

              _buildPasswordField(
                label: 'Kata sandi saat ini',
                controller: _currentPassController,
                hint: 'Masukkan kata sandi lama',
                obscure: _obscureCurrent,
                onToggle: () =>
                    setState(() => _obscureCurrent = !_obscureCurrent),
              ),
              const SizedBox(height: 12),

              if (isWide)
                Row(
                  children: [
                    Expanded(
                      child: _buildPasswordField(
                        label: 'Kata sandi baru',
                        controller: _newPassController,
                        hint: 'Minimal 8 karakter',
                        obscure: _obscureNew,
                        onToggle: () =>
                            setState(() => _obscureNew = !_obscureNew),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _buildPasswordField(
                        label: 'Konfirmasi kata sandi baru',
                        controller: _confirmPassController,
                        hint: 'Ulangi kata sandi baru',
                        obscure: _obscureConfirm,
                        onToggle: () =>
                            setState(() => _obscureConfirm = !_obscureConfirm),
                      ),
                    ),
                  ],
                )
              else ...[
                _buildPasswordField(
                  label: 'Kata sandi baru',
                  controller: _newPassController,
                  hint: 'Minimal 8 karakter',
                  obscure: _obscureNew,
                  onToggle: () => setState(() => _obscureNew = !_obscureNew),
                ),
                const SizedBox(height: 12),
                _buildPasswordField(
                  label: 'Konfirmasi kata sandi baru',
                  controller: _confirmPassController,
                  hint: 'Ulangi kata sandi baru',
                  obscure: _obscureConfirm,
                  onToggle: () =>
                      setState(() => _obscureConfirm = !_obscureConfirm),
                ),
              ],

              if (_passwordError != null) ...[
                const SizedBox(height: 12),
                Text(
                  _passwordError!,
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: _accentRose,
                  ),
                ),
              ],
              const SizedBox(height: 18),

              Align(
                alignment: Alignment.centerRight,
                child: ElevatedButton(
                  onPressed: _isSavingPassword ? null : _changePassword,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _lavenderSoft,
                    foregroundColor: _lavenderText,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 22,
                      vertical: 13,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: Text(
                    _isSavingPassword
                        ? 'Memperbarui...'
                        : 'Perbarui kata sandi',
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildSideSummaryColumn() {
    final displayOwner = _nameController.text.trim().isEmpty
        ? 'Admin Toko'
        : _nameController.text.trim();
    final displayEmail = _emailController.text.trim().isEmpty
        ? '-'
        : _emailController.text.trim();
    final displayTagline = _taglineController.text.trim().isEmpty
        ? 'little premium shop • digital apps'
        : _taglineController.text.trim();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Ringkasan akun',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: _inkDark,
          ),
        ),
        const SizedBox(height: 2),
        const Text(
          'Ringkasan profil akun yang aktif saat ini',
          style: TextStyle(fontSize: 12, color: _inkMuted),
        ),
        const SizedBox(height: 14),

        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: const Color(0xFFF6DCE8),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Container(
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: _inkDark.withValues(alpha: 0.06),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Column(
              children: [
                Container(
                  width: 68,
                  height: 68,
                  decoration: BoxDecoration(
                    color: const Color(0xFFFCE4EC),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: const Color(0xFFF3C6D8),
                      width: 2,
                    ),
                  ),
                  child: Center(
                    child: Text(
                      _initials,
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: _accentRose,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),

                Text(
                  displayOwner,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: _inkDark,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  displayTagline,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 11.5, color: _inkMuted),
                ),
                const SizedBox(height: 10),

                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 16),
                  child: Divider(height: 1, color: Color(0xFFF3E6EC)),
                ),

                _summaryRow('Email', displayEmail),
                const SizedBox(height: 8),
                _summaryRow(
                  'WhatsApp',
                  _phoneController.text.trim().isEmpty
                      ? 'Belum diatur'
                      : _phoneController.text.trim(),
                ),
                const SizedBox(height: 8),
                _summaryRow('Katalog', '${widget.totalProducts} aplikasi'),
                const SizedBox(height: 8),
                _summaryRow('Total invoice', '${widget.totalInvoices} struk'),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),

        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: widget.onLogout,
            icon: const Icon(Icons.logout_rounded, size: 17),
            label: const Text(
              'Keluar dari akun',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
            ),
            style: OutlinedButton.styleFrom(
              backgroundColor: Colors.white,
              foregroundColor: _accentRose,
              side: const BorderSide(color: Color(0xFFE5C4D2)),
              padding: const EdgeInsets.symmetric(vertical: 13),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _summaryRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: const TextStyle(fontSize: 11.5, color: _inkMuted)),
        const SizedBox(width: 10),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.right,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: _inkDark,
            ),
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
        border: Border.all(color: _cardBorder),
      ),
      child: child,
    );
  }

  Widget _buildTextField({
    required String label,
    required TextEditingController controller,
    required String hint,
    TextInputType keyboardType = TextInputType.text,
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
        const SizedBox(height: 5),
        TextField(
          controller: controller,
          keyboardType: keyboardType,
          onChanged: onChanged,
          style: const TextStyle(fontSize: 13, color: _inkDark),
          decoration: _inputDecoration(hint: hint),
        ),
      ],
    );
  }

  Widget _buildPasswordField({
    required String label,
    required TextEditingController controller,
    required String hint,
    required bool obscure,
    required VoidCallback onToggle,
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
        const SizedBox(height: 5),
        TextField(
          controller: controller,
          obscureText: obscure,
          onChanged: (_) {
            if (_passwordError != null) setState(() => _passwordError = null);
          },
          style: const TextStyle(fontSize: 13, color: _inkDark),
          decoration: _inputDecoration(
            hint: hint,
            suffix: TextButton(
              onPressed: onToggle,
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: Text(
                obscure ? 'Tampilkan' : 'Sembunyikan',
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: _accentRose,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  InputDecoration _inputDecoration({required String hint, Widget? suffix}) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(fontSize: 12, color: Color(0xFFBBA8B5)),
      suffixIcon: suffix,
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 13, vertical: 12),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(11),
        borderSide: const BorderSide(color: _borderSoft),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(11),
        borderSide: const BorderSide(color: _accentRose, width: 1.2),
      ),
    );
  }
}
