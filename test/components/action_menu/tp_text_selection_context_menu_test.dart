import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';
import '../../support/tp_test_widgets.dart';
import 'package:shared_ui/shared_ui.dart';

void main() {
  Widget wrap(Widget child) {
    return MaterialApp(
      home: TpTheme(
        data: TpThemeData.fromColorScheme(
          ColorScheme.fromSeed(seedColor: Colors.orange),
          scale: 1.0,
        ),
        child: Scaffold(body: child),
      ),
    );
  }

  testWidgets('SelectionArea right-click opens the Tp action menu', (
    tester,
  ) async {
    await tester.pumpWidget(
      wrap(
        SelectionArea(
          contextMenuBuilder: buildTpSelectionAreaContextMenu,
          child: const Padding(
            padding: EdgeInsets.all(24),
            child: Text('the quick brown fox jumps over the lazy dog'),
          ),
        ),
      ),
    );

    // Select a word, then right-click inside the selection to surface the menu.
    final text = find.text('the quick brown fox jumps over the lazy dog');
    await tester.longPress(text);
    await tester.pumpAndSettle();

    final center = tester.getCenter(text);
    final gesture = await tester.startGesture(
      center,
      buttons: kSecondaryMouseButton,
    );
    await tester.pump();
    await gesture.up();
    await tester.pumpAndSettle();

    expect(isTpActionMenuOpen, isTrue);
    expect(find.byType(TpActionMenuItem), findsWidgets);

    dismissTpActionMenuIfOpen();
    await tester.pumpAndSettle();
    expect(isTpActionMenuOpen, isFalse);
  });

  testWidgets('TextField with Tp context menu opens the Tp action menu', (
    tester,
  ) async {
    final controller = TextEditingController(text: 'hello world');
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      wrap(
        Padding(
          padding: const EdgeInsets.all(40),
          child: TextField(
            controller: controller,
            contextMenuBuilder: buildTpTextFieldContextMenu,
          ),
        ),
      ),
    );

    final field = find.byType(TextField);
    await tester.tap(field);
    await tester.pump();
    controller.selection = const TextSelection(baseOffset: 0, extentOffset: 5);
    await tester.pump();

    // Right-click inside the selected glyphs on desktop surfaces the menu.
    final topLeft = tester.getTopLeft(field);
    final size = tester.getSize(field);
    final gesture = await tester.startGesture(
      topLeft + Offset(30, size.height / 2),
      buttons: kSecondaryMouseButton,
    );
    await tester.pump();
    await gesture.up();
    await tester.pumpAndSettle();

    expect(isTpActionMenuOpen, isTrue);
    expect(find.byType(TpActionMenuItem), findsWidgets);
  });

  testWidgets('SelectionArea context menu appends extraItems', (tester) async {
    var invoked = 0;
    await tester.pumpWidget(
      wrap(
        SelectionArea(
          contextMenuBuilder: (context, state) =>
              buildTpSelectionAreaContextMenu(
                context,
                state,
                extraItems: [
                  TpActionMenuSpec.item(
                    icon: Icons.search,
                    label: 'Find in chat',
                    onAction: () => invoked++,
                  ),
                ],
              ),
          child: const Padding(
            padding: EdgeInsets.all(24),
            child: Text('the quick brown fox jumps over the lazy dog'),
          ),
        ),
      ),
    );

    final text = find.text('the quick brown fox jumps over the lazy dog');
    await tester.longPress(text);
    await tester.pumpAndSettle();

    final center = tester.getCenter(text);
    final gesture = await tester.startGesture(
      center,
      buttons: kSecondaryMouseButton,
    );
    await tester.pump();
    await gesture.up();
    await tester.pumpAndSettle();

    expect(find.text('Find in chat'), findsOneWidget);

    // Extra items must be appended AFTER the built-in selection items.
    final labels = tester
        .widgetList<TpActionMenuItem>(find.byType(TpActionMenuItem))
        .map((item) => item.label)
        .toList();
    expect(labels, contains('Find in chat'));
    // Extra items must be appended AFTER the built-in selection items. Asserting
    // a positive index (not the exact tail) keeps this robust to future rows.
    expect(labels.indexOf('Find in chat'), greaterThan(0));

    await tester.tap(find.text('Find in chat'));
    await tester.pumpAndSettle();
    expect(invoked, 1);

    dismissTpActionMenuIfOpen();
    await tester.pumpAndSettle();
  });
}
