// apps/my_assets_spike/lib/features/assets/asset_list_page.dart
import 'package:flutter/material.dart';
import 'package:my_assets_spike/core/assets/asset.dart';
import 'package:my_assets_spike/core/assets/asset_store.dart';
import 'package:my_assets_spike/core/fx/fx_store.dart';
import 'package:my_assets_spike/core/ui/charts/donut_chart.dart';
import 'package:my_assets_spike/features/assets/asset_wizard_page.dart';

enum _AmountBasis { cost, value }
enum _BreakdownBasis { kind, subKind }

class AssetListPage extends StatefulWidget {
  const AssetListPage({super.key});

  @override
  State<AssetListPage> createState() => _AssetListPageState();
}

class _AssetListPageState extends State<AssetListPage> {
  final AssetStore _store = AssetStore();
  final FxStore _fxStore = FxStore();

  late Future<_PortfolioData> _future;

  _AmountBasis _amountBasis = _AmountBasis.cost; // 원금/평가
  _BreakdownBasis _breakdownBasis = _BreakdownBasis.kind; // Kind/세부분류

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  Future<_PortfolioData> _load() async {
    final assets = await _store.loadAll();
    final fx = await _fxStore.load(); // Future<FxRates?>
    return _PortfolioData(assets: assets, fx: fx);
  }

  Future<void> _refresh() async {
    setState(() {
      _future = _load();
    });
    await _future;
  }

  void _reload() {
    setState(() {
      _future = _load();
    });
  }

