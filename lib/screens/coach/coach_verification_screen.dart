import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../services/gerak_coach_service.dart';

class CoachVerificationScreen extends StatefulWidget {
  final VoidCallback? onApproved;

  const CoachVerificationScreen({super.key, this.onApproved});

  @override
  State<CoachVerificationScreen> createState() =>
      _CoachVerificationScreenState();
}

class _CoachVerificationScreenState extends State<CoachVerificationScreen> {
  bool _isLoading = true;
  bool _isSubmitting = false;
  String _status = 'pending';
  String? _alasanPenolakan;
  Map<String, dynamic> _coachData = {};

  final _formKey = GlobalKey<FormState>();
  final _namaController = TextEditingController();
  final _tempatLahirController = TextEditingController();
  final _tanggalLahirController = TextEditingController();
  final _noHpController = TextEditingController();
  final _alamatController = TextEditingController();
  final _pendidikanController = TextEditingController();
  final _pengalamanController = TextEditingController();
  final _deskripsiController = TextEditingController();
  String _jenisKelamin = 'L';

  final Set<String> _selectedSpesialisasi = {};

  File? _newFotoProfil;
  File? _newFotoKtp;
  File? _newFileIjazah;
  File? _newFileSertifikat;
  final ImagePicker _imagePicker = ImagePicker();
  static const int _maxBytes = 2 * 1024 * 1024;

  @override
  void initState() {
    super.initState();
    _loadStatus();
  }

  @override
  void dispose() {
    _namaController.dispose();
    _tempatLahirController.dispose();
    _tanggalLahirController.dispose();
    _noHpController.dispose();
    _alamatController.dispose();
    _pendidikanController.dispose();
    _pengalamanController.dispose();
    _deskripsiController.dispose();
    super.dispose();
  }

  Future<void> _loadStatus() async {
    setState(() => _isLoading = true);
    final res = await GerakCoachService.getCoachVerificationStatus();
    if (!mounted) return;

    if (res['success'] == true) {
      final userMap = (res['user'] as Map<String, dynamic>?) ?? {};
      final coach = (userMap['coach_profile'] as Map<String, dynamic>?) ??
          (res['coach'] as Map<String, dynamic>?) ??
          {};
      final status =
          (coach['status_verifikasi'] ?? res['status_verifikasi'] ?? 'pending')
              .toString();

      if (status == 'approved' && widget.onApproved != null) {
        widget.onApproved!();
        return;
      }

      setState(() {
        _status = status;
        _alasanPenolakan =
            (coach['alasan_penolakan'] ?? res['alasan_penolakan'])?.toString();
        _coachData = coach;

        _namaController.text =
            (coach['nama'] ?? userMap['nama_lengkap'] ?? '').toString();
        _jenisKelamin =
            (coach['jenis_kelamin'] ?? userMap['jenis_kelamin'] ?? 'L')
                .toString();
        _tempatLahirController.text =
            (coach['tempat_lahir'] ?? '').toString();
        final rawTgl = (coach['tanggal_lahir'] ?? '').toString();
        _tanggalLahirController.text =
            rawTgl.length >= 10 ? rawTgl.substring(0, 10) : rawTgl;
        _noHpController.text = (coach['no_hp'] ?? '').toString();
        _alamatController.text = (coach['alamat'] ?? '').toString();
        _pendidikanController.text =
            (coach['pendidikan_terakhir'] ?? '').toString();
        _pengalamanController.text =
            (coach['lama_pengalaman'] ?? '').toString();
        _deskripsiController.text =
            (coach['deskripsi_pengalaman'] ?? coach['bio'] ?? '').toString();

        _selectedSpesialisasi.clear();
        if (coach['spesialisasi_list'] is List) {
          for (final item in (coach['spesialisasi_list'] as List)) {
            _selectedSpesialisasi.add(item.toString());
          }
        } else {
          final rawSp = (coach['spesialisasi'] ?? '').toString();
          if (rawSp.isNotEmpty) {
            for (final item in rawSp.split(',')) {
              final trimmed = item.trim();
              if (trimmed.isNotEmpty) _selectedSpesialisasi.add(trimmed);
            }
          }
        }
        _isLoading = false;
      });
    } else {
      setState(() => _isLoading = false);
      _showSnack(
        res['message']?.toString() ?? 'Gagal memuat status verifikasi',
        isError: true,
      );
    }
  }

