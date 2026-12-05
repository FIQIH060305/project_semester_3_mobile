import 'package:flutter/material.dart';
import '../../services/gerak_coach_service.dart';

class CoachDetailScreen extends StatefulWidget {
  final int coachId;

  const CoachDetailScreen({super.key, required this.coachId});

  @override
  State<CoachDetailScreen> createState() => _CoachDetailScreenState();
}

class _CoachDetailScreenState extends State<CoachDetailScreen> {
  bool _isLoading = true;
  bool _isProcessing = false;
  Map<String, dynamic> _coach = {};
  List _completedPrograms = [];
  List _reviews = [];

  @override
  void initState() {
    super.initState();
    _loadDetail();
  }

  Future<void> _loadDetail() async {
    setState(() => _isLoading = true);
    final res = await GerakCoachService.getCoachDetail(widget.coachId);
    if (!mounted) return;

    if (res['success'] == true && res['data'] is Map) {
      final data = res['data'] as Map<String, dynamic>;
      final rawCompleted = data['completed_programs'];
      final rawReviews = data['reviews'];

      setState(() {
        _coach = (data['coach'] as Map<String, dynamic>?) ?? {};
        _completedPrograms = (rawCompleted is List ? rawCompleted : [])
            .map((e) => Map<String, dynamic>.from(e as Map))
            .toList();
        _reviews = (rawReviews is List ? rawReviews : [])
            .map((e) => Map<String, dynamic>.from(e as Map))
            .toList();
        _isLoading = false;
      });
    } else {
      setState(() => _isLoading = false);
      _showSnack(
        res['message']?.toString() ?? 'Gagal memuat profil pelatih.',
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

  Future<void> _ajukanPendampingan() async {
    final catatanCtrl = TextEditingController(
      text: 'Ingin bergabung sebagai peserta latihan dalam program pendampingan.',
    );

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text(
          'Ajukan Pendampingan',
          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Kirim permintaan pendampingan latihan kepada Pelatih ${_coach['nama'] ?? ''}.',
              style: const TextStyle(fontSize: 12.5, color: Color(0xFF475569)),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: catatanCtrl,
              maxLines: 3,
              style: const TextStyle(fontSize: 13),
              decoration: InputDecoration(
                labelText: 'Catatan / Tujuan Latihan',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF2F6FED),
              foregroundColor: Colors.white,
            ),
            child: const Text('Kirim Pengajuan'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    setState(() => _isProcessing = true);
    final res = await GerakCoachService.requestCoach(
      widget.coachId,
      catatan: catatanCtrl.text,
    );
    if (!mounted) return;
    setState(() => _isProcessing = false);

    _showSnack(
      res['message']?.toString() ?? 'Permintaan dikirim.',
      isError: res['success'] != true,
    );
    if (res['success'] == true) {
      await _loadDetail();
    }
  }

  Future<void> _tandaiProgramSelesai(int relasiId) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text(
          'Selesaikan Program?',
          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
        ),
        content: Text(
          'Tandai program pendampingan bersama Pelatih ${_coach['nama'] ?? ''} sebagai selesai? Setelah selesai, kamu dapat memberikan rating dan ulasan.',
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

    setState(() => _isProcessing = true);
    final res = await GerakCoachService.selesaikanProgram(relasiId);
    if (!mounted) return;
    setState(() => _isProcessing = false);

    _showSnack(
      res['message']?.toString() ?? '',
      isError: res['success'] != true,
    );
    if (res['success'] == true) {
      await _loadDetail();
      if (mounted) {
        _bukaFormUlasan(relasiId: relasiId);
      }
    }
  }

  Future<void> _bukaFormUlasan({
    int? relasiId,
    int? ulasanId,
    int initialRating = 5,
    String initialUlasan = '',
  }) async {
    int selectedRating = initialRating;
    final ulasanCtrl = TextEditingController(text: initialUlasan);
    final isEdit = ulasanId != null;

    final saved = await showModalBottomSheet<bool>(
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
                    isEdit
                        ? 'Edit Rating & Ulasan'
                        : 'Beri Rating & Ulasan Pelatih',
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Bagikan penilaianmu terhadap pendampingan Pelatih ${_coach['nama'] ?? ''}.',
                    style: const TextStyle(
                      fontSize: 12,
                      color: Color(0xFF64748B),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(5, (index) {
                      final starVal = index + 1;
                      return IconButton(
                        onPressed: () =>
                            setModalState(() => selectedRating = starVal),
                        iconSize: 36,
                        icon: Icon(
                          starVal <= selectedRating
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
                          'Ceritakan bagaimana pelatih membantumu mencapai target...',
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
                            ? 'Simpan Perubahan Ulasan'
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

    if (saved != true) return;

    setState(() => _isProcessing = true);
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
    setState(() => _isProcessing = false);
    _showSnack(
      res['message']?.toString() ?? '',
      isError: res['success'] != true,
    );
    if (res['success'] == true) {
      await _loadDetail();
    }
  }

  Future<void> _hapusUlasan(int ulasanId) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text(
          'Hapus Ulasan?',
          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
        ),
        content: const Text(
          'Ulasan ini akan dihapus permanen dan rating rata-rata pelatih akan diperbarui.',
          style: TextStyle(fontSize: 13),
        ),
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

    if (confirmed != true) return;

    setState(() => _isProcessing = true);
    final res = await GerakCoachService.destroyUlasan(ulasanId);
    if (!mounted) return;
    setState(() => _isProcessing = false);

    _showSnack(
      res['message']?.toString() ?? '',
      isError: res['success'] != true,
    );
    if (res['success'] == true) {
      await _loadDetail();
    }
  }

  @override
  Widget build(BuildContext context) {
    const brandBlue = Color(0xFF2F6FED);
    final nama = _coach['nama']?.toString() ?? 'Pelatih GERAK';
    final foto = _coach['foto_profil']?.toString();
    final hasSertifikat = _coach['has_sertifikat'] == true;
    final ratingAvg = (_coach['rating_rata_rata'] ?? 0.0).toString();
    final totalUlasan = _coach['total_ulasan'] ?? 0;
    final statusHubungan = _coach['status_hubungan']?.toString();
    final relasiId = _coach['relasi_id'] as int?;
    final rawSpes = _coach['spesialisasi_list'];
    final spesialisasiList =
        (rawSpes is List ? rawSpes : []).map((e) => e.toString()).toList();

    Map? unreviewedProgram;
    for (final p in _completedPrograms) {
      if (p['sudah_diulas'] == false) {
        unreviewedProgram = p;
        break;
      }
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: const Text(
          'Profil Publik Pelatih',
          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17),
        ),
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF1E293B),
        elevation: 0.5,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _loadDetail,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(22),
                        border: Border.all(color: const Color(0xFFE2E8F0)),
                      ),
                      child: Column(
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              CircleAvatar(
                                radius: 36,
                                backgroundColor: const Color(0x1A2F6FED),
                                backgroundImage: (foto != null && foto.isNotEmpty)
                                    ? NetworkImage(foto)
                                    : null,
                                child: (foto == null || foto.isEmpty)
                                    ? Text(
                                        nama.isNotEmpty
                                            ? nama[0].toUpperCase()
                                            : 'P',
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w800,
                                          fontSize: 24,
                                          color: brandBlue,
                                        ),
                                      )
                                    : null,
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      nama,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w800,
                                        fontSize: 17,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      '${_coach['jenis_kelamin'] == 'L' ? 'Laki-laki' : (_coach['jenis_kelamin'] == 'P' ? 'Perempuan' : 'Pelatih GERAK')}'
                                      '${_coach['usia'] != null ? ' • ${_coach['usia']} tahun' : ''}',
                                      style: const TextStyle(
                                        fontSize: 12,
                                        color: Color(0xFF64748B),
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    Wrap(
                                      spacing: 6,
                                      runSpacing: 6,
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 10,
                                            vertical: 4,
                                          ),
                                          decoration: BoxDecoration(
                                            color: const Color(0xFFFFFBEB),
                                            borderRadius:
                                                BorderRadius.circular(20),
                                          ),
                                          child: Text(
                                            '★ $ratingAvg ($totalUlasan ulasan)',
                                            style: const TextStyle(
                                              fontSize: 11.5,
                                              fontWeight: FontWeight.w800,
                                              color: Color(0xFFD97706),
                                            ),
                                          ),
                                        ),
                                        if (hasSertifikat)
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 10,
                                              vertical: 4,
                                            ),
                                            decoration: BoxDecoration(
                                              color: const Color(0xFFE0F2FE),
                                              borderRadius:
                                                  BorderRadius.circular(20),
                                            ),
                                            child: const Text(
                                              '✓ Tersertifikasi',
                                              style: TextStyle(
                                                fontSize: 11.5,
                                                fontWeight: FontWeight.w800,
                                                color: Color(0xFF0369A1),
                                              ),
                                            ),
                                          ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const Divider(height: 24),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceAround,
                            children: [
                              _statItem(
                                'Peserta Aktif',
                                '${_coach['jumlah_peserta'] ?? 0}',
                              ),
                              _statItem(
                                'Program Selesai',
                                '${_coach['total_selesai'] ?? 0}',
                              ),
                              _statItem('Rating', '★ $ratingAvg'),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(22),
                        border: Border.all(color: const Color(0xFFE2E8F0)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Kualifikasi & Pengalaman',
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 15,
                            ),
                          ),
                          const SizedBox(height: 12),
                          if (spesialisasiList.isNotEmpty) ...[
                            Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              children: spesialisasiList
                                  .map(
                                    (s) => Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 5,
                                      ),
                                      decoration: BoxDecoration(
                                        color: const Color(0x142F6FED),
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                      child: Text(
                                        s,
                                        style: const TextStyle(
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w700,
                                          color: brandBlue,
                                        ),
                                      ),
                                    ),
                                  )
                                  .toList(),
                            ),
                            const SizedBox(height: 14),
                          ],
                          _detailRow(
                            Icons.school_rounded,
                            'Pendidikan Terakhir',
                            _coach['pendidikan_terakhir']?.toString() ?? '-',
                          ),
                          const SizedBox(height: 10),
                          _detailRow(
                            Icons.work_history_rounded,
                            'Lama Pengalaman',
                            _coach['lama_pengalaman']?.toString() ?? '-',
                          ),
                          const SizedBox(height: 12),
                          const Text(
                            'Tentang & Metode Melatih',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF64748B),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            _coach['deskripsi_pengalaman']?.toString() ?? '-',
                            style: const TextStyle(
                              fontSize: 13,
                              color: Color(0xFF334155),
                              height: 1.45,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    if (unreviewedProgram != null)
                      Container(
                        width: double.infinity,
                        margin: const EdgeInsets.only(bottom: 14),
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFFBEB),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: const Color(0xFFFDE68A)),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Program Pendampingan Telah Selesai!',
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 14,
                                color: Color(0xFF92400E),
                              ),
                            ),
                            const SizedBox(height: 4),
                            const Text(
                              'Bagikan rating dan ulasanmu untuk membantu peserta lain memilih pelatih terbaik.',
                              style: TextStyle(
                                fontSize: 12,
                                color: Color(0xFFB45309),
                              ),
                            ),
                            const SizedBox(height: 10),
                            SizedBox(
                              width: double.infinity,
                              child: ElevatedButton.icon(
                                onPressed: _isProcessing
                                    ? null
                                    : () => _bukaFormUlasan(
                                          relasiId:
                                              unreviewedProgram!['relasi_id']
                                                  as int,
                                        ),
                                icon: const Icon(Icons.star_rounded, size: 18),
                                label: const Text(
                                  'Beri Rating & Ulasan Sekarang',
                                  style: TextStyle(fontWeight: FontWeight.w800),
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
                      ),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(22),
                        border: Border.all(color: const Color(0xFFE2E8F0)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Ulasan Peserta (${_reviews.length})',
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 15,
                            ),
                          ),
                          const SizedBox(height: 12),
                          if (_reviews.isEmpty)
                            const Padding(
                              padding: EdgeInsets.symmetric(vertical: 16),
                              child: Center(
                                child: Text(
                                  'Belum ada ulasan untuk pelatih ini.',
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    color: Color(0xFF94A3B8),
                                  ),
                                ),
                              ),
                            )
                          else
                            ..._reviews.map((rev) {
                              final rating =
                                  (rev['rating'] as num?)?.toInt() ?? 5;
                              final isMine = rev['is_mine'] == true;
                              return Container(
                                margin: const EdgeInsets.only(bottom: 12),
                                padding: const EdgeInsets.all(14),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFF8FAFC),
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(
                                    color: const Color(0xFFE2E8F0),
                                  ),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        Expanded(
                                          child: Text(
                                            rev['nama_peserta']?.toString() ??
                                                'Peserta GERAK',
                                            style: const TextStyle(
                                              fontWeight: FontWeight.w800,
                                              fontSize: 13,
                                            ),
                                          ),
                                        ),
                                        Text(
                                          '${'★' * rating}${'☆' * (5 - rating)}',
                                          style: const TextStyle(
                                            color: Color(0xFFF59E0B),
                                            fontWeight: FontWeight.w800,
                                            fontSize: 13,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      rev['tanggal_label']?.toString() ?? '',
                                      style: const TextStyle(
                                        fontSize: 11,
                                        color: Color(0xFF94A3B8),
                                      ),
                                    ),
                                    if (rev['ulasan'] != null &&
                                        rev['ulasan'].toString().isNotEmpty) ...[
                                      const SizedBox(height: 8),
                                      Text(
                                        rev['ulasan'].toString(),
                                        style: const TextStyle(
                                          fontSize: 12.5,
                                          color: Color(0xFF334155),
                                          height: 1.4,
                                        ),
                                      ),
                                    ],
                                    if (rev['balasan_admin'] != null &&
                                        rev['balasan_admin']
                                            .toString()
                                            .isNotEmpty) ...[
                                      const SizedBox(height: 8),
                                      Container(
                                        width: double.infinity,
                                        padding: const EdgeInsets.all(10),
                                        decoration: BoxDecoration(
                                          color: Colors.white,
                                          borderRadius:
                                              BorderRadius.circular(12),
                                          border: Border.all(
                                            color: const Color(0xFFCBD5E1),
                                          ),
                                        ),
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            const Text(
                                              'Balasan Admin GERAK',
                                              style: TextStyle(
                                                fontSize: 11,
                                                fontWeight: FontWeight.w800,
                                                color: brandBlue,
                                              ),
                                            ),
                                            const SizedBox(height: 2),
                                            Text(
                                              rev['balasan_admin'].toString(),
                                              style: const TextStyle(
                                                fontSize: 12,
                                                color: Color(0xFF475569),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                    if (isMine) ...[
                                      const SizedBox(height: 8),
                                      Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.end,
                                        children: [
                                          TextButton.icon(
                                            onPressed: _isProcessing
                                                ? null
                                                : () => _bukaFormUlasan(
                                                      ulasanId:
                                                          rev['id'] as int,
                                                      initialRating: rating,
                                                      initialUlasan:
                                                          rev['ulasan']
                                                                  ?.toString() ??
                                                              '',
                                                    ),
                                            icon: const Icon(
                                              Icons.edit_rounded,
                                              size: 16,
                                            ),
                                            label: const Text(
                                              'Edit',
                                              style: TextStyle(fontSize: 12),
                                            ),
                                          ),
                                          TextButton.icon(
                                            onPressed: _isProcessing
                                                ? null
                                                : () => _hapusUlasan(
                                                      rev['id'] as int,
                                                    ),
                                            icon: Icon(
                                              Icons.delete_outline_rounded,
                                              size: 16,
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
                                  ],
                                ),
                              );
                            }),
                        ],
                      ),
                    ),
                    const SizedBox(height: 84),
                  ],
                ),
              ),
            ),
      bottomNavigationBar: _isLoading
          ? null
          : SafeArea(
              child: Container(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
                decoration: const BoxDecoration(
                  color: Colors.white,
                  border: Border(top: BorderSide(color: Color(0xFFE2E8F0))),
                ),
                child: statusHubungan == 'active' && relasiId != null
                    ? ElevatedButton.icon(
                        onPressed: _isProcessing
                            ? null
                            : () => _tandaiProgramSelesai(relasiId),
                        icon: const Icon(Icons.check_circle_rounded),
                        label: const Text(
                          'Tandai Program Selesai',
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 14,
                          ),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF10B981),
                          foregroundColor: Colors.white,
                          minimumSize: const Size(double.infinity, 48),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                      )
                    : statusHubungan == 'pending'
                        ? ElevatedButton(
                            onPressed: null,
                            style: ElevatedButton.styleFrom(
                              minimumSize: const Size(double.infinity, 48),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            child: const Text('Menunggu Persetujuan Pelatih'),
                          )
                        : ElevatedButton(
                            onPressed:
                                _isProcessing ? null : _ajukanPendampingan,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: brandBlue,
                              foregroundColor: Colors.white,
                              minimumSize: const Size(double.infinity, 48),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            child: const Text(
                              'Ajukan Pendampingan Pelatih',
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 14,
                              ),
                            ),
                          ),
              ),
            ),
    );
  }

  Widget _statItem(String label, String value) {
    return Column(
      children: [
        Text(
          value,
          style: const TextStyle(
            fontWeight: FontWeight.w800,
            fontSize: 15,
            color: Color(0xFF1E293B),
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: const TextStyle(fontSize: 11, color: Color(0xFF64748B)),
        ),
      ],
    );
  }

  Widget _detailRow(IconData icon, String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18, color: const Color(0xFF2F6FED)),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(fontSize: 11, color: Color(0xFF64748B)),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF1E293B),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}