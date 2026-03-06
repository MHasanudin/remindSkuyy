import 'package:flutter_test/flutter_test.dart';
import 'package:remindskuyy/app.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('Menampilkan splash lalu navigasi utama aplikasi', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues({});

    await tester.pumpWidget(const RemindSkuyyApp());

    expect(
      find.text('Menyiapkan dashboard cicilan yang lebih modern...'),
      findsOneWidget,
    );

    await tester.pump(const Duration(milliseconds: 1500));
    await tester.pumpAndSettle();

    expect(find.text('Beranda'), findsWidgets);
    expect(find.text('Hutang'), findsOneWidget);
    expect(find.text('Pengaturan'), findsOneWidget);
  });
}
