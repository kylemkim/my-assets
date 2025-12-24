import 'package:flutter/material.dart';

import 'package:my_assets_spike/core/assets/asset.dart';
import 'package:my_assets_spike/core/assets/asset_store.dart';
import 'package:my_assets_spike/core/fx/fx_store.dart';
import 'package:my_assets_spike/features/assets/asset_wizard_page.dart';

/// Portfolio(자산 리스트 + 비중 요약)
/// - 입력: AssetStore의 자산 목록, FxStore의 환율(USD/KRW→JPY)
/// - 출력:
///   1) Kind / 세부분류 비중 토글
///   2) 원금(cost) / 평가(value) 토글
///   3) 비중이 0.1% 미만이면 "<0.1%"로 표기
///   4) withOpacity 사용 안 함 (Flutter analyze 경고 제거)
class AssetListPage extends StatefulWidget {
  const AssetListPage({super.key});

  @override
  State<AssetListPage> createState() => _AssetListPageState();
}

enum _WeightMode { cost, value }

enum _GroupMode { kind, subKind }

class _AllocationRow {
  final String label;
  final double amountJpy;
  final double pct; // 0.0 ~ 1.0

  const _AllocationRow({
    required this.label,
    required this.amountJpy,
    required this.pct,
  });
}

class _AllocationResult {
  final double totalJpy;
  final List<_AllocationRow> rows;
  final Set<String> unsupportedCurrencies; // ex) {"EUR", "GBP"}

  const _AllocationResult({
    required this.totalJpy,
    required this.rows,
    required this.unsupportedCurrencies,
  });
}

class _AssetListPageState extends State<AssetListPage> {
  final AssetStore _store = AssetStore();
  final FxStore _fxStore = FxStore();

  late Future<List<Asset>> _assetsFuture;
  late Future<FxRates?> _fxFuture;

  _WeightMode _weightMode = _WeightMode.cost;
  _GroupMode _groupMode = _GroupMode.kind; // ✅ 기본은 Kind (요건 1순위)

  @override
  void initState() {
    super.initState();
    _assetsFuture = _store.loadAll();
    _fxFuture = _fxStore.load();
  }

  void _reload() {
    setState(() {
      _assetsFuture = _store.loadAll();
      _fxFuture = _fxStore.load();
    });
  }

