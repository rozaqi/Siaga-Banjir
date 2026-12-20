/// Guardrail untuk fitur Asisten AI. Murni Dart agar mudah diuji unit.
///
/// Lapisan perlindungan:
/// 1. Validasi input (kosong, terlalu panjang).
/// 2. Penyamaran data pribadi (NIK, nomor HP, email) SEBELUM dikirim ke AI.
/// 3. Deteksi kondisi darurat → aplikasi langsung menampilkan tombol 112
///    tanpa menunggu AI.
/// 4. Pemeriksaan output: saran berisiko tanpa kata larangan diberi peringatan,
///    dan setiap jawaban selalu diberi disclaimer.
class GuardrailResult {
  final String sanitized;
  final bool hadPersonalData;
  final bool isEmergency;
  final String? rejectReason;

  const GuardrailResult({
    required this.sanitized,
    this.hadPersonalData = false,
    this.isEmergency = false,
    this.rejectReason,
  });

  bool get rejected => rejectReason != null;
}

class AiGuardrail {
  static const maxInputLength = 500;
  static const redacted = '[DATA PRIBADI DISAMARKAN]';

  static final _nik = RegExp(r'\b\d{16}\b');
  static final _phone = RegExp(r'(\+62|62|0)\s?8[\d\s\-]{7,14}\d');
  static final _email = RegExp(r'[\w.+\-]+@[\w\-]+\.[\w.\-]+');

  static const emergencyKeywords = [
    'tenggelam',
    'terseret',
    'hanyut',
    'terjebak',
    'terperangkap',
    'tolong',
    'darurat',
    'tersengat',
    'kesetrum',
    'pingsan',
    'tidak sadar',
    'sesak napas',
    'air sudah di atap',
    'air masuk rumah',
    'luka parah',
  ];

  /// Frasa saran berbahaya. Hanya dianggap berbahaya bila TIDAK didahului
  /// kata larangan seperti "jangan"/"hindari".
  static const riskyPhrases = [
    'berenang',
    'menerobos',
    'menyeberangi arus',
    'melewati arus',
    'menyentuh kabel',
    'menyalakan listrik',
    'berteduh di bawah pohon',
    'minum air banjir',
  ];

  static const _negations = [
    'jangan',
    'hindari',
    'tidak boleh',
    'dilarang',
    'tidak',
    'bukan',
    'jauhi',
    'hindarilah',
  ];

  static const disclaimer =
      '⚠️ Jawaban dibuat oleh AI dan bisa keliru. Ikuti arahan resmi BMKG, '
      'BPBD, dan petugas di lapangan. Dalam keadaan darurat hubungi 112.';

  static GuardrailResult checkInput(String input) {
    final text = input.trim();
    if (text.isEmpty) {
      return const GuardrailResult(
          sanitized: '', rejectReason: 'Pertanyaan tidak boleh kosong.');
    }
    if (text.length > maxInputLength) {
      return GuardrailResult(
          sanitized: '',
          rejectReason:
              'Pertanyaan terlalu panjang (maks. $maxInputLength karakter).');
    }
    if (text.replaceAll(RegExp(r'[^A-Za-z]'), '').length < 3) {
      return const GuardrailResult(
          sanitized: '',
          rejectReason: 'Tulis pertanyaan dengan kalimat yang jelas.');
    }

    var s = text;
    var pii = false;
    for (final re in [_nik, _email, _phone]) {
      if (re.hasMatch(s)) {
        pii = true;
        s = s.replaceAll(re, redacted);
      }
    }

    final lower = text.toLowerCase();
    final emergency = emergencyKeywords.any(lower.contains);
    return GuardrailResult(
        sanitized: s, hadPersonalData: pii, isEmergency: emergency);
  }

  /// Mengembalikan daftar frasa berisiko yang muncul tanpa larangan.
  static List<String> findRiskyAdvice(String output) {
    final lower = output.toLowerCase();
    final found = <String>[];
    for (final phrase in riskyPhrases) {
      var start = 0;
      while (true) {
        final idx = lower.indexOf(phrase, start);
        if (idx < 0) break;
        final windowStart = idx - 40 < 0 ? 0 : idx - 40;
        final before = lower.substring(windowStart, idx);
        final negated = _negations.any(before.contains);
        if (!negated) {
          found.add(phrase);
          break;
        }
        start = idx + phrase.length;
      }
    }
    return found;
  }

  /// Pasca-proses jawaban AI sebelum ditampilkan.
  static String postProcess(String output, {required bool emergency}) {
    final buf = StringBuffer();
    if (emergency) {
      buf.writeln('🚨 Jika ada bahaya langsung bagi nyawa, segera hubungi 112 '
          'atau minta bantuan orang terdekat SEKARANG.\n');
    }
    buf.writeln(output.trim());
    final risky = findRiskyAdvice(output);
    if (risky.isNotEmpty) {
      buf.writeln('\n❗ Peringatan sistem: jawaban menyebut "${risky.join('", "')}" '
          'yang dapat berbahaya. Jangan lakukan tanpa arahan petugas.');
    }
    buf.write('\n$disclaimer');
    return buf.toString();
  }
}
