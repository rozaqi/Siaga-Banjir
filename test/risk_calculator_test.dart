import 'package:flutter_test/flutter_test.dart';
import 'package:siaga_banjir/models/weather.dart';
import 'package:siaga_banjir/services/risk_calculator.dart';

DailyForecast day(double rain, {double wind = 10, int code = 3}) =>
    DailyForecast(
      date: DateTime(2026, 12, 20),
      weatherCode: code,
      tempMax: 31,
      tempMin: 24,
      precipitationSum: rain,
      precipitationProbability: 80,
      windSpeedMax: wind,
    );

void main() {
  test('cuaca normal', () {
    final r = RiskCalculator.assess([day(5), day(2), day(0)]);
    expect(r.level, RiskLevel.normal);
  });
  test('hujan lebat → waspada', () {
    expect(RiskCalculator.assess([day(60), day(5), day(0)]).level,
        RiskLevel.waspada);
  });
  test('hujan sangat lebat → siaga', () {
    expect(RiskCalculator.assess([day(120)]).level, RiskLevel.siaga);
  });
  test('hujan ekstrem → awas', () {
    expect(RiskCalculator.assess([day(160)]).level, RiskLevel.awas);
  });
  test('akumulasi 3 hari tinggi → siaga', () {
    expect(RiskCalculator.assess([day(55), day(55), day(55)]).level,
        RiskLevel.siaga);
  });
  test('badai petir → waspada', () {
    expect(RiskCalculator.assess([day(10, code: 95)]).level, RiskLevel.waspada);
  });
  test('angin sangat kencang → siaga', () {
    expect(RiskCalculator.assess([day(0, wind: 65)]).level, RiskLevel.siaga);
  });
  test('debit sungai 3× → awas', () {
    final r = RiskCalculator.assess([day(5)],
        river: const RiverInfo(today: 30, forecastMax: 90, baseline30d: 30));
    expect(r.level, RiskLevel.awas);
  });
  test('data kosong tidak crash', () {
    expect(RiskCalculator.assess([]).level, RiskLevel.normal);
  });
}