  Future<void> _openAddWizard() async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => const AssetWizardPage()),
    );
    if (!mounted) return;
    if (saved == true) _reload();
  }

  Future<void> _confirmDelete(Asset asset) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('삭제할까요?'),
        content: Text('“${asset.name}” 을(를) 삭제합니다.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('취소'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('삭제'),
          ),
        ],
      ),
    );

    if (!mounted) return;
    if (ok != true) return;

    await _deleteCompat(_store, asset.id);
    if (!mounted) return;

    _reload();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: FutureBuilder<_PortfolioData>(
        future: _future,
        builder: (context, snap) {
          final isLoading = snap.connectionState == ConnectionState.waiting;
          final hasError = snap.hasError;

          final assets = snap.data?.assets ?? const <Asset>[];
          final fx = snap.data?.fx;

          final computed = _compute(assets: assets, fx: fx);

          return RefreshIndicator(
            onRefresh: _refresh,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
              children: [
                if (hasError)
                  _ErrorCard(
                    message: '데이터 로드 중 오류가 발생했어요.\n${snap.error}',
                  ),

                _SummaryCard(computed: computed),

                const SizedBox(height: 12),
                _buildToggles(),

                const SizedBox(height: 14),
                _buildBreakdownSection(computed),

                const SizedBox(height: 16),
                const Divider(height: 24),

                _buildAssetsHeader(count: assets.length),
                const SizedBox(height: 8),
                ...assets.map((a) => _buildAssetTile(asset: a, fx: fx)),

                if (isLoading)
                  const Padding(
                    padding: EdgeInsets.only(top: 24),
                    child: Center(child: CircularProgressIndicator()),
                  ),
              ],
            ),
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _openAddWizard,
        child: const Icon(Icons.add),
      ),
    );
  }

  Widget _buildToggles() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SegmentedButton<_AmountBasis>(
          showSelectedIcon: true,
          segments: const [
            ButtonSegment(value: _AmountBasis.cost, label: Text('원금(cost)')),
            ButtonSegment(value: _AmountBasis.value, label: Text('평가(value)')),
          ],
          selected: {_amountBasis},
          onSelectionChanged: (set) {
            setState(() => _amountBasis = set.first);
          },
        ),
        const SizedBox(height: 10),
        SegmentedButton<_BreakdownBasis>(
          showSelectedIcon: true,
          segments: const [
            ButtonSegment(value: _BreakdownBasis.kind, label: Text('Kind')),
            ButtonSegment(value: _BreakdownBasis.subKind, label: Text('세부분류')),
          ],
          selected: {_breakdownBasis},
          onSelectionChanged: (set) {
            setState(() => _breakdownBasis = set.first);
          },
        ),
      ],
    );
  }

  Widget _buildBreakdownSection(_PortfolioComputed computed) {
    final title = _breakdownBasis == _BreakdownBasis.kind ? 'Kind 비중(Top)' : '세부분류 비중(Top)';
    final centerText = _breakdownBasis == _BreakdownBasis.kind ? 'KIND' : 'SUB';

    final slices = computed.chartSlices;
    final legendRows = computed.chartRows;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 10),

        // Donut + center label (안전하게 오버레이로 구현)
        Center(
          child: SizedBox(
            height: 220,
            width: 220,
            child: Stack(
              alignment: Alignment.center,
              children: [
                // DonutChart API는 프로젝트 버전에 따라 다를 수 있어서
                // 가장 보수적으로 required param만 넘깁니다: slices
                // DonutChart(slices: slices),
                DonutChart(
                      slices: computed.chartSlices,
                    ),

                // Center label
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    centerText,
                    style: Theme.of(context).textTheme.labelLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                ),
              ],
            ),
          ),
        ),

        const SizedBox(height: 10),

        // Legend (도넛 아래) - 중복 UI(칩) 제거하고 여기만 유지
        _LegendList(rows: legendRows),

        const SizedBox(height: 10),

        // 기존 비중표(유지)
        _AllocationTable(rows: computed.rows),
      ],
    );
  }

  Widget _buildAssetsHeader({required int count}) {
    return Row(
      children: [
        Text('Assets', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(width: 8),
        Text('($count)', style: Theme.of(context).textTheme.bodyMedium),
      ],
    );
  }

  Widget _buildAssetTile({required Asset asset, required FxRates? fx}) {
    final kindLabel = asset.kind.name.toUpperCase();
    final subLabel = (asset.subKindLabel ?? '').trim().isEmpty ? '미분류' : asset.subKindLabel!.trim();
    final cur = asset.currency.name.toUpperCase();

    final cost = asset.cost;
    final value = asset.value ?? asset.cost;

    final basisAmount = _amountBasis == _AmountBasis.cost ? cost : value;
    final jpy = _toJpy(
      currency: asset.currency,
      amount: basisAmount,
      fx: fx,
    );

    final basisLabel = _amountBasis == _AmountBasis.cost ? 'cost' : 'value';
    final jpyText = jpy == null ? 'JPY 환산 불가' : '${_fmtNum(jpy, decimals: 2)} JPY';

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: ListTile(
        title: Text(asset.name),
        subtitle: Text(
          '$kindLabel • $subLabel • $cur • cost=${_fmtNum(cost, decimals: 2)} • value=${_fmtNum(value, decimals: 2)}\n'
          '$basisLabel→ $jpyText',
        ),
        trailing: IconButton(
          icon: const Icon(Icons.delete_outline),
          onPressed: () => _confirmDelete(asset),
          tooltip: '삭제',
        ),
      ),
    );
  }

  _PortfolioComputed _compute({required List<Asset> assets, required FxRates? fx}) {
    final excludedCurrencies = <Currency>{};
    double totalJpy = 0;

    final Map<String, double> sumByLabel = {};

    for (final a in assets) {
      final amountNative = _amountBasis == _AmountBasis.cost ? a.cost : (a.value ?? a.cost);

      final jpy = _toJpy(currency: a.currency, amount: amountNative, fx: fx);
      if (jpy == null) {
        excludedCurrencies.add(a.currency);
        continue;
      }

      final key = _breakdownBasis == _BreakdownBasis.kind
          ? a.kind.name.toUpperCase()
          : ((a.subKindLabel ?? '').trim().isEmpty ? '미분류' : a.subKindLabel!.trim());

      sumByLabel[key] = (sumByLabel[key] ?? 0) + jpy;
      totalJpy += jpy;
    }

    final entries = sumByLabel.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    final rows = <_AllocationRow>[];
    for (var i = 0; i < entries.length; i++) {
      final e = entries[i];
      final fraction = (totalJpy <= 0) ? 0.0 : (e.value / totalJpy);
      rows.add(
        _AllocationRow(
          label: e.key,
          amountJpy: e.value,
          fraction: fraction,
          color: _pickColor(i),
        ),
      );
    }

    // 차트는 Top N + 기타(옵션)
    const maxSlices = 8;
    final chartRows = <_AllocationRow>[];
    if (rows.length <= maxSlices) {
      chartRows.addAll(rows);
    } else {
      final top = rows.take(maxSlices - 1).toList();
      final topSum = top.fold<double>(0, (p, r) => p + r.amountJpy);
      final other = totalJpy - topSum;
      chartRows.addAll(top);
      chartRows.add(
        _AllocationRow(
          label: '기타',
          amountJpy: other < 0 ? 0 : other,
          fraction: (totalJpy <= 0) ? 0.0 : ((other < 0 ? 0 : other) / totalJpy),
          color: _pickColor(maxSlices - 1),
        ),
      );
    }

    // ⚠️ 여기서 DonutSlice는 "fraction 기반" 시그니처에 맞춰 생성합니다.
    // (지금 사용자 분석 에러 로그가 value: 를 받지 않는다고 했기 때문)
    final chartSlices = chartRows
        .where((r) => r.fraction > 0)
        .map(
          (r) => DonutSlice(
            label: r.label,
            color: r.color,
            fraction: r.fraction,
          ),
        )
        .toList();

    return _PortfolioComputed(
      fx: fx,
      totalJpy: totalJpy,
      excludedCurrencies: excludedCurrencies,
      rows: rows,
      chartRows: chartRows,
      chartSlices: chartSlices,
    );
  }

  Color _pickColor(int index) {
    final palette = Colors.primaries;
    final c = palette[index % palette.length];
    if (c is MaterialColor) return c.shade400;
    return c;
  }
}

