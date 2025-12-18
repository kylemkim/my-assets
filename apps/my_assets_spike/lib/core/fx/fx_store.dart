import 'package:shared_preferences/shared_preferences.dart';

/// 목표/역할:
/// - 수동 환율(USD->JPY, KRW->JPY)을 로컬에 저장/불러오기
///
/// Input:
/// - usdToJpy, krwToJpy (double)
///
/// Output:
/// - 저장된 환율 + 저장 시각(UTC)
class FxRates {
  final String baseCurrency; // MVP: "JPY" 고정
  final double usdToJpy; // 1 USD = ? JPY
  final double krwToJpy; // 1 KRW = ? JPY
  final DateTime updatedAtUtc;

  const FxRates({
    required this.baseCurrency,
    required this.usdToJpy,
    required this.krwToJpy,
    required this.updatedAtUtc,
  });
}

class FxStore {
  static const String _kBase = 'fx_base_currency';
  static const String _kUsd = 'fx_usd_to_jpy';
  static const String _kKrw = 'fx_krw_to_jpy';
  static const String _kUpdatedAt = 'fx_updated_at_utc_iso';

  Future<FxRates?> load() async {
    final prefs = await SharedPreferences.getInstance();
    final base = prefs.getString(_kBase) ?? 'JPY';
    final usd = prefs.getDouble(_kUsd);
    final krw = prefs.getDouble(_kKrw);
    final updatedAtIso = prefs.getString(_kUpdatedAt);

    if (usd == null || krw == null || updatedAtIso == null) return null;

    final parsed = DateTime.tryParse(updatedAtIso);
    if (parsed == null) return null;

    return FxRates(
      baseCurrency: base,
      usdToJpy: usd,
      krwToJpy: krw,
      updatedAtUtc: parsed,
    );
  }

  Future<void> save({
    required double usdToJpy,
    required double krwToJpy,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final now = DateTime.now().toUtc();

    await prefs.setString(_kBase, 'JPY');
    await prefs.setDouble(_kUsd, usdToJpy);
    await prefs.setDouble(_kKrw, krwToJpy);
    await prefs.setString(_kUpdatedAt, now.toIso8601String());
  }
}

/// 입력 문자열을 환율(double)로 바꾸는 유틸.
/// - "150" / "150.5" / "150,5" 모두 허용(, -> .)
double? parseRate(String raw) {
  final normalized = raw.trim().replaceAll(',', '.');
  final v = double.tryParse(normalized);
  if (v == null) return null;
  if (v <= 0) return null;
  return v;
}
