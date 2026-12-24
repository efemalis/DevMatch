import 'dart:convert';
import 'dart:math' as math;

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

/// DEMO MODU
///
/// Gerçek backend (ASP.NET Core + SQL Server, `DevMatch.Api`) erişilemezken
/// uygulamayı denemek için kullanılan, bellekte çalışan örnek veri katmanı.
/// Gerçek API ile aynı uç noktaları ve JSON biçimlerini taklit eder; veriler
/// `DevMatch.Api/Data/DbSeeder.cs` içindeki örnek verilerle aynıdır.
/// Uygulama kapatılınca demo verileri sıfırlanır.
class DemoBackend {
  DemoBackend._();

  static const String companyEmail = 'ik@devmatch.io';
  static const String developerEmail = 'dev@devmatch.io';
  static const String demoToken = 'demo-token';

  static final _rand = math.Random();
  static String _newId() {
    String h(int n) => List.generate(
        n, (_) => _rand.nextInt(16).toRadixString(16)).join();
    return '${h(8)}-${h(4)}-4${h(3)}-a${h(3)}-${h(12)}';
  }

  static String _now() => DateTime.now().toUtc().toIso8601String();

  static String? _currentUserId;

  // ───────────────────────── Örnek veriler ─────────────────────────

  static final List<Map<String, dynamic>> _users = [
    {
      'id': '11111111-0000-4000-a000-000000000001',
      'fullName': 'DevMatch Kurumsal İK',
      'email': companyEmail,
      'password': '123456',
      'role': 0,
      'roleTitle': 'Teknik İşe Alım & İK',
      'location': 'İstanbul, TR',
      'gitHubUsername': 'devmatch.io',
      'summary':
          'GitHub kanıt matrisi ile doğrulanmış yazılım mühendislerini işe alıyoruz.',
      'langScore': 0,
      'archScore': 0,
      'actScore': 0,
      'topStack': <String>[],
      'claims': <Map<String, dynamic>>[],
    },
    {
      'id': '11111111-0000-4000-a000-000000000002',
      'fullName': 'Ali Efe Malış',
      'email': developerEmail,
      'password': '123456',
      'role': 1,
      'roleTitle': 'Full-Stack Software Engineer',
      'location': 'İstanbul, TR',
      'gitHubUsername': 'efemalis',
      'summary':
          'ASP.NET Core, Flutter ve SQL Server ile uçtan uca ölçeklenebilir uygulamalar geliştiriyorum.',
      'langScore': 91,
      'archScore': 88,
      'actScore': 94,
      'topStack': ['C#', '.NET 8', 'Flutter', 'SQL Server', 'Next.js'],
      'claims': [
        {
          'claim': 'ASP.NET Core & SQL Server API deneyimi',
          'cvQuote': 'Entity Framework Core ve JWT ile REST API geliştirdim.',
          'state': 'Verified',
          'filePath': 'github.com/efemalis/DevMatch.Api',
          'explanation':
              'AuthController ve AppDbContext sınıflarında doğrulandı.',
        },
        {
          'claim': 'Flutter cross-platform geliştirme',
          'cvQuote': 'Mobil ve masaüstü için Flutter uygulaması yazdım.',
          'state': 'Verified',
          'filePath': 'github.com/efemalis/devmatch_mobile',
          'explanation':
              'Dart/Flutter proje yapısı ve HTTP servisleri doğrulandı.',
        },
      ],
    },
    {
      'id': '11111111-0000-4000-a000-000000000003',
      'fullName': 'Zeynep Kaya',
      'email': 'zeynep@devmatch.io',
      'password': '123456',
      'role': 1,
      'roleTitle': 'Backend & Cloud Engineer',
      'location': 'Ankara, TR',
      'gitHubUsername': 'zeynepkaya-dev',
      'summary':
          'Yüksek trafikli mikroservisler ve dağıtık sistemler üzerine çalışıyorum.',
      'langScore': 87,
      'archScore': 90,
      'actScore': 82,
      'topStack': ['Go', 'PostgreSQL', 'Docker', 'Kubernetes'],
      'claims': [
        {
          'claim': 'Go ile mikroservis mimarisi',
          'cvQuote': 'Go ve Docker ile dağıtık servisler kurdum.',
          'state': 'Verified',
          'filePath': 'github.com/zeynepkaya-dev/go-mesh',
          'explanation':
              'Dockerfile ve Go modülleri public repoda doğrulandı.',
        },
      ],
    },
    {
      'id': '11111111-0000-4000-a000-000000000004',
      'fullName': 'Mert Demir',
      'email': 'mert@devmatch.io',
      'password': '123456',
      'role': 1,
      'roleTitle': 'Mobile Application Developer',
      'location': 'İzmir, TR',
      'gitHubUsername': 'mertdemir-mobile',
      'summary':
          'Cross-platform mobil uygulamalar ve akıcı kullanıcı arayüzleri geliştiriyorum.',
      'langScore': 84,
      'archScore': 79,
      'actScore': 88,
      'topStack': ['Flutter', 'Dart', 'Firebase', 'REST API'],
      'claims': [
        {
          'claim': 'Flutter state management',
          'cvQuote': 'Büyük ölçekli Flutter projelerinde durum yönetimi yaptım.',
          'state': 'Partial',
          'filePath': 'github.com/mertdemir-mobile/shop-app',
          'explanation':
              'Temel Flutter repoları mevcut, kapsamlı test dosyası sınırlı.',
        },
      ],
    },
  ];

