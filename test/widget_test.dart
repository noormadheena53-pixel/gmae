import 'package:flutter_test/flutter_test.dart';
import 'package:isle_survive_3d/main.dart';

void main() {
  testWidgets('Title screen renders Isle Survive 3D', (tester) async {
    await tester.pumpWidget(const IsleSurviveApp());
    expect(find.text('ISLE SURVIVE 3D'), findsOneWidget);
    expect(find.text('START SURVIVAL'), findsOneWidget);
  });
}