  Future<void> _openWizard({Asset? initial}) async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => AssetWizardPage(initial: initial),
      ),
    );

    if (saved == true) {
      _reload();
    }
  }

  Future<void> _confirmDelete(Asset asset) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('삭제 확인'),
        content: Text('"${asset.name}" 자산을 삭제할까요?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('취소'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('삭제'),
          ),
        ],
      ),
    );

    if (ok == true) {
      await _store.deleteById(asset.id);
      _reload();
    }
  }

  // ----------------------------
  // Helpers (String / Format)
  // ----------------------------

  // ✅ 여기서 toUpperCase 에러를 막는다:
  // Currency / AssetKind 자체가 아니라, String(code/name)에만 toUpperCase 적용
  String _currencyCode(Currency c) => c.code.toUpperCase();
  String _kindLabel(AssetKind k) => k.name.toUpperCase();

  String _subKindLabelOrUncategorized(String? s) {
    final v = (s ?? '').trim();
    return v.isEmpty ? '미분류' : v;
  }

  String _pctText(double pct0to1) {
    final pct = pct0to1 * 100.0;
    if (pct <= 0) return '0.0%';
    if (pct < 0.1) return '<0.1%';
    return '${pct.toStringAsFixed(1)}%';
  }

  String _jpyText(double amount) => '${amount.toStringAsFixed(2)} JPY';

  FxRates _fallbackFx() {
    // FxRates.updatedAtUtc가 non-null(DateTime) 이라서 null 쓰면 타입 에러남
    return FxRates(
      baseCurrency: 'JPY',
      usdToJpy: 150.0,
      krwToJpy: 0.1,
      updatedAtUtc: DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
    );
  }

  String _subtitle(Asset a) {
    final kind = _kindLabel(a.kind);
    final currency = _currencyCode(a.currency);

    final sub = (a.subKindLabel ?? '').trim();
    final subPart = sub.isEmpty ? '' : ' • $sub';

    final costPart = 'cost=${a.cost.toStringAsFixed(2)}';
    final valuePart = a.value == null ? '' : ' • value=${a.value!.toStringAsFixed(2)}';

    return '$kind$subPart • $currency • $costPart$valuePart';
  }

  // ----------------------------
  // FX conversion + allocation
  // ----------------------------

  double? _toJpyOrNull({
    required double amount,
    required Currency currency,
    required FxRates fx,
  }) {
    final code = _currencyCode(currency);

    if (code == 'JPY') return amount;
    if (code == 'USD') return amount * fx.usdToJpy;
    if (code == 'KRW') return amount * fx.krwToJpy;

    // 환산 불가 통화는 null로 반환 (저장은 되지만 합산/비중 계산에서 제외)
    return null;
  }

  _AllocationResult _buildAllocation({
    required List<Asset> assets,
    required FxRates fx,
  }) {
    final sums = <String, double>{};
    final unsupported = <String>{};
    double total = 0.0;

    for (final a in assets) {
      final nativeAmount = (_weightMode == _WeightMode.value) ? (a.value ?? a.cost) : a.cost;

      final jpy = _toJpyOrNull(amount: nativeAmount, currency: a.currency, fx: fx);
      if (jpy == null) {
        unsupported.add(_currencyCode(a.currency));
        continue;
      }

      final key = (_groupMode == _GroupMode.kind)
          ? _kindLabel(a.kind)
          : _subKindLabelOrUncategorized(a.subKindLabel);

      sums[key] = (sums[key] ?? 0.0) + jpy;
      total += jpy;
    }

    final rows = sums.entries
        .map((e) => _AllocationRow(
              label: e.key,
              amountJpy: e.value,
              pct: total <= 0 ? 0.0 : (e.value / total),
            ))
        .toList()
      ..sort((a, b) => b.amountJpy.compareTo(a.amountJpy));

    return _AllocationResult(totalJpy: total, rows: rows, unsupportedCurrencies: unsupported);
  }

  List<_AllocationRow> _collapseTopAndOther(
    _AllocationResult alloc, {
    int topN = 6,
  }) {
    final rows = alloc.rows;
    if (rows.length <= topN) return rows;

    final top = rows.take(topN).toList();
    final restAmount = rows.skip(topN).fold<double>(0.0, (p, r) => p + r.amountJpy);
    final restPct = alloc.totalJpy <= 0 ? 0.0 : (restAmount / alloc.totalJpy);

    top.add(_AllocationRow(label: '기타', amountJpy: restAmount, pct: restPct));
    return top;
  }

  // ----------------------------
  // UI parts
  // ----------------------------

  Widget _buildSummaryCard({
    required FxRates fx,
    required bool fxLoaded,
    required _AllocationResult alloc,
  }) {
    final cs = Theme.of(context).colorScheme;

    final lastSavedText = fxLoaded
        ? fx.updatedAtUtc.toIso8601String()
        : '(not saved yet)';

    return Card(
      color: cs.surfaceVariant,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Base Currency: JPY (MVP 고정)'),
            const SizedBox(height: 6),
            Text('총액(JPY 환산, 환산 가능 통화만): ${_jpyText(alloc.totalJpy)}'),
            const SizedBox(height: 6),
            Text('환율: 1 USD = ${fx.usdToJpy.toStringAsFixed(2)} JPY, '
                '1 KRW = ${fx.krwToJpy.toStringAsFixed(4)} JPY'),
            const SizedBox(height: 6),
            Text('Last saved (UTC): $lastSavedText'),
          ],
        ),
      ),
    );
  }

  Widget _buildUnsupportedBanner(Set<String> unsupported) {
    if (unsupported.isEmpty) return const SizedBox.shrink();

    final cs = Theme.of(context).colorScheme;
    final list = unsupported.toList()..sort();

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: cs.tertiaryContainer,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.warning_amber_rounded, color: cs.onTertiaryContainer),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'JPY 환산 불가 통화: ${list.join(', ')}\n'
              '저장은 되지만, 총액/비중 계산에서는 제외됩니다.',
              style: TextStyle(color: cs.onTertiaryContainer),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGroupToggle() {
    return SegmentedButton<_GroupMode>(
      segments: const [
        ButtonSegment(
          value: _GroupMode.kind,
          label: Text('Kind'),
        ),
        ButtonSegment(
          value: _GroupMode.subKind,
          label: Text('세부분류'),
        ),
      ],
      selected: {_groupMode},
      onSelectionChanged: (s) {
        setState(() => _groupMode = s.first);
      },
    );
  }

  Widget _buildWeightToggle() {
    return SegmentedButton<_WeightMode>(
      segments: const [
        ButtonSegment(
          value: _WeightMode.cost,
          label: Text('원금(cost)'),
        ),
        ButtonSegment(
          value: _WeightMode.value,
          label: Text('평가(value)'),
        ),
      ],
      selected: {_weightMode},
      onSelectionChanged: (s) {
        setState(() => _weightMode = s.first);
      },
    );
  }

  Widget _buildAllocationTable(List<_AllocationRow> rows) {
    if (rows.isEmpty) {
      return const Text('비중을 계산할 수 있는 자산이 없습니다.');
    }

    return Column(
      children: rows.map((r) {
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Row(
            children: [
              Expanded(
                flex: 4,
                child: Text(
                  r.label,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Expanded(
                flex: 2,
                child: Align(
                  alignment: Alignment.centerRight,
                  child: Text(_pctText(r.pct)),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                flex: 4,
                child: Align(
                  alignment: Alignment.centerRight,
                  child: Text(_jpyText(r.amountJpy)),
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }

  // ----------------------------
  // Build
  // ----------------------------

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<Asset>>(
      future: _assetsFuture,
      builder: (context, assetsSnap) {
        final waitingAssets = assetsSnap.connectionState == ConnectionState.waiting;
        if (waitingAssets) {
          return const Center(child: CircularProgressIndicator());
        }
        if (assetsSnap.hasError) {
          return Center(
            child: Text('자산 로드 실패: ${assetsSnap.error}'),
          );
        }

        final assets = assetsSnap.data ?? [];

        return FutureBuilder<FxRates?>(
          future: _fxFuture,
          builder: (context, fxSnap) {
            final waitingFx = fxSnap.connectionState == ConnectionState.waiting;
            if (waitingFx) {
              return const Center(child: CircularProgressIndicator());
            }

            final fxLoaded = fxSnap.data != null;
            final fx = fxSnap.data ?? _fallbackFx();

            final alloc = _buildAllocation(assets: assets, fx: fx);
            final allocRows = _collapseTopAndOther(alloc, topN: 6);

            final allocTitle = (_groupMode == _GroupMode.kind) ? 'Kind 비중(Top)' : '세부분류 비중(Top)';

            return Stack(
              children: [
                CustomScrollView(
                  slivers: [
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                      sliver: SliverToBoxAdapter(
                        child: Text(
                          'Portfolio',
                          style: Theme.of(context).textTheme.headlineSmall,
                        ),
                      ),
                    ),

                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                      sliver: SliverToBoxAdapter(
                        child: _buildSummaryCard(
                          fx: fx,
                          fxLoaded: fxLoaded,
                          alloc: alloc,
                        ),
                      ),
                    ),

                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                      sliver: SliverToBoxAdapter(
                        child: _buildUnsupportedBanner(alloc.unsupportedCurrencies),
                      ),
                    ),

                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                      sliver: SliverToBoxAdapter(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _buildWeightToggle(),
                            const SizedBox(height: 8),
                            _buildGroupToggle(),
                            const SizedBox(height: 12),
                            Text(
                              allocTitle,
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            const SizedBox(height: 6),
                            _buildAllocationTable(allocRows),
                            const SizedBox(height: 12),
                            Divider(color: Theme.of(context).dividerColor),
                          ],
                        ),
                      ),
                    ),

                    if (assets.isEmpty)
                      SliverFillRemaining(
                        hasScrollBody: false,
                        child: Center(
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
                        ),
                      )
                    else
                      SliverList(
                        delegate: SliverChildBuilderDelegate(
                          (context, i) {
                            final a = assets[i];
                            return Column(
                              children: [
                                ListTile(
                                  title: Text(a.name),
                                  subtitle: Text(_subtitle(a)),
                                  onTap: () => _openWizard(initial: a),
                                  trailing: IconButton(
                                    icon: const Icon(Icons.delete_outline),
                                    onPressed: () => _confirmDelete(a),
                                  ),
                                ),
                                const Divider(height: 1),
                              ],
                            );
                          },
                          childCount: assets.length,
                        ),
                      ),

                    const SliverToBoxAdapter(child: SizedBox(height: 140)),
                  ],
                ),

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
      },
    );
  }
}