  static const String _companyId = '11111111-0000-4000-a000-000000000001';
  static const String _devId = '11111111-0000-4000-a000-000000000002';

  static final List<Map<String, dynamic>> _jobs = [
    {
      'id': '22222222-0000-4000-a000-000000000001',
      'companyId': _companyId,
      'companyName': 'DevMatch Kurumsal İK',
      'title': 'Senior .NET Backend Developer',
      'location': 'İstanbul / Hibrit',
      'summary':
          'ASP.NET Core, SQL Server ve yüksek performanslı API geliştirme.',
      'requiredStack': ['C#', '.NET 8', 'SQL Server', 'Docker'],
      'createdAt': '2026-12-01T10:00:00Z',
    },
    {
      'id': '22222222-0000-4000-a000-000000000002',
      'companyId': _companyId,
      'companyName': 'DevMatch Kurumsal İK',
      'title': 'Flutter Mobile Engineer',
      'location': 'Uzaktan / Tam Zamanlı',
      'summary':
          'Modern arayüzlü, REST API entegreli Flutter uygulamaları geliştirme.',
      'requiredStack': ['Flutter', 'Dart', 'REST API'],
      'createdAt': '2026-12-01T10:00:00Z',
    },
    {
      'id': '22222222-0000-4000-a000-000000000003',
      'companyId': _companyId,
      'companyName': 'DevMatch Kurumsal İK',
      'title': 'Go Distributed Systems Engineer',
      'location': 'Ankara / Hibrit',
      'summary': 'Mikroservis, PostgreSQL ve konteyner orkestrasyonu.',
      'requiredStack': ['Go', 'PostgreSQL', 'Docker'],
      'createdAt': '2026-12-01T10:00:00Z',
    },
  ];

  static final List<Map<String, dynamic>> _invites = [
    {
      'id': '33333333-0000-4000-a000-000000000001',
      'companyId': _companyId,
      'developerId': _devId,
      'companyName': 'DevMatch Kurumsal İK',
      'candidateName': 'Ali Efe Malış',
      'roleTitle': 'Senior .NET Backend Developer',
      'availableSlots': [
        'Pazartesi 10:00',
        'Salı 14:30',
        'Perşembe 11:00',
      ],
      'selectedSlot': null,
      'createdAt': '2026-12-02T09:00:00Z',
    },
  ];

  static final List<Map<String, dynamic>> _shortlists = [];
  static final List<Map<String, dynamic>> _analyses = [];
  static final List<Map<String, dynamic>> _applications = [];

  // ───────────────────────── Oturum ─────────────────────────

  /// Demo modunda giriş yapılacak kullanıcıyı döndürür (gerçek API'deki
  /// login yanıtının `user` alanıyla aynı biçimde).
  static Map<String, dynamic> signIn({required bool isCompany}) {
    final user = _users.firstWhere(
        (u) => u['email'] == (isCompany ? companyEmail : developerEmail));
    _currentUserId = user['id'] as String;
    return _authUser(user);
  }

  static void signOut() => _currentUserId = null;

  static Map<String, dynamic>? get _me => _currentUserId == null
      ? null
      : _users.firstWhere((u) => u['id'] == _currentUserId);

  static bool get _meIsCompany => _me?['role'] == 0;

