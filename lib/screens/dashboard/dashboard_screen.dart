import 'dart:io';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:intl/intl.dart';
import '../../models/jadwal_item.dart';
import '../../models/riwayat_item.dart';
import '../../services/auth_service.dart';
import '../../services/jadwal_service.dart';
import '../../widgets/bottom_nav_bar.dart';
import '../../widgets/gerak_animations.dart';
import '../../widgets/weekly_weight_card.dart';
import '../notifikasi/notifikasi_screen.dart';
import '../profil/profil_screen.dart';
import '../main_navigation_screen.dart';

class _SapaanWaktuInfo {
  final String salam;
  final String judulBanner;
  final String subjudulSaran;
  final String labelWaktu;
  final IconData ikon;
  final List<Color> gradientColors;
  final Color shadowColor;

  const _SapaanWaktuInfo({
    required this.salam,
    required this.judulBanner,
    required this.subjudulSaran,
    required this.labelWaktu,
    required this.ikon,
    required this.gradientColors,
    required this.shadowColor,
  });
}

class DashboardScreen extends StatefulWidget {
  final bool showBottomNav;
  const DashboardScreen({super.key, this.showBottomNav = true});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  String _namaPengguna = AuthService.instance.currentUser?.name ?? 'Sobat GERAK';
  int _serverLangkahHariIni = 0;
  double _serverKaloriHariIni = 0;

  List<JsonMap> _edukasiList = [];
  final GlobalKey<WeeklyWeightCardState> _weightCardKey =
      GlobalKey<WeeklyWeightCardState>();

  @override
  void initState() {
    super.initState();
    AuthService.instance.addListener(_onAuthChanged);
    JadwalService.instance.addListener(_onStateChanged);
    RiwayatService.instance.addListener(_onStateChanged);
    JadwalService.instance.initialize();
    RiwayatService.instance.initialize();
    _loadDashboardFromServer();
  }

  @override
  void dispose() {
    AuthService.instance.removeListener(_onAuthChanged);
    JadwalService.instance.removeListener(_onStateChanged);
    RiwayatService.instance.removeListener(_onStateChanged);
    super.dispose();
  }

  void _onAuthChanged() {
    if (!mounted) return;
    setState(() {
      final user = AuthService.instance.currentUser;
      if (user != null) {
        _namaPengguna = user.name;
      }
    });
  }

  void _onStateChanged() {
    if (mounted) setState(() {});
  }

  /// Menentukan sapaan dinamis Pagi / Siang / Sore / Malam berdasarkan jam lokal
  _SapaanWaktuInfo _getSapaanWaktu() {
    final jam = DateTime.now().hour;

    if (jam >= 4 && jam < 11) {
      return const _SapaanWaktuInfo(
        salam: 'Selamat Pagi',
        judulBanner: 'Awali pagi dengan langkah sehat!',
        subjudulSaran: 'Pemanasan ringan atau lari pagi bikin energi seharian penuh.',
        labelWaktu: 'FOKUS PAGI • KETUK MULAI LARI',
        ikon: Icons.wb_sunny_rounded,
        gradientColors: [Color(0xFF38BDF8), Color(0xFF1D5FC9)],
        shadowColor: Color(0xFF1D5FC9),
      );
    } else if (jam >= 11 && jam < 15) {
      return const _SapaanWaktuInfo(
        salam: 'Selamat Siang',
        judulBanner: 'Tetap aktif di tengah aktivitas!',
        subjudulSaran: 'Cukup 10–15 menit jalan santai & jaga asupan air putih.',
        labelWaktu: 'FOKUS SIANG • KETUK MULAI AKTIVITAS',
        ikon: Icons.light_mode_rounded,
        gradientColors: [Color(0xFF4F8FF7), Color(0xFF1E40AF)],
        shadowColor: Color(0xFF1E40AF),
      );
    } else if (jam >= 15 && jam < 18) {
      return const _SapaanWaktuInfo(
        salam: 'Selamat Sore',
        judulBanner: 'Waktunya gerak sore biar bugar!',
        subjudulSaran: 'Udara sore pas untuk jogging santai atau selesaikan jadwalmu.',
        labelWaktu: 'FOKUS SORE • KETUK MULAI LARI',
        ikon: Icons.wb_twilight_rounded,
        gradientColors: [Color(0xFF3B82F6), Color(0xFF4338CA)],
        shadowColor: Color(0xFF4338CA),
      );
    } else {
      return const _SapaanWaktuInfo(
        salam: 'Selamat Malam',
        judulBanner: 'Tutup hari dengan peregangan ringan',
        subjudulSaran: 'Cek jadwal latihan hari ini sebelum istirahat cukup.',
        labelWaktu: 'FOKUS MALAM • KETUK MULAI TRACKING',
        ikon: Icons.nightlight_round,
        gradientColors: [Color(0xFF2563EB), Color(0xFF1E1B4B)],
        shadowColor: Color(0xFF1E1B4B),
      );
    }
  }