  Future<void> _pilihFotoBaru() async {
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
      setState(() => _newFotoProfil = file);
    }
  }

  Future<void> _pilihDokumenBaru(String tipe) async {
    final picked = await _imagePicker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 85,
      maxWidth: 1600,
    );
    if (picked != null) {
      final file = File(picked.path);
      if (file.lengthSync() > _maxBytes) {
        _showSnack('Ukuran file maksimal 2 MB (JPG/JPEG/PNG).', isError: true);
        return;
      }
      setState(() {
        if (tipe == 'ktp') _newFotoKtp = file;
        if (tipe == 'ijazah') _newFileIjazah = file;
        if (tipe == 'sertifikat') _newFileSertifikat = file;
      });
    }
  }

  Future<void> _kirimPengajuanUlang() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedSpesialisasi.isEmpty) {
      _showSnack('Pilih minimal satu spesialisasi.', isError: true);
      return;
    }

    setState(() => _isSubmitting = true);

    final res = await GerakCoachService.resubmitCoach(
      namaLengkap: _namaController.text.trim(),
      jenisKelamin: _jenisKelamin,
      tempatLahir: _tempatLahirController.text.trim(),
      tanggalLahir: _tanggalLahirController.text.trim(),
      noHp: _noHpController.text.trim(),
      alamat: _alamatController.text.trim(),
      spesialisasi: _selectedSpesialisasi.toList(),
      pendidikanTerakhir: _pendidikanController.text.trim(),
      lamaPengalaman: _pengalamanController.text.trim(),
      deskripsiPengalaman: _deskripsiController.text.trim(),
      fotoProfil: _newFotoProfil,
      fotoKtp: _newFotoKtp,
      fileIjazah: _newFileIjazah,
      fileSertifikat: _newFileSertifikat,
    );

    if (!mounted) return;
    setState(() => _isSubmitting = false);

    if (res['success'] == true) {
      _showSnack(
        'Pengajuan ulang berhasil dikirim! Status kembali menjadi Menunggu Verifikasi.',
      );
      _newFotoProfil = null;
      _newFotoKtp = null;
      _newFileIjazah = null;
      _newFileSertifikat = null;
      await _loadStatus();
    } else {
      _showSnack(
        res['message']?.toString() ?? 'Gagal mengirim pengajuan ulang',
        isError: true,
      );
    }
  }

  void _showSnack(String msg, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: isError ? Colors.red.shade600 : const Color(0xFF10B981),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    const brandBlue = Color(0xFF2F6FED);

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: const Text(
          'Status Verifikasi Pelatih',
          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17),
        ),
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF1E293B),
        elevation: 0.5,
        actions: [
          IconButton(
            onPressed: _loadStatus,
            tooltip: 'Perbarui Status',
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _loadStatus,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (_status == 'approved') ...[
                      _buildStatusBanner(
                        icon: Icons.verified_rounded,
                        color: const Color(0xFF10B981),
                        bgColor: const Color(0xFFECFDF5),
                        title: 'Akun Pelatih Terverifikasi!',
                        subtitle:
                            'Selamat! Pendaftaran pelatih kamu sudah disetujui Admin. Silakan muat ulang atau masuk ke Dashboard Pelatih.',
                      ),
                    ] else if (_status == 'rejected') ...[
                      _buildStatusBanner(
                        icon: Icons.error_outline_rounded,
                        color: Colors.red.shade700,
                        bgColor: const Color(0xFFFEF2F2),
                        title: 'Pendaftaran Pelatih Ditolak',
                        subtitle: _alasanPenolakan != null &&
                                _alasanPenolakan!.isNotEmpty
                            ? 'Alasan Admin: $_alasanPenolakan'
                            : 'Silakan perbaiki data dan unggah ulang dokumen yang diminta di bawah ini.',
                      ),
                      const SizedBox(height: 16),
                      _buildResubmitForm(brandBlue),
                    ] else ...[
                      _buildStatusBanner(
                        icon: Icons.hourglass_top_rounded,
                        color: const Color(0xFFD97706),
                        bgColor: const Color(0xFFFFFBEB),
                        title: 'Menunggu Verifikasi Admin',
                        subtitle:
                            'Berkas dan kualifikasi kamu sedang ditinjau oleh Admin GERAK. Tarik layar ke bawah untuk mengecek pembaruan status secara berkala.',
                      ),
                      const SizedBox(height: 16),
                      _buildSummaryCard(),
                    ],
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildStatusBanner({
    required IconData icon,
    required Color color,
    required Color bgColor,
    required String title,
    required String subtitle,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withAlpha(76)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 30),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 15,
                    color: color,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  subtitle,
                  style: TextStyle(
                    fontSize: 12.5,
                    color: color.withAlpha(230),
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryCard() {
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
          const Text(
            'Ringkasan Data Terkirim',
            style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
          ),
          const Divider(height: 22),
          _infoRow('Nama', _coachData['nama']?.toString() ?? '-'),
          _infoRow(
            'Spesialisasi',
            _coachData['spesialisasi']?.toString() ?? '-',
          ),
          _infoRow(
            'Pendidikan',
            _coachData['pendidikan_terakhir']?.toString() ?? '-',
          ),
          _infoRow(
            'Pengalaman',
            _coachData['lama_pengalaman']?.toString() ?? '-',
          ),
          _infoRow('No. HP', _coachData['no_hp']?.toString() ?? '-'),
          _infoRow('Alamat', _coachData['alamat']?.toString() ?? '-'),
        ],
      ),
    );
  }

  Widget _infoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 110,
            child: Text(
              label,
              style: const TextStyle(fontSize: 12, color: Color(0xFF64748B)),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: Color(0xFF1E293B),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildResubmitForm(Color brandBlue) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Perbaiki Data & Ajukan Ulang',
              style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
            ),
            const SizedBox(height: 4),
            const Text(
              'Perbarui data yang kurang sesuai. Unggah ulang file hanya pada dokumen yang ingin diganti (maks. 2 MB).',
              style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _namaController,
              decoration: const InputDecoration(
                labelText: 'Nama Lengkap',
                border: OutlineInputBorder(),
              ),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Nama wajib diisi' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _noHpController,
              decoration: const InputDecoration(
                labelText: 'Nomor HP / WhatsApp',
                border: OutlineInputBorder(),
              ),
              validator: (v) =>
                  (v == null || v.trim().length < 10) ? 'No. HP tidak valid' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _alamatController,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: 'Alamat Lengkap',
                border: OutlineInputBorder(),
              ),
              validator: (v) => (v == null || v.trim().length < 8)
                  ? 'Alamat minimal 8 karakter'
                  : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _pendidikanController,
              decoration: const InputDecoration(
                labelText: 'Pendidikan Terakhir',
                border: OutlineInputBorder(),
              ),
              validator: (v) => (v == null || v.trim().isEmpty)
                  ? 'Pendidikan wajib diisi'
                  : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _pengalamanController,
              decoration: const InputDecoration(
                labelText: 'Lama Pengalaman',
                border: OutlineInputBorder(),
              ),
              validator: (v) => (v == null || v.trim().isEmpty)
                  ? 'Pengalaman wajib diisi'
                  : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _deskripsiController,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Deskripsi Pengalaman',
                border: OutlineInputBorder(),
              ),
              validator: (v) => (v == null || v.trim().length < 10)
                  ? 'Minimal 10 karakter'
                  : null,
            ),
            const SizedBox(height: 14),
            const Text(
              'Spesialisasi',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: GerakCoachService.opsiSpesialisasi.map((sp) {
                final active = _selectedSpesialisasi.contains(sp);
                return FilterChip(
                  label: Text(sp, style: const TextStyle(fontSize: 12)),
                  selected: active,
                  onSelected: (val) {
                    setState(() {
                      if (val) {
                        _selectedSpesialisasi.add(sp);
                      } else {
                        _selectedSpesialisasi.remove(sp);
                      }
                    });
                  },
                );
              }).toList(),
            ),
            const SizedBox(height: 16),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.photo_camera_rounded),
              title: const Text(
                'Ganti Foto Profil (Opsional)',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
              ),
              subtitle: Text(
                _newFotoProfil != null
                    ? _newFotoProfil!.path.split(Platform.pathSeparator).last
                    : 'Gunakan foto sebelumnya',
              ),
              trailing: TextButton(
                onPressed: _pilihFotoBaru,
                child: const Text('Pilih'),
              ),
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.badge_rounded),
              title: const Text(
                'Ganti Foto KTP (Opsional)',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
              ),
              subtitle: Text(
                _newFotoKtp != null
                    ? _newFotoKtp!.path.split(Platform.pathSeparator).last
                    : 'Gunakan file KTP sebelumnya',
              ),
              trailing: TextButton(
                onPressed: () => _pilihDokumenBaru('ktp'),
                child: const Text('Pilih'),
              ),
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.school_rounded),
              title: const Text(
                'Ganti Foto/Scan Ijazah (Opsional)',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
              ),
              subtitle: Text(
                _newFileIjazah != null
                    ? _newFileIjazah!.path.split(Platform.pathSeparator).last
                    : 'Gunakan file Ijazah sebelumnya',
              ),
              trailing: TextButton(
                onPressed: () => _pilihDokumenBaru('ijazah'),
                child: const Text('Pilih'),
              ),
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.workspace_premium_rounded),
              title: const Text(
                'Ganti Sertifikat Pelatih (Opsional)',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
              ),
              subtitle: Text(
                _newFileSertifikat != null
                    ? _newFileSertifikat!.path.split(Platform.pathSeparator).last
                    : 'Gunakan sertifikat sebelumnya',
              ),
              trailing: TextButton(
                onPressed: () => _pilihDokumenBaru('sertifikat'),
                child: const Text('Pilih'),
              ),
            ),
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                onPressed: _isSubmitting ? null : _kirimPengajuanUlang,
                style: ElevatedButton.styleFrom(
                  backgroundColor: brandBlue,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: _isSubmitting
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.5,
                          color: Colors.white,
                        ),
                      )
                    : const Text(
                        'Kirim Pengajuan Ulang',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 14,
                        ),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}