  static Map<String, dynamic> _authUser(Map<String, dynamic> u) => {
        'id': u['id'],
        'fullName': u['fullName'],
        'email': u['email'],
        'role': u['role'] == 0 ? 'Company' : 'Developer',
        'gitHubUsername': u['gitHubUsername'],
      };

  // ───────────────────────── HTTP taklidi ─────────────────────────

  static final http.Client client = MockClient((req) async {
    // Gerçek bir ağ isteği gibi kısa bir gecikme.
    await Future.delayed(const Duration(milliseconds: 250));
    try {
      return _handle(req);
    } catch (e) {
      return _json({'message': 'Demo modu hatası: $e'}, 500);
    }
  });

  static http.Response _json(Object? body, [int status = 200]) =>
      http.Response.bytes(utf8.encode(jsonEncode(body)), status,
          headers: {'content-type': 'application/json; charset=utf-8'});

  static Map<String, dynamic> _body(http.Request req) => req.body.isEmpty
      ? <String, dynamic>{}
      : jsonDecode(req.body) as Map<String, dynamic>;

  static http.Response _handle(http.Request req) {
    final segs = req.url.pathSegments.toList();
    final apiIdx = segs.indexOf('api');
    final p = apiIdx >= 0 ? segs.sublist(apiIdx + 1) : segs;
    final m = req.method.toUpperCase();
    final path = p.join('/');

    // Auth
    if (m == 'POST' && path == 'auth/login') return _login(_body(req));
    if (m == 'POST' && path == 'auth/register') return _register(_body(req));
    if (m == 'POST' && path == 'auth/change-password') {
      return _json({'message': 'Demo modu: şifre değişikliği kaydedilmez.'});
    }

    // Keşif / ilanlar
    if (m == 'GET' && path == 'discovery/candidates') return _candidates();
    if (m == 'GET' && path == 'discovery/jobs') return _jobsForMe();
    if (m == 'GET' && path == 'discovery/my-jobs') return _myJobs();
    if (m == 'POST' && path == 'discovery/jobs') return _createJob(_body(req));
    if (m == 'DELETE' && p.length == 3 && p[0] == 'discovery' && p[1] == 'jobs') {
      _jobs.removeWhere((j) => j['id'] == p[2]);
      return _json({'message': 'İlan silindi.'});
    }

    // Kullanıcılar
    if (p.length == 2 && p[0] == 'users') {
      if (m == 'GET') return _profile(p[1]);
      if (m == 'PUT') return _updateProfile(p[1], _body(req));
    }

    // Davetler
    if (path == 'invites' && m == 'GET') return _myInvites();
    if (path == 'invites' && m == 'POST') return _createInvite(_body(req));
    if (m == 'PATCH' && p.length == 3 && p[0] == 'invites' && p[2] == 'select-slot') {
      final inv = _invites.where((i) => i['id'] == p[1]).firstOrNull;
      if (inv == null) return _json({'message': 'Davet bulunamadı.'}, 404);
      inv['selectedSlot'] = _body(req)['selectedSlot'];
      return _json(inv);
    }

    // Kısa liste
    if (path == 'shortlists' && m == 'GET') {
      return _json(
          _shortlists.where((s) => s['userId'] == _currentUserId).toList());
    }
    if (path == 'shortlists/toggle' && m == 'POST') return _toggle(_body(req));

    // Başvurular
    if (path == 'applications/my' && m == 'GET') {
      return _json(
          _applications.where((a) => a['userId'] == _currentUserId).toList());
    }
    if (path == 'applications' && m == 'POST') return _apply(_body(req));

    // Analiz
    if (path == 'analysis/run' && m == 'POST') return _runAnalysis(_body(req));
    if (path == 'analysis/history' && m == 'GET') {
      return _json(_analyses
          .where((a) => a['userId'] == _currentUserId)
          .map((a) => Map.of(a)
            ..remove('userId')
            ..remove('result'))
          .toList());
    }
    if (m == 'GET' && p.length == 2 && p[0] == 'analysis') {
      final a = _analyses
          .where((a) => a['id'] == p[1] && a['userId'] == _currentUserId)
          .firstOrNull;
      if (a == null) return _json({'message': 'Analiz bulunamadı.'}, 404);
      return _json(Map.of(a)..remove('userId'));
    }

    return _json({'message': 'Demo modunda desteklenmeyen istek: $m /$path'}, 404);
  }

