import 'package:flutter/material.dart';
import '../../services/gerak_coach_service.dart';
import 'coach_detail_screen.dart';

class UserCoachHubScreen extends StatefulWidget {
  const UserCoachHubScreen({super.key});

  @override
  State<UserCoachHubScreen> createState() => _UserCoachHubScreenState();
}

class _UserCoachHubScreenState extends State<UserCoachHubScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  bool _isLoading = true;
  bool _isSubmitting = false;

  Map<String, dynamic>? _programAktif;
  List _riwayatProgram = [];
  List _rekomOlahraga = [];
  List _rekomMakanan = [];
  List _allCoaches = [];

  String _searchQuery = '';
  String _selectedSpesialisasi = 'Semua';

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _loadAll();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadAll() async {
    setState(() => _isLoading = true);

    final results = await Future.wait([
      GerakCoachService.getRekomendasiDariCoach(),
      GerakCoachService.getCoachesForUser(),
    ]);

    if (!mounted) return;

    final rekomRes = results[0];
    final coachRes = results[1];

    setState(() {
      if (rekomRes['success'] == true && rekomRes['data'] is Map) {
        final data = rekomRes['data'] as Map<String, dynamic>;
        final rawRiwayat = data['riwayat_program'];
        final rawOlahraga = data['rekomendasi_olahraga'];
        final rawMakanan = data['rekomendasi_makanan'];

        _programAktif = data['program_aktif'] is Map
            ? Map<String, dynamic>.from(data['program_aktif'] as Map)
            : null;
        _riwayatProgram = (rawRiwayat is List ? rawRiwayat : [])
            .map((e) => Map<String, dynamic>.from(e as Map))
            .toList();
        _rekomOlahraga = (rawOlahraga is List ? rawOlahraga : [])
            .map((e) => Map<String, dynamic>.from(e as Map))
            .toList();
        _rekomMakanan = (rawMakanan is List ? rawMakanan : [])
            .map((e) => Map<String, dynamic>.from(e as Map))
            .toList();
      }

      if (coachRes['success'] == true && coachRes['data'] is List) {
        _allCoaches = (coachRes['data'] as List)
            .map((e) => Map<String, dynamic>.from(e as Map))
            .toList();
      }

      _isLoading = false;
    });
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

  Future<void> _selesaikanProgram(int relasiId, String namaCoach) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text(
          'Selesaikan Program?',
          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
        ),
        content: Text(
          'Tandai program pendampingan bersama Pelatih $namaCoach sebagai selesai? Setelah selesai, kamu dapat langsung memberikan rating dan ulasan.',
          style: const TextStyle(fontSize: 13, height: 1.4),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF10B981),
              foregroundColor: Colors.white,
            ),
            child: const Text('Ya, Program Selesai'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    setState(() => _isSubmitting = true);
    final res = await GerakCoachService.selesaikanProgram(relasiId);
    if (!mounted) return;
    setState(() => _isSubmitting = false);

    _showSnack(
      res['message']?.toString() ?? '',
      isError: res['success'] != true,
    );
    if (res['success'] == true) {
      await _loadAll();
      if (mounted) {
        _bukaModalUlasan(relasiId: relasiId, namaCoach: namaCoach);
      }
    }
  }

  Future<void> _bukaModalUlasan({
    int? relasiId,
    int? ulasanId,
    required String namaCoach,
    int initialRating = 5,
    String initialUlasan = '',
  }) async {
    int selectedRating = initialRating;
    final ulasanCtrl = TextEditingController(text: initialUlasan);
    final isEdit = ulasanId != null;

    final confirmed = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            return Padding(
              padding: EdgeInsets.only(
                left: 20,
                right: 20,
                top: 20,
                bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    isEdit ? 'Edit Rating & Ulasan' : 'Beri Rating & Ulasan',
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Penilaian untuk Pelatih $namaCoach',
                    style: const TextStyle(
                      fontSize: 12,
                      color: Color(0xFF64748B),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(5, (idx) {
                      final star = idx + 1;
                      return IconButton(
                        onPressed: () =>
                            setModalState(() => selectedRating = star),
                        iconSize: 36,
                        icon: Icon(
                          star <= selectedRating
                              ? Icons.star_rounded
                              : Icons.star_outline_rounded,
                          color: const Color(0xFFF59E0B),
                        ),
                      );
                    }),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: ulasanCtrl,
                    maxLines: 3,
                    style: const TextStyle(fontSize: 13),
                    decoration: InputDecoration(
                      labelText: 'Ulasan Pengalaman Latihan (Opsional)',
                      hintText:
                          'Tuliskan kesanmu selama didampingi pelatih...',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton(
                      onPressed: () => Navigator.pop(ctx, true),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF2F6FED),
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: Text(
                        isEdit
                            ? 'Simpan Perubahan'
                            : 'Kirim Rating & Ulasan',
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );

    if (confirmed != true) return;

    setState(() => _isSubmitting = true);
    final res = isEdit
        ? await GerakCoachService.updateUlasan(
            ulasanId: ulasanId,
            rating: selectedRating,
            ulasan: ulasanCtrl.text,
          )
        : await GerakCoachService.storeUlasanProgram(
            relasiId: relasiId!,
            rating: selectedRating,
            ulasan: ulasanCtrl.text,
          );

    if (!mounted) return;
    setState(() => _isSubmitting = false);
    _showSnack(
      res['message']?.toString() ?? '',
      isError: res['success'] != true,
    );
    if (res['success'] == true) {
      await _loadAll();
    }
  }

  Future<void> _hapusUlasan(int ulasanId) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text(
          'Hapus Ulasan?',
          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
        ),
        content: const Text('Yakin ingin menghapus ulasan ini?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red.shade600,
              foregroundColor: Colors.white,
            ),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (ok != true) return;

    setState(() => _isSubmitting = true);
    final res = await GerakCoachService.destroyUlasan(ulasanId);
    if (!mounted) return;
    setState(() => _isSubmitting = false);
    _showSnack(
      res['message']?.toString() ?? '',
      isError: res['success'] != true,
    );
    if (res['success'] == true) {
      await _loadAll();
    }
  }

  Future<void> _responsJadwal(int rekomId, String aksi) async {
    setState(() => _isSubmitting = true);
    final res = await GerakCoachService.responsRekomendasiOlahraga(
      rekomendasiId: rekomId,
      aksi: aksi,
    );
    if (!mounted) return;
    setState(() => _isSubmitting = false);
    _showSnack(
      res['message']?.toString() ?? '',
      isError: res['success'] != true,
    );
    if (res['success'] == true) {
      await _loadAll();
    }
  }

  @override
  Widget build(BuildContext context) {
    const brandBlue = Color(0xFF2F6FED);

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: const Text(
          'Pendampingan Pelatih',
          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17),
        ),
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF1E293B),
        elevation: 0.5,
        bottom: TabBar(
          controller: _tabController,
          labelColor: brandBlue,
          unselectedLabelColor: const Color(0xFF64748B),
          indicatorColor: brandBlue,
          labelStyle: const TextStyle(
            fontWeight: FontWeight.w800,
            fontSize: 12.5,
          ),
          tabs: const [
            Tab(text: 'Program Saya'),
            Tab(text: 'Cari Pelatih'),
            Tab(text: 'Rekomendasi'),
          ],
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : TabBarView(
              controller: _tabController,
              children: [
                _buildTabProgramSaya(brandBlue),
                _buildTabCariPelatih(brandBlue),
                _buildTabRekomendasi(brandBlue),
              ],
            ),
    );
  }

  Widget _buildTabProgramSaya(Color brandBlue) {
    final activeCoach = _programAktif?['coach'] as Map<String, dynamic>?;
    final activeStatus = _programAktif?['status']?.toString();
    final activeRelasiId = _programAktif?['relasi_id'] as int?;

    return RefreshIndicator(
      onRefresh: _loadAll,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text(
            'Pendampingan Saat Ini',
            style: TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 14,
              color: Color(0xFF1E293B),
            ),
          ),
          const SizedBox(height: 10),
          if (activeCoach != null && activeRelasiId != null)
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      CircleAvatar(
                        radius: 26,
                        backgroundColor: const Color(0x1A2F6FED),
                        backgroundImage: (activeCoach['foto_profil'] != null &&
                                activeCoach['foto_profil']
                                    .toString()
                                    .isNotEmpty)
                            ? NetworkImage(
                                activeCoach['foto_profil'].toString(),
                              )
                            : null,
                        child: (activeCoach['foto_profil'] == null ||
                                activeCoach['foto_profil'].toString().isEmpty)
                            ? Text(
                                (activeCoach['nama']?.toString() ?? 'P')[0]
                                    .toUpperCase(),
                                style: TextStyle(
                                  fontWeight: FontWeight.w800,
                                  color: brandBlue,
                                ),
                              )
                            : null,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              activeCoach['nama']?.toString() ?? 'Pelatih',
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 15,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              activeCoach['spesialisasi']?.toString() ?? '',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 12,
                                color: Color(0xFF64748B),
                              ),
                            ),
                            const SizedBox(height: 4),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: activeStatus == 'active'
                                    ? const Color(0xFFECFDF5)
                                    : const Color(0xFFFFFBEB),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                activeStatus == 'active'
                                    ? 'Aktif Mendampingi'
                                    : 'Menunggu Persetujuan',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: activeStatus == 'active'
                                      ? const Color(0xFF059669)
                                      : const Color(0xFFD97706),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () async {
                            await Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => CoachDetailScreen(
                                  coachId: activeCoach['id'] as int,
                                ),
                              ),
                            );
                            _loadAll();
                          },
                          style: OutlinedButton.styleFrom(
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: const Text(
                            'Profil & Ulasan',
                            style: TextStyle(fontSize: 12.5),
                          ),
                        ),
                      ),
                      if (activeStatus == 'active') ...[
                        const SizedBox(width: 10),
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: _isSubmitting
                                ? null
                                : () => _selesaikanProgram(
                                      activeRelasiId,
                                      activeCoach['nama']?.toString() ??
                                          'Pelatih',
                                    ),
                            icon: const Icon(
                              Icons.check_circle_rounded,
                              size: 17,
                            ),
                            label: const Text(
                              'Program Selesai',
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF10B981),
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            )
          else
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: Column(
                children: [
                  const Text(
                    'Belum ada pendampingan aktif saat ini.',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Pilih pelatih terverifikasi pada tab "Cari Pelatih" untuk memulai program latihanmu.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                  ),
                  const SizedBox(height: 12),
                  ElevatedButton(
                    onPressed: () => _tabController.animateTo(1),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: brandBlue,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text('Cari Pelatih Sekarang'),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 22),
          const Text(
            'Riwayat Program Selesai & Penilaian',
            style: TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 14,
              color: Color(0xFF1E293B),
            ),
          ),
          const SizedBox(height: 10),
          if (_riwayatProgram.isEmpty)
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: const Center(
                child: Text(
                  'Belum ada riwayat program yang selesai.',
                  style: TextStyle(fontSize: 12.5, color: Color(0xFF94A3B8)),
                ),
              ),
            )
          else
            ..._riwayatProgram.map((item) {
              final coach = (item['coach'] as Map<String, dynamic>?) ?? {};
              final namaCoach = coach['nama']?.toString() ?? 'Pelatih';
              final relasiId = item['relasi_id'] as int;
              final ulasanMap = item['ulasan'] as Map<String, dynamic>?;

              return Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                namaCoach,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 14,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'Selesai ${item['tanggal_label'] ?? ''}',
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  color: Color(0xFF64748B),
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (coach['id'] != null)
                          TextButton(
                            onPressed: () async {
                              await Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => CoachDetailScreen(
                                    coachId: coach['id'] as int,
                                  ),
                                ),
                              );
                              _loadAll();
                            },
                            child: const Text(
                              'Profil Pelatih',
                              style: TextStyle(fontSize: 12),
                            ),
                          ),
                      ],
                    ),
                    const Divider(height: 18),
                    if (ulasanMap != null) ...[
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            '${'★' * ((ulasanMap['rating'] as num?)?.toInt() ?? 5)}'
                            '${'☆' * (5 - ((ulasanMap['rating'] as num?)?.toInt() ?? 5))}',
                            style: const TextStyle(
                              color: Color(0xFFF59E0B),
                              fontWeight: FontWeight.w800,
                              fontSize: 15,
                            ),
                          ),
                          Row(
                            children: [
                              TextButton.icon(
                                onPressed: _isSubmitting
                                    ? null
                                    : () => _bukaModalUlasan(
                                          ulasanId: ulasanMap['id'] as int,
                                          namaCoach: namaCoach,
                                          initialRating:
                                              (ulasanMap['rating'] as num?)
                                                      ?.toInt() ??
                                                  5,
                                          initialUlasan:
                                              ulasanMap['ulasan']?.toString() ??
                                                  '',
                                        ),
                                icon: const Icon(Icons.edit_rounded, size: 15),
                                label: const Text(
                                  'Edit',
                                  style: TextStyle(fontSize: 12),
                                ),
                              ),
                              TextButton.icon(
                                onPressed: _isSubmitting
                                    ? null
                                    : () => _hapusUlasan(
                                          ulasanMap['id'] as int,
                                        ),
                                icon: Icon(
                                  Icons.delete_outline_rounded,
                                  size: 15,
                                  color: Colors.red.shade600,
                                ),
                                label: Text(
                                  'Hapus',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Colors.red.shade600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                      if (ulasanMap['ulasan'] != null &&
                          ulasanMap['ulasan'].toString().isNotEmpty)
                        Text(
                          ulasanMap['ulasan'].toString(),
                          style: const TextStyle(
                            fontSize: 12.5,
                            color: Color(0xFF334155),
                            height: 1.4,
                          ),
                        ),
                    ] else
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: _isSubmitting
                              ? null
                              : () => _bukaModalUlasan(
                                    relasiId: relasiId,
                                    namaCoach: namaCoach,
                                  ),
                          icon: const Icon(Icons.star_rounded, size: 18),
                          label: const Text(
                            'Beri Rating & Ulasan',
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 12.5,
                            ),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFFF59E0B),
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              );
            }),
        ],
      ),
    );
  }

  Widget _buildTabCariPelatih(Color brandBlue) {
    final filterOptions = ['Semua', ...GerakCoachService.opsiSpesialisasi];

    final filtered = _allCoaches.where((c) {
      final nama = (c['nama'] ?? '').toString().toLowerCase();
      final spes = (c['spesialisasi'] ?? '').toString().toLowerCase();
      final q = _searchQuery.toLowerCase();

      final matchQuery = q.isEmpty || nama.contains(q) || spes.contains(q);
      final matchSpec = _selectedSpesialisasi == 'Semua' ||
          spes.contains(_selectedSpesialisasi.toLowerCase());

      return matchQuery && matchSpec;
    }).toList();

    return RefreshIndicator(
      onRefresh: _loadAll,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            onChanged: (v) => setState(() => _searchQuery = v),
            decoration: InputDecoration(
              hintText: 'Cari nama pelatih atau spesialisasi...',
              prefixIcon: const Icon(Icons.search_rounded),
              filled: true,
              fillColor: Colors.white,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 12,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
              ),
            ),
          ),
          const SizedBox(height: 10),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: filterOptions.map((opt) {
                final selected = _selectedSpesialisasi == opt;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(opt, style: const TextStyle(fontSize: 11.5)),
                    selected: selected,
                    selectedColor: const Color(0x262F6FED),
                    onSelected: (_) =>
                        setState(() => _selectedSpesialisasi = opt),
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 14),
          if (filtered.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 32),
              child: Center(
                child: Text(
                  'Tidak ada pelatih terverifikasi yang cocok dengan filter.',
                  style: TextStyle(fontSize: 13, color: Color(0xFF94A3B8)),
                ),
              ),
            )
          else
            ...filtered.map((coach) {
              final nama = coach['nama']?.toString() ?? 'Pelatih';
              final foto = coach['foto_profil']?.toString();
              final rating = (coach['rating_rata_rata'] ?? 0.0).toString();
              final totalUlasan = coach['total_ulasan'] ?? 0;
              final hasSertifikat = coach['has_sertifikat'] == true;
              final statusHub = coach['status_hubungan']?.toString();

              return Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        CircleAvatar(
                          radius: 28,
                          backgroundColor: const Color(0x1A2F6FED),
                          backgroundImage: (foto != null && foto.isNotEmpty)
                              ? NetworkImage(foto)
                              : null,
                          child: (foto == null || foto.isEmpty)
                              ? Text(
                                  nama.isNotEmpty
                                      ? nama[0].toUpperCase()
                                      : 'P',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 18,
                                    color: brandBlue,
                                  ),
                                )
                              : null,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      nama,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w800,
                                        fontSize: 15,
                                      ),
                                    ),
                                  ),
                                  Text(
                                    '★ $rating ($totalUlasan)',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w800,
                                      color: Color(0xFFD97706),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 3),
                              Text(
                                coach['spesialisasi']?.toString() ?? '',
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: Color(0xFF475569),
                                ),
                              ),
                              const SizedBox(height: 6),
                              Wrap(
                                spacing: 6,
                                children: [
                                  if (hasSertifikat)
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 2,
                                      ),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFE0F2FE),
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                      child: const Text(
                                        '✓ Tersertifikasi',
                                        style: TextStyle(
                                          fontSize: 10.5,
                                          fontWeight: FontWeight.w700,
                                          color: Color(0xFF0369A1),
                                        ),
                                      ),
                                    ),
                                  if (coach['lama_pengalaman'] != null)
                                    Text(
                                      'Pengalaman ${coach['lama_pengalaman']}',
                                      style: const TextStyle(
                                        fontSize: 11,
                                        color: Color(0xFF64748B),
                                      ),
                                    ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: () async {
                          await Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => CoachDetailScreen(
                                coachId: coach['id'] as int,
                              ),
                            ),
                          );
                          _loadAll();
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: statusHub == 'active'
                              ? const Color(0xFF10B981)
                              : brandBlue,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: Text(
                          statusHub == 'active'
                              ? 'Pelatih Aktif • Lihat Detail'
                              : (statusHub == 'pending'
                                  ? 'Menunggu Persetujuan • Lihat Detail'
                                  : 'Lihat Profil & Ajukan Pendampingan'),
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 12.5,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }),
        ],
      ),
    );
  }

  Widget _buildTabRekomendasi(Color brandBlue) {
    return RefreshIndicator(
      onRefresh: _loadAll,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text(
            'Rekomendasi Jadwal Olahraga',
            style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14.5),
          ),
          const SizedBox(height: 10),
          if (_rekomOlahraga.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 16),
              child: Text(
                'Belum ada rekomendasi jadwal olahraga dari pelatih.',
                style: TextStyle(fontSize: 12.5, color: Color(0xFF94A3B8)),
              ),
            )
          else
            ..._rekomOlahraga.map((item) {
              final statusResp =
                  (item['status_respons'] ?? 'menunggu').toString();
              return Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(15),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            item['nama_olahraga']?.toString() ?? 'Latihan',
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 14,
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: statusResp == 'diterima'
                                ? const Color(0xFFECFDF5)
                                : (statusResp == 'ditolak'
                                    ? const Color(0xFFFEF2F2)
                                    : const Color(0xFFFFFBEB)),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            statusResp.toUpperCase(),
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w800,
                              color: statusResp == 'diterima'
                                  ? const Color(0xFF059669)
                                  : (statusResp == 'ditolak'
                                      ? Colors.red.shade600
                                      : const Color(0xFFD97706)),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${item['tanggal'] ?? ''} • Pukul ${item['waktu'] ?? '-'} • ${item['durasi'] ?? 0} menit (${item['intensitas'] ?? '-'})',
                      style: const TextStyle(
                        fontSize: 12,
                        color: Color(0xFF475569),
                      ),
                    ),
                    if (item['catatan'] != null &&
                        item['catatan'].toString().isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Text(
                        'Catatan: ${item['catatan']}',
                        style: const TextStyle(
                          fontSize: 12,
                          color: Color(0xFF64748B),
                        ),
                      ),
                    ],
                    if (statusResp == 'menunggu') ...[
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: _isSubmitting
                                  ? null
                                  : () => _responsJadwal(
                                        item['id'] as int,
                                        'tolak',
                                      ),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: Colors.red.shade600,
                                side: BorderSide(color: Colors.red.shade200),
                              ),
                              child: const Text(
                                'Tolak',
                                style: TextStyle(fontSize: 12),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: ElevatedButton(
                              onPressed: _isSubmitting
                                  ? null
                                  : () => _responsJadwal(
                                        item['id'] as int,
                                        'terima',
                                      ),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: brandBlue,
                                foregroundColor: Colors.white,
                              ),
                              child: const Text(
                                'Terima Jadwal',
                                style: TextStyle(fontSize: 12),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              );
            }),
          const SizedBox(height: 18),
          const Text(
            'Rekomendasi Nutrisi & Makanan Diet',
            style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14.5),
          ),
          const SizedBox(height: 10),
          if (_rekomMakanan.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 16),
              child: Text(
                'Belum ada rekomendasi nutrisi dari pelatih.',
                style: TextStyle(fontSize: 12.5, color: Color(0xFF94A3B8)),
              ),
            )
          else
            ..._rekomMakanan.map((m) {
              return Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(15),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            m['nama_makanan']?.toString() ?? 'Menu Sehat',
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 14,
                            ),
                          ),
                        ),
                        Text(
                          '${m['kalori'] ?? 0} kkal',
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 12.5,
                            color: brandBlue,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${m['kategori'] ?? ''} • P: ${m['protein'] ?? 0}g | K: ${m['karbohidrat'] ?? 0}g | L: ${m['lemak'] ?? 0}g',
                      style: const TextStyle(
                        fontSize: 12,
                        color: Color(0xFF475569),
                      ),
                    ),
                    if (m['deskripsi'] != null &&
                        m['deskripsi'].toString().isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Text(
                        m['deskripsi'].toString(),
                        style: const TextStyle(
                          fontSize: 12,
                          color: Color(0xFF64748B),
                        ),
                      ),
                    ],
                  ],
                ),
              );
            }),
        ],
      ),
    );
  }
}