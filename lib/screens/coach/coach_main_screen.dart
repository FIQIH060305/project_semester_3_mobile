import 'package:flutter/material.dart';
import '../../services/auth_service.dart';
import 'coach_client_detail_screen.dart';
import 'coach_notifikasi_screen.dart';

class CoachMainScreen extends StatefulWidget {
  const CoachMainScreen({super.key});

  @override
  State<CoachMainScreen> createState() => _CoachMainScreenState();
}

class _CoachMainScreenState extends State<CoachMainScreen> {
  int _tabIndex = 0;
  bool _loading = true;

  JsonMap _dashboardData = {};
  List<JsonMap> _clients = [];
  List<JsonMap> _rekomOlahraga = [];
  List<JsonMap> _rekomMakanan = [];

  @override
  void initState() {
    super.initState();
    _loadAll();
  }

  Future<void> _loadAll() async {
    if (_clients.isEmpty && _rekomOlahraga.isEmpty) {
      setState(() => _loading = true);
    }
    final auth = AuthService.instance;
    final results = await Future.wait([
      auth.fetchCoachDashboard(),
      auth.fetchCoachClients(),
      auth.fetchCoachRekomendasiOlahraga(),
      auth.fetchCoachRekomendasiMakanan(),
    ]);

    if (!mounted) return;
    setState(() {
      _dashboardData = (results[0] as JsonMap?) ?? {};
      _clients = (results[1] as List<JsonMap>?) ?? [];
      _rekomOlahraga = (results[2] as List<JsonMap>?) ?? [];
      _rekomMakanan = (results[3] as List<JsonMap>?) ?? [];
      _loading = false;
    });
  }

  JsonMap get _statistik =>
      (_dashboardData['statistik'] as JsonMap?) ?? _dashboardData;

  List<JsonMap> get _activeClients => _clients
      .where((c) =>
          (c['status_hubungan'] ?? c['status'] ?? '').toString() == 'active')
      .toList();

  List<JsonMap> get _pendingClients => _clients
      .where((c) =>
          (c['status_hubungan'] ?? c['status'] ?? '').toString() == 'pending')
      .toList();

  Future<void> _respondClient(String relId, String aksi) async {
    final res = await AuthService.instance.respondCoachClient(relId, aksi);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(res.message),
        backgroundColor:
            res.isSuccess ? const Color(0xFF16A34A) : const Color(0xFFDC2626),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
    if (res.isSuccess) _loadAll();
  }

