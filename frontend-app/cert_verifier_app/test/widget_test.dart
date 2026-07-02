// Basic smoke test for CertVaultApp.
import 'package:flutter_test/flutter_test.dart';
import 'package:cert_verifier_app/main.dart';

void main() {
  testWidgets('CertVaultApp renders without crashing', (WidgetTester tester) async {
    await tester.pumpWidget(const CertVaultApp());
    // Verify the app shell renders
    expect(find.byType(CertVaultApp), findsOneWidget);
  });
}
