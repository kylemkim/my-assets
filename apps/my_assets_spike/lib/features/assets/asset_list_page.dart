import 'package:flutter/material.dart';
import 'package:my_assets_spike/core/assets/asset.dart';
import 'package:my_assets_spike/core/assets/asset_store.dart';
import 'package:my_assets_spike/features/assets/asset_wizard_page.dart';

/// 목표/역할:
/// - 자산 목록 표시 + 추가/수정/삭제 진입점
///
/// Input: 없음 (로컬 저장소에서 로드)
/// Output: Asset CRUD UI
class AssetListPage extends StatefulWidget {
  const AssetListPage({super.key});

  @override
  State<AssetListPage> createState() => _AssetListPageState();
}

class _AssetListPageState extends State<AssetListPage> {
  final AssetStore _store = AssetStore();
  late Future<List<Asset>> _future;

  @override
  void initState() {
    super.initState();
    _future = _store.loadAll();
  }

  void _reload() {
    setState(() {
      _future = _store.loadAll();
    });
  }

  Future<void> _openWizard({Asset? initial}) async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => AssetWizardPage(initial: initial),
      ),
    );
    if (saved == true) _reload();
  }

  Future<void> _confirmDelete(Asset asset) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('삭제할까요?'),
        content: Text('자산 "${asset.name}" 을(를) 삭제합니다.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('취소')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('삭제')),
        ],
      ),
    );

    if (ok == true) {
      await _store.deleteById(asset.id);
      _reload();
    }
  }

  String _subtitle(Asset a) {
    final sub = (a.subKindLabel == null || a.subKindLabel!.trim().isEmpty)
        ? ''
        : ' • ${a.subKindLabel}';
    final valueText = a.value == null ? '' : ' • value=${a.value!.toStringAsFixed(2)}';
    return '${a.kind.name.toUpperCase()}$sub • ${a.currency.code} • cost=${a.cost.toStringAsFixed(2)}$valueText';
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<Asset>>(
      future: _future,
      builder: (context, snapshot) {
        final waiting = snapshot.connectionState == ConnectionState.waiting;
        if (waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        final assets = snapshot.data ?? [];
        Widget body;

        if (assets.isEmpty) {
          body = Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('자산이 아직 없습니다. (+)로 추가해보세요!'),
                const SizedBox(height: 12),
                FilledButton(
                  onPressed: () => _openWizard(),
                  child: const Text('자산 추가'),
                ),
              ],
            ),
          );
        } else {
          body = ListView.separated(
            itemCount: assets.length,
            separatorBuilder: (context, index) => const Divider(height: 1),
            itemBuilder: (context, i) {
              final a = assets[i];
              return ListTile(
                title: Text(a.name),
                subtitle: Text(_subtitle(a)),
                onTap: () => _openWizard(initial: a),
                trailing: IconButton(
                  icon: const Icon(Icons.delete_outline),
                  onPressed: () => _confirmDelete(a),
                ),
              );
            },
          );
        }

        return Stack(
          children: [
            body,
            Positioned(
              right: 16,
              bottom: 90, // ✅ 하단 탭바에 안 겹치게 여유
              child: FloatingActionButton(
                onPressed: () => _openWizard(),
                child: const Icon(Icons.add),
              ),
            ),
          ],
        );
      },
    );
  }
}
