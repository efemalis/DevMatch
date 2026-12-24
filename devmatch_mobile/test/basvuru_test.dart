import 'dart:convert';

import 'package:devmatch_mobile/screens/home_discovery_screen.dart';
import 'package:devmatch_mobile/services/api_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

const _job = {
  'id': 'ilan-1',
  'name': 'Örnek Yazılım',
  'role': 'Backend Developer',
  'location': 'İstanbul',
  'topStack': ['C#'],
  'summary': '',
  'claims': <Object>[],
};

http.Response _json(Object body, [int status = 200]) => http.Response.bytes(
      utf8.encode(jsonEncode(body)),
      status,
      headers: {'content-type': 'application/json; charset=utf-8'},
    );

// ApiService tek bir istemci saklar; her test onun yanıtlayıcısını değiştirir.
late Future<http.Response> Function(http.Request) _handler;
final _shared = MockClient((req) => _handler(req));
http.Client _mock(Future<http.Response> Function(http.Request) handler) {
  _handler = handler;
  return _shared;
}

void main() {
  // Testin varsayılan yazı tipi gerçeğinden çok geniş olduğu için satırlar taşar.
  setUpAll(() => (FontLoader('Outfit')
        ..addFont(rootBundle.load('assets/fonts/Newsreader-Regular.ttf')))
      .load());

  test('analiz, sunucu bitirene kadar beklenir', () async {
    var asked = 0;
    final client = _mock((req) async {
      if (req.method == 'POST') return _json({'jobId': 'is-1'}, 202);
      expect(req.url.path, '/api/analysis/is-1');
      asked++;
      return asked < 2
          ? _json({'status': 'Fetching', 'result': null})
          : _json({
              'status': 'Done',
              'result': {'jobId': 'is-1', 'reposScanned': 3},
            });
    });
    final (ok, data, _) = await http.runWithClient(
      () => ApiService.runAnalysis(gitHubUsername: 'ornek', cvText: 'C#'),
      () => client,
    );
    expect(ok, isTrue);
    expect(data?['reposScanned'], 3);
    expect(asked, 2);
  });

  test('başarısız analizin nedeni gösterilir', () async {
    final client = _mock((req) async => req.method == 'POST'
        ? _json({'jobId': 'is-1'}, 202)
        : _json({'status': 'Failed', 'errorMessage': 'GitHub API hatası: 404'}));
    final (ok, _, message) = await http.runWithClient(
      () => ApiService.runAnalysis(gitHubUsername: 'yok', cvText: ''),
      () => client,
    );
    expect(ok, isFalse);
    expect(message, 'GitHub API hatası: 404');
  });

  for (final accepted in [true, false]) {
    testWidgets(
      accepted
          ? 'Başvur gerçek başvuru gönderir ve ikinci kez göndermez'
          : 'gönderilemeyen başvuru iletilmiş görünmez',
      (tester) async {
        final posts = <String>[];
        final client = _mock((req) async {
          if (req.method == 'POST') {
            posts.add('${req.url.path} ${req.body}');
            return accepted
                ? _json({'id': 'b1'})
                : _json({'message': 'İlan bulunamadı.'}, 404);
          }
          return _json(
              req.url.path.endsWith('/discovery/jobs') ? [_job] : <Object>[]);
        });
        tester.view.physicalSize = const Size(900, 2400);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);

        await http.runWithClient(() async {
          await tester.pumpWidget(
            const MaterialApp(home: HomeDiscoveryScreen(isCompany: false)),
          );
          await tester.pump(const Duration(seconds: 1));
          await tester.pump(const Duration(seconds: 1));
          await tester.tap(find.text('Başvur'));
          await tester.pump(const Duration(milliseconds: 500));
          await tester.pump(const Duration(milliseconds: 500));
          if (accepted) {
            expect(find.text('Başvuruldu'), findsOneWidget);
            await tester.tap(find.text('Başvuruldu'));
            await tester.pump(const Duration(milliseconds: 500));
          } else {
            expect(find.text('İlan bulunamadı.'), findsOneWidget);
            expect(find.text('Başvuruldu'), findsNothing);
          }
          expect(posts, ['/api/applications {"jobPostingId":"ilan-1"}']);
          await tester.pumpWidget(const SizedBox());
        }, () => client);
      },
    );
  }

  for (final accepted in [true, false]) {
    testWidgets(
      accepted
          ? 'mülakat daveti adayın kendisine, ileri tarihli saatlerle gider'
          : 'gönderilemeyen davet gönderilmiş görünmez',
      (tester) async {
        final sent = <Map<String, dynamic>>[];
        final client = _mock((req) async {
          final path = req.url.path;
          if (req.method == 'POST' && path.endsWith('/invites')) {
            final body = jsonDecode(req.body) as Map<String, dynamic>;
            if (!accepted) return _json({'message': 'Aday bulunamadı.'}, 400);
            sent.add(body);
            return _json({'id': 'd1', ...body});
          }
          if (req.method == 'POST') return _json({'shortlisted': true});
          if (path.endsWith('/invites')) {
            return _json([
              for (final s in sent) {'id': 'd1', ...s}
            ]);
          }
          return _json(path.endsWith('/discovery/candidates')
              ? [
                  {..._job, 'id': 'aday-1', 'name': 'Örnek Aday'}
                ]
              : <Object>[]);
        });
        tester.view.physicalSize = const Size(900, 2400);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);

        Future<void> settle() async {
          for (var i = 0; i < 4; i++) {
            await tester.pump(const Duration(milliseconds: 500));
          }
        }

        await http.runWithClient(() async {
          await tester.pumpWidget(
            const MaterialApp(home: HomeDiscoveryScreen(isCompany: true)),
          );
          await settle();
          await tester.tap(find.text('Örnek Aday'));
          await settle();
          await tester.tap(find.text('Mülakat Daveti Gönder'));
          await settle();
          if (accepted) {
            expect(find.text('Örnek Aday için mülakat daveti gönderildi.'),
                findsOneWidget);
            expect(sent.single['developerId'], 'aday-1');
            expect(sent.single['availableSlots'], hasLength(3));
            expect('${sent.single['availableSlots']}', isNot(contains('null')));
          } else {
            expect(find.text('Aday bulunamadı.'), findsOneWidget);
          }
          await tester.pump(const Duration(seconds: 3));
          await settle();
          await tester.tap(find.text('Örnek Aday').first);
          await settle();
          expect(
              find.text(accepted
                  ? 'Mülakat Daveti Gönderildi'
                  : 'Mülakat Daveti Gönder'),
              findsOneWidget);
          await tester.pumpWidget(const SizedBox());
        }, () => client);
      },
    );
  }

  test('demo modunda analiz ve başvuru da çalışır', () async {
    ApiService.enterDemoMode(isCompany: false);
    addTearDown(() => ApiService.demoMode.value = false);
    final (ok, data, _) =
        await ApiService.runAnalysis(gitHubUsername: 'ornek', cvText: '');
    expect(ok, isTrue);
    expect(data?['reposScanned'], 6);

    final job = (await ApiService.getDiscoveryJobs()).first['id'] as String;
    expect((await ApiService.applyToJob(job)).$1, isTrue);
    expect((await ApiService.applyToJob(job)).$1, isFalse);
    expect(await ApiService.getAppliedJobIds(), {job});
  });
}