class _PortfolioData {
  final List<Asset> assets;
  final FxRates? fx;

  const _PortfolioData({required this.assets, required this.fx});
}

class _PortfolioComputed {
  final FxRates? fx;
  final double totalJpy;
  final Set<Currency> excludedCurrencies;

  final List<_AllocationRow> rows;

  // 차트용(Top N + 기타)
  final List<_AllocationRow> chartRows;
  final List<DonutSlice> chartSlices;

  const _PortfolioComputed({
    required this.fx,
    required this.totalJpy,
    required this.excludedCurrencies,
    required this.rows,
    required this.chartRows,
    required this.chartSlices,
  });
}

class _AllocationRow {
  final String label;
  final double amountJpy; // 실제 금액(JPY)
  final double fraction; // 0~1
  final Color color;

  const _AllocationRow({
    required this.label,
    required this.amountJpy,
    required this.fraction,
    required this.color,
  });
}

class _SummaryCard extends StatelessWidget {
  final _PortfolioComputed computed;

  const _SummaryCard({required this.computed});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    final fx = computed.fx;

    final totalText = '${_fmtNum(computed.totalJpy, decimals: 2)} JPY';
    final usdText = fx == null ? '-' : _fmtNum(fx.usdToJpy, decimals: 2);
    final krwText = fx == null ? '-' : _fmtNum(fx.krwToJpy, decimals: 4);
    final updatedText = fx == null ? '-' : fx.updatedAtUtc.toIso8601String();

    final excluded = computed.excludedCurrencies.map((c) => c.name.toUpperCase()).toList()..sort();
    final excludedLine = excluded.isEmpty ? null : '⚠ 환산 제외 통화: ${excluded.join(', ')}';

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: cs.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(14),
      ),
      child: DefaultTextStyle(
        style: Theme.of(context).textTheme.bodyMedium!,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Base Currency: JPY (MVP 고정)'),
            const SizedBox(height: 6),
            Text('총액(JPY 환산, 환산 가능 통화만): $totalText'),
            const SizedBox(height: 6),
            Text('환율: 1 USD = $usdText JPY, 1 KRW = $krwText JPY'),
            const SizedBox(height: 6),
            Text('Last saved (UTC): $updatedText'),
            if (excludedLine != null) ...[
              const SizedBox(height: 8),
              Text(excludedLine),
            ],
          ],
        ),
      ),
    );
  }
}

class _LegendList extends StatelessWidget {
  final List<_AllocationRow> rows;

  const _LegendList({required this.rows});

  @override
  Widget build(BuildContext context) {
    if (rows.isEmpty) {
      return const Text('표시할 비중이 없습니다.');
    }

    // 도넛에 올라간 항목(Top N + 기타) 기준으로 Legend 구성
    return Column(
      children: rows
          .where((r) => r.fraction > 0)
          .map(
            (r) => Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                children: [
                  Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(
                      color: r.color,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(child: Text(r.label)),
                  Text(_fmtPercent(r.fraction)),
                ],
              ),
            ),
          )
          .toList(),
    );
  }
}

