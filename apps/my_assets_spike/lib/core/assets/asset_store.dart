import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'asset.dart';

/// 목표/역할:
/// - Asset 리스트를 로컬(SharedPreferences)에 JSON 문자열로 저장/로드
///
/// 저장 포맷:
/// - key: assets_v1_json
/// - value: JSON array string
class AssetStore {
  static const String _kAssets = 'assets_v1_json';

  Future<List<Asset>> loadAll() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_kAssets);
    if (raw == null || raw.isEmpty) return [];

    final decoded = jsonDecode(raw);
    if (decoded is! List) return [];

    final result = <Asset>[];
    for (final item in decoded) {
      if (item is Map) {
        result.add(Asset.fromJson(Map<String, dynamic>.from(item)));
      }
    }
    return result;
  }

  Future<void> saveAll(List<Asset> assets) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = jsonEncode(assets.map((a) => a.toJson()).toList());
    await prefs.setString(_kAssets, raw);
  }

  Future<void> upsert(Asset asset) async {
    final assets = await loadAll();
    final idx = assets.indexWhere((a) => a.id == asset.id);

    final now = DateTime.now().toUtc();
    final updated = asset.copyWith(updatedAtUtc: now);

    if (idx >= 0) {
      assets[idx] = updated;
    } else {
      assets.add(updated.copyWith(createdAtUtc: now));
    }
    await saveAll(assets);
  }

  Future<void> deleteById(String id) async {
    final assets = await loadAll();
    assets.removeWhere((a) => a.id == id);
    await saveAll(assets);
  }

  Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_kAssets);
  }
}
