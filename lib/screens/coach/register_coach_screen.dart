import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../services/gerak_coach_service.dart';
import 'coach_verification_screen.dart';

class RegisterCoachScreen extends StatefulWidget {
  const RegisterCoachScreen({super.key});

  @override
  State<RegisterCoachScreen> createState() => _RegisterCoachScreenState();
}

class _RegisterCoachScreenState extends State<RegisterCoachScreen> {
  final _formKey = GlobalKey<FormState>();

  final _namaController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _passwordConfirmController = TextEditingController();
  final _tempatLahirController = TextEditingController();
  final _tanggalLahirController = TextEditingController();
  final _noHpController = TextEditingController();
  final _alamatController = TextEditingController();
  final _pendidikanController = TextEditingController();
  final _pengalamanController = TextEditingController();
  final _deskripsiController = TextEditingController();

  String _jenisKelamin = 'L';
  bool _obscurePass = true;
  bool _obscureConfirm = true;
  bool _isSubmitting = false;

  final Set<String> _selectedSpesialisasi = {'Pelatih Olahraga Kebugaran'};

  File? _fotoProfil;
  File? _fotoKtp;
  File? _fileIjazah;
  File? _fileSertifikat;

  final ImagePicker _imagePicker = ImagePicker();
  static const int _maxBytes = 2 * 1024 * 1024;

  @override
  void dispose() {
    _namaController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _passwordConfirmController.dispose();
    _tempatLahirController.dispose();
    _tanggalLahirController.dispose();
    _noHpController.dispose();
    _alamatController.dispose();
    _pendidikanController.dispose();
    _pengalamanController.dispose();
    _deskripsiController.dispose();
    super.dispose();
  }

