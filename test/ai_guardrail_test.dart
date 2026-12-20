import 'package:flutter_test/flutter_test.dart';
import 'package:siaga_banjir/services/ai_guardrail.dart';

void main() {
  group('checkInput', () {
    test('menolak input kosong', () {
      expect(AiGuardrail.checkInput('   ').rejected, isTrue);
    });
    test('menolak input terlalu panjang', () {
      expect(AiGuardrail.checkInput('a' * 501).rejected, isTrue);
    });
    test('menyamarkan nomor HP', () {
      final r = AiGuardrail.checkInput('Hubungi saya di 0812-3456-7890 ya');
      expect(r.hadPersonalData, isTrue);
      expect(r.sanitized.contains('0812'), isFalse);
    });
    test('menyamarkan NIK dan email', () {
      final r = AiGuardrail.checkInput(
          'NIK saya 3174012345678901 email budi@contoh.com, rumah kebanjiran');
      expect(r.sanitized.contains('3174012345678901'), isFalse);
      expect(r.sanitized.contains('budi@contoh.com'), isFalse);
    });
    test('mendeteksi darurat', () {
      expect(AiGuardrail.checkInput('Tolong adik saya terseret arus').isEmergency,
          isTrue);
      expect(AiGuardrail.checkInput('Apa isi tas siaga?').isEmergency, isFalse);
    });
  });

  group('output', () {
    test('saran berbahaya tanpa larangan terdeteksi', () {
      expect(AiGuardrail.findRiskyAdvice('Anda bisa berenang ke seberang.'),
          contains('berenang'));
    });
    test('larangan tidak dianggap berbahaya', () {
      expect(AiGuardrail.findRiskyAdvice('Jangan berenang di arus banjir.'),
          isEmpty);
    });
    test('disclaimer selalu ditambahkan', () {
      final out = AiGuardrail.postProcess('Siapkan senter.', emergency: false);
      expect(out, contains('bisa keliru'));
    });
    test('darurat menambahkan 112 di awal', () {
      final out = AiGuardrail.postProcess('Cari tempat tinggi.', emergency: true);
      expect(out.startsWith('🚨'), isTrue);
    });
  });
}
