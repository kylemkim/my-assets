import 'package:flutter/material.dart';
import 'package:my_assets_spike/core/assets/asset.dart';
import 'package:my_assets_spike/core/assets/asset_store.dart';

/// 목표/역할:
/// - 단계별 Wizard:
///   1) 통화 선택 → 2) Kind 선택 → 3) 세부분류/기본정보 → 4) 금액 입력
///
/// Input:
/// - initial(옵션): 기존 자산(수정 모드)
///
/// Output:
/// - 저장 성공 시 Navigator.pop(true)
class AssetWizardPage extends StatefulWidget {
  final Asset? initial;
  const AssetWizardPage({super.key, this.initial});

  @override
  State<AssetWizardPage> createState() => _AssetWizardPageState();
}

class _AssetWizardPageState extends State<AssetWizardPage> {
  final AssetStore _store = AssetStore();

  int _step = 0;

  Currency _currency = Currency.jpy;
  AssetKind? _kind;

  late final TextEditingController _nameCtrl;
  late final TextEditingController _subKindCtrl;
  late final TextEditingController _costCtrl;
  late final TextEditingController _valueCtrl;

  bool _useValue = false;

  @override
  void initState() {
    super.initState();
    final a = widget.initial;

    _currency = a?.currency ?? Currency.jpy;
    _kind = a?.kind;

    _nameCtrl = TextEditingController(text: a?.name ?? '');
    _subKindCtrl = TextEditingController(text: a?.subKindLabel ?? '');
    _costCtrl = TextEditingController(text: a?.cost.toString() ?? '');
    _valueCtrl = TextEditingController(text: a?.value?.toString() ?? '');
    _useValue = a?.value != null;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _subKindCtrl.dispose();
    _costCtrl.dispose();
    _valueCtrl.dispose();
    super.dispose();
  }

  double? _parseNum(String s) {
    final v = double.tryParse(s.trim());
    if (v == null) return null;
    if (v.isNaN || v.isInfinite) return null;
    return v;
  }

  String? _validateStep() {
    // Step 0: currency (항상 선택됨)
    if (_step == 1) {
      if (_kind == null) return '자산 종류(Kind)를 선택해주세요.';
    }
    if (_step == 2) {
      if (_nameCtrl.text.trim().isEmpty) return '자산 이름(name)을 입력해주세요.';
      // 세부분류는 선택(옵션)
    }
    if (_step == 3) {
      final cost = _parseNum(_costCtrl.text);
      if (cost == null) return '투입 원금(cost)을 숫자로 입력해주세요.';
      if (cost < 0) return '투입 원금(cost)은 0 이상이어야 합니다.';

      if (_useValue) {
        final value = _parseNum(_valueCtrl.text);
        if (value == null) return '평가금액(value)을 숫자로 입력해주세요.';
        if (value < 0) return '평가금액(value)은 0 이상이어야 합니다.';
      }
    }
    return null;
  }

  Future<void> _save() async {
    final now = DateTime.now().toUtc();
    final cost = _parseNum(_costCtrl.text)!;
    final value = _useValue ? _parseNum(_valueCtrl.text) : null;

    final initial = widget.initial;

    final asset = Asset(
      id: initial?.id ?? newAssetId(),
      name: _nameCtrl.text.trim(),
      kind: _kind!,
      subKindLabel: _subKindCtrl.text.trim().isEmpty ? null : _subKindCtrl.text.trim(),
      currency: _currency,
      cost: cost,
      value: value,
      createdAtUtc: initial?.createdAtUtc ?? now,
      updatedAtUtc: now,
    );

    await _store.upsert(asset);
    if (!mounted) return;
    Navigator.pop(context, true);
  }

  Future<void> _next() async {
    final err = _validateStep();
    if (err != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(err)));
      return;
    }

    if (_step < 3) {
      setState(() => _step++);
      return;
    }
    await _save();
  }

  void _back() {
    if (_step == 0) return;
    setState(() => _step--);
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.initial != null;

    return Scaffold(
      appBar: AppBar(
        title: Text(isEdit ? '자산 수정(Edit)' : '자산 추가(Add)'),
      ),
      body: Stepper(
        currentStep: _step,
        onStepContinue: _next,
        onStepCancel: _back,
        onStepTapped: (i) => setState(() => _step = i),
        steps: [
          Step(
            title: const Text('1) 통화 선택'),
            isActive: _step >= 0,
            content: DropdownButtonFormField<Currency>(
              initialValue: _currency,
              items: Currency.values
                  .map((c) => DropdownMenuItem(value: c, child: Text(c.code)))
                  .toList(),
              onChanged: (v) => setState(() => _currency = v ?? Currency.jpy),
              decoration: const InputDecoration(labelText: '통화 (currency)'),
            ),
          ),
          Step(
            title: const Text('2) Kind 선택'),
            isActive: _step >= 1,
            content: RadioGroup<AssetKind>(
              groupValue: _kind,
              onChanged: (v) => setState(() => _kind = v),
              child: Column(
                children: AssetKind.values.map((k) {
                  return RadioListTile<AssetKind>(
                    value: k,
                    title: Text(k.name.toUpperCase()),
                  );
                }).toList(),
              ),
            ),
          ),
          Step(
            title: const Text('3) 세부분류/기본정보'),
            isActive: _step >= 2,
            content: Column(
              children: [
                TextField(
                  controller: _nameCtrl,
                  decoration: const InputDecoration(
                    labelText: '자산 이름 (name)',
                    hintText: '예: AAPL, S&P500 ETF, BTC',
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _subKindCtrl,
                  decoration: const InputDecoration(
                    labelText: '세부분류 (optional)',
                    hintText: '예: 미국 주식 / 일본 주식 / 국내 ETF',
                  ),
                ),
              ],
            ),
          ),
          Step(
            title: const Text('4) 금액 입력'),
            isActive: _step >= 3,
            content: Column(
              children: [
                TextField(
                  controller: _costCtrl,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(
                    labelText: '투입 원금 (cost) *필수',
                    hintText: '예: 100000',
                  ),
                ),
                const SizedBox(height: 12),
                SwitchListTile(
                  title: const Text('평가금액(value)도 입력하기 (옵션)'),
                  value: _useValue,
                  onChanged: (v) => setState(() => _useValue = v),
                ),
                if (_useValue) ...[
                  TextField(
                    controller: _valueCtrl,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(
                      labelText: '현재 평가금액 (value)',
                      hintText: '예: 120000',
                    ),
                  ),
                ],
                const SizedBox(height: 8),
                const Text('※ 나중에 자산을 탭해서 언제든 value를 추가/수정할 수 있어요.'),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
