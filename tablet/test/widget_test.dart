import 'package:flutter_test/flutter_test.dart';
import 'package:mejakita_tablet/main.dart';

void main() {
  testWidgets('menampilkan nama aplikasi', (tester) async {
    await tester.pumpWidget(const MejaKitaApp());
    expect(find.text('MejaKita'), findsOneWidget);
  });
}