  // ───────────────────────── Uç noktalar ─────────────────────────

  static http.Response _login(Map<String, dynamic> b) {
    final email = (b['email'] ?? '').toString().trim().toLowerCase();
    final user = _users.where((u) => u['email'] == email).firstOrNull;
    if (user == null || user['password'] != b['password']) {
      return _json({
        'message':
            'Demo modu: $companyEmail veya $developerEmail (şifre 123456) ile giriş yapın.'
      }, 401);
    }
    _currentUserId = user['id'] as String;
    return _json({'token': demoToken, 'user': _authUser(user)});
  }

  static http.Response _register(Map<String, dynamic> b) {
    final email = (b['email'] ?? '').toString().trim().toLowerCase();
    if (_users.any((u) => u['email'] == email)) {
      return _json({'message': 'Bu e-posta adresi zaten kayıtlı.'}, 400);
    }
    final user = <String, dynamic>{
      'id': _newId(),
      'fullName': (b['fullName'] ?? '').toString().trim(),
      'email': email,
      'password': b['password'],
      'role': b['role'] == 0 ? 0 : 1,
      'roleTitle': null,
      'location': null,
      'gitHubUsername': b['gitHubUsername'],
      'summary': null,
      'langScore': 0,
      'archScore': 0,
      'actScore': 0,
      'topStack': <String>[],
      'claims': <Map<String, dynamic>>[],
    };
    _users.add(user);
    _currentUserId = user['id'] as String;
    return _json({'token': demoToken, 'user': _authUser(user)});
  }

  static http.Response _candidates() {
    final devs = _users.where((u) => u['role'] == 1).toList().reversed;
    return _json(devs.map((u) {
      final claims = (u['claims'] as List).cast<Map<String, dynamic>>();
      final stack = (u['topStack'] as List).cast<String>();
      final lang = u['langScore'] as int;
      final arch = u['archScore'] as int;
      final act = u['actScore'] as int;
      return {
        'id': u['id'],
        'name': u['fullName'],
        'role': u['roleTitle'] ?? 'Software Developer',
        'location': u['location'] ?? 'Türkiye',
        'langScore': lang > 0 ? lang : 72,
        'archScore': arch > 0 ? arch : 70,
        'actScore': act > 0 ? act : 75,
        'matchedCriteria': claims.where((c) => c['state'] == 'Verified').length,
        'totalCriteria': claims.isEmpty ? 1 : claims.length,
        'topStack': stack.isEmpty ? ['C#', 'Flutter'] : stack,
        'summary': u['summary'] ??
            '@${u['gitHubUsername'] ?? 'github'} profili DevMatch üzerinden kayıtlı.',
        'claims': claims,
      };
    }).toList());
  }

  static bool _matches(List<String> devStack, String tech) =>
      devStack.isEmpty ||
      devStack.any((d) =>
          d.toLowerCase().contains(tech.toLowerCase()) ||
          tech.toLowerCase().contains(d.toLowerCase()));

  static http.Response _jobsForMe() {
    final devStack = ((_me?['topStack'] as List?) ?? const []).cast<String>();
    return _json(_jobs.reversed.map((j) {
      final req = (j['requiredStack'] as List).cast<String>();
      final matched = devStack.isEmpty
          ? req.length
          : req.where((r) => _matches(devStack, r)).length;
      final pct = req.isEmpty ? 75 : (matched / req.length * 100).round();
      final c = pct.clamp(35, 98);
      return {
        'id': j['id'],
        'name': j['companyName'],
        'role': j['title'],
        'location': j['location'],
        'jobMatchScore': c,
        'langScore': c,
        'archScore': (c - 4).clamp(35, 96),
        'actScore': (c + 3).clamp(40, 98),
        'matchedCriteria': matched,
        'totalCriteria': req.isEmpty ? 1 : req.length,
        'topStack': req,
        'summary': j['summary'],
        'claims': req.map((tech) {
          final has = _matches(devStack, tech);
          return {
            'claim': '$tech deneyimi',
            'cvQuote': 'İlan gereksinimi: $tech',
            'state': has ? 'Verified' : 'NoEvidence',
            'filePath': null,
            'explanation': has
                ? 'Profilinizdeki doğrulanmış $tech yetkinliği ile eşleşiyor.'
                : 'Profilinizde $tech yetkinliği tespit edilmedi.',
          };
        }).toList(),
      };
    }).toList());
  }

