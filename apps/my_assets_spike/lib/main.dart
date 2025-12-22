import 'package:flutter/material.dart';
import 'features/settings/fx_settings_page.dart';
import 'package:my_assets_spike/features/assets/asset_list_page.dart';

void main() {
  runApp(const MyAssetsSpikeApp());
}

/// 목표/역할:
/// - MVP Spike용 앱 껍데기(4탭) + Settings(FX) 연결
class MyAssetsSpikeApp extends StatelessWidget {
  const MyAssetsSpikeApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'my assets spike',
      theme: ThemeData(
        colorSchemeSeed: Colors.blue,
        useMaterial3: true,
      ),
      home: const HomeShell(),
    );
  }
}

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final pages = <Widget>[
        const AssetListPage(),
        const _PlaceholderPage(key: ValueKey('analytics'), title: 'Analytics (TODO)'),
        const _PlaceholderPage(key: ValueKey('ledger'), title: 'Ledger (TODO, JPY only)'),
        const FxSettingsPage(),
    ];

    return Scaffold(
      appBar: AppBar(title: const Text('my assets (spike)')),
      body: pages[_index],
      bottomNavigationBar: BottomNavigationBar(
        type: BottomNavigationBarType.fixed,
        currentIndex: _index,
        onTap: (i) => setState(() => _index = i),
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.pie_chart), label: 'Portfolio'),
          BottomNavigationBarItem(icon: Icon(Icons.show_chart), label: 'Analytics'),
          BottomNavigationBarItem(icon: Icon(Icons.receipt_long), label: 'Ledger'),
          BottomNavigationBarItem(icon: Icon(Icons.settings), label: 'Settings'),
        ],
      ),
    );
  }
}

class _PlaceholderPage extends StatelessWidget {
  final String title;
  const _PlaceholderPage({required this.title, super.key});

  @override
  Widget build(BuildContext context) {
    return Center(child: Text(title, style: const TextStyle(fontSize: 18)));
  }
}
