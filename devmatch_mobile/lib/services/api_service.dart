import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

typedef JsonMap = Map<String, dynamic>;

class ApiService {
  static const String baseUrl = 'http://localhost:5000/api';

  static const String _kTokenKey = 'devmatch_token';
  static const String _kUserKey = 'devmatch_user';

  static String? _token;
  static JsonMap? currentUser;

  static bool get isLoggedIn => _token != null && currentUser != null;

  static bool get isCompany {
    final role = currentUser?['role'];
    if (role is int) return role == 0;
    if (role is String) return role.toLowerCase() == 'company' || role == '0';
    return true;
  }

  static Map<String, String> get _headers => {
        'Content-Type': 'application/json',
        if (_token != null) 'Authorization': 'Bearer $_token',
      };

  static Future<void> initSession() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedToken = prefs.getString(_kTokenKey);
      final savedUserJson = prefs.getString(_kUserKey);

      if (savedToken != null && savedUserJson != null) {
        _token = savedToken;
        currentUser = jsonDecode(savedUserJson) as JsonMap;
      }
    } catch (_) {
      _token = null;
      currentUser = null;
    }
  }

  static Future<void> _saveSession() async {
    final prefs = await SharedPreferences.getInstance();
    if (_token != null) {
      await prefs.setString(_kTokenKey, _token!);
    }
    if (currentUser != null) {
      await prefs.setString(_kUserKey, jsonEncode(currentUser));
    }
  }

  static Future<(bool, String)> register({
    required String fullName,
    required String email,
    required String password,
    required bool isCompany,
    String? gitHubUsername,
  }) async {
    try {
      final res = await http.post(
        Uri.parse('$baseUrl/auth/register'),
        headers: _headers,
        body: jsonEncode({
          'fullName': fullName,
          'email': email,
          'password': password,
          'role': isCompany ? 0 : 1,
          'gitHubUsername': gitHubUsername,
        }),
      );

      final data = jsonDecode(res.body);
      if (res.statusCode == 200) {
        _token = data['token']?.toString();
        currentUser = data['user'] as JsonMap?;
        await _saveSession();
        return (true, 'Kayıt başarılı');
      }
      return (false, (data['message'] ?? 'Kayıt başarısız').toString());
    } catch (e) {
      return (false, 'Sunucuya bağlanılamadı: $e');
    }
  }

  static Future<(bool, String)> login({
    required String email,
    required String password,
  }) async {
    try {
      final res = await http.post(
        Uri.parse('$baseUrl/auth/login'),
        headers: _headers,
        body: jsonEncode({
          'email': email,
          'password': password,
        }),
      );

      final data = jsonDecode(res.body);
      if (res.statusCode == 200) {
        _token = data['token']?.toString();
        currentUser = data['user'] as JsonMap?;
        await _saveSession();
        return (true, 'Giriş başarılı');
      }
      return (false, (data['message'] ?? 'E-posta veya şifre hatalı').toString());
    } catch (e) {
      return (false, 'Sunucuya bağlanılamadı: $e');
    }
  }

  static Future<(bool, String)> changePassword({
    required String userId,
    required String oldPassword,
    required String newPassword,
  }) async {
    try {
      final res = await http.post(
        Uri.parse('$baseUrl/auth/change-password'),
        headers: _headers,
        body: jsonEncode({
          'userId': userId,
          'oldPassword': oldPassword,
          'newPassword': newPassword,
        }),
      );

      final data = jsonDecode(res.body);
      if (res.statusCode == 200) {
        return (true, (data['message'] ?? 'Şifre güncellendi').toString());
      }
      return (false, (data['message'] ?? 'Şifre güncellenemedi').toString());
    } catch (e) {
      return (false, 'Sunucuya bağlanılamadı: $e');
    }
  }

  static Future<List<dynamic>> getInvites() async {
    final res = await http.get(
      Uri.parse('$baseUrl/invites'),
      headers: _headers,
    );
    if (res.statusCode == 200) {
      return jsonDecode(res.body) as List<dynamic>;
    }
    return [];
  }

  static Future<(bool, String)> createInvite({
    required String companyId,
    required String developerId,
    required String companyName,
    required String candidateName,
    required String roleTitle,
    required List<String> availableSlots,
  }) async {
    try {
      final res = await http.post(
        Uri.parse('$baseUrl/invites'),
        headers: _headers,
        body: jsonEncode({
          'companyId': companyId,
          'developerId': developerId,
          'companyName': companyName,
          'candidateName': candidateName,
          'roleTitle': roleTitle,
          'availableSlots': availableSlots,
        }),
      );
      if (res.statusCode == 200) return (true, 'Davet gönderildi');
      final data = res.body.isEmpty ? null : jsonDecode(res.body);
      return (
        false,
        ((data is Map ? data['message'] : null) ?? 'Davet gönderilemedi')
            .toString()
      );
    } catch (_) {
      return (false, 'Sunucuya bağlanılamadı, davet gönderilmedi');
    }
  }

  static Future<bool> selectInviteSlot(String inviteId, String slot) async {
    final res = await http.patch(
      Uri.parse('$baseUrl/invites/$inviteId/select-slot'),
      headers: _headers,
      body: jsonEncode({'selectedSlot': slot}),
    );
    return res.statusCode == 200;
  }

  static Future<(bool, JsonMap?, String)> runAnalysis({
    required String gitHubUsername,
    required String cvText,
  }) async {
    try {
      final res = await http.post(
        Uri.parse('$baseUrl/analysis/run'),
        headers: _headers,
        body: jsonEncode({
          'userId': currentUser?['id'],
          'gitHubUsername': gitHubUsername,
          'cvText': cvText,
        }),
      );

      final data = jsonDecode(res.body);
      if (res.statusCode != 202) {
        return (false, null, (data['message'] ?? 'Analiz başarısız').toString());
      }
      return await _waitForAnalysis(data['jobId'].toString());
    } catch (e) {
      return (false, null, 'Sunucuya bağlanılamadı: $e');
    }
  }

  /// Tarama sunucuda arka planda sürer; bitene kadar durumu sorulur.
  static Future<(bool, JsonMap?, String)> _waitForAnalysis(String jobId) async {
    final deadline = DateTime.now().add(const Duration(minutes: 2));
    while (DateTime.now().isBefore(deadline)) {
      await Future<void>.delayed(const Duration(seconds: 1));
      final res = await http.get(
        Uri.parse('$baseUrl/analysis/$jobId'),
        headers: _headers,
      );
      if (res.statusCode != 200) {
        return (false, null, 'Analiz durumu alınamadı');
      }
      final job = jsonDecode(res.body) as JsonMap;
      if (job['status'] == 'Done') {
        return (true, job['result'] as JsonMap?, 'Analiz tamamlandı');
      }
      if (job['status'] == 'Failed') {
        return (
          false,
          null,
          (job['errorMessage'] ?? 'Analiz başarısız').toString()
        );
      }
    }
    return (
      false,
      null,
      'Tarama uzun sürdü. Sonuç, bitince son taramalarda görünür.'
    );
  }

  static Future<(bool, String)> applyToJob(String jobId) async {
    try {
      final res = await http.post(
        Uri.parse('$baseUrl/applications'),
        headers: _headers,
        body: jsonEncode({'jobPostingId': jobId}),
      );
      if (res.statusCode == 200) return (true, 'Başvurunuz iletildi');
      final data = res.body.isEmpty ? null : jsonDecode(res.body);
      return (
        false,
        ((data is Map ? data['message'] : null) ?? 'Başvuru gönderilemedi')
            .toString()
      );
    } catch (_) {
      return (false, 'Sunucuya bağlanılamadı, başvuru gönderilmedi');
    }
  }

  static Future<Set<String>> getAppliedJobIds() async {
    try {
      final res = await http.get(
        Uri.parse('$baseUrl/applications/my'),
        headers: _headers,
      );
      if (res.statusCode == 200) {
        final list = jsonDecode(res.body) as List<dynamic>;
        return list.map((e) => e['jobPostingId'].toString()).toSet();
      }
    } catch (_) {}
    return {};
  }

  static Future<List<dynamic>> getAnalysisHistory({String? userId}) async {
    try {
      final query =
          (userId != null && userId.isNotEmpty) ? '?userId=$userId' : '';
      final res = await http.get(
        Uri.parse('$baseUrl/analysis/history$query'),
        headers: _headers,
      );
      if (res.statusCode == 200) {
        return jsonDecode(res.body) as List<dynamic>;
      }
    } catch (_) {}
    return [];
  }

  static Future<Set<String>> getShortlistIds(String userId) async {
    try {
      final res = await http.get(
        Uri.parse('$baseUrl/shortlists?userId=$userId'),
        headers: _headers,
      );
      if (res.statusCode == 200) {
        final list = jsonDecode(res.body) as List<dynamic>;
        return list.map((e) => e['targetId'].toString()).toSet();
      }
    } catch (_) {}
    return {};
  }

  static Future<bool?> toggleShortlist({
    required String userId,
    required String targetId,
    required String targetName,
    required String targetRole,
    required bool isCompanyAction,
  }) async {
    try {
      final res = await http.post(
        Uri.parse('$baseUrl/shortlists/toggle'),
        headers: _headers,
        body: jsonEncode({
          'userId': userId,
          'targetId': targetId,
          'targetName': targetName,
          'targetRole': targetRole,
          'isCompanyAction': isCompanyAction,
        }),
      );
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        return data['shortlisted'] as bool?;
      }
    } catch (_) {}
    return null;
  }

  static Future<JsonMap?> getProfile(String userId) async {
    try {
      final res = await http.get(
        Uri.parse('$baseUrl/users/$userId'),
        headers: _headers,
      );
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body) as JsonMap;
        currentUser = data;
        await _saveSession();
        return data;
      }
    } catch (_) {}
    return null;
  }

  static Future<(bool, String)> updateProfile({
    required String userId,
    required String fullName,
    String? roleTitle,
    String? location,
    String? gitHubUsername,
    String? summary,
    List<String>? topStack,
  }) async {
    try {
      final res = await http.put(
        Uri.parse('$baseUrl/users/$userId'),
        headers: _headers,
        body: jsonEncode({
          'fullName': fullName,
          'roleTitle': roleTitle,
          'location': location,
          'gitHubUsername': gitHubUsername,
          'summary': summary,
          'topStack': topStack,
        }),
      );

      final data = jsonDecode(res.body);
      if (res.statusCode == 200) {
        currentUser = data as JsonMap;
        await _saveSession();
        return (true, 'Profil güncellendi');
      }
      return (false, (data['message'] ?? 'Güncelleme başarısız').toString());
    } catch (e) {
      return (false, 'Sunucuya bağlanılamadı: $e');
    }
  }

  static Future<List<dynamic>> getDiscoveryCandidates() async {
    try {
      final res = await http.get(
        Uri.parse('$baseUrl/discovery/candidates'),
        headers: _headers,
      );
      if (res.statusCode == 200) {
        return jsonDecode(res.body) as List<dynamic>;
      }
    } catch (_) {}
    return [];
  }

  static Future<List<dynamic>> getDiscoveryJobs() async {
    try {
      final res = await http.get(
        Uri.parse('$baseUrl/discovery/jobs'),
        headers: _headers,
      );
      if (res.statusCode == 200) {
        return jsonDecode(res.body) as List<dynamic>;
      }
    } catch (_) {}
    return [];
  }

  static Future<List<dynamic>> getMyJobs() async {
    try {
      final res = await http.get(
        Uri.parse('$baseUrl/discovery/my-jobs'),
        headers: _headers,
      );
      if (res.statusCode == 200) {
        return jsonDecode(res.body) as List<dynamic>;
      }
    } catch (_) {}
    return [];
  }

  static Future<(bool, String)> createJobPosting({
    required String companyId,
    required String companyName,
    required String title,
    required String location,
    required String summary,
    required List<String> requiredStack,
  }) async {
    try {
      final res = await http.post(
        Uri.parse('$baseUrl/discovery/jobs'),
        headers: _headers,
        body: jsonEncode({
          'companyId': companyId,
          'companyName': companyName,
          'title': title,
          'location': location,
          'summary': summary,
          'requiredStack': requiredStack,
        }),
      );

      final data = jsonDecode(res.body);
      if (res.statusCode == 200) {
        return (true, 'İlan yayınlandı');
      }
      return (false, (data['message'] ?? 'İlan oluşturulamadı').toString());
    } catch (e) {
      return (false, 'Sunucuya bağlanılamadı: $e');
    }
  }

  static Future<bool> deleteJob(String jobId) async {
    try {
      final res = await http.delete(
        Uri.parse('$baseUrl/discovery/jobs/$jobId'),
        headers: _headers,
      );
      return res.statusCode == 200;
    } catch (_) {}
    return false;
  }

  static Future<void> logout() async {
    _token = null;
    currentUser = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_kTokenKey);
    await prefs.remove(_kUserKey);
  }
}