  /// Menghitung Streak Harian beruntun:
  /// 1 hari terhitung aktif jika user melakukan tracking lari/jalan ATAU mencentang minimal 1 jadwal selesai.
  int get _streakHarian {
    final activeDays = <DateTime>{};

    // 1. Dari seluruh sesi tracking olahraga (berjalan / berlari)
    for (final item in RiwayatService.instance.semuaRiwayat) {
      activeDays.add(
        DateTime(item.tanggal.year, item.tanggal.month, item.tanggal.day),
      );
    }

    // 2. Dari seluruh jadwal latihan yang sudah dicentang selesai
    for (final jadwal in JadwalService.instance.semuaJadwal) {
      if (jadwal.selesai) {
        activeDays.add(
          DateTime(
            jadwal.tanggal.year,
            jadwal.tanggal.month,
            jadwal.tanggal.day,
          ),
        );
      }
    }

    if (activeDays.isEmpty) return 0;

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = today.subtract(const Duration(days: 1));

    DateTime cursor;
    if (activeDays.contains(today)) {
      cursor = today;
    } else if (activeDays.contains(yesterday)) {
      cursor = yesterday;
    } else {
      return 0;
    }

    int streak = 0;
    while (activeDays.contains(cursor)) {
      streak++;
      cursor = cursor.subtract(const Duration(days: 1));
    }
    return streak;
  }

  bool get _hariIniSudahAktif {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    final adaTracking = RiwayatService.instance.semuaRiwayat.any((e) =>
        e.tanggal.year == today.year &&
        e.tanggal.month == today.month &&
        e.tanggal.day == today.day);
    if (adaTracking) return true;

    final adaJadwalSelesai = JadwalService.instance.semuaJadwal.any((j) =>
        j.selesai &&
        j.tanggal.year == today.year &&
        j.tanggal.month == today.month &&
        j.tanggal.day == today.day);
    return adaJadwalSelesai;
  }

  int get _effectiveLangkahHariIni {
    final lokalHariIni = RiwayatService.instance.aktivitasHariIni
        .fold<int>(0, (sum, e) => sum + e.langkah);
    return math.max(_serverLangkahHariIni, lokalHariIni);
  }

  double get _effectiveKaloriHariIni {
    final lokalKalori = RiwayatService.instance.aktivitasHariIni
        .fold<double>(0.0, (sum, e) => sum + e.kalori);
    return math.max(_serverKaloriHariIni, lokalKalori);
  }

  Future<void> _loadDashboardFromServer({bool refreshWeightCard = false}) async {
    if (refreshWeightCard) {
      _weightCardKey.currentState?.loadWeeklyData();
    }
    await JadwalService.instance.syncFromServer();
    await RiwayatService.instance.syncFromServer();
    final data = await AuthService.instance.fetchDashboardData();
    final edukasi = await AuthService.instance.fetchEdukasiList();

    if (!mounted) return;

    setState(() {
      _edukasiList = edukasi;

      if (data != null) {
        final user = data['user'] as JsonMap?;
        final hariIni = data['hari_ini'] as JsonMap?;

        if (user != null) {
          _namaPengguna = user['nama_lengkap']?.toString() ?? _namaPengguna;
        }
        if (hariIni != null) {
          _serverLangkahHariIni =
              int.tryParse(hariIni['langkah']?.toString() ?? '') ?? 0;
          _serverKaloriHariIni =
              double.tryParse(hariIni['kalori']?.toString() ?? '') ?? 0;
        }
      }
    });
  }

