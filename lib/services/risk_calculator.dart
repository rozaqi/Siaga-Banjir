import '../models/weather.dart';

enum RiskLevel { normal, waspada, siaga, awas }

extension RiskLevelX on RiskLevel {
  String get label => const ['Normal', 'Waspada', 'Siaga', 'Awas'][index];

  String get advice => const [
        'Kondisi relatif aman. Tetap pantau informasi resmi BMKG/BPBD.',
        'Siapkan tas siaga, bersihkan saluran air, dan pantau prakiraan.',
        'Amankan dokumen & barang berharga ke tempat tinggi, isi daya ponsel, kenali jalur evakuasi.',
        'Bersiap mengungsi bila diminta petugas. Matikan listrik saat air masuk rumah. Hubungi 112 bila darurat.',
      ][index];
}

class RiskAssessment {
  final RiskLevel level;
  final List<String> reasons;
  const RiskAssessment(this.level, this.reasons);
}

/// Penilaian risiko berbasis aturan (transparan & dapat diuji).
/// Ambang curah hujan harian mengikuti kategori intensitas hujan BMKG:
/// lebat 50–100 mm, sangat lebat 100–150 mm, ekstrem > 150 mm.
/// Ini adalah indikator bantu, BUKAN peringatan dini resmi.
class RiskCalculator {
  static RiskAssessment assess(List<DailyForecast> daily, {RiverInfo? river}) {
    var level = RiskLevel.normal;
    final reasons = <String>[];

    void raise(RiskLevel l, String reason) {
      if (l.index > level.index) level = l;
      reasons.add(reason);
    }

    final next3 = daily.take(3).toList();
    if (next3.isNotEmpty) {
      final maxRain = next3
          .map((d) => d.precipitationSum)
          .reduce((a, b) => a > b ? a : b);
      if (maxRain > 150) {
        raise(RiskLevel.awas,
            'Hujan ekstrem diprakirakan (${maxRain.toStringAsFixed(0)} mm/hari).');
      } else if (maxRain >= 100) {
        raise(RiskLevel.siaga,
            'Hujan sangat lebat diprakirakan (${maxRain.toStringAsFixed(0)} mm/hari).');
      } else if (maxRain >= 50) {
        raise(RiskLevel.waspada,
            'Hujan lebat diprakirakan (${maxRain.toStringAsFixed(0)} mm/hari).');
      }

      final total3 = next3.fold<double>(0, (s, d) => s + d.precipitationSum);
      if (total3 >= 150 && level.index < RiskLevel.siaga.index) {
        raise(RiskLevel.siaga,
            'Akumulasi hujan 3 hari tinggi (${total3.toStringAsFixed(0)} mm).');
      }

      final maxWind = next3
          .map((d) => d.windSpeedMax)
          .reduce((a, b) => a > b ? a : b);
      if (maxWind >= 60) {
        raise(RiskLevel.siaga,
            'Angin sangat kencang (${maxWind.toStringAsFixed(0)} km/jam).');
      } else if (maxWind >= 40) {
        raise(RiskLevel.waspada,
            'Angin kencang (${maxWind.toStringAsFixed(0)} km/jam).');
      }

      if (next3.any((d) => d.weatherCode >= 95)) {
        raise(RiskLevel.waspada, 'Potensi badai petir dalam 3 hari ke depan.');
      }
    }

    if (river != null) {
      final r = river.ratio;
      if (r >= 3) {
        raise(RiskLevel.awas,
            'Debit sungai diprakirakan ${r.toStringAsFixed(1)}× rata-rata 30 hari.');
      } else if (r >= 2) {
        raise(RiskLevel.siaga,
            'Debit sungai diprakirakan ${r.toStringAsFixed(1)}× rata-rata 30 hari.');
      } else if (r >= 1.5) {
        raise(RiskLevel.waspada,
            'Debit sungai naik ${r.toStringAsFixed(1)}× rata-rata 30 hari.');
      }
    }

    if (reasons.isEmpty) {
      reasons.add('Tidak ada indikator hujan lebat, angin kencang, atau kenaikan debit sungai.');
    }
    return RiskAssessment(level, reasons);
  }
}
