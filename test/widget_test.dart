import 'package:flutter_test/flutter_test.dart';
import 'package:remindskuyy/app.dart';

void main() {
  testWidgets('Menampilkan splash lalu navigasi utama aplikasi', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const RemindSkuyyApp());

    expect(
      find.text('Menyiapkan dashboard cicilan yang lebih modern...'),
      findsOneWidget,
    );

    await tester.pump(const Duration(milliseconds: 1500));
    await tester.pump();

    expect(find.text('Beranda'), findsWidgets);
    expect(find.text('Hutang'), findsOneWidget);
    expect(find.text('Pengaturan'), findsOneWidget);
  });
}
