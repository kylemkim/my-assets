import 'package:flutter_test/flutter_test.dart';
import 'package:my_assets_spike/main.dart';

void main() {
  testWidgets('Bottom navigation tabs are visible', (WidgetTester tester) async {
    // ✅ main.dart의 runApp()에 들어가는 루트 위젯 이름과 반드시 같아야 합니다.
    await tester.pumpWidget(const MyAssetsSpikeApp());

    expect(find.text('Portfolio'), findsOneWidget);
    expect(find.text('Analytics'), findsOneWidget);
    expect(find.text('Ledger'), findsOneWidget);
    expect(find.text('Settings'), findsOneWidget);
  });
}

