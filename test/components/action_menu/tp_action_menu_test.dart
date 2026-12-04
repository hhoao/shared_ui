import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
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

  testWidgets('TpActionMenuItem invokes onTap', (tester) async {
    var tapped = false;
    await tester.pumpWidget(
      wrap(
        TpActionMenuPanel(
          children: [
            TpActionMenuItem(
              icon: Icons.check,
              label: 'Do it',
              onTap: () => tapped = true,
            ),
          ],
        ),
      ),
    );
    await tester.tap(find.text('Do it'));
    await tester.pump();
    expect(tapped, isTrue);
  });

  testWidgets('leaf menu rows may omit icons', (tester) async {
    await tester.pumpWidget(
      wrap(
        TpActionMenuPanel(
          children: [
            TpActionMenuItem(label: 'No icon leaf', onTap: () {}),
          ],
        ),
      ),
    );
    expect(find.text('No icon leaf'), findsOneWidget);
    await tester.tap(find.text('No icon leaf'));
    await tester.pump();
  });

  testWidgets('trailingLabel sits on the same line as the label', (
    tester,
  ) async {
    await tester.pumpWidget(
      wrap(
        TpActionMenuPanel(
          children: [
            TpActionMenuItem(
              label: 'GLM-5.3',
              trailingLabel: 'x0.69 credits',
              onTap: () {},
            ),
          ],
        ),
      ),
    );
    final labelCenter = tester.getCenter(find.text('GLM-5.3'));
    final trailingCenter = tester.getCenter(find.text('x0.69 credits'));
    expect(labelCenter.dy, moreOrLessEquals(trailingCenter.dy));
    expect(trailingCenter.dx, greaterThan(labelCenter.dx));
  });

  testWidgets('trailingSubtitle sits on the label line before trailingLabel', (
    tester,
  ) async {
    await tester.pumpWidget(
      wrap(
        TpActionMenuPanel(
          children: [
            TpActionMenuItem(
              label: 'Qwen3.8-Max',
              trailingSubtitle: 'Reasoning · Vision · New',
              trailingLabel: '0.50x Credit',
              onTap: () {},
            ),
          ],
        ),
      ),
    );
    final labelCenter = tester.getCenter(find.text('Qwen3.8-Max'));
    final tagsCenter = tester.getCenter(find.text('Reasoning · Vision · New'));
    final creditCenter = tester.getCenter(find.text('0.50x Credit'));
    expect(labelCenter.dy, moreOrLessEquals(tagsCenter.dy));
    expect(tagsCenter.dy, moreOrLessEquals(creditCenter.dy));
    expect(labelCenter.dx, lessThan(tagsCenter.dx));
    expect(tagsCenter.dx, lessThan(creditCenter.dx));
  });

  testWidgets('tall panel scrolls instead of overflowing', (tester) async {
    // Regression: GitGraphRefsMenu stacks several scroll sections; the panel
    // Column sized rows at natural height and overflowed the popover's
    // loosened height constraint (RenderFlex overflowed by N pixels).
    await tester.pumpWidget(
      wrap(
        TpActionMenuPanel(
          children: [
            for (var i = 0; i < 40; i++)
              TpActionMenuItem(
                icon: Icons.label,
                label: 'Row $i',
                onTap: () {},
              ),
          ],
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    final scrollable = find.byType(SingleChildScrollView);
    expect(scrollable, findsOneWidget);
    // Panel must stay within 0.6 of the surface height (default 600 → 360).
    expect(tester.getSize(scrollable).height, lessThanOrEqualTo(360));
    await tester.scrollUntilVisible(find.text('Row 39'), 100);
    await tester.pumpAndSettle();
    expect(find.text('Row 39'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('scroll block confines many rows to a fixed height', (
    tester,
  ) async {
    await tester.pumpWidget(
      wrap(
        Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TpActionMenuButton(
              specs: [
                TpActionMenuSpec.scroll(
                  maxHeight: 120,
                  children: [
                    for (var i = 0; i < 10; i++)
                      TpActionMenuSpec.item(
                        value: 's$i',
                        label: 'Scroll $i',
                        icon: Icons.check,
                      ),
                  ],
                ),
              ],
              onSelected: (_) {},
            ),
          ],
        ),
      ),
    );
    await tester.tap(find.byIcon(Icons.more_horiz));
    await tester.pumpAndSettle();
    // Two scrollables now: the panel-level one wraps the scroll block's own.
    final scrollable = find.byType(SingleChildScrollView).last;
    expect(scrollable, findsOneWidget);
    expect(tester.getSize(scrollable).height, 120);
  });

  testWidgets('Escape dismisses open action menu', (tester) async {
    await tester.pumpWidget(
      wrap(
        Builder(
          builder: (context) {
            return Center(
              child: ElevatedButton(
                onPressed: () {
                  showTpActionMenuFromSpecs<String>(
                    context: context,
                    globalPosition: const Offset(80, 80),
                    specs: [
                      TpActionMenuSpec.item(
                        value: 'a',
                        label: 'Item A',
                        icon: Icons.check,
                      ),
                    ],
                  );
                },
                child: const Text('open'),
              ),
            );
          },
        ),
      ),
    );

    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(find.text('Item A'), findsOneWidget);
    expect(isTpActionMenuOpen, isTrue);

    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(find.text('Item A'), findsNothing);
    expect(isTpActionMenuOpen, isFalse);
  });

  testWidgets('dismiss before first frame does not orphan the overlay entry', (
    tester,
  ) async {
    await tester.pumpWidget(
      wrap(
        Builder(
          builder: (context) {
            return Center(
              child: ElevatedButton(
                onPressed: () {
                  // Same-frame insert → dismiss: a second menu opening while the
                  // first entry has not built yet must remove the first entry
                  // (regression: removeEntry gated on entry.mounted left an
                  // orphan that never dismissed).
                  showTpActionMenuFromSpecs<String>(
                    context: context,
                    globalPosition: const Offset(80, 80),
                    specs: [
                      TpActionMenuSpec.item(
                        value: 'a',
                        label: 'Item A',
                        icon: Icons.check,
                      ),
                    ],
                  );
                  dismissTpActionMenuIfOpen();
                },
                child: const Text('open'),
              ),
            );
          },
        ),
      ),
    );

    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(find.text('Item A'), findsNothing);
    expect(isTpActionMenuOpen, isFalse);
  });

  testWidgets(
    'second menu in same frame replaces the first (nested deadline fire)',
    (tester) async {
      await tester.pumpWidget(
        wrap(
          Builder(
            builder: (context) {
              return Center(
                child: ElevatedButton(
                  onPressed: () {
                    // Two nested onSecondaryTapDown recognizers can both fire when
                    // the button is held past kPressTimeout; the second overlay
                    // call must close the first and leave exactly one menu.
                    showTpActionMenuFromSpecs<String>(
                      context: context,
                      globalPosition: const Offset(80, 80),
                      specs: [
                        TpActionMenuSpec.item(
                          value: 'a',
                          label: 'Item A',
                          icon: Icons.check,
                        ),
                      ],
                    );
                    showTpActionMenuFromSpecs<String>(
                      context: context,
                      globalPosition: const Offset(200, 80),
                      specs: [
                        TpActionMenuSpec.item(
                          value: 'b',
                          label: 'Item B',
                          icon: Icons.check,
                        ),
                      ],
                    );
                  },
                  child: const Text('open'),
                ),
              );
            },
          ),
        ),
      );

      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      expect(find.text('Item A'), findsNothing);
      expect(find.text('Item B'), findsOneWidget);
      expect(isTpActionMenuOpen, isTrue);
    },
  );

  group('submenu', () {
    List<TpActionMenuSpec> specs({required bool withSubmenu}) => [
      TpActionMenuSpec.item(value: 'plain', label: 'Plain', icon: Icons.star),
      if (withSubmenu)
        TpActionMenuSpec.submenu(
          value: 'branch',
          label: 'Branch',
          icon: Icons.folder,
          children: [
            TpActionMenuSpec.item(
              value: 'leaf',
              label: 'Leaf',
              icon: Icons.eco,
            ),
          ],
        ),
    ];

    Widget wrapWithButton(
      List<TpActionMenuSpec> specs, {
      void Function(Object?)? onSelected,
    }) => wrap(
      TpActionMenuButton(specs: specs, onSelected: onSelected ?? (_) {}),
    );

    Future<void> pumpHost(
      WidgetTester tester,
      List<TpActionMenuSpec> specs, {
      void Function(Object?)? onSelected,
    }) async {
      await tester.pumpWidget(wrapWithButton(specs, onSelected: onSelected));
      await tester.tap(find.byIcon(Icons.more_horiz));
      await tester.pumpAndSettle();
    }

    testWidgets('tap opens submenu and shows child', (tester) async {
      var onOpened = 0;
      await pumpHost(tester, [
        TpActionMenuSpec.submenu(
          value: 'branch',
          label: 'Branch',
          icon: Icons.folder,
          onOpen: () => onOpened++,
          children: [
            TpActionMenuSpec.item(
              value: 'leaf',
              label: 'Leaf',
              icon: Icons.eco,
            ),
          ],
        ),
      ]);
      await tester.tap(find.text('Branch'));
      await tester.pumpAndSettle();
      expect(find.text('Leaf'), findsOneWidget);
      expect(onOpened, 1);
    });

    testWidgets('selecting a leaf fires onSelect and closes everything', (
      tester,
    ) async {
      final picked = <Object?>[];
      await pumpHost(tester, specs(withSubmenu: true), onSelected: picked.add);
      await tester.tap(find.text('Branch'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Leaf'));
      await tester.pumpAndSettle();
      expect(picked, ['leaf']);
      expect(find.text('Leaf'), findsNothing);
      expect(find.text('Plain'), findsNothing);
    });

    testWidgets('opening a sibling submenu closes the previously open branch', (
      tester,
    ) async {
      TpActionMenuSpec branch(String label) => TpActionMenuSpec.submenu(
        value: label,
        label: label,
        icon: Icons.folder,
        children: [
          TpActionMenuSpec.item(
            value: '$label-child',
            label: '$label-child',
            icon: Icons.eco,
          ),
        ],
      );
      await pumpHost(tester, [branch('A'), branch('B')]);
      await tester.tap(find.text('A'));
      await tester.pumpAndSettle();
      expect(find.text('A-child'), findsOneWidget);
      await tester.tap(find.text('B'));
      await tester.pumpAndSettle();
      expect(find.text('A-child'), findsNothing);
      expect(find.text('B-child'), findsOneWidget);
    });

    testWidgets('submenu chevrons align to the panel right edge regardless of label width',
        (tester) async {
      await pumpHost(tester, [
        TpActionMenuSpec.submenu(
          value: 'short',
          label: 'Short',
          icon: Icons.folder,
          children: [
            TpActionMenuSpec.item(value: 's', label: 'S', icon: Icons.eco),
          ],
        ),
        TpActionMenuSpec.submenu(
          value: 'long',
          label: 'A very much longer label that exceeds the short one',
          icon: Icons.folder,
          children: [
            TpActionMenuSpec.item(value: 'l', label: 'L', icon: Icons.eco),
          ],
        ),
      ]);
      final chevrons = find.byIcon(Icons.chevron_right_rounded);
      expect(chevrons, findsNWidgets(2));
      final rightShort = tester.getRect(chevrons.at(0)).right;
      final rightLong = tester.getRect(chevrons.at(1)).right;
      expect(rightShort - rightLong, closeTo(0, 0.5));
    });

    testWidgets('closing a submenu clears the parent row highlight', (
      tester,
    ) async {
      TpActionMenuSpec branch(String label) => TpActionMenuSpec.submenu(
        value: label,
        label: label,
        icon: Icons.folder,
        children: [
          TpActionMenuSpec.item(
            value: '$label-child',
            label: '$label-child',
            icon: Icons.eco,
          ),
        ],
      );
      await pumpHost(tester, [branch('A'), branch('B')]);
      await tester.tap(find.text('A'));
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<TpActionMenuItem>(find.widgetWithText(TpActionMenuItem, 'A'))
            .highlighted,
        isTrue,
      );
      await tester.tap(find.text('B'));
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<TpActionMenuItem>(find.widgetWithText(TpActionMenuItem, 'A'))
            .highlighted,
        isFalse,
      );
    });

    testWidgets('hover intent opens after delay', (tester) async {
      final gesture = await tester.createGesture(kind: PointerDeviceKind.mouse);
      await gesture.addPointer(location: Offset.zero);
      addTearDown(gesture.removePointer);
      await pumpHost(tester, specs(withSubmenu: true));
      await tester.tap(find.text('Branch'));
      await tester.pumpAndSettle();
      // close again to test hover path from scratch
      await tester.tap(find.text('Branch'));
      await tester.pumpAndSettle();
      await gesture.moveTo(tester.getCenter(find.text('Branch')));
      await tester.pump(const Duration(milliseconds: 40));
      expect(find.text('Leaf'), findsNothing);
      await tester.pump(const Duration(milliseconds: 200));
      await tester.pumpAndSettle();
      expect(find.text('Leaf'), findsOneWidget);
    });

    testWidgets('disabled submenu does not open on hover or tap', (
      tester,
    ) async {
      final gesture = await tester.createGesture(kind: PointerDeviceKind.mouse);
      await gesture.addPointer(location: Offset.zero);
      addTearDown(gesture.removePointer);
      await pumpHost(tester, [
        TpActionMenuSpec.submenu(
          value: 'branch',
          label: 'Branch',
          icon: Icons.folder,
          enabled: false,
          children: [
            TpActionMenuSpec.item(
              value: 'leaf',
              label: 'Leaf',
              icon: Icons.eco,
            ),
          ],
        ),
      ]);
      await tester.tap(find.text('Branch'));
      await tester.pumpAndSettle();
      expect(find.text('Leaf'), findsNothing);
      await gesture.moveTo(tester.getCenter(find.text('Branch')));
      await tester.pump(const Duration(milliseconds: 200));
      await tester.pumpAndSettle();
      expect(find.text('Leaf'), findsNothing);
    });

    testWidgets('searchable submenu filters items by query', (tester) async {
      await pumpHost(tester, [
        TpActionMenuSpec.submenu(
          value: 'models',
          label: 'Models',
          icon: Icons.memory,
          searchable: true,
          children: [
            for (var i = 0; i < 11; i++)
              TpActionMenuSpec.item(
                value: 'model-$i',
                label: 'model-$i',
                icon: Icons.memory,
              ),
          ],
        ),
      ]);
      await tester.tap(find.text('Models'));
      await tester.pumpAndSettle();
      expect(find.byType(TextField), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'model-1');
      await tester.pumpAndSettle();
      expect(find.text('model-10'), findsOneWidget);
      expect(find.text('model-2'), findsNothing);
    });

    testWidgets('tall submenu scrolls and stays clamped in viewport', (
      tester,
    ) async {
      await pumpHost(tester, [
        TpActionMenuSpec.submenu(
          value: 'big',
          label: 'Big',
          icon: Icons.list,
          children: [
            for (var i = 0; i < 40; i++)
              TpActionMenuSpec.item(
                value: 'row-$i',
                label: 'Row $i',
                icon: Icons.label,
              ),
          ],
        ),
      ]);
      await tester.tap(find.text('Big'));
      await tester.pumpAndSettle();
      // Two scrollables: the parent panel's (first) and the submenu's (last).
      final viewport = tester.getRect(find.byType(SingleChildScrollView).last);
      expect(
        tester.getTopLeft(find.text('Row 39')).dy,
        greaterThan(viewport.bottom),
      );
      await tester.scrollUntilVisible(
        find.text('Row 39'),
        200,
        scrollable: find.descendant(
          of: find.byType(SingleChildScrollView).last,
          matching: find.byType(Scrollable),
        ),
      );
      await tester.pump();
      expect(find.text('Row 39'), findsOneWidget);
      final revealed = tester.getRect(find.text('Row 39'));
      expect(revealed.top, greaterThanOrEqualTo(viewport.top));
      expect(revealed.bottom, lessThanOrEqualTo(viewport.bottom));
    });

    testWidgets('selected submenu shows checkmark alongside chevron', (
      tester,
    ) async {
      await pumpHost(tester, [
        TpActionMenuSpec.submenu(
          value: 'branch',
          label: 'Branch',
          icon: Icons.folder,
          selected: true,
          children: [
            TpActionMenuSpec.item(
              value: 'leaf',
              label: 'Leaf',
              icon: Icons.eco,
            ),
          ],
        ),
      ]);
      final branchRow = find.ancestor(
        of: find.text('Branch'),
        matching: find.byType(TpActionMenuItem),
      );
      expect(branchRow, findsOneWidget);
      expect(
        find.descendant(of: branchRow, matching: find.byIcon(Icons.check)),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: branchRow,
          matching: find.byIcon(Icons.chevron_right_rounded),
        ),
        findsOneWidget,
      );
    });

    testWidgets('keyboard escape closes one open submenu level', (
      tester,
    ) async {
      final picked = <Object?>[];
      await pumpHost(tester, specs(withSubmenu: true), onSelected: picked.add);
      await tester.tap(find.text('Branch'));
      await tester.pumpAndSettle();
      expect(find.text('Leaf'), findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(find.text('Leaf'), findsNothing);
      expect(find.text('Plain'), findsOneWidget);
    });

    testWidgets(
      'keyboard arrow-right reopens submenu from focused parent row',
      (tester) async {
        await pumpHost(tester, specs(withSubmenu: true));
        await tester.tap(find.text('Branch'));
        await tester.pumpAndSettle();
        await tester.sendKeyEvent(LogicalKeyboardKey.escape);
        await tester.pumpAndSettle();
        expect(find.text('Leaf'), findsNothing);
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
        await tester.pumpAndSettle();
        expect(find.text('Leaf'), findsOneWidget);
      },
    );

    testWidgets('keyboard enter activates focused leaf row', (tester) async {
      final picked = <Object?>[];
      await pumpHost(tester, specs(withSubmenu: true), onSelected: picked.add);
      await tester.tap(find.text('Branch'));
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.pumpAndSettle();
      expect(find.text('Leaf'), findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(picked, ['leaf']);
      expect(find.text('Leaf'), findsNothing);
      expect(find.text('Plain'), findsNothing);
    });

    List<TpActionMenuSpec> searchableSpecs() => [
      TpActionMenuSpec.item(value: 'plain', label: 'Plain', icon: Icons.star),
      TpActionMenuSpec.submenu(
        value: 'models',
        label: 'Models',
        icon: Icons.memory,
        searchable: true,
        children: [
          for (var i = 0; i < 11; i++)
            TpActionMenuSpec.item(
              value: 'model-$i',
              label: 'model-$i',
              icon: Icons.memory,
            ),
        ],
      ),
    ];

    Widget wrapWithFields(
      List<TpActionMenuSpec> specs, {
      required FocusNode fieldFocus,
    }) => wrap(
      Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(focusNode: fieldFocus),
          TpActionMenuButton(specs: specs, onSelected: (_) {}),
        ],
      ),
    );

    Future<TestGesture> hoverGesture(WidgetTester tester) async {
      final gesture = await tester.createGesture(kind: PointerDeviceKind.mouse);
      await gesture.addPointer(location: Offset.zero);
      addTearDown(gesture.removePointer);
      return gesture;
    }

    Future<void> hoverTo(
      WidgetTester tester,
      TestGesture gesture,
      Finder rowFinder,
    ) async {
      await gesture.moveTo(tester.getCenter(rowFinder));
      await tester.pump(const Duration(milliseconds: 40));
      await tester.pump(const Duration(milliseconds: 200));
      await tester.pumpAndSettle();
    }

    testWidgets('arrow-left in search field moves caret and keeps panel open', (
      tester,
    ) async {
      await pumpHost(tester, searchableSpecs());
      await tester.tap(find.text('Models'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'model');
      await tester.pumpAndSettle();
      final editable = tester.state<EditableTextState>(
        find.byType(EditableText).first,
      );
      expect(editable.widget.controller.selection.baseOffset, 5);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
      await tester.pumpAndSettle();
      expect(find.text('model-1'), findsOneWidget);
      expect(editable.widget.controller.selection.baseOffset, 4);
    });

    testWidgets('escape still closes the searchable panel level', (
      tester,
    ) async {
      await pumpHost(tester, searchableSpecs());
      await tester.tap(find.text('Models'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'model');
      await tester.pumpAndSettle();
      expect(find.text('model-1'), findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(find.text('model-1'), findsNothing);
      expect(find.text('Plain'), findsOneWidget);
    });

    testWidgets(
      'closing cascade restores focus taken from a background field',
      (tester) async {
        final bgFocus = FocusNode(debugLabel: 'bg-field');
        addTearDown(bgFocus.dispose);
        await tester.pumpWidget(
          wrapWithFields(specs(withSubmenu: true), fieldFocus: bgFocus),
        );
        await tester.tap(find.byIcon(Icons.more_horiz));
        await tester.pumpAndSettle();
        bgFocus.requestFocus();
        await tester.pump();
        expect(FocusManager.instance.primaryFocus, same(bgFocus));
        final gesture = await hoverGesture(tester);
        await hoverTo(tester, gesture, find.text('Branch'));
        expect(find.text('Leaf'), findsOneWidget);
        expect(FocusManager.instance.primaryFocus, isNot(same(bgFocus)));
        await tester.sendKeyEvent(LogicalKeyboardKey.escape);
        await tester.pumpAndSettle();
        expect(find.text('Leaf'), findsNothing);
        expect(find.text('Plain'), findsOneWidget);
        expect(FocusManager.instance.primaryFocus, same(bgFocus));
      },
    );

    testWidgets(
      'sibling switch hands off restore duty; escape on new branch restores',
      (tester) async {
        final bgFocus = FocusNode(debugLabel: 'bg-field');
        addTearDown(bgFocus.dispose);
        TpActionMenuSpec branch(String label) => TpActionMenuSpec.submenu(
          value: label,
          label: label,
          icon: Icons.folder,
          children: [
            TpActionMenuSpec.item(
              value: '$label-child',
              label: '$label-child',
              icon: Icons.eco,
            ),
          ],
        );
        await tester.pumpWidget(
          wrapWithFields([branch('A'), branch('B')], fieldFocus: bgFocus),
        );
        await tester.tap(find.byIcon(Icons.more_horiz));
        await tester.pumpAndSettle();
        bgFocus.requestFocus();
        await tester.pump();
        expect(FocusManager.instance.primaryFocus, same(bgFocus));
        final gesture = await hoverGesture(tester);
        await hoverTo(tester, gesture, find.text('A'));
        expect(find.text('A-child'), findsOneWidget);
        expect(FocusManager.instance.primaryFocus, isNot(same(bgFocus)));
        await hoverTo(tester, gesture, find.text('B'));
        expect(find.text('A-child'), findsNothing);
        expect(find.text('B-child'), findsOneWidget);
        await tester.sendKeyEvent(LogicalKeyboardKey.escape);
        await tester.pumpAndSettle();
        expect(find.text('B-child'), findsNothing);
        expect(FocusManager.instance.primaryFocus, same(bgFocus));
      },
    );

    testWidgets('keyboard-open focuses the search field so escape closes it', (
      tester,
    ) async {
      await pumpHost(tester, searchableSpecs());
      await tester.tap(find.text('Models'));
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(find.text('model-0'), findsNothing);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.pumpAndSettle();
      final editable = tester.state<EditableTextState>(
        find.byType(EditableText).first,
      );
      expect(editable.widget.focusNode.hasFocus, isTrue);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(find.text('model-0'), findsNothing);
      expect(find.text('Plain'), findsOneWidget);
    });

    testWidgets('closeOnTap: false keeps the menu open after a leaf tap', (
      tester,
    ) async {
      final picked = <Object?>[];
      await pumpHost(
        tester,
        [
          TpActionMenuSpec.submenu(
            value: 'branch',
            label: 'Branch',
            icon: Icons.folder,
            children: [
              TpActionMenuSpec.item(
                value: 'keep',
                label: 'Keep open',
                icon: Icons.refresh,
                closeOnTap: false,
              ),
            ],
          ),
        ],
        onSelected: picked.add,
      );
      await tester.tap(find.text('Branch'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Keep open'));
      await tester.pumpAndSettle();
      expect(picked, ['keep']);
      expect(find.text('Keep open'), findsOneWidget);
    });

    testWidgets('closeOnTap: false on a root leaf keeps the menu open', (
      tester,
    ) async {
      final picked = <Object?>[];
      await pumpHost(
        tester,
        [
          TpActionMenuSpec.item(
            value: 'root-keep',
            label: 'Root keep',
            icon: Icons.refresh,
            closeOnTap: false,
          ),
        ],
        onSelected: picked.add,
      );
      await tester.tap(find.text('Root keep'));
      await tester.pumpAndSettle();
      expect(picked, ['root-keep']);
      expect(find.text('Root keep'), findsOneWidget);
    });
  });
}
