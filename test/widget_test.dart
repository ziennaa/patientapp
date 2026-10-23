import 'package:flutter_test/flutter_test.dart';
import 'package:patient_app/app.dart';

void main() {
  testWidgets('Patient app opens study access screen', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const PatientStudyApp());

    expect(find.text('Study Access'), findsOneWidget);
  });
}
