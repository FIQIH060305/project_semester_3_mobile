import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'auth_service.dart';

typedef HeaderMap = Map<String, String>;

class GerakCoachService {
  static String get baseUrl => AuthService.baseUrl;

  static const List<String> opsiSpesialisasi = [
    'Pelatih Olahraga Kebugaran',
    'Pelatih Penurunan Berat Badan',
    'Pelatih Konsultasi Diet',
    'Pelatih Gaya Hidup Sehat',
  ];

  static Future<String> getToken() async {
    if (AuthService.instance.authToken != null &&
        AuthService.instance.authToken!.isNotEmpty) {
      return AuthService.instance.authToken!;
    }
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('gerak_auth_token') ??
        prefs.getString('token') ??
        '';
  }

  static Future<HeaderMap> _authHeaders({bool isJson = true}) async {
    final token = await getToken();
    return {
      'Accept': 'application/json',
      if (isJson) 'Content-Type': 'application/json',
      if (token.isNotEmpty) 'Authorization': 'Bearer $token',
    };
  }

  static Map<String, dynamic> _parseResponse(http.Response response) {
    Map<String, dynamic> body = {};
    try {
      if (response.body.isNotEmpty) {
        body = jsonDecode(response.body) as Map<String, dynamic>;
      }
    } catch (_) {
      body = {'message': 'Terjadi kesalahan format respons dari server.'};
    }

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return {
        'success': true,
        ...body,
      };
    }

    String errorMessage =
        body['message']?.toString() ?? 'Permintaan gagal diproses.';
    if (body['errors'] is Map) {
      final errorsMap = body['errors'] as Map;
      if (errorsMap.isNotEmpty) {
        final firstFieldErrors = errorsMap.values.first;
        if (firstFieldErrors is List && firstFieldErrors.isNotEmpty) {
          errorMessage = firstFieldErrors.first.toString();
        }
      }
    }

