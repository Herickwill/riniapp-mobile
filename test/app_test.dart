import 'package:flutter_test/flutter_test.dart';
import 'package:riniapp/main.dart';

void main() {
  testWidgets('abre na tela inicial', (tester) async {
    await tester.pumpWidget(const RiniApp());

    expect(find.text('RiniApp'), findsOneWidget);
  });
}
