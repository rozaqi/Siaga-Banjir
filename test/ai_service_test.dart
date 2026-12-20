import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:siaga_banjir/services/ai_config.dart';
import 'package:siaga_banjir/services/ai_service.dart';
import 'package:siaga_banjir/services/network.dart';

const cfg = AiConfig(
    baseUrl: 'https://api.contoh.com/v1/', apiKey: 'sk-test-12345', model: 'm1');

void main() {
  group('AiConfig', () {
    test('menyusun endpoint chat/completions', () {
      expect(cfg.chatCompletionsUri.toString(),
          'https://api.contoh.com/v1/chat/completions');
      expect(
          cfg
              .copyWith(baseUrl: 'https://x.com/v1/chat/completions')
              .chatCompletionsUri
              .toString(),
          'https://x.com/v1/chat/completions');
    });
    test('validasi base URL', () {
      expect(AiConfig.validateBaseUrl(''), isNotNull);
      expect(AiConfig.validateBaseUrl('http://api.contoh.com'), isNotNull);
      expect(AiConfig.validateBaseUrl('bukan url'), isNotNull);
      expect(AiConfig.validateBaseUrl('https://api.contoh.com/v1'), isNull);
    });
    test('belum terkonfigurasi tanpa key', () {
      expect(cfg.copyWith(apiKey: '').isConfigured, isFalse);
      expect(cfg.isConfigured, isTrue);
    });
  });

  group('AiService', () {
    test('mengirim format OpenAI dan membaca jawaban', () async {
      late http.Request captured;
      final client = MockClient((req) async {
        captured = req;
        return http.Response(
            jsonEncode({
              'choices': [
                {
                  'message': {'role': 'assistant', 'content': 'Siapkan senter.'},
                  'finish_reason': 'stop'
                }
              ]
            }),
            200,
            headers: {'content-type': 'application/json'});
      });
      final out = await AiService(cfg, client: client).ask('Isi tas siaga?');
      expect(out, 'Siapkan senter.');
      expect(captured.headers['Authorization'], 'Bearer sk-test-12345');
      final body = jsonDecode(captured.body) as Map<String, dynamic>;
      expect(body['model'], 'm1');
      final messages = body['messages'] as List;
      expect(messages.first['role'], 'system');
      expect(messages.last['content'], 'Isi tas siaga?');
    });

    test('API key salah memberi pesan jelas', () async {
      final client = MockClient((_) async => http.Response('{}', 401));
      expect(
          () => AiService(cfg, client: client).ask('halo apa kabar'),
          throwsA(isA<NetworkException>().having(
              (e) => e.message, 'message', contains('API key tidak valid'))));
    });

    test('jawaban terfilter ditangani', () async {
      final client = MockClient((_) async => http.Response(
          jsonEncode({
            'choices': [
              {
                'message': {'content': ''},
                'finish_reason': 'content_filter'
              }
            ]
          }),
          200));
      expect(() => AiService(cfg, client: client).ask('pertanyaan'),
          throwsA(isA<NetworkException>()));
    });

    test('riwayat dibatasi 6 pesan terakhir', () {
      final history = List.generate(10, (i) => ChatTurn(i.isEven, 'p$i'));
      final m = AiService.buildMessages('q', history: history);
      expect(m.length, 1 + 6 + 1);
    });
  });
}