  // ═══════════════════════════════════════════════════════════════════
  // MODAL HALUS: TAMBAH / EDIT REKOMENDASI JADWAL OLAHRAGA
  // ═══════════════════════════════════════════════════════════════════
  Future<void> _openFormOlahraga({JsonMap? existing}) async {
    if (_activeClients.isEmpty && existing == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text(
              'Kamu belum memiliki peserta aktif untuk diberi jadwal.'),
          behavior: SnackBarBehavior.floating,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      );
      return;
    }

    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      sheetAnimationStyle: AnimationStyle(
        duration: const Duration(milliseconds: 320),
        reverseDuration: const Duration(milliseconds: 240),
        curve: Curves.easeOutCubic,
        reverseCurve: Curves.easeInCubic,
      ),
      builder: (_) => _FormOlahragaSheet(
        activeClients: _activeClients,
        existing: existing,
      ),
    );

    if (saved == true && mounted) {
      _loadAll();
    }
  }

  // ═══════════════════════════════════════════════════════════════════
  // MODAL HALUS: TAMBAH / EDIT REKOMENDASI MAKANAN DIET
  // ═══════════════════════════════════════════════════════════════════
  Future<void> _openFormMakanan({JsonMap? existing}) async {
    if (_activeClients.isEmpty && existing == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Kamu belum memiliki peserta aktif.'),
          behavior: SnackBarBehavior.floating,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      );
      return;
    }

    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      sheetAnimationStyle: AnimationStyle(
        duration: const Duration(milliseconds: 320),
        reverseDuration: const Duration(milliseconds: 240),
        curve: Curves.easeOutCubic,
        reverseCurve: Curves.easeInCubic,
      ),
      builder: (_) => _FormMakananSheet(
        activeClients: _activeClients,
        existing: existing,
      ),
    );

    if (saved == true && mounted) {
      _loadAll();
    }
  }

  @override
  Widget build(BuildContext context) {
    final coach = AuthService.instance.currentUser?.coach;

    return Scaffold(
      backgroundColor: const Color(0xFFF7FAFF),
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        automaticallyImplyLeading: false,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Portal Pelatih',
              style: TextStyle(
                color: Color(0xFF0F172A),
                fontSize: 18,
                fontWeight: FontWeight.w900,
              ),
            ),
            Text(
              coach?.nama ??
                  AuthService.instance.currentUser?.name ??
                  'Pelatih',
              style: const TextStyle(
                color: Color(0xFF0066CC),
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                    builder: (_) => const CoachNotifikasiScreen()),
              );
            },
            icon: const Icon(Icons.notifications_outlined,
                color: Color(0xFF0F172A)),
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : AnimatedSwitcher(
              duration: const Duration(milliseconds: 220),
              switchInCurve: Curves.easeOutCubic,
              switchOutCurve: Curves.easeInCubic,
              child: KeyedSubtree(
                key: ValueKey<int>(_tabIndex),
                child: IndexedStack(
                  index: _tabIndex,
                  children: [
                    _buildDashboardTab(),
                    _buildClientsTab(),
                    _buildRekomendasiTab(),
                    _buildProfilTab(),
                  ],
                ),
              ),
            ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _tabIndex,
        onTap: (i) {
          if (_tabIndex != i) {
            setState(() => _tabIndex = i);
          }
        },
        type: BottomNavigationBarType.fixed,
        backgroundColor: Colors.white,
        selectedItemColor: const Color(0xFF0066CC),
        unselectedItemColor: const Color(0xFF94A3B8),
        selectedLabelStyle:
            const TextStyle(fontWeight: FontWeight.w800, fontSize: 11.5),
        items: const [
          BottomNavigationBarItem(
              icon: Icon(Icons.dashboard_rounded), label: 'Beranda'),
          BottomNavigationBarItem(
              icon: Icon(Icons.people_alt_rounded), label: 'Peserta'),
          BottomNavigationBarItem(
              icon: Icon(Icons.assignment_turned_in_rounded), label: 'Program'),
          BottomNavigationBarItem(
              icon: Icon(Icons.person_rounded), label: 'Profil'),
        ],
      ),
    );
  }

  // ── TAB 0: BERANDA PELATIH ─────────────────────────────────────────
  Widget _buildDashboardTab() {
    return RefreshIndicator(
      onRefresh: _loadAll,
      child: CustomScrollView(
        key: const PageStorageKey<String>('coach_dashboard_scroll'),
        physics: const BouncingScrollPhysics(
          parent: AlwaysScrollableScrollPhysics(),
        ),
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(18, 18, 18, 14),
            sliver: SliverToBoxAdapter(
              child: RepaintBoundary(
                child: Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF005BAC), Color(0xFF0077E6)],
                    ),
                    borderRadius: BorderRadius.circular(22),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Pendampingan Kebugaran',
                              style: TextStyle(
                                  color: Colors.white70,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Halo, ${AuthService.instance.currentUser?.name ?? 'Pelatih'}!',
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 18,
                                  fontWeight: FontWeight.w900),
                            ),
                            const SizedBox(height: 4),
                            const Text(
                              'Pantau progres peserta pendampingan',
                              style: TextStyle(
                                  color: Colors.white70,
                                  fontSize: 12,
                                  height: 1.4),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: const Icon(Icons.sports_rounded,
                            color: Colors.white, size: 30),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),

          // Statistik 2x2 menggunakan SliverGrid (Lebih ringan daripada shrinkWrap GridView)
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 18),
            sliver: SliverGrid.count(
              crossAxisCount: 2,
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 1.5,
              children: [
                _statCard(
                  'Peserta Aktif',
                  '${_statistik['jumlah_klien_aktif'] ?? _activeClients.length}',
                  Icons.groups_rounded,
                  const Color(0xFF0066CC),
                ),
                _statCard(
                  'Permintaan Baru',
                  '${_statistik['permintaan_pending'] ?? _pendingClients.length}',
                  Icons.person_add_alt_1_rounded,
                  const Color(0xFFD97706),
                ),
                _statCard(
                  'Jadwal Olahraga',
                  '${_statistik['total_rekom_olahraga'] ?? _rekomOlahraga.length}',
                  Icons.fitness_center_rounded,
                  const Color(0xFF16A34A),
                ),
                _statCard(
                  'Menu Diet',
                  '${_statistik['total_rekom_makanan'] ?? _rekomMakanan.length}',
                  Icons.restaurant_menu_rounded,
                  const Color(0xFF7C3AED),
                ),
              ],
            ),
          ),

          // Tombol Aksi Cepat
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(18, 16, 18, 22),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () => _openFormOlahraga(),
                        icon:
                            const Icon(Icons.add_rounded, color: Colors.white),
                        label: const Text('Bagikan jadwal',
                            style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w800,
                                fontSize: 12.5)),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF0066CC),
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(vertical: 13),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14)),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () => _openFormMakanan(),
                        icon: const Icon(Icons.restaurant_rounded,
                            color: Colors.white),
                        label: const Text('Bagikan menu diet',
                            style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w800,
                                fontSize: 12.5)),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF0EA5E9),
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(vertical: 13),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14)),
                        ),
                      ),
                    ),
                  ],
                ),
                if (_pendingClients.isNotEmpty) ...[
                  const SizedBox(height: 20),
                  const Text(
                    'Permintaan Pendampingan Peserta',
                    style:
                        TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 10),
                  ..._pendingClients
                      .map((c) => _buildClientCard(c, isPending: true)),
                ],
              ]),
            ),
          ),
        ],
      ),
    );
  }

  Widget _statCard(String title, String value, IconData icon, Color color) {
    return RepaintBoundary(
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: const Color(0xFFE2E8F0)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(title,
                    style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF64748B))),
                Icon(icon, color: color, size: 20),
              ],
            ),
            Text(
              value,
              style: const TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.w900,
                color: Color(0xFF0F172A),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── TAB 1: PESERTA DAMPINGAN ───────────────────────────────────────
  Widget _buildClientsTab() {
    return RefreshIndicator(
      onRefresh: _loadAll,
      child: CustomScrollView(
        key: const PageStorageKey<String>('coach_clients_scroll'),
        physics: const BouncingScrollPhysics(
          parent: AlwaysScrollableScrollPhysics(),
        ),
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.all(18),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                if (_pendingClients.isNotEmpty) ...[
                  const Text('Permintaan Peserta Baru',
                      style:
                          TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 10),
                  ..._pendingClients
                      .map((c) => _buildClientCard(c, isPending: true)),
                  const SizedBox(height: 16),
                ],
                const Text('Peserta Aktif Saya',
                    style:
                        TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
                const SizedBox(height: 10),
                if (_activeClients.isEmpty)
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: const Color(0xFFE2E8F0)),
                    ),
                    child: const Text(
                      'Belum ada peserta aktif yang kamu dampingi.',
                      style: TextStyle(color: Color(0xFF64748B), fontSize: 13),
                    ),
                  ),
              ]),
            ),
          ),
          if (_activeClients.isNotEmpty)
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(18, 0, 18, 18),
              sliver: SliverList.builder(
                itemCount: _activeClients.length,
                itemBuilder: (context, index) =>
                    _buildClientCard(_activeClients[index], isPending: false),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildClientCard(JsonMap rel, {required bool isPending}) {
    final user = rel['user'] as JsonMap? ?? rel;
    final relId = (rel['relasi_id'] ?? rel['id'] ?? '').toString();
    final uid =
        (rel['id_akun'] ?? rel['user_id'] ?? user['id_akun'] ?? '').toString();
    final nama =
        (rel['nama_lengkap'] ?? user['nama_lengkap'] ?? 'Peserta GERAK')
            .toString();
    final beratSekarang =
        rel['berat_sekarang'] ?? user['berat_sekarang'] ?? '-';
    final beratTarget = rel['berat_target'] ?? user['berat_target'] ?? '-';
    final catatan = (rel['catatan_pengajuan'] ?? '').toString();

    return RepaintBoundary(
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: const Color(0xFFE2E8F0)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  backgroundColor: const Color(0xFFDBEAFE),
                  child: Text(
                    nama.isNotEmpty ? nama[0].toUpperCase() : 'P',
                    style: const TextStyle(
                        fontWeight: FontWeight.w800, color: Color(0xFF0066CC)),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(nama,
                          style: const TextStyle(
                              fontSize: 14.5, fontWeight: FontWeight.w800)),
                      Text(
                        'Berat: $beratSekarang kg • Target: $beratTarget kg',
                        style: const TextStyle(
                            fontSize: 12, color: Color(0xFF64748B)),
                      ),
                      if (isPending && catatan.isNotEmpty) ...[
                        const SizedBox(height: 3),
                        Text(
                          '"$catatan"',
                          style: const TextStyle(
                            fontSize: 11.5,
                            fontStyle: FontStyle.italic,
                            color: Color(0xFF475569),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                if (!isPending)
                  TextButton(
                    onPressed: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => CoachClientDetailScreen(
                            userId: uid,
                            userName: nama,
                          ),
                        ),
                      );
                    },
                    child: const Text('Detail Progres',
                        style: TextStyle(fontWeight: FontWeight.w800)),
                  ),
              ],
            ),
            if (isPending) ...[
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => _respondClient(relId, 'reject'),
                      style: OutlinedButton.styleFrom(
                          foregroundColor: const Color(0xFFDC2626)),
                      child: const Text('Tolak'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () => _respondClient(relId, 'approve'),
                      style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF16A34A),
                          foregroundColor: Colors.white),
                      child: const Text('Terima Peserta'),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  // ── TAB 2: PROGRAM & REKOMENDASI ───────────────────────────────────
  Widget _buildRekomendasiTab() {
    return DefaultTabController(
      length: 2,
      child: Column(
        children: [
          Container(
            color: Colors.white,
            child: const TabBar(
              labelColor: Color(0xFF0066CC),
              unselectedLabelColor: Color(0xFF64748B),
              indicatorColor: Color(0xFF0066CC),
              indicatorWeight: 3,
              tabs: [
                Tab(text: 'Jadwal Olahraga'),
                Tab(text: 'Makanan Diet'),
              ],
            ),
          ),
          Expanded(
            child: TabBarView(
              physics: const BouncingScrollPhysics(),
              children: [
                _buildListOlahraga(),
                _buildListMakanan(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatusPersetujuanBadge(String status) {
    Color bg;
    Color fg;
    String label;

    switch (status) {
      case 'accepted':
        bg = const Color(0xFFDCFCE7);
        fg = const Color(0xFF16A34A);
        label = 'Diterima Peserta';
        break;
      case 'rejected':
        bg = const Color(0xFFFEE2E2);
        fg = const Color(0xFFDC2626);
        label = 'Ditolak Peserta';
        break;
      default:
        bg = const Color(0xFFFEF3C7);
        fg = const Color(0xFFD97706);
        label = 'Menunggu Konfirmasi';
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label,
        style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, color: fg),
      ),
    );
  }

  Widget _buildListOlahraga() {
    return RefreshIndicator(
      onRefresh: _loadAll,
      child: CustomScrollView(
        key: const PageStorageKey<String>('coach_rekom_olahraga_scroll'),
        physics: const BouncingScrollPhysics(
          parent: AlwaysScrollableScrollPhysics(),
        ),
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
            sliver: SliverToBoxAdapter(
              child: ElevatedButton.icon(
                onPressed: () => _openFormOlahraga(),
                icon: const Icon(Icons.add_rounded, color: Colors.white),
                label: const Text('Kirim Rekomendasi Jadwal Olahraga',
                    style: TextStyle(
                        color: Colors.white, fontWeight: FontWeight.w800)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF0066CC),
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(vertical: 13),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14)),
                ),
              ),
            ),
          ),
          if (_rekomOlahraga.isEmpty)
            const SliverFillRemaining(
              hasScrollBody: false,
              child: Center(
                child: Text('Belum ada rekomendasi jadwal olahraga.'),
              ),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
              sliver: SliverList.builder(
                itemCount: _rekomOlahraga.length,
                itemBuilder: (context, index) {
                  final item = _rekomOlahraga[index];
                  final id = (item['id'] ?? '').toString();
                  final peserta = (item['nama_user'] ??
                          item['user']?['nama_lengkap'] ??
                          'Peserta')
                      .toString();
                  final judul = (item['nama_olahraga'] ??
                          item['judul_latihan'] ??
                          'Latihan')
                      .toString();
                  final tgl = (item['tanggal'] ??
                          item['tanggal_latihan'] ??
                          '')
                      .toString();
                  final durasi = item['durasi'] ?? item['durasi_menit'] ?? 0;
                  final statusUser =
                      (item['status_user'] ?? item['status'] ?? 'pending')
                          .toString();
                  final alasanTolak =
                      (item['alasan_penolakan'] ?? '').toString();

                  return RepaintBoundary(
                    child: Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: const Color(0xFFE2E8F0)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(judul,
                                        style: const TextStyle(
                                            fontWeight: FontWeight.w800,
                                            fontSize: 14.5)),
                                    const SizedBox(height: 3),
                                    Text(
                                      'Peserta: $peserta • $tgl ($durasi mnt • ${item['intensitas'] ?? 'Sedang'})',
                                      style: const TextStyle(
                                          fontSize: 12,
                                          color: Color(0xFF64748B)),
                                    ),
                                  ],
                                ),
                              ),
                              IconButton(
                                icon: const Icon(Icons.edit_rounded,
                                    color: Color(0xFF0066CC), size: 20),
                                onPressed: () =>
                                    _openFormOlahraga(existing: item),
                              ),
                              IconButton(
                                icon: const Icon(Icons.delete_outline_rounded,
                                    color: Color(0xFFDC2626), size: 20),
                                onPressed: () async {
                                  final ok = await AuthService.instance
                                      .deleteCoachRekomendasiOlahraga(id);
                                  if (ok) _loadAll();
                                },
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          _buildStatusPersetujuanBadge(statusUser),
                          if (statusUser == 'rejected' &&
                              alasanTolak.isNotEmpty) ...[
                            const SizedBox(height: 6),
                            Text(
                              'Alasan penolakan: "$alasanTolak"',
                              style: const TextStyle(
                                fontSize: 11.5,
                                fontStyle: FontStyle.italic,
                                color: Color(0xFFB91C1C),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildListMakanan() {
    return RefreshIndicator(
      onRefresh: _loadAll,
      child: CustomScrollView(
        key: const PageStorageKey<String>('coach_rekom_makanan_scroll'),
        physics: const BouncingScrollPhysics(
          parent: AlwaysScrollableScrollPhysics(),
        ),
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
            sliver: SliverToBoxAdapter(
              child: ElevatedButton.icon(
                onPressed: () => _openFormMakanan(),
                icon: const Icon(Icons.add_rounded, color: Colors.white),
                label: const Text('Kirim Rekomendasi Makanan Diet',
                    style: TextStyle(
                        color: Colors.white, fontWeight: FontWeight.w800)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF0EA5E9),
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(vertical: 13),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14)),
                ),
              ),
            ),
          ),
          if (_rekomMakanan.isEmpty)
            const SliverFillRemaining(
              hasScrollBody: false,
              child: Center(
                child: Text('Belum ada rekomendasi makanan diet.'),
              ),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
              sliver: SliverList.builder(
                itemCount: _rekomMakanan.length,
                itemBuilder: (context, index) {
                  final item = _rekomMakanan[index];
                  final id = (item['id'] ?? '').toString();
                  final peserta = (item['nama_user'] ??
                          item['user']?['nama_lengkap'] ??
                          'Peserta')
                      .toString();
                  final kategori =
                      (item['kategori'] ?? item['waktu_makan'] ?? 'Menu')
                          .toString();
                  final namaMenu =
                      (item['nama_makanan'] ?? item['nama_menu'] ?? '')
                          .toString();
                  final kalori = item['kalori'] ?? item['kalori_kkal'] ?? 0;
                  final protein = item['protein'] ?? 0;

                  return RepaintBoundary(
                    child: Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: const Color(0xFFE2E8F0)),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('[$kategori] $namaMenu',
                                    style: const TextStyle(
                                        fontWeight: FontWeight.w800,
                                        fontSize: 14)),
                                const SizedBox(height: 3),
                                Text(
                                  'Peserta: $peserta • $kalori kkal • Protein ${protein}g',
                                  style: const TextStyle(
                                      fontSize: 12, color: Color(0xFF64748B)),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.edit_rounded,
                                color: Color(0xFF0066CC), size: 20),
                            onPressed: () => _openFormMakanan(existing: item),
                          ),
                          IconButton(
                            icon: const Icon(Icons.delete_outline_rounded,
                                color: Color(0xFFDC2626), size: 20),
                            onPressed: () async {
                              final ok = await AuthService.instance
                                  .deleteCoachRekomendasiMakanan(id);
                              if (ok) _loadAll();
                            },
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
        ],
      ),
    );
  }

  // ── TAB 3: PROFIL PELATIH ──────────────────────────────────────────
  Widget _buildProfilTab() {
    final user = AuthService.instance.currentUser;
    final coach = user?.coach;

    return ListView(
      key: const PageStorageKey<String>('coach_profil_scroll'),
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.all(18),
      children: [
        Container(
          padding: const EdgeInsets.all(18),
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
                  const CircleAvatar(
                    radius: 28,
                    backgroundColor: Color(0xFFDBEAFE),
                    child: Icon(Icons.sports_rounded,
                        color: Color(0xFF0066CC), size: 30),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          coach?.nama ?? user?.name ?? 'Pelatih GERAK',
                          style: const TextStyle(
                              fontSize: 17, fontWeight: FontWeight.w900),
                        ),
                        Text(user?.email ?? '-',
                            style: const TextStyle(
                                fontSize: 12.5, color: Color(0xFF64748B))),
                        const SizedBox(height: 4),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: const Color(0xFFDCFCE7),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Text(
                            'Pelatih Terverifikasi',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF16A34A),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const Divider(height: 24),
              _infoRow('Tempat, Tanggal Lahir',
                  '${coach?.tempatLahir ?? '-'}, ${coach?.tanggalLahir ?? '-'} (${coach?.usia ?? '-'} thn)'),
              _infoRow('Nomor Handphone', coach?.noHp ?? '-'),
              _infoRow('Spesialisasi', coach?.spesialisasi ?? '-'),
              _infoRow('Bio / Pengalaman', coach?.bio ?? '-'),
            ],
          ),
        ),
        const SizedBox(height: 16),
        ElevatedButton.icon(
          onPressed: () async {
            await AuthService.instance.logout();
            if (!mounted) return;
            Navigator.of(context)
                .pushNamedAndRemoveUntil('/login', (route) => false);
          },
          icon: const Icon(Icons.logout_rounded, color: Colors.white),
          label: const Text('Keluar dari Akun Pelatih',
              style:
                  TextStyle(color: Colors.white, fontWeight: FontWeight.w800)),
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFFEF4444),
            elevation: 0,
            padding: const EdgeInsets.symmetric(vertical: 14),
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          ),
        ),
      ],
    );
  }

  Widget _infoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label,
              style: const TextStyle(fontSize: 11.5, color: Color(0xFF64748B))),
          const SizedBox(height: 2),
          Text(value,
              style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF0F172A))),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// DEDICATED BOTTOM SHEET WIDGET: FORM REKOMENDASI JADWAL OLAHRAGA 
// ═══════════════════════════════════════════════════════════════════════════
class _FormOlahragaSheet extends StatefulWidget {
  final List<JsonMap> activeClients;
  final JsonMap? existing;

  const _FormOlahragaSheet({
    required this.activeClients,
    this.existing,
  });

  @override
  State<_FormOlahragaSheet> createState() => _FormOlahragaSheetState();
}

class _FormOlahragaSheetState extends State<_FormOlahragaSheet> {
  late String _selectedUserId;
  late String _intensitas;
  late DateTime _tanggal;

  late final TextEditingController _namaOlahragaCtrl;
  late final TextEditingController _deskripsiCtrl;
  late final TextEditingController _durasiCtrl;
  late final TextEditingController _waktuCtrl;
  late final TextEditingController _targetCtrl;
  late final TextEditingController _catatanCtrl;

  bool _submitting = false;
  String? _errorMsg;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    _selectedUserId = existing != null
        ? (existing['user_id'] ?? '').toString()
        : (widget.activeClients.first['id_akun'] ??
                widget.activeClients.first['user_id'] ??
                widget.activeClients.first['user']?['id_akun'] ??
                '')
            .toString();

    _namaOlahragaCtrl = TextEditingController(
      text: (existing?['nama_olahraga'] ?? existing?['judul_latihan'] ?? '')
          .toString(),
    );
    _deskripsiCtrl = TextEditingController(
      text: (existing?['deskripsi'] ?? '').toString(),
    );
    _durasiCtrl = TextEditingController(
      text: (existing?['durasi'] ?? existing?['durasi_menit'] ?? '30')
          .toString(),
    );
    _waktuCtrl = TextEditingController(
      text: (existing?['waktu'] ?? existing?['waktu_latihan'] ?? '07:00')
          .toString(),
    );
    _targetCtrl = TextEditingController(
      text: (existing?['target'] ?? '').toString(),
    );
    _catatanCtrl = TextEditingController(
      text: (existing?['catatan'] ?? '').toString(),
    );

    final rawIntensitas = (existing?['intensitas'] ?? 'Sedang').toString();
    _intensitas = ['Ringan', 'Sedang', 'Berat'].contains(rawIntensitas)
        ? rawIntensitas
        : 'Sedang';

    _tanggal = DateTime.tryParse(
          (existing?['tanggal'] ?? existing?['tanggal_latihan'] ?? '')
              .toString(),
        ) ??
        DateTime.now().add(const Duration(days: 1));
  }

  @override
  void dispose() {
    _namaOlahragaCtrl.dispose();
    _deskripsiCtrl.dispose();
    _durasiCtrl.dispose();
    _waktuCtrl.dispose();
    _targetCtrl.dispose();
    _catatanCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickTime() async {
    final parts = _waktuCtrl.text.split(':');
    final initHour = int.tryParse(parts.isNotEmpty ? parts[0] : '7') ?? 7;
    final initMinute = int.tryParse(parts.length > 1 ? parts[1] : '0') ?? 0;

    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(
        hour: initHour.clamp(0, 23),
        minute: initMinute.clamp(0, 59),
      ),
    );
    if (picked != null && mounted) {
      _waktuCtrl.text =
          '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}';
    }
  }

  Future<void> _submit() async {
    if (_submitting) return;
    FocusScope.of(context).unfocus();

    if (_namaOlahragaCtrl.text.trim().isEmpty) {
      setState(() => _errorMsg = 'Nama olahraga wajib diisi.');
      return;
    }

    setState(() {
      _errorMsg = null;
      _submitting = true;
    });

    final tglStr =
        '${_tanggal.year.toString().padLeft(4, '0')}-${_tanggal.month.toString().padLeft(2, '0')}-${_tanggal.day.toString().padLeft(2, '0')}';

    final res = await AuthService.instance.saveCoachRekomendasiOlahraga(
      id: widget.existing?['id']?.toString(),
      payload: {
        'user_id': int.tryParse(_selectedUserId) ?? _selectedUserId,
        'nama_olahraga': _namaOlahragaCtrl.text.trim(),
        if (_deskripsiCtrl.text.trim().isNotEmpty)
          'deskripsi': _deskripsiCtrl.text.trim(),
        'tanggal': tglStr,
        'waktu':
            _waktuCtrl.text.trim().isEmpty ? '07:00' : _waktuCtrl.text.trim(),
        'durasi': int.tryParse(_durasiCtrl.text.trim()) ?? 30,
        'intensitas': _intensitas,
        if (_targetCtrl.text.trim().isNotEmpty) 'target': _targetCtrl.text.trim(),
        if (_catatanCtrl.text.trim().isNotEmpty)
          'catatan': _catatanCtrl.text.trim(),
      },
    );

    if (!mounted) return;
    setState(() => _submitting = false);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(res.message),
        backgroundColor:
            res.isSuccess ? const Color(0xFF16A34A) : const Color(0xFFDC2626),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );

    if (res.isSuccess) {
      Navigator.of(context).pop(true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final maxHeight = MediaQuery.sizeOf(context).height * 0.90;

    return AnimatedPadding(
      duration: const Duration(milliseconds: 160),
      curve: Curves.easeOutCubic,
      padding: EdgeInsets.only(bottom: bottomInset),
      child: Container(
        constraints: BoxConstraints(maxHeight: maxHeight),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Header Modal (Sticky di atas agar tidak ikut ter-scroll)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 12, 10),
              child: Column(
                children: [
                  Container(
                    width: 40,
                    height: 4,
                    margin: const EdgeInsets.only(bottom: 12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFCBD5E1),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          widget.existing == null
                              ? 'Kirim Rekomendasi Jadwal Olahraga'
                              : 'Edit Rekomendasi Jadwal Olahraga',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF0F172A),
                          ),
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.of(context).pop(false),
                        icon: const Icon(Icons.close_rounded,
                            color: Color(0xFF64748B)),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const Divider(height: 1, color: Color(0xFFE2E8F0)),

            // Body Scrollable dengan RepaintBoundary (Mencegah lag saat mengetik)
            Flexible(
              child: RepaintBoundary(
                child: ListView(
                  shrinkWrap: true,
                  physics: const BouncingScrollPhysics(),
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  padding: const EdgeInsets.fromLTRB(20, 14, 20, 14),
                  children: [
                    AnimatedSize(
                      duration: const Duration(milliseconds: 200),
                      curve: Curves.easeOutCubic,
                      child: _errorMsg == null
                          ? const SizedBox.shrink()
                          : Container(
                              margin: const EdgeInsets.only(bottom: 12),
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: const Color(0xFFFEF2F2),
                                borderRadius: BorderRadius.circular(12),
                                border:
                                    Border.all(color: const Color(0xFFFECACA)),
                              ),
                              child: Row(
                                children: [
                                  const Icon(Icons.error_outline_rounded,
                                      color: Color(0xFFDC2626), size: 18),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      _errorMsg!,
                                      style: const TextStyle(
                                        color: Color(0xFFB91C1C),
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                    ),
                    if (widget.existing == null) ...[
                      DropdownButtonFormField<String>(
                        initialValue: _selectedUserId,
                        decoration: _sheetInputDeco('Pilih Peserta'),
                        items: widget.activeClients.map((c) {
                          final u = c['user'] as JsonMap? ?? c;
                          final uid = (c['id_akun'] ??
                                  c['user_id'] ??
                                  u['id_akun'] ??
                                  '')
                              .toString();
                          final uname = (c['nama_lengkap'] ??
                                  u['nama_lengkap'] ??
                                  'Peserta GERAK')
                              .toString();
                          return DropdownMenuItem(
                              value: uid, child: Text(uname));
                        }).toList(),
                        onChanged: (v) {
                          if (v != null) {
                            setState(() => _selectedUserId = v);
                          }
                        },
                      ),
                      const SizedBox(height: 12),
                    ],
                    TextField(
                      controller: _namaOlahragaCtrl,
                      textInputAction: TextInputAction.next,
                      textCapitalization: TextCapitalization.sentences,
                      onChanged: (_) {
                        if (_errorMsg != null) setState(() => _errorMsg = null);
                      },
                      decoration:
                          _sheetInputDeco('Nama Olahraga (mis. Jogging Pagi)'),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _deskripsiCtrl,
                      textInputAction: TextInputAction.next,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: _sheetInputDeco(
                          'Deskripsi Singkat Latihan (opsional)'),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _durasiCtrl,
                            keyboardType: TextInputType.number,
                            textInputAction: TextInputAction.next,
                            decoration: _sheetInputDeco('Durasi (menit)'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextField(
                            controller: _waktuCtrl,
                            textInputAction: TextInputAction.next,
                            decoration: _sheetInputDeco('Jam (07:00)').copyWith(
                              suffixIcon: IconButton(
                                onPressed: _pickTime,
                                icon: const Icon(Icons.access_time_rounded,
                                    size: 19, color: Color(0xFF0066CC)),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Intensitas Latihan',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF475569),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: ['Ringan', 'Sedang', 'Berat'].map((level) {
                        final selected = _intensitas == level;
                        return Expanded(
                          child: Padding(
                            padding: EdgeInsets.only(
                                right: level == 'Berat' ? 0 : 8),
                            child: GestureDetector(
                              onTap: () => setState(() => _intensitas = level),
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 180),
                                curve: Curves.easeOutCubic,
                                padding:
                                    const EdgeInsets.symmetric(vertical: 10),
                                decoration: BoxDecoration(
                                  color: selected
                                      ? const Color(0xFF0066CC)
                                      : const Color(0xFFF1F5F9),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                alignment: Alignment.center,
                                child: Text(
                                  level,
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w800,
                                    color: selected
                                        ? Colors.white
                                        : const Color(0xFF475569),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _targetCtrl,
                            textInputAction: TextInputAction.next,
                            decoration: _sheetInputDeco('Target (mis. 3 km)'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: InkWell(
                            borderRadius: BorderRadius.circular(12),
                            onTap: () async {
                              final picked = await showDatePicker(
                                context: context,
                                initialDate: _tanggal,
                                firstDate: DateTime.now()
                                    .subtract(const Duration(days: 1)),
                                lastDate: DateTime.now()
                                    .add(const Duration(days: 365)),
                              );
                              if (picked != null && mounted) {
                                setState(() => _tanggal = picked);
                              }
                            },
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 14),
                              decoration: BoxDecoration(
                                border:
                                    Border.all(color: const Color(0xFFCBD5E1)),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Row(
                                children: [
                                  const Icon(Icons.calendar_today_rounded,
                                      size: 16, color: Color(0xFF0066CC)),
                                  const SizedBox(width: 6),
                                  Expanded(
                                    child: Text(
                                      '${_tanggal.year}-${_tanggal.month.toString().padLeft(2, '0')}-${_tanggal.day.toString().padLeft(2, '0')}',
                                      style: const TextStyle(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w700,
                                        color: Color(0xFF0F172A),
                                      ),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _catatanCtrl,
                      maxLines: 2,
                      textInputAction: TextInputAction.done,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: _sheetInputDeco('Catatan instruksi Pelatih'),
                    ),
                  ],
                ),
              ),
            ),

            // Footer Tombol Kirim (Sticky di bawah)
            Container(
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 18),
              decoration: const BoxDecoration(
                color: Colors.white,
                border: Border(top: BorderSide(color: Color(0xFFE2E8F0))),
              ),
              child: SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _submitting ? null : _submit,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF0066CC),
                    foregroundColor: Colors.white,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14)),
                  ),
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 180),
                    child: _submitting
                        ? const SizedBox(
                            key: ValueKey('loading'),
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.4,
                              color: Colors.white,
                            ),
                          )
                        : const Text(
                            'Kirim Rekomendasi Olahraga',
                            key: ValueKey('text'),
                            style: TextStyle(fontWeight: FontWeight.w800),
                          ),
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

// ═══════════════════════════════════════════════════════════════════════════
// DEDICATED BOTTOM SHEET WIDGET: FORM REKOMENDASI MAKANAN DIET (ZERO LAG)
// ═══════════════════════════════════════════════════════════════════════════
class _FormMakananSheet extends StatefulWidget {
  final List<JsonMap> activeClients;
  final JsonMap? existing;

  const _FormMakananSheet({
    required this.activeClients,
    this.existing,
  });

  @override
  State<_FormMakananSheet> createState() => _FormMakananSheetState();
}

class _FormMakananSheetState extends State<_FormMakananSheet> {
  late String _selectedUserId;
  late String _kategori;

  late final TextEditingController _namaMakananCtrl;
  late final TextEditingController _deskripsiCtrl;
  late final TextEditingController _kaloriCtrl;
  late final TextEditingController _proteinCtrl;
  late final TextEditingController _karboCtrl;
  late final TextEditingController _lemakCtrl;
  late final TextEditingController _waktuKonsumsiCtrl;
  late final TextEditingController _catatanCtrl;

  bool _submitting = false;
  String? _errorMsg;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    _selectedUserId = existing != null
        ? (existing['user_id'] ?? '').toString()
        : (widget.activeClients.first['id_akun'] ??
                widget.activeClients.first['user_id'] ??
                widget.activeClients.first['user']?['id_akun'] ??
                '')
            .toString();

    _namaMakananCtrl = TextEditingController(
      text: (existing?['nama_makanan'] ?? existing?['nama_menu'] ?? '')
          .toString(),
    );
    _deskripsiCtrl = TextEditingController(
      text: (existing?['deskripsi'] ?? '').toString(),
    );
    _kaloriCtrl = TextEditingController(
      text: (existing?['kalori'] ?? existing?['kalori_kkal'] ?? '350')
          .toString(),
    );
    _proteinCtrl = TextEditingController(
      text: (existing?['protein'] ?? '25').toString(),
    );
    _karboCtrl = TextEditingController(
      text: (existing?['karbohidrat'] ?? '40').toString(),
    );
    _lemakCtrl = TextEditingController(
      text: (existing?['lemak'] ?? '10').toString(),
    );
    _waktuKonsumsiCtrl = TextEditingController(
      text: (existing?['waktu_konsumsi'] ?? '07:30').toString(),
    );
    _catatanCtrl = TextEditingController(
      text: (existing?['catatan'] ?? '').toString(),
    );

    final rawKategori =
        (existing?['kategori'] ?? existing?['waktu_makan'] ?? 'Sarapan')
            .toString();
    _kategori = ['Sarapan', 'Makan Siang', 'Makan Malam', 'Camilan']
            .contains(rawKategori)
        ? rawKategori
        : 'Sarapan';
  }

  @override
  void dispose() {
    _namaMakananCtrl.dispose();
    _deskripsiCtrl.dispose();
    _kaloriCtrl.dispose();
    _proteinCtrl.dispose();
    _karboCtrl.dispose();
    _lemakCtrl.dispose();
    _waktuKonsumsiCtrl.dispose();
    _catatanCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickTime() async {
    final parts = _waktuKonsumsiCtrl.text.split(':');
    final initHour = int.tryParse(parts.isNotEmpty ? parts[0] : '7') ?? 7;
    final initMinute = int.tryParse(parts.length > 1 ? parts[1] : '30') ?? 30;

    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(
        hour: initHour.clamp(0, 23),
        minute: initMinute.clamp(0, 59),
      ),
    );
    if (picked != null && mounted) {
      _waktuKonsumsiCtrl.text =
          '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}';
    }
  }

  Future<void> _submit() async {
    if (_submitting) return;
    FocusScope.of(context).unfocus();

    if (_namaMakananCtrl.text.trim().isEmpty) {
      setState(() => _errorMsg = 'Nama menu makanan diet wajib diisi.');
      return;
    }

    setState(() {
      _errorMsg = null;
      _submitting = true;
    });

    final res = await AuthService.instance.saveCoachRekomendasiMakanan(
      id: widget.existing?['id']?.toString(),
      payload: {
        'user_id': int.tryParse(_selectedUserId) ?? _selectedUserId,
        'kategori': _kategori,
        'nama_makanan': _namaMakananCtrl.text.trim(),
        if (_deskripsiCtrl.text.trim().isNotEmpty)
          'deskripsi': _deskripsiCtrl.text.trim(),
        'kalori': int.tryParse(_kaloriCtrl.text.trim()) ?? 350,
        'protein': double.tryParse(_proteinCtrl.text.trim()) ?? 0,
        'karbohidrat': double.tryParse(_karboCtrl.text.trim()) ?? 0,
        'lemak': double.tryParse(_lemakCtrl.text.trim()) ?? 0,
        if (_waktuKonsumsiCtrl.text.trim().isNotEmpty)
          'waktu_konsumsi': _waktuKonsumsiCtrl.text.trim(),
        if (_catatanCtrl.text.trim().isNotEmpty)
          'catatan': _catatanCtrl.text.trim(),
      },
    );

    if (!mounted) return;
    setState(() => _submitting = false);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(res.message),
        backgroundColor:
            res.isSuccess ? const Color(0xFF16A34A) : const Color(0xFFDC2626),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );

    if (res.isSuccess) {
      Navigator.of(context).pop(true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final maxHeight = MediaQuery.sizeOf(context).height * 0.90;

    return AnimatedPadding(
      duration: const Duration(milliseconds: 160),
      curve: Curves.easeOutCubic,
      padding: EdgeInsets.only(bottom: bottomInset),
      child: Container(
        constraints: BoxConstraints(maxHeight: maxHeight),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Header Modal (Sticky di atas)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 12, 10),
              child: Column(
                children: [
                  Container(
                    width: 40,
                    height: 4,
                    margin: const EdgeInsets.only(bottom: 12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFCBD5E1),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          widget.existing == null
                              ? 'Kirim Rekomendasi Makanan Diet'
                              : 'Edit Rekomendasi Makanan Diet',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF0F172A),
                          ),
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.of(context).pop(false),
                        icon: const Icon(Icons.close_rounded,
                            color: Color(0xFF64748B)),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const Divider(height: 1, color: Color(0xFFE2E8F0)),

            // Body Scrollable dengan RepaintBoundary
            Flexible(
              child: RepaintBoundary(
                child: ListView(
                  shrinkWrap: true,
                  physics: const BouncingScrollPhysics(),
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  padding: const EdgeInsets.fromLTRB(20, 14, 20, 14),
                  children: [
                    AnimatedSize(
                      duration: const Duration(milliseconds: 200),
                      curve: Curves.easeOutCubic,
                      child: _errorMsg == null
                          ? const SizedBox.shrink()
                          : Container(
                              margin: const EdgeInsets.only(bottom: 12),
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: const Color(0xFFFEF2F2),
                                borderRadius: BorderRadius.circular(12),
                                border:
                                    Border.all(color: const Color(0xFFFECACA)),
                              ),
                              child: Row(
                                children: [
                                  const Icon(Icons.error_outline_rounded,
                                      color: Color(0xFFDC2626), size: 18),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      _errorMsg!,
                                      style: const TextStyle(
                                        color: Color(0xFFB91C1C),
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                    ),
                    if (widget.existing == null) ...[
                      DropdownButtonFormField<String>(
                        initialValue: _selectedUserId,
                        decoration: _sheetInputDeco('Pilih Peserta'),
                        items: widget.activeClients.map((c) {
                          final u = c['user'] as JsonMap? ?? c;
                          final uid = (c['id_akun'] ??
                                  c['user_id'] ??
                                  u['id_akun'] ??
                                  '')
                              .toString();
                          final uname = (c['nama_lengkap'] ??
                                  u['nama_lengkap'] ??
                                  'Peserta GERAK')
                              .toString();
                          return DropdownMenuItem(
                              value: uid, child: Text(uname));
                        }).toList(),
                        onChanged: (v) {
                          if (v != null) {
                            setState(() => _selectedUserId = v);
                          }
                        },
                      ),
                      const SizedBox(height: 12),
                    ],
                    const Text(
                      'Kategori Waktu Makan',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF475569),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        'Sarapan',
                        'Makan Siang',
                        'Makan Malam',
                        'Camilan'
                      ].map((kat) {
                        final selected = _kategori == kat;
                        return GestureDetector(
                          onTap: () => setState(() => _kategori = kat),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 180),
                            curve: Curves.easeOutCubic,
                            padding: const EdgeInsets.symmetric(
                                horizontal: 14, vertical: 9),
                            decoration: BoxDecoration(
                              color: selected
                                  ? const Color(0xFF0066CC)
                                  : const Color(0xFFF1F5F9),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              kat,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                                color: selected
                                    ? Colors.white
                                    : const Color(0xFF475569),
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          flex: 3,
                          child: TextField(
                            controller: _namaMakananCtrl,
                            textInputAction: TextInputAction.next,
                            textCapitalization: TextCapitalization.sentences,
                            onChanged: (_) {
                              if (_errorMsg != null) {
                                setState(() => _errorMsg = null);
                              }
                            },
                            decoration: _sheetInputDeco('Nama Menu Diet'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          flex: 2,
                          child: TextField(
                            controller: _waktuKonsumsiCtrl,
                            textInputAction: TextInputAction.next,
                            decoration: _sheetInputDeco('Jam (07:30)').copyWith(
                              suffixIcon: IconButton(
                                onPressed: _pickTime,
                                icon: const Icon(Icons.access_time_rounded,
                                    size: 19, color: Color(0xFF0066CC)),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _deskripsiCtrl,
                      textInputAction: TextInputAction.next,
                      textCapitalization: TextCapitalization.sentences,
                      decoration:
                          _sheetInputDeco('Deskripsi Menu / Bahan (opsional)'),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _kaloriCtrl,
                            keyboardType: TextInputType.number,
                            textInputAction: TextInputAction.next,
                            decoration: _sheetInputDeco('Kalori (kkal)'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextField(
                            controller: _proteinCtrl,
                            keyboardType: const TextInputType.numberWithOptions(
                                decimal: true),
                            textInputAction: TextInputAction.next,
                            decoration: _sheetInputDeco('Protein (g)'),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _karboCtrl,
                            keyboardType: const TextInputType.numberWithOptions(
                                decimal: true),
                            textInputAction: TextInputAction.next,
                            decoration: _sheetInputDeco('Karbohidrat (g)'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextField(
                            controller: _lemakCtrl,
                            keyboardType: const TextInputType.numberWithOptions(
                                decimal: true),
                            textInputAction: TextInputAction.next,
                            decoration: _sheetInputDeco('Lemak (g)'),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _catatanCtrl,
                      maxLines: 2,
                      textInputAction: TextInputAction.done,
                      textCapitalization: TextCapitalization.sentences,
                      decoration:
                          _sheetInputDeco('Catatan saran penyajian Pelatih'),
                    ),
                  ],
                ),
              ),
            ),

            // Footer Tombol Simpan (Sticky di bawah)
            Container(
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 18),
              decoration: const BoxDecoration(
                color: Colors.white,
                border: Border(top: BorderSide(color: Color(0xFFE2E8F0))),
              ),
              child: SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _submitting ? null : _submit,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF0066CC),
                    foregroundColor: Colors.white,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14)),
                  ),
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 180),
                    child: _submitting
                        ? const SizedBox(
                            key: ValueKey('loading'),
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.4,
                              color: Colors.white,
                            ),
                          )
                        : const Text(
                            'Simpan Rekomendasi Makanan',
                            key: ValueKey('text'),
                            style: TextStyle(fontWeight: FontWeight.w800),
                          ),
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

InputDecoration _sheetInputDeco(String label) {
  return InputDecoration(
    labelText: label,
    labelStyle: const TextStyle(fontSize: 13, color: Color(0xFF64748B)),
    filled: true,
    fillColor: const Color(0xFFF8FAFC),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: Color(0xFF0066CC), width: 1.5),
    ),
    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
  );
}