  String? _extractYoutubeId(String? url) {
    if (url == null || url.isEmpty) return null;
    final regExp = RegExp(
      r'(?:youtube\.com\/(?:[^\/]+\/.+\/|(?:v|e(?:mbed)?)\/|.*[?&]v=)|youtu\.be\/)([^"&?\/\s]{11})',
    );
    final match = regExp.firstMatch(url);
    return match?.group(1);
  }

  String _formatTanggalPublish(String? rawDate) {
    if (rawDate == null || rawDate.isEmpty) return '';
    final dt = DateTime.tryParse(rawDate);
    if (dt == null) return rawDate;
    return DateFormat('d MMM yyyy', 'id_ID').format(dt);
  }

  Future<void> _bukaKontenEdukasi(JsonMap item) async {
    var urlStr = (item['url_video_youtube']?.toString() ?? '').trim();
    if (urlStr.isNotEmpty) {
      if (!urlStr.startsWith('http://') && !urlStr.startsWith('https://')) {
        urlStr = 'https://$urlStr';
      }
      final uri = Uri.tryParse(urlStr);
      if (uri != null) {
        try {
          final launched = await launchUrl(
            uri,
            mode: LaunchMode.externalApplication,
          );
          if (launched) return;
        } catch (_) {}
      }
    }

    if (!mounted) return;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.65,
        maxChildSize: 0.9,
        builder: (_, controller) => ListView(
          controller: controller,
          padding: const EdgeInsets.all(22),
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              item['judul']?.toString() ?? 'Edukasi GERAK',
              style: const TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.w800,
                color: Color(0xFF0F172A),
              ),
            ),
            if ((item['tanggal_publish']?.toString() ?? '').isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(
                'Dipublikasikan: ${_formatTanggalPublish(item['tanggal_publish']?.toString())}',
                style: const TextStyle(
                  fontSize: 12,
                  color: Color(0xFF64748B),
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
            const SizedBox(height: 12),
            Text(
              item['konten_teks']?.toString() ??
                  item['deskripsi']?.toString() ??
                  '',
              style: const TextStyle(
                fontSize: 14,
                color: Color(0xFF334155),
                height: 1.6,
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.sizeOf(context).width;
    final horizontalPad = screenWidth < 360 ? 14.0 : 20.0;

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: RefreshIndicator(
          color: const Color(0xFF1D5FC9),
          onRefresh: () => _loadDashboardFromServer(refreshWeightCard: true),
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding:
                EdgeInsets.symmetric(horizontal: horizontalPad, vertical: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                GerakEntrance(delayMs: 0, child: _buildHeader(screenWidth)),
                const SizedBox(height: 14),
                GerakEntrance(
                    delayMs: 80, child: _buildBannerSapaanCard(screenWidth)),
                const SizedBox(height: 16),
                GerakEntrance(
                    delayMs: 160, child: _buildLatihanCard(screenWidth)),
                const SizedBox(height: 14),
                GerakEntrance(
                  delayMs: 240,
                  child: Row(
                    children: [
                      Expanded(child: _buildLangkahCard(screenWidth)),
                      SizedBox(width: screenWidth < 360 ? 10 : 14),
                      Expanded(child: _buildKaloriCard(screenWidth)),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                GerakEntrance(
                  delayMs: 320,
                  child: WeeklyWeightCard(
                    key: _weightCardKey,
                    onWeightUpdated: _loadDashboardFromServer,
                  ),
                ),
                if (_edukasiList.isNotEmpty) ...[
                  const SizedBox(height: 20),
                  GerakEntrance(
                      delayMs: 380, child: _buildEdukasiSection(screenWidth)),
                ],
                const SizedBox(height: 16),
              ],
            ),
          ),
        ),
      ),
      bottomNavigationBar:
          widget.showBottomNav ? const AppBottomNavBar(currentIndex: 0) : null,
    );
  }

  Widget _buildHeader(double screenWidth) {
    final photoPath = AuthService.instance.currentUser?.photoPath;
    final streakHari = _streakHarian;
    final aktifHariIni = _hariIniSudahAktif;
    final isSmall = screenWidth < 360;

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Flexible(
                    child: Text(
                      'Hai, $_namaPengguna',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: isSmall ? 18.5 : 21.5,
                        fontWeight: FontWeight.w800,
                        color: const Color(0xFF1F2937),
                      ),
                    ),
                  ),
                  const SizedBox(width: 5),
                  Text('👋', style: TextStyle(fontSize: isSmall ? 17 : 20)),
                ],
              ),
              const SizedBox(height: 2),
              Text(
                aktifHariIni
                    ? 'Streak hari ini terjaga! Mantap 🔥'
                    : 'Ayo gerak atau selesaikan 1 jadwal hari ini!',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: aktifHariIni
                      ? const Color(0xFF16A34A)
                      : const Color(0xFF4B5563),
                  fontSize: isSmall ? 11.5 : 12.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Badge Streak Harian dengan animasi scale setiap kali angka berubah
            GerakBouncyTap(
              onTap: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      streakHari > 0
                          ? 'Streak aktif $streakHari hari berturut-turut! Lakukan tracking atau selesaikan 1 jadwal setiap hari.'
                          : 'Belum ada streak aktif. Mulai tracking atau centang 1 jadwal latihan hari ini!',
                    ),
                    behavior: SnackBarBehavior.floating,
                    duration: const Duration(seconds: 3),
                  ),
                );
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                padding: EdgeInsets.symmetric(
                  horizontal: isSmall ? 10 : 13,
                  vertical: 6.5,
                ),
                decoration: BoxDecoration(
                  color: aktifHariIni
                      ? const Color(0xFFFFDF7D)
                      : const Color(0xFFF3F4F6),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: aktifHariIni
                        ? const Color(0xFFF59E0B).withValues(alpha: 0.45)
                        : const Color(0xFFE5E7EB),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      aktifHariIni ? '🔥' : '⚡',
                      style: TextStyle(fontSize: isSmall ? 12.5 : 14),
                    ),
                    const SizedBox(width: 4),
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 280),
                      transitionBuilder: (child, anim) => ScaleTransition(
                        scale: anim,
                        child: child,
                      ),
                      child: Text(
                        '$streakHari Hari',
                        key: ValueKey<int>(streakHari),
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: isSmall ? 11.5 : 12.5,
                          color: const Color(0xFF374151),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            SizedBox(width: isSmall ? 7 : 10),
            GerakBouncyTap(
              onTap: () {
                final nav = MainNavigationController.of(context);
                if (nav != null) {
                  nav.switchTab(4);
                } else {
                  Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const ProfilScreen()),
                  );
                }
              },
              child: Container(
                width: isSmall ? 34 : 38,
                height: isSmall ? 34 : 38,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: const Color(0xFF2F80ED), width: 2),
                ),
                child: ClipOval(
                  child: _buildHeaderAvatar(photoPath),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildHeaderAvatar(String? photoPath) {
    if (photoPath != null && photoPath.isNotEmpty) {
      if (photoPath.startsWith('http')) {
        return Image.network(
          photoPath,
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => _buildFallbackHeaderAvatar(),
        );
      }
      final file = File(photoPath);
      if (file.existsSync()) {
        return Image.file(
          file,
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => _buildFallbackHeaderAvatar(),
        );
      }
    }
    return _buildFallbackHeaderAvatar();
  }

  Widget _buildFallbackHeaderAvatar() {
    return Image.asset(
      'assets/images/profile_user.png',
      fit: BoxFit.cover,
      errorBuilder: (_, _, _) => Container(
        color: const Color(0xFFDBEAFE),
        child: const Icon(
          Icons.person_rounded,
          color: Color(0xFF2F80ED),
          size: 20,
        ),
      ),
    );
  }

  /// Banner Sapaan Dinamis (Pagi, Siang, Sore, Malam) dengan Animasi & Responsif
  Widget _buildBannerSapaanCard(double screenWidth) {
    final sapaan = _getSapaanWaktu();
    final isSmall = screenWidth < 360;

    return GerakBouncyTap(
      onTap: () {
        final nav = MainNavigationController.of(context);
        if (nav != null) nav.switchTab(2);
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 450),
        width: double.infinity,
        padding: EdgeInsets.symmetric(
          horizontal: isSmall ? 14 : 18,
          vertical: isSmall ? 15 : 18,
        ),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: sapaan.gradientColors,
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: sapaan.shadowColor.withValues(alpha: 0.32),
              blurRadius: 14,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      GerakPulseBeacon(
                        pulseColor: Colors.white,
                        child: Container(
                          width: 9,
                          height: 9,
                          decoration: const BoxDecoration(
                            color: Colors.white,
                            shape: BoxShape.circle,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          sapaan.labelWaktu,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.92),
                            fontWeight: FontWeight.w700,
                            fontSize: isSmall ? 10 : 11,
                            letterSpacing: 0.4,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      '${sapaan.salam}, $_namaPengguna!',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                        fontSize: isSmall ? 11 : 12,
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    sapaan.judulBanner,
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                      fontSize: isSmall ? 15 : 16.5,
                      height: 1.25,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    sapaan.subjudulSaran,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.88),
                      fontWeight: FontWeight.w500,
                      fontSize: isSmall ? 11 : 12,
                      height: 1.35,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Column(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                GestureDetector(
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                          builder: (_) => const NotifikasiScreen()),
                    );
                  },
                  child: Container(
                    padding: const EdgeInsets.all(7),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.18),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.notifications_rounded,
                      color: Colors.white,
                      size: isSmall ? 20 : 22,
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                GerakFloatingIcon(
                  distance: 3.5,
                  child: Icon(
                    sapaan.ikon,
                    color: Colors.white.withValues(alpha: 0.9),
                    size: isSmall ? 30 : 34,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLatihanCard(double screenWidth) {
    final jadwalHariIni = JadwalService.instance.hariIni;
    final daftarTampil = jadwalHariIni.isNotEmpty
        ? jadwalHariIni
        : JadwalService.instance.semuaJadwal.take(3).toList();
    final isSmall = screenWidth < 360;

    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(isSmall ? 14 : 18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: const Color(0xFFE5EAF3), width: 1.2),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Transform.rotate(
                    angle: -0.5,
                    child: const Icon(
                      Icons.fitness_center_rounded,
                      color: Color(0xFF00A3FF),
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Latihan Hari ini',
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: isSmall ? 14 : 15,
                      color: const Color(0xFF1F2937),
                    ),
                  ),
                ],
              ),
              GestureDetector(
                onTap: () {
                  final nav = MainNavigationController.of(context);
                  if (nav != null) nav.switchTab(1);
                },
                child: const Text(
                  'Lihat semua',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF0077E6),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (daftarTampil.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 8),
              child: Text(
                'Belum ada jadwal latihan hari ini. Ketuk "Lihat semua" untuk membuat jadwal.',
                style: TextStyle(
                  fontSize: 12.5,
                  color: Color(0xFF64748B),
                ),
              ),
            )
          else
            ...List.generate(daftarTampil.length, (index) {
              final JadwalItem item = daftarTampil[index];
              return Padding(
                padding: EdgeInsets.only(
                    bottom: index < daftarTampil.length - 1 ? 10 : 0),
                child: GerakBouncyTap(
                  scaleDown: 0.98,
                  onTap: () => JadwalService.instance.toggleSelesai(item),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 280),
                    curve: Curves.easeOutCubic,
                    width: double.infinity,
                    padding: EdgeInsets.symmetric(
                      horizontal: isSmall ? 12 : 16,
                      vertical: 11,
                    ),
                    decoration: BoxDecoration(
                      color: item.selesai
                          ? const Color(0xFFD6EEFF)
                          : const Color(0xFFF1F7FF),
                      borderRadius: BorderRadius.circular(22),
                    ),
                    child: Row(
                      children: [
                        AnimatedScale(
                          scale: item.selesai ? 1.08 : 1.0,
                          duration: const Duration(milliseconds: 220),
                          curve: Curves.elasticOut,
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 220),
                            width: 22,
                            height: 22,
                            decoration: BoxDecoration(
                              color: item.selesai
                                  ? const Color(0xFF0084FF)
                                  : Colors.transparent,
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(
                                color: item.selesai
                                    ? const Color(0xFF0084FF)
                                    : const Color(0xFF1F2937),
                                width: 1.6,
                              ),
                            ),
                            child: item.selesai
                                ? const Icon(
                                    Icons.check_rounded,
                                    color: Colors.white,
                                    size: 16,
                                  )
                                : null,
                          ),
                        ),
                        SizedBox(width: isSmall ? 10 : 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                item.judul,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: isSmall ? 13 : 13.5,
                                  decoration: item.selesai
                                      ? TextDecoration.lineThrough
                                      : TextDecoration.none,
                                  color: const Color(0xFF1F2937),
                                ),
                              ),
                              const SizedBox(height: 1),
                              Text(
                                item.kategoriWaktu,
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: Color(0xFF4B5563),
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: isSmall ? 10 : 13,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: item.selesai
                                ? const Color(0xFF8DC8FF)
                                : const Color(0xFFDBEAFE),
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Text(
                            item.labelBadge,
                            style: const TextStyle(
                              color: Color(0xFF0F4882),
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                            ),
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

  Widget _buildEdukasiSection(double screenWidth) {
    final cardWidth = (screenWidth * 0.66).clamp(215.0, 260.0);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Row(
          children: [
            Icon(Icons.play_circle_fill_rounded,
                color: Color(0xFFEF4444), size: 22),
            SizedBox(width: 8),
            Text(
              'Edukasi & Video Latihan',
              style: TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 15.5,
                color: Color(0xFF1F2937),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 228,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: _edukasiList.length,
            separatorBuilder: (_, _) => const SizedBox(width: 14),
            itemBuilder: (context, index) {
              final item = _edukasiList[index];
              final videoUrl = item['url_video_youtube']?.toString();
              final ytId = _extractYoutubeId(videoUrl);
              final customThumb = item['thumbnail']?.toString();
              final thumbUrl = (customThumb != null && customThumb.isNotEmpty)
                  ? customThumb
                  : (ytId != null
                      ? 'https://img.youtube.com/vi/$ytId/hqdefault.jpg'
                      : null);
              final isVideo =
                  ytId != null || (videoUrl != null && videoUrl.isNotEmpty);
              final tglPublish =
                  _formatTanggalPublish(item['tanggal_publish']?.toString());

              return GerakBouncyTap(
                onTap: () => _bukaKontenEdukasi(item),
                child: Container(
                  width: cardWidth,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.03),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ClipRRect(
                        borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(17)),
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            Container(
                              height: 118,
                              width: double.infinity,
                              color: const Color(0xFFDBEAFE),
                              child: thumbUrl != null
                                  ? Image.network(
                                      thumbUrl,
                                      fit: BoxFit.cover,
                                      errorBuilder: (_, _, _) => const Icon(
                                        Icons.fitness_center_rounded,
                                        color: Color(0xFF1D5FC9),
                                        size: 36,
                                      ),
                                    )
                                  : const Icon(
                                      Icons.menu_book_rounded,
                                      color: Color(0xFF1D5FC9),
                                      size: 36,
                                    ),
                            ),
                            if (isVideo)
                              Container(
                                width: 42,
                                height: 42,
                                decoration: BoxDecoration(
                                  color: Colors.black.withValues(alpha: 0.65),
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.play_arrow_rounded,
                                  color: Colors.white,
                                  size: 28,
                                ),
                              ),
                          ],
                        ),
                      ),
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                item['kategori']?.toString().toUpperCase() ??
                                    'EDUKASI',
                                style: const TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w800,
                                  color: Color(0xFF0077E6),
                                  letterSpacing: 0.5,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                item['judul']?.toString() ?? 'Konten GERAK',
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w800,
                                  color: Color(0xFF0F172A),
                                  height: 1.25,
                                ),
                              ),
                              const Spacer(),
                              if (tglPublish.isNotEmpty)
                                Row(
                                  children: [
                                    const Icon(
                                      Icons.calendar_today_rounded,
                                      size: 11,
                                      color: Color(0xFF64748B),
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      tglPublish,
                                      style: const TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                        color: Color(0xFF64748B),
                                      ),
                                    ),
                                  ],
                                ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildLangkahCard(double screenWidth) {
    final langkah = _effectiveLangkahHariIni;
    final ratio = (langkah / 10000).clamp(0.0, 1.0);
    final isSmall = screenWidth < 360;

    return GerakBouncyTap(
      onTap: () {
        final nav = MainNavigationController.of(context);
        if (nav != null) nav.switchTab(3);
      },
      child: Container(
        padding: EdgeInsets.all(isSmall ? 12 : 14),
        decoration: BoxDecoration(
          color: const Color(0xFFD7FCD7),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: const Color(0xFF8BF08B), width: 1.2),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CustomPaint(
                  size: const Size(22, 16),
                  painter: _SneakerIconPainter(),
                ),
                const SizedBox(width: 6),
                const Flexible(
                  child: Text(
                    'Langkah',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 13.5,
                      color: Color(0xFF1F2937),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            GerakAnimatedMetric(
              targetValue: langkah.toDouble(),
              style: TextStyle(
                fontSize: isSmall ? 19 : 22,
                fontWeight: FontWeight.w900,
                color: const Color(0xFF1F2937),
              ),
            ),
            const SizedBox(height: 8),
            _buildPillProgressBar(ratio: ratio),
            const SizedBox(height: 6),
            const Text(
              'Target 10,000',
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w600,
                color: Color(0xFF4B5563),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildKaloriCard(double screenWidth) {
    final kalori = _effectiveKaloriHariIni;
    final ratio = (kalori / 600).clamp(0.0, 1.0);
    final isSmall = screenWidth < 360;

    return GerakBouncyTap(
      onTap: () {
        final nav = MainNavigationController.of(context);
        if (nav != null) nav.switchTab(3);
      },
      child: Container(
        padding: EdgeInsets.all(isSmall ? 12 : 14),
        decoration: BoxDecoration(
          color: const Color(0xFFFFF7D4),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: const Color(0xFFFDE68A), width: 1.2),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(
                  Icons.local_fire_department_rounded,
                  color: Color(0xFFFF9800),
                  size: 22,
                ),
                SizedBox(width: 4),
                Flexible(
                  child: Text(
                    'Kalori',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 13.5,
                      color: Color(0xFF1F2937),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            GerakAnimatedMetric(
              targetValue: kalori,
              suffix: ' kcal',
              style: TextStyle(
                fontSize: isSmall ? 18 : 20,
                fontWeight: FontWeight.w900,
                color: const Color(0xFF1F2937),
              ),
            ),
            const SizedBox(height: 8),
            _buildPillProgressBar(ratio: ratio),
            const SizedBox(height: 6),
            const Text(
              'Target 600 kcal',
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w600,
                color: Color(0xFF4B5563),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPillProgressBar({required double ratio}) {
    return Container(
      height: 8,
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: const Color(0xFF3B82F6).withValues(alpha: 0.4),
          width: 0.8,
        ),
      ),
      child: TweenAnimationBuilder<double>(
        tween: Tween<double>(begin: 0, end: ratio.clamp(0.0, 1.0)),
        duration: const Duration(milliseconds: 900),
        curve: Curves.easeOutCubic,
        builder: (context, animatedRatio, _) {
          return FractionallySizedBox(
            alignment: Alignment.centerLeft,
            widthFactor: animatedRatio,
            child: Container(
              decoration: BoxDecoration(
                color: const Color(0xFF1E60D0),
                borderRadius: BorderRadius.circular(10),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _SneakerIconPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFF1F2937)
      ..strokeWidth = 1.5
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final path = Path();
    path.moveTo(size.width * 0.15, size.height * 0.25);
    path.lineTo(size.width * 0.35, size.height * 0.1);
    path.lineTo(size.width * 0.55, size.height * 0.45);
    path.lineTo(size.width * 0.9, size.height * 0.65);
    path.quadraticBezierTo(
      size.width * 0.95,
      size.height * 0.85,
      size.width * 0.8,
      size.height * 0.85,
    );
    path.lineTo(size.width * 0.1, size.height * 0.85);
    path.quadraticBezierTo(
      size.width * 0.05,
      size.height * 0.55,
      size.width * 0.15,
      size.height * 0.25,
    );

    canvas.drawPath(path, paint);

    final lacePaint = Paint()
      ..color = const Color(0xFF1F2937)
      ..strokeWidth = 1.3
      ..strokeCap = StrokeCap.round;

    canvas.drawLine(
      Offset(size.width * 0.32, size.height * 0.35),
      Offset(size.width * 0.45, size.height * 0.42),
      lacePaint,
    );
    canvas.drawLine(
      Offset(size.width * 0.4, size.height * 0.5),
      Offset(size.width * 0.55, size.height * 0.58),
      lacePaint,
    );
    canvas.drawLine(
      Offset(size.width * 0.1, size.height * 0.95),
      Offset(size.width * 0.85, size.height * 0.95),
      lacePaint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}