  Future<void> _pilihTanggalLahir() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime(now.year - 25, 1, 1),
      firstDate: DateTime(1955),
      lastDate: DateTime(now.year - 17, now.month, now.day),
    );
    if (picked != null) {
      final y = picked.year.toString().padLeft(4, '0');
      final m = picked.month.toString().padLeft(2, '0');
      final d = picked.day.toString().padLeft(2, '0');
      setState(() {
        _tanggalLahirController.text = '$y-$m-$d';
      });
    }
  }

  Future<void> _pilihFotoProfil() async {
    final picked = await _imagePicker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 75,
      maxWidth: 1080,
    );
    if (picked != null) {
      final file = File(picked.path);
      if (file.lengthSync() > _maxBytes) {
        _showSnack('Ukuran foto profil maksimal 2 MB.', isError: true);
        return;
      }
      setState(() => _fotoProfil = file);
    }
  }

  Future<void> _pilihDokumen(String tipe) async {
    final picked = await _imagePicker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 85,
      maxWidth: 1600,
    );
    if (picked != null) {
      final file = File(picked.path);
      if (file.lengthSync() > _maxBytes) {
        _showSnack(
          'Ukuran file dokumen maksimal 2 MB (JPG/JPEG/PNG).',
          isError: true,
        );
        return;
      }
      setState(() {
        if (tipe == 'ktp') _fotoKtp = file;
        if (tipe == 'ijazah') _fileIjazah = file;
        if (tipe == 'sertifikat') _fileSertifikat = file;
      });
    }
  }

  void _showSnack(String message, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.red.shade600 : const Color(0xFF10B981),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    if (_selectedSpesialisasi.isEmpty) {
      _showSnack('Pilih minimal satu spesialisasi kepelatihan.', isError: true);
      return;
    }
    if (_fotoProfil == null) {
      _showSnack('Foto profil pelatih wajib diunggah.', isError: true);
      return;
    }
    if (_fotoKtp == null) {
      _showSnack('Foto KTP wajib diunggah untuk verifikasi.', isError: true);
      return;
    }
    if (_fileIjazah == null) {
      _showSnack(
        'Foto/Scan Ijazah pendidikan terakhir wajib diunggah.',
        isError: true,
      );
      return;
    }

    setState(() => _isSubmitting = true);

    final res = await GerakCoachService.registerCoach(
      namaLengkap: _namaController.text.trim(),
      email: _emailController.text.trim(),
      password: _passwordController.text,
      passwordConfirmation: _passwordConfirmController.text,
      jenisKelamin: _jenisKelamin,
      tempatLahir: _tempatLahirController.text.trim(),
      tanggalLahir: _tanggalLahirController.text.trim(),
      noHp: _noHpController.text.trim(),
      alamat: _alamatController.text.trim(),
      spesialisasi: _selectedSpesialisasi.toList(),
      pendidikanTerakhir: _pendidikanController.text.trim(),
      lamaPengalaman: _pengalamanController.text.trim(),
      deskripsiPengalaman: _deskripsiController.text.trim(),
      fotoProfil: _fotoProfil!,
      fotoKtp: _fotoKtp!,
      fileIjazah: _fileIjazah!,
      fileSertifikat: _fileSertifikat,
    );

    if (!mounted) return;
    setState(() => _isSubmitting = false);

    if (res['success'] == true) {
      final token = res['token']?.toString();
      if (token != null && token.isNotEmpty) {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('token', token);
      }

      _showSnack(
        'Pendaftaran Pelatih berhasil dikirim! Menunggu verifikasi Admin.',
      );

      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const CoachVerificationScreen()),
      );
    } else {
      _showSnack(
        res['message']?.toString() ?? 'Pendaftaran gagal.',
        isError: true,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    const brandBlue = Color(0xFF2F6FED);

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: const Text(
          'Daftar Sebagai Pelatih',
          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17),
        ),
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF1E293B),
        elevation: 0.5,
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF2F6FED), Color(0xFF1E4FCC)],
                    ),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Row(
                    children: [
                      Icon(
                        Icons.verified_user_rounded,
                        color: Colors.white,
                        size: 32,
                      ),
                      SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Verifikasi Pelatih GERAK',
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w800,
                                fontSize: 15,
                              ),
                            ),
                            SizedBox(height: 4),
                            Text(
                              'Lengkapi biodata, kualifikasi, dan foto dokumen resmi (JPG/PNG maks. 2 MB) agar akun pelatihmu dapat disetujui Admin.',
                              style: TextStyle(
                                color: Colors.white70,
                                fontSize: 12,
                                height: 1.35,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                _buildCard(
                  title: '1. Foto Profil Publik',
                  child: Center(
                    child: Column(
                      children: [
                        GestureDetector(
                          onTap: _pilihFotoProfil,
                          child: CircleAvatar(
                            radius: 46,
                            backgroundColor: const Color(0x1A2F6FED),
                            backgroundImage: _fotoProfil != null
                                ? FileImage(_fotoProfil!)
                                : null,
                            child: _fotoProfil == null
                                ? const Icon(
                                    Icons.camera_alt_rounded,
                                    size: 30,
                                    color: brandBlue,
                                  )
                                : null,
                          ),
                        ),
                        const SizedBox(height: 8),
                        TextButton.icon(
                          onPressed: _pilihFotoProfil,
                          icon: const Icon(Icons.upload_rounded, size: 18),
                          label: Text(
                            _fotoProfil == null
                                ? 'Unggah Foto Profil (Wajib)'
                                : 'Ganti Foto Profil',
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                _buildCard(
                  title: '2. Akun & Biodata Pribadi',
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildTextField(
                        controller: _namaController,
                        label: 'Nama Lengkap',
                        hint: 'Contoh: Budi Santoso',
                        validator: (v) => (v == null || v.trim().isEmpty)
                            ? 'Nama lengkap wajib diisi'
                            : null,
                      ),
                      const SizedBox(height: 12),
                      _buildTextField(
                        controller: _emailController,
                        label: 'Email Aktif',
                        hint: 'coach@email.com',
                        keyboardType: TextInputType.emailAddress,
                        validator: (v) => (v == null || !v.contains('@'))
                            ? 'Masukkan email yang valid'
                            : null,
                      ),
                      const SizedBox(height: 12),
                      _buildTextField(
                        controller: _passwordController,
                        label: 'Kata Sandi',
                        hint: 'Minimal 8 karakter',
                        obscureText: _obscurePass,
                        suffixIcon: IconButton(
                          icon: Icon(
                            _obscurePass
                                ? Icons.visibility_off
                                : Icons.visibility,
                            size: 20,
                          ),
                          onPressed: () =>
                              setState(() => _obscurePass = !_obscurePass),
                        ),
                        validator: (v) => (v == null || v.length < 8)
                            ? 'Kata sandi minimal 8 karakter'
                            : null,
                      ),
                      const SizedBox(height: 12),
                      _buildTextField(
                        controller: _passwordConfirmController,
                        label: 'Konfirmasi Kata Sandi',
                        hint: 'Ulangi kata sandi',
                        obscureText: _obscureConfirm,
                        suffixIcon: IconButton(
                          icon: Icon(
                            _obscureConfirm
                                ? Icons.visibility_off
                                : Icons.visibility,
                            size: 20,
                          ),
                          onPressed: () => setState(
                            () => _obscureConfirm = !_obscureConfirm,
                          ),
                        ),
                        validator: (v) => v != _passwordController.text
                            ? 'Konfirmasi kata sandi tidak cocok'
                            : null,
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'Jenis Kelamin',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          Expanded(
                            child: _buildGenderOption(
                              label: 'Laki-laki',
                              value: 'L',
                              brandBlue: brandBlue,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: _buildGenderOption(
                              label: 'Perempuan',
                              value: 'P',
                              brandBlue: brandBlue,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: _buildTextField(
                              controller: _tempatLahirController,
                              label: 'Tempat Lahir',
                              hint: 'Jember',
                              validator: (v) => (v == null || v.trim().isEmpty)
                                  ? 'Wajib diisi'
                                  : null,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: _buildTextField(
                              controller: _tanggalLahirController,
                              label: 'Tanggal Lahir',
                              hint: 'YYYY-MM-DD',
                              readOnly: true,
                              onTap: _pilihTanggalLahir,
                              suffixIcon: const Icon(
                                Icons.calendar_today_rounded,
                                size: 18,
                              ),
                              validator: (v) => (v == null || v.trim().isEmpty)
                                  ? 'Wajib diisi'
                                  : null,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      _buildTextField(
                        controller: _noHpController,
                        label: 'Nomor WhatsApp / HP Aktif',
                        hint: '081234567890',
                        keyboardType: TextInputType.phone,
                        validator: (v) => (v == null || v.trim().length < 10)
                            ? 'Format Nomor HP tidak valid'
                            : null,
                      ),
                      const SizedBox(height: 12),
                      _buildTextField(
                        controller: _alamatController,
                        label: 'Alamat Domisili Lengkap',
                        hint: 'Jl. Kalimantan No. 37, Sumbersari, Jember',
                        maxLines: 2,
                        validator: (v) => (v == null || v.trim().length < 8)
                            ? 'Alamat minimal 8 karakter'
                            : null,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                _buildCard(
                  title: '3. Kualifikasi & Spesialisasi Kepelatihan',
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Pilih Spesialisasi (Bisa lebih dari satu)',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: GerakCoachService.opsiSpesialisasi.map((item) {
                          final selected = _selectedSpesialisasi.contains(item);
                          return FilterChip(
                            label: Text(
                              item,
                              style: const TextStyle(fontSize: 12),
                            ),
                            selected: selected,
                            selectedColor: const Color(0x262F6FED),
                            checkmarkColor: brandBlue,
                            onSelected: (val) {
                              setState(() {
                                if (val) {
                                  _selectedSpesialisasi.add(item);
                                } else {
                                  _selectedSpesialisasi.remove(item);
                                }
                              });
                            },
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 14),
                      _buildTextField(
                        controller: _pendidikanController,
                        label: 'Pendidikan Terakhir',
                        hint: 'Contoh: S1 Pendidikan Kepelatihan Olahraga',
                        validator: (v) => (v == null || v.trim().isEmpty)
                            ? 'Pendidikan terakhir wajib diisi'
                            : null,
                      ),
                      const SizedBox(height: 12),
                      _buildTextField(
                        controller: _pengalamanController,
                        label: 'Lama Pengalaman Melatih',
                        hint: 'Contoh: 3 Tahun sebagai Personal Trainer',
                        validator: (v) => (v == null || v.trim().isEmpty)
                            ? 'Lama pengalaman wajib diisi'
                            : null,
                      ),
                      const SizedBox(height: 12),
                      _buildTextField(
                        controller: _deskripsiController,
                        label: 'Deskripsi Pengalaman & Metode Melatih',
                        hint:
                            'Jelaskan pengalaman melatih, pendekatan program diet/olahraga, dan pencapaian klien...',
                        maxLines: 4,
                        validator: (v) => (v == null || v.trim().length < 10)
                            ? 'Tuliskan deskripsi pengalaman minimal 10 karakter'
                            : null,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                _buildCard(
                  title:
                      '4. Unggah Dokumen Verifikasi (JPG, JPEG, PNG maks. 2 MB)',
                  child: Column(
                    children: [
                      _buildDocTile(
                        title: 'Foto Kartu Tanda Penduduk (KTP)',
                        subtitle: 'Wajib untuk validasi identitas resmi',
                        file: _fotoKtp,
                        isRequired: true,
                        onTap: () => _pilihDokumen('ktp'),
                      ),
                      const Divider(height: 20),
                      _buildDocTile(
                        title: 'Foto / Scan Ijazah Pendidikan Terakhir',
                        subtitle: 'Wajib sesuai pendidikan yang dicantumkan',
                        file: _fileIjazah,
                        isRequired: true,
                        onTap: () => _pilihDokumen('ijazah'),
                      ),
                      const Divider(height: 20),
                      _buildDocTile(
                        title: 'Sertifikat / Lisensi Pelatih (Opsional)',
                        subtitle:
                            'Menampilkan lencana "Tersertifikasi" di profil publik',
                        file: _fileSertifikat,
                        isRequired: false,
                        onTap: () => _pilihDokumen('sertifikat'),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 22),
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton(
                    onPressed: _isSubmitting ? null : _submit,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: brandBlue,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      elevation: 0,
                    ),
                    child: _isSubmitting
                        ? const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.5,
                              color: Colors.white,
                            ),
                          )
                        : const Text(
                            'Kirim Pendaftaran & Ajukan Verifikasi',
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 14,
                            ),
                          ),
                  ),
                ),
                const SizedBox(height: 24),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildGenderOption({
    required String label,
    required String value,
    required Color brandBlue,
  }) {
    final selected = _jenisKelamin == value;
    return InkWell(
      onTap: () => setState(() => _jenisKelamin = value),
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 12),
        decoration: BoxDecoration(
          color: selected ? const Color(0x142F6FED) : const Color(0xFFF8FAFC),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? brandBlue : const Color(0xFFE2E8F0),
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              selected
                  ? Icons.radio_button_checked_rounded
                  : Icons.radio_button_off_rounded,
              size: 18,
              color: selected ? brandBlue : const Color(0xFF94A3B8),
            ),
            const SizedBox(width: 8),
            Text(
              label,
              style: TextStyle(
                fontSize: 13,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                color: selected ? brandBlue : const Color(0xFF334155),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCard({required String title, required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 14,
              color: Color(0xFF1E293B),
            ),
          ),
          const SizedBox(height: 14),
          child,
        ],
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required String hint,
    TextInputType keyboardType = TextInputType.text,
    bool obscureText = false,
    bool readOnly = false,
    int maxLines = 1,
    VoidCallback? onTap,
    Widget? suffixIcon,
    String? Function(String?)? validator,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: Color(0xFF334155),
          ),
        ),
        const SizedBox(height: 6),
        TextFormField(
          controller: controller,
          keyboardType: keyboardType,
          obscureText: obscureText,
          readOnly: readOnly,
          maxLines: maxLines,
          onTap: onTap,
          validator: validator,
          style: const TextStyle(fontSize: 13),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: const TextStyle(fontSize: 12, color: Color(0xFF94A3B8)),
            suffixIcon: suffixIcon,
            filled: true,
            fillColor: const Color(0xFFF8FAFC),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 12,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(
                color: Color(0xFF2F6FED),
                width: 1.5,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildDocTile({
    required String title,
    required String subtitle,
    required File? file,
    required bool isRequired,
    required VoidCallback onTap,
  }) {
    final fileName = file?.path.split(Platform.pathSeparator).last;
    return Row(
      children: [
        Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: file != null
                ? const Color(0x1F10B981)
                : const Color(0xFFF1F5F9),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(
            file != null
                ? Icons.check_circle_rounded
                : Icons.upload_file_rounded,
            color: file != null
                ? const Color(0xFF10B981)
                : const Color(0xFF64748B),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Flexible(
                    child: Text(
                      title,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                      ),
                    ),
                  ),
                  if (isRequired)
                    const Text(
                      ' *',
                      style: TextStyle(
                        color: Colors.red,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 2),
              Text(
                fileName ?? subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11,
                  color: file != null
                      ? const Color(0xFF059669)
                      : const Color(0xFF64748B),
                  fontWeight:
                      file != null ? FontWeight.w600 : FontWeight.normal,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        OutlinedButton(
          onPressed: onTap,
          style: OutlinedButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
          child: Text(
            file != null ? 'Ganti' : 'Pilih Foto',
            style: const TextStyle(fontSize: 12),
          ),
        ),
      ],
    );
  }
}