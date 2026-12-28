import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:interactive_json_preview/interactive_json_preview.dart';

Future<void> showPreview(WidgetTester tester, InteractiveJsonPreview preview) =>
    tester.pumpWidget(MaterialApp(home: Scaffold(body: preview)));

List<String> lines(WidgetTester tester) => tester
    .widgetList<SelectableText>(find.byType(SelectableText))
    .map((w) => (w.data ?? w.textSpan!.toPlainText()).trim())
    .toList();

void main() {
  testWidgets('mixed arrays retain each level and sibling expansion',
      (tester) async {
    await showPreview(
      tester,
      const InteractiveJsonPreview(
        data: '[[1,null,{"a":[true]}],["x"]]',
      ),
    );
    final original = lines(tester);
    expect(original, [
      '[',
      '[',
      '1,',
      'null,',
      '{',
      '"a":  [',
      'true,',
      '],',
      '},',
      '],',
      '[',
      '"x",',
      '],',
      ']',
    ]);
    await tester.tap(find.byIcon(Icons.expand_less).first);
    await tester.pump();
    expect(lines(tester), ['[', '[', '"x",', '],', ']']);
    await tester.tap(find.byIcon(Icons.expand_more));
    await tester.pump();
    expect(lines(tester), original);
  });

  testWidgets('default keeps the original string', (tester) async {
    await showPreview(tester, const InteractiveJsonPreview(data: ['a\tb\n🙂']));
    expect(lines(tester), contains('"a\tb\n🙂",'));
  });

  testWidgets('plain strings keep their unquoted form', (tester) async {
    await showPreview(
      tester,
      const InteractiveJsonPreview(
        data: 'a\tb',
        highlightSpecialCharacters: true,
      ),
    );
    expect(lines(tester), ['a<0x09>b']);
  });

  testWidgets('empty containers and scalar styles survive map toggles',
      (tester) async {
    await showPreview(
      tester,
      const InteractiveJsonPreview(
        data: {
          'x': [<int>[], <String, dynamic>{}, 1.5, false],
        },
      ),
    );
    final original = lines(tester);
    expect(original, containsAll(['1.5,', 'false,', '[', '{']));
    await tester.tap(find.byIcon(Icons.expand_less_rounded));
    await tester.pump();
    expect(lines(tester), contains('"x": [...] // 4 items'));
    await tester.tap(find.byIcon(Icons.expand_more));
    await tester.pump();
    expect(lines(tester), original);
  });

  testWidgets('nested objects remember expansion after reopening a parent',
      (tester) async {
    await showPreview(
      tester,
      const InteractiveJsonPreview(
        data: '{"parent":{"items":[{"value":42}]}}',
      ),
    );
    expect(lines(tester), contains('"value": 42,'));
    await tester.tap(find.byIcon(Icons.expand_less));
    await tester.pump();
    expect(lines(tester), isNot(contains('"value": 42,')));
    await tester.tap(find.byIcon(Icons.expand_less_rounded).first);
    await tester.pump();
    expect(lines(tester), contains('"parent": {...} // 1 items'));
    await tester.tap(find.byIcon(Icons.expand_more));
    await tester.pump();
    expect(lines(tester), isNot(contains('"value": 42,')));
    await tester.tap(find.byIcon(Icons.expand_more));
    await tester.pump();
    expect(lines(tester), contains('"value": 42,'));
  });

  testWidgets('plain text and fallback values retain their display',
      (tester) async {
    await showPreview(tester, const InteractiveJsonPreview(data: 'plain'));
    expect(find.text('plain'), findsOneWidget);
    await showPreview(tester, const InteractiveJsonPreview(data: null));
    expect(lines(tester), isEmpty);
    final date = DateTime.utc(2026);
    await showPreview(tester, InteractiveJsonPreview(data: [date]));
    expect(lines(tester), contains('$date,'));
  });

  for (final format in SpecialCharacterFormat.values) {
    testWidgets('copies controls and literal markers in $format',
        (tester) async {
      String? copied;
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'Clipboard.setData') {
            copied = (call.arguments as Map)['text'] as String;
          }
          return null;
        },
      );
      const raw = '🙂<0x09>\t\n\u007f\u0085';
      final hex = format == SpecialCharacterFormat.hexadecimal;
      final markers = hex ? '<0x09><0x0A><0x7F><0x85>' : '<009><010><127><133>';
      final prefix = hex ? '"k": "' : '"';
      await showPreview(
        tester,
        InteractiveJsonPreview(
          data: hex ? const {'k': raw} : const [raw],
          highlightSpecialCharacters: true,
          specialCharacterColor: Colors.orange,
          specialCharacterFormat: format,
        ),
      );
      final visible = '$prefix🙂<0x09>$markers",';
      expect(lines(tester), contains(visible));
      final target = find.byWidgetPredicate(
        (w) => w is EditableText && w.controller.text == visible,
      );
      final state = tester.state<EditableTextState>(target);
      await tester.tap(target);
      await tester.pump();
      Future<void> copy(int start, int end) async {
        state.userUpdateTextEditingValue(
          state.textEditingValue.copyWith(
            selection: TextSelection(baseOffset: start, extentOffset: end),
          ),
          SelectionChangedCause.keyboard,
        );
        await tester.pump();
        await tester.sendKeyDownEvent(LogicalKeyboardKey.control);
        await tester.sendKeyEvent(LogicalKeyboardKey.keyC);
        await tester.sendKeyUpEvent(LogicalKeyboardKey.control);
        await tester.pump();
      }

      await copy(0, visible.length);
      expect(copied, '$prefix$raw",');
      final offset = visible.indexOf(markers);
      await copy(offset + 1, offset + 3);
      expect(copied, markers.substring(1, 3));
      await copy(offset + markers.length, offset);
      expect(copied, '\t\n\u007f\u0085');
      final selectable = tester.widget<SelectableText>(
        find.ancestor(of: target, matching: find.byType(SelectableText)),
      );
      final highlighted = <String>[];
      selectable.textSpan!.visitChildren((span) {
        if (span.style?.color == Colors.orange) {
          highlighted.add(span.toPlainText());
        }
        return true;
      });
      expect(highlighted.join(), markers);
      final toolbar = selectable.contextMenuBuilder!(state.context, state)
          as AdaptiveTextSelectionToolbar;
      copied = null;
      toolbar.buttonItems!
          .firstWhere((item) => item.type == ContextMenuButtonType.copy)
          .onPressed!();
      await tester.pump();
      expect(copied, '\t\n\u007f\u0085');
    });
  }
}