    return {
      'success': false,
      'statusCode': response.statusCode,
      'message': errorMessage,
      'errors': body['errors'],
    };
  }

  static Future registerCoach({
    required String namaLengkap,
    required String email,
    required String password,
    required String passwordConfirmation,
    required String jenisKelamin,
    required String tempatLahir,
    required String tanggalLahir,
    required String noHp,
    required String alamat,
    required List<String> spesialisasi,
    required String pendidikanTerakhir,
    required String lamaPengalaman,
    required String deskripsiPengalaman,
    required File fotoProfil,
    required File fotoKtp,
    required File fileIjazah,
    File? fileSertifikat,
  }) async {
    try {
      final uri = Uri.parse('$baseUrl/register-coach');
      final request = http.MultipartRequest('POST', uri);
      request.headers['Accept'] = 'application/json';

      request.fields['nama'] = namaLengkap;
      request.fields['nama_lengkap'] = namaLengkap;
      request.fields['email'] = email;
      request.fields['password'] = password;
      request.fields['password_confirmation'] = passwordConfirmation;
      request.fields['jenis_kelamin'] = jenisKelamin;
      request.fields['tempat_lahir'] = tempatLahir;
      request.fields['tanggal_lahir'] = tanggalLahir;
      request.fields['no_hp'] = noHp;
      request.fields['alamat'] = alamat;
      request.fields['spesialisasi'] = jsonEncode(spesialisasi);
      request.fields['pendidikan_terakhir'] = pendidikanTerakhir;
      request.fields['lama_pengalaman'] = lamaPengalaman;
      request.fields['deskripsi_pengalaman'] = deskripsiPengalaman;
      request.fields['bio'] = deskripsiPengalaman;

      request.files.add(
        await http.MultipartFile.fromPath('foto_profil', fotoProfil.path),
      );
      request.files.add(
        await http.MultipartFile.fromPath('foto_ktp', fotoKtp.path),
      );
      request.files.add(
        await http.MultipartFile.fromPath('file_ijazah', fileIjazah.path),
      );
      if (fileSertifikat != null) {
        request.files.add(
          await http.MultipartFile.fromPath(
            'file_sertifikat',
            fileSertifikat.path,
          ),
        );
      }

      final streamed = await request.send();
      final response = await http.Response.fromStream(streamed);
      final parsed = _parseResponse(response);

      if (parsed['success'] == true && parsed['token'] != null) {
        final prefs = await SharedPreferences.getInstance();
        final token = parsed['token'].toString();
        await prefs.setString('gerak_auth_token', token);
        AuthService.instance.authToken = token;
        if (parsed['user'] is Map<String, dynamic>) {
          final userMap =
              Map<String, dynamic>.from(parsed['user'] as Map<String, dynamic>);
          userMap['role'] = 'coach';
          final rawCoach = parsed['coach'] ?? parsed['coach_profile'];
          if (rawCoach is Map<String, dynamic>) {
            userMap['coach'] = rawCoach;
          }
          AuthService.instance.currentUser = AppUser.fromJson(userMap);
          await prefs.setString(
            'gerak_user_json',
            jsonEncode(AuthService.instance.currentUser!.toJson()),
          );
        }
      }

      return parsed;
    } catch (e) {
      return {
        'success': false,
        'message': 'Gagal terhubung ke server: $e',
      };
    }
  }

  static Future getCoachVerificationStatus() async {
    try {
      final uri = Uri.parse('$baseUrl/coach/verification-status');
      final response = await http.get(uri, headers: await _authHeaders());
      return _parseResponse(response);
    } catch (e) {
      return {'success': false, 'message': 'Gagal memuat status verifikasi: $e'};
    }
  }

  static Future resubmitCoach({
    required String namaLengkap,
    required String jenisKelamin,
    required String tempatLahir,
    required String tanggalLahir,
    required String noHp,
    required String alamat,
    required List<String> spesialisasi,
    required String pendidikanTerakhir,
    required String lamaPengalaman,
    required String deskripsiPengalaman,
    File? fotoProfil,
    File? fotoKtp,
    File? fileIjazah,
    File? fileSertifikat,
  }) async {
    try {
      final uri = Uri.parse('$baseUrl/coach/resubmit');
      final request = http.MultipartRequest('POST', uri);
      request.headers.addAll(await _authHeaders(isJson: false));

      request.fields['nama'] = namaLengkap;
      request.fields['nama_lengkap'] = namaLengkap;
      request.fields['jenis_kelamin'] = jenisKelamin;
      request.fields['tempat_lahir'] = tempatLahir;
      request.fields['tanggal_lahir'] = tanggalLahir;
      request.fields['no_hp'] = noHp;
      request.fields['alamat'] = alamat;
      request.fields['spesialisasi'] = jsonEncode(spesialisasi);
      request.fields['pendidikan_terakhir'] = pendidikanTerakhir;
      request.fields['lama_pengalaman'] = lamaPengalaman;
      request.fields['deskripsi_pengalaman'] = deskripsiPengalaman;
      request.fields['bio'] = deskripsiPengalaman;

      if (fotoProfil != null) {
        request.files.add(
          await http.MultipartFile.fromPath('foto_profil', fotoProfil.path),
        );
      }
      if (fotoKtp != null) {
        request.files.add(
          await http.MultipartFile.fromPath('foto_ktp', fotoKtp.path),
        );
      }
      if (fileIjazah != null) {
        request.files.add(
          await http.MultipartFile.fromPath('file_ijazah', fileIjazah.path),
        );
      }
      if (fileSertifikat != null) {
        request.files.add(
          await http.MultipartFile.fromPath(
            'file_sertifikat',
            fileSertifikat.path,
          ),
        );
      }

      final streamed = await request.send();
      final response = await http.Response.fromStream(streamed);
      return _parseResponse(response);
    } catch (e) {
      return {'success': false, 'message': 'Gagal mengirim pengajuan ulang: $e'};
    }
  }

  static Future getCoachesForUser() async {
    try {
      final uri = Uri.parse('$baseUrl/coaches');
      final response = await http.get(uri, headers: await _authHeaders());
      return _parseResponse(response);
    } catch (e) {
      return {'success': false, 'message': 'Gagal memuat daftar pelatih: $e'};
    }
  }

  static Future getCoachDetail(int coachId) async {
    try {
      final uri = Uri.parse('$baseUrl/coaches/$coachId');
      final response = await http.get(uri, headers: await _authHeaders());
      return _parseResponse(response);
    } catch (e) {
      return {'success': false, 'message': 'Gagal memuat profil pelatih: $e'};
    }
  }

  static Future requestCoach(
    int coachId, {
    String? catatan,
  }) async {
    try {
      final uri = Uri.parse('$baseUrl/coaches/$coachId/request');
      final response = await http.post(
        uri,
        headers: await _authHeaders(),
        body: jsonEncode({
          if (catatan != null && catatan.trim().isNotEmpty)
            'catatan': catatan.trim(),
        }),
      );
      return _parseResponse(response);
    } catch (e) {
      return {'success': false, 'message': 'Gagal mengajukan pendampingan: $e'};
    }
  }

  static Future getRekomendasiDariCoach() async {
    try {
      final uri = Uri.parse('$baseUrl/rekomendasi-coach');
      final response = await http.get(uri, headers: await _authHeaders());
      return _parseResponse(response);
    } catch (e) {
      return {'success': false, 'message': 'Gagal memuat data pendampingan: $e'};
    }
  }

  static Future responsRekomendasiOlahraga({
    required int rekomendasiId,
    required String aksi,
    String? catatanPeserta,
  }) async {
    try {
      final uri = Uri.parse(
        '$baseUrl/rekomendasi-olahraga/$rekomendasiId/respons',
      );
      final response = await http.post(
        uri,
        headers: await _authHeaders(),
        body: jsonEncode({
          'aksi': aksi,
          if (catatanPeserta != null && catatanPeserta.trim().isNotEmpty)
            'catatan_peserta': catatanPeserta.trim(),
        }),
      );
      return _parseResponse(response);
    } catch (e) {
      return {'success': false, 'message': 'Gagal mengirim respons jadwal: $e'};
    }
  }

  static Future selesaikanProgram(int relasiId) async {
    try {
      final uri = Uri.parse('$baseUrl/program/$relasiId/selesai');
      final response = await http.post(uri, headers: await _authHeaders());
      return _parseResponse(response);
    } catch (e) {
      return {'success': false, 'message': 'Gagal menyelesaikan program: $e'};
    }
  }

  static Future storeUlasanProgram({
    required int relasiId,
    required int rating,
    String? ulasan,
  }) async {
    try {
      final uri = Uri.parse('$baseUrl/program/$relasiId/ulasan');
      final response = await http.post(
        uri,
        headers: await _authHeaders(),
        body: jsonEncode({
          'rating': rating,
          'ulasan': ulasan?.trim().isEmpty == true ? null : ulasan?.trim(),
        }),
      );
      return _parseResponse(response);
    } catch (e) {
      return {'success': false, 'message': 'Gagal mengirim ulasan: $e'};
    }
  }

  static Future updateUlasan({
    required int ulasanId,
    required int rating,
    String? ulasan,
  }) async {
    try {
      final uri = Uri.parse('$baseUrl/ulasan/$ulasanId');
      final response = await http.put(
        uri,
        headers: await _authHeaders(),
        body: jsonEncode({
          'rating': rating,
          'ulasan': ulasan?.trim().isEmpty == true ? null : ulasan?.trim(),
        }),
      );
      return _parseResponse(response);
    } catch (e) {
      return {'success': false, 'message': 'Gagal memperbarui ulasan: $e'};
    }
  }

  static Future destroyUlasan(int ulasanId) async {
    try {
      final uri = Uri.parse('$baseUrl/ulasan/$ulasanId');
      final response = await http.delete(uri, headers: await _authHeaders());
      return _parseResponse(response);
    } catch (e) {
      return {'success': false, 'message': 'Gagal menghapus ulasan: $e'};
    }
  }
}