  static http.Response _myJobs() => _json(_jobs.reversed
      .where((j) => j['companyId'] == _currentUserId)
      .map((j) => {
            'id': j['id'],
            'title': j['title'],
            'location': j['location'],
            'summary': j['summary'],
            'requiredStack': j['requiredStack'],
            'createdAt': j['createdAt'],
          })
      .toList());

  static http.Response _createJob(Map<String, dynamic> b) {
    final title = (b['title'] ?? '').toString().trim();
    final company = (b['companyName'] ?? '').toString().trim();
    if (title.isEmpty || company.isEmpty) {
      return _json(
          {'message': 'Şirket adı ve pozisyon başlığı zorunludur.'}, 400);
    }
    final loc = (b['location'] ?? '').toString().trim();
    final job = {
      'id': _newId(),
      'companyId': _currentUserId ?? _companyId,
      'companyName': company,
      'title': title,
      'location': loc.isEmpty ? 'İstanbul / Hibrit' : loc,
      'summary': (b['summary'] ?? '').toString().trim(),
      'requiredStack': ((b['requiredStack'] as List?) ?? const [])
          .map((e) => e.toString().trim())
          .where((e) => e.isNotEmpty)
          .toSet()
          .toList(),
      'createdAt': _now(),
    };
    _jobs.add(job);
    return _json({'id': job['id'], 'message': 'İlan yayınlandı.'});
  }

  static Map<String, dynamic> _profileJson(Map<String, dynamic> u) {
    final lang = u['langScore'] as int;
    final arch = u['archScore'] as int;
    final act = u['actScore'] as int;
    return {
      'id': u['id'],
      'fullName': u['fullName'],
      'email': u['email'],
      'role': u['role'],
      'roleTitle': u['roleTitle'],
      'location': u['location'],
      'gitHubUsername': u['gitHubUsername'],
      'summary': u['summary'],
      'langScore': lang,
      'archScore': arch,
      'actScore': act,
      'totalScore': (lang + arch + act) > 0
          ? (lang * 0.45 + arch * 0.30 + act * 0.25).round()
          : 0,
      'activeJobsCount': _jobs.where((j) => j['companyId'] == u['id']).length,
      'shortlistCount':
          _shortlists.where((s) => s['userId'] == u['id']).length,
      'analysisCount': _analyses.where((a) => a['userId'] == u['id']).length,
      'topStack': u['topStack'],
      'claims': u['claims'],
    };
  }

  static http.Response _profile(String id) {
    final u = _users.where((u) => u['id'] == id).firstOrNull;
    if (u == null) return _json({'message': 'Kullanıcı bulunamadı.'}, 404);
    return _json(_profileJson(u));
  }

  static http.Response _updateProfile(String id, Map<String, dynamic> b) {
    final u = _users.where((u) => u['id'] == id).firstOrNull;
    if (u == null) return _json({'message': 'Kullanıcı bulunamadı.'}, 404);
    final name = (b['fullName'] ?? '').toString().trim();
    if (name.isNotEmpty) u['fullName'] = name;
    for (final k in ['roleTitle', 'location', 'gitHubUsername', 'summary']) {
      u[k] = b[k]?.toString().trim();
    }
    if (b['topStack'] is List) {
      u['topStack'] = (b['topStack'] as List)
          .map((e) => e.toString().trim())
          .where((e) => e.isNotEmpty)
          .toSet()
          .toList();
    }
    final out = _profileJson(u)
      ..remove('totalScore')
      ..remove('activeJobsCount')
      ..remove('shortlistCount')
      ..remove('analysisCount')
      ..remove('claims');
    return _json(out);
  }

  static http.Response _myInvites() => _json(_invites.reversed
      .where((i) => _meIsCompany
          ? i['companyId'] == _currentUserId
          : i['developerId'] == _currentUserId)
      .toList());