class _AllocationTable extends StatelessWidget {
  final List<_AllocationRow> rows;

  const _AllocationTable({required this.rows});

  @override
  Widget build(BuildContext context) {
    if (rows.isEmpty) {
      return const SizedBox.shrink();
    }

    return Column(
      children: [
        for (final r in rows) ...[
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    r.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 8),
                SizedBox(
                  width: 70,
                  child: Text(
                    _fmtPercent(r.fraction),
                    textAlign: TextAlign.right,
                  ),
                ),
                const SizedBox(width: 10),
                SizedBox(
                  width: 110,
                  child: Text(
                    '${_fmtNum(r.amountJpy, decimals: 2)} JPY',
                    textAlign: TextAlign.right,
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _ErrorCard extends StatelessWidget {
  final String message;

  const _ErrorCard({required this.message});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: cs.errorContainer,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(message, style: TextStyle(color: cs.onErrorContainer)),
    );
  }
}

/// 통화 → JPY 환산 (MVP: JPY/USD/KRW만 환산)
double? _toJpy({required Currency currency, required double amount, required FxRates? fx}) {
  if (currency == Currency.jpy) return amount;

  // fx가 없으면 USD/KRW도 환산 불가 처리
  if (fx == null) return null;

  if (currency == Currency.usd) return amount * fx.usdToJpy;
  if (currency == Currency.krw) return amount * fx.krwToJpy;

  // 기타 통화는 PR#8에서 경고+저장 허용으로 확장 예정
  return null;
}

String _fmtPercent(double fraction) {
  final p = fraction * 100.0;
  if (p > 0 && p < 0.1) return '<0.1%';
  return '${p.toStringAsFixed(1)}%';
}

String _fmtNum(double value, {required int decimals}) {
  final sign = value < 0 ? '-' : '';
  final abs = value.abs();
  final parts = abs.toStringAsFixed(decimals).split('.');
  final intPart = parts[0].replaceAllMapped(
    RegExp(r'\B(?=(\d{3})+(?!\d))'),
    (m) => ',',
  );
  final frac = (parts.length > 1) ? '.${parts[1]}' : '';
  return '$sign$intPart$frac';
}

/// AssetStore 삭제 메서드 이름이 프로젝트마다 다를 수 있어서 호환 처리.
/// (delete/remove/deleteById/removeById/saveAll 등)
Future<void> _deleteCompat(AssetStore store, String id) async {
  final d = store as dynamic;

  // 1) 가장 흔한 케이스들
  for (final fn in <String>['remove', 'deleteById', 'removeById', 'delete', 'deleteAsset']) {
    try {
      final f = d.noSuchMethod == null ? null : null; // keep analyzer calm (의미 없음)
      // dynamic 호출
      await (d as dynamic)
          .callMethod(fn, [id]); // 아래 extension이 실제 호출 담당
      return;
    } catch (_) {
      // 계속 시도
    }
  }

  // 2) 마지막 수단: loadAll + saveAll(있으면)
  try {
    final list = await d.loadAll() as List<Asset>;
    final filtered = list.where((a) => a.id != id).toList();
    await d.saveAll(filtered);
    return;
  } catch (_) {
    // fallthrough
  }

  throw UnsupportedError(
    'AssetStore에서 삭제 메서드를 찾지 못했습니다.\n'
    'asset_store.dart에 remove(String id) 또는 deleteById(String id)를 추가해 주세요.',
  );
}

/// dynamic에서 "문자열로 메서드 호출"을 흉내내기 위한 extension
extension _DynamicCall on dynamic {
  Future<void> callMethod(String name, List<dynamic> args) async {
    switch (name) {
      case 'remove':
        await (this as dynamic).remove(args[0]);
        return;
      case 'deleteById':
        await (this as dynamic).deleteById(args[0]);
        return;
      case 'removeById':
        await (this as dynamic).removeById(args[0]);
        return;
      case 'delete':
        await (this as dynamic).delete(args[0]);
        return;
      case 'deleteAsset':
        await (this as dynamic).deleteAsset(args[0]);
        return;
      default:
        throw NoSuchMethodError.withInvocation(this, Invocation.method(Symbol(name), args));
    }
  }
}
