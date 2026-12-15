import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_compress/main.dart';
void main() {
  testWidgets('Shows local compression picker and privacy promise', (tester) async {
    await tester.pumpWidget(const PocketCompress());
    expect(find.text('Pocket Compress'), findsOneWidget);
    expect(find.text('Choose a video'), findsOneWidget);
    expect(find.textContaining('No uploads.'), findsOneWidget);
    expect(find.text('Compress video'), findsNothing);
  });
}