  static http.Response _createInvite(Map<String, dynamic> b) {
    final slots = ((b['availableSlots'] as List?) ?? const [])
        .map((e) => e.toString().trim())
        .where((e) => e.isNotEmpty)
        .toSet()
        .toList();
    if (slots.isEmpty) {
      return _json(
          {'message': 'En az bir mülakat zaman dilimi girilmelidir.'}, 400);
    }
    final inv = {
      'id': _newId(),
      'companyId': _currentUserId ?? _companyId,
      'developerId': b['developerId'],
      'companyName': (b['companyName'] ?? '').toString().trim(),
      'candidateName': (b['candidateName'] ?? '').toString().trim(),
      'roleTitle': (b['roleTitle'] ?? '').toString().trim(),
      'availableSlots': slots,
      'selectedSlot': null,
      'createdAt': _now(),
    };
    _invites.add(inv);
    return _json(inv);
  }

  static http.Response _toggle(Map<String, dynamic> b) {
    final target = (b['targetId'] ?? '').toString().trim();
    if (target.isEmpty) return _json({'message': 'TargetId zorunludur.'}, 400);
    final existing = _shortlists
        .where((s) => s['userId'] == _currentUserId && s['targetId'] == target)
        .firstOrNull;
    if (existing != null) {
      _shortlists.remove(existing);
      return _json({'shortlisted': false});
    }
    _shortlists.add({
      'id': _newId(),
      'userId': _currentUserId,
      'targetId': target,
      'targetName': b['targetName'] ?? '',
      'targetRole': b['targetRole'] ?? '',
      'isCompanyAction': _meIsCompany,
      'createdAt': _now(),
    });
    return _json({'shortlisted': true});
  }

  static http.Response _apply(Map<String, dynamic> b) {
    final jobId = b['jobPostingId']?.toString();
    if (!_jobs.any((j) => j['id'] == jobId)) {
      return _json({'message': 'İlan bulunamadı.'}, 404);
    }
    if (_applications.any(
        (a) => a['userId'] == _currentUserId && a['jobPostingId'] == jobId)) {
      return _json({'message': 'Bu ilana zaten başvurdunuz.'}, 400);
    }
    final app = {
      'id': _newId(),
      'userId': _currentUserId,
      'jobPostingId': jobId,
      'createdAt': _now(),
    };
    _applications.add(app);
    return _json(app);
  }

  static http.Response _runAnalysis(Map<String, dynamic> b) {
    final username =
        (b['gitHubUsername'] ?? '').toString().trim().replaceFirst('@', '');
    if (username.isEmpty) {
      return _json({'message': 'GitHub kullanıcı adı zorunludur.'}, 400);
    }
    final jobId = _newId();
    final created = _now();
    // Gerçek analiz GitHub'ı tarar; demo modunda sabit örnek sonuç döner.
    final result = {
      'jobId': jobId,
      'gitHubUsername': username,
      'reposScanned': 6,
      'scores': {'langScore': 86, 'archScore': 81, 'actScore': 89},
      'topStack': ['C#', '.NET', 'Flutter', 'SQL Server'],
      'summary':
          'Demo modu: bu örnek bir sonuçtur. Gerçek modda backend, kullanıcının public GitHub repolarını tarayarak CV iddialarını doğrular.',
      'claims': [
        {
          'claim': 'ASP.NET Core Web API',
          'cvQuote': 'REST API geliştirdim.',
          'state': 'Verified',
          'filePath': '$username/…/*.csproj',
          'explanation': 'Örnek: .csproj dosyasında ASP.NET Core bulundu.',
        },
        {
          'claim': 'Flutter mobil uygulama',
          'cvQuote': 'Flutter ile mobil uygulama yazdım.',
          'state': 'Verified',
          'filePath': '$username/…/pubspec.yaml',
          'explanation': 'Örnek: pubspec.yaml içinde flutter SDK bağımlılığı.',
        },
        {
          'claim': 'Docker ile dağıtım',
          'cvQuote': 'Uygulamaları Docker ile dağıttım.',
          'state': 'Partial',
          'filePath': null,
          'explanation': 'Örnek: Dockerfile yalnızca bir repoda bulundu.',
        },
        {
          'claim': 'Kubernetes',
          'cvQuote': 'Kubernetes cluster yönettim.',
          'state': 'NoEvidence',
          'filePath': null,
          'explanation': 'Örnek: Kubernetes manifest dosyası bulunamadı.',
        },
      ],
    };
    _analyses.insert(0, {
      'id': jobId,
      'userId': _currentUserId,
      'gitHubUsername': username,
      'status': 'Done',
      'errorMessage': null,
      'createdAt': created,
      'completedAt': created,
      'result': result,
    });
    return _json({'jobId': jobId, 'status': 'Queued'}, 202);
  }
}
