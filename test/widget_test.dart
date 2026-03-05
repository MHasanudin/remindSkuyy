import 'package:flutter_test/flutter_test.dart';
import 'package:remindskuyy/app.dart';

void main() {
  testWidgets('Menampilkan halaman daftar hutang', (WidgetTester tester) async {
    await tester.pumpWidget(const RemindSkuyyApp());
    await tester.pump();

    expect(find.text('RemindSkuyy'), findsOneWidget);
    expect(find.text('Tambah Reminder'), findsOneWidget);
  });
}
