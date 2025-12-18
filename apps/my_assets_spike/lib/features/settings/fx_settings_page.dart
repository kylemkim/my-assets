import 'package:flutter/material.dart';
import '../../core/fx/fx_store.dart';

class FxSettingsPage extends StatefulWidget {
  const FxSettingsPage({super.key});

  @override
  State<FxSettingsPage> createState() => _FxSettingsPageState();
}

class _FxSettingsPageState extends State<FxSettingsPage> {
  final _usdController = TextEditingController();
  final _krwController = TextEditingController();
  final _store = FxStore();

  bool _loading = true;
  DateTime? _updatedAtUtc;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _usdController.dispose();
    _krwController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final saved = await _store.load();
    if (!mounted) return;

    if (saved != null) {
      _usdController.text = saved.usdToJpy.toString();
      _krwController.text = saved.krwToJpy.toString();
      _updatedAtUtc = saved.updatedAtUtc;
    }
    setState(() => _loading = false);
  }

  Future<void> _save() async {
    final usd = parseRate(_usdController.text);
    final krw = parseRate(_krwController.text);

    if (usd == null || krw == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('환율을 올바른 숫자로 입력해주세요. 예) 150 또는 150.5')),
      );
      return;
    }

    await _store.save(usdToJpy: usd, krwToJpy: krw);

    if (!mounted) return;
    setState(() => _updatedAtUtc = DateTime.now().toUtc());

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('저장 완료! (Base Currency: JPY)')),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text(
          'Settings',
          style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),

        const ListTile(
          title: Text('Base Currency'),
          subtitle: Text('JPY (고정, MVP)'),
          leading: Icon(Icons.currency_yen),
        ),

        const SizedBox(height: 12),
        TextField(
          controller: _usdController,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: const InputDecoration(
            labelText: '1 USD = ? JPY',
            hintText: '예) 150',
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _krwController,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: const InputDecoration(
            labelText: '1 KRW = ? JPY',
            hintText: '예) 0.11',
            border: OutlineInputBorder(),
          ),
        ),

        const SizedBox(height: 12),
        if (_updatedAtUtc != null)
          Text(
            'Last saved (UTC): ${_updatedAtUtc!.toIso8601String()}',
            style: const TextStyle(fontSize: 12),
          ),

        const SizedBox(height: 16),
        FilledButton.icon(
          onPressed: _save,
          icon: const Icon(Icons.save),
          label: const Text('Save'),
        ),
      ],
    );
  }
}
