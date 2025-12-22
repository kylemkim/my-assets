import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:my_assets_spike/core/assets/asset.dart';
import 'package:my_assets_spike/core/assets/asset_store.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('saveAll/loadAll roundtrip', () async {
    final store = AssetStore();

    final a = Asset(
      id: 'a1',
      name: 'JPY Cash',
      kind: AssetKind.cash,
      subKindLabel: null,
      currency: Currency.jpy,
      cost: 1000,
      value: null,
      createdAtUtc: DateTime.utc(2025, 1, 1),
      updatedAtUtc: DateTime.utc(2025, 1, 1),
    );

    await store.saveAll([a]);
    final loaded = await store.loadAll();

    expect(loaded.length, 1);
    expect(loaded.first.id, 'a1');
    expect(loaded.first.kind, AssetKind.cash);
  });

  test('upsert and delete', () async {
    final store = AssetStore();

    final a = Asset(
      id: 'a1',
      name: 'BTC',
      kind: AssetKind.crypto,
      subKindLabel: '코인',
      currency: Currency.usd,
      cost: 500,
      value: 450,
      createdAtUtc: DateTime.utc(2025, 1, 1),
      updatedAtUtc: DateTime.utc(2025, 1, 1),
    );

    await store.upsert(a);
    var loaded = await store.loadAll();
    expect(loaded.length, 1);

    await store.deleteById('a1');
    loaded = await store.loadAll();
    expect(loaded.isEmpty, true);
  });
}
