import 'package:flutter_test/flutter_test.dart';
import 'package:my_assets_spike/core/assets/asset.dart';

void main() {
  test('valueOrCost uses cost when value is null', () {
    final a = Asset(
      id: 'a1',
      name: 'Test',
      kind: AssetKind.stock,
      subKindLabel: '미국 주식',
      currency: Currency.usd,
      cost: 100,
      value: null,
      createdAtUtc: DateTime.utc(2025, 1, 1),
      updatedAtUtc: DateTime.utc(2025, 1, 1),
    );

    expect(a.valueOrCost, 100);
    expect(a.profitRate, 0);
  });

  test('profitRate uses value when present', () {
    final a = Asset(
      id: 'a1',
      name: 'Test',
      kind: AssetKind.etf,
      subKindLabel: '일본 ETF',
      currency: Currency.jpy,
      cost: 100,
      value: 120,
      createdAtUtc: DateTime.utc(2025, 1, 1),
      updatedAtUtc: DateTime.utc(2025, 1, 1),
    );

    expect(a.valueOrCost, 120);
    expect(a.profitRate, closeTo(0.2, 1e-9));
  });

  test('toJson/fromJson roundtrip', () {
    final original = Asset(
      id: 'a1',
      name: 'BTC',
      kind: AssetKind.crypto,
      subKindLabel: '코인',
      currency: Currency.usd,
      cost: 500,
      value: 450,
      createdAtUtc: DateTime.utc(2025, 1, 1),
      updatedAtUtc: DateTime.utc(2025, 1, 2),
    );

    final restored = Asset.fromJson(original.toJson());

    expect(restored.id, original.id);
    expect(restored.name, original.name);
    expect(restored.kind, original.kind);
    expect(restored.subKindLabel, original.subKindLabel);
    expect(restored.currency, original.currency);
    expect(restored.cost, original.cost);
    expect(restored.value, original.value);
  });
}
