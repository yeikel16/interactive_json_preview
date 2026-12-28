import 'package:example/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('preview tabs show nested controls and plain text',
      (tester) async {
    await tester.pumpWidget(const MyApp());
    expect(find.text('MAP'), findsOneWidget);
    await tester.tap(find.text('LIST'));
    await tester.pumpAndSettle();
    expect(
      find.byWidgetPredicate(
        (w) =>
            w is SelectableText &&
            w.textSpan?.toPlainText().contains('<0x09>b<0x0A>') == true,
      ),
      findsOneWidget,
    );
    await tester.tap(find.text('STRING'));
    await tester.pumpAndSettle();
    expect(find.text('Interactive JSON preview'), findsNWidgets(2));
  });
}
