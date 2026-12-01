import 'package:material_ui/material_ui.dart';
import '../support/tp_test_widgets.dart';
import 'package:shared_ui/shared_ui.dart';

void main() {
  testWidgets('TpDialog action invokes callback', (tester) async {
    var pressed = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: TpTheme(
          data: TpThemeData.fromColorScheme(
            ColorScheme.fromSeed(seedColor: Colors.orange),
            scale: 1.0,
          ),
          child: Builder(
            builder: (context) {
              return Scaffold(
                body: Center(
                  child: TextButton(
                    onPressed: () {
                      showDialog<void>(
                        context: context,
                        builder: (ctx) => TpDialog(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              const TpDialogHeader(title: 'Confirm'),
                              TpDialogActions(
                                children: [
                                  FilledButton(
                                    onPressed: () {
                                      pressed++;
                                      Navigator.of(ctx).pop();
                                    },
                                    child: const Text('OK'),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                    child: const Text('Open'),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    expect(find.text('Confirm'), findsOneWidget);

    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(pressed, 1);
    expect(find.text('Confirm'), findsNothing);
  });

  testWidgets('TpDialog forwards alignment and insetPadding', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => showDialog<void>(
                context: context,
                builder: (_) => const TpDialog(
                  alignment: Alignment.topCenter,
                  insetPadding: EdgeInsets.only(
                    top: 72,
                    left: 24,
                    right: 24,
                    bottom: 24,
                  ),
                  child: SizedBox(height: 120, child: Text('Palette')),
                ),
              ),
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();

    final dialog = tester.widget<Dialog>(find.byType(Dialog));
    expect(dialog.alignment, Alignment.topCenter);
    expect(
      dialog.insetPadding,
      const EdgeInsets.only(top: 72, left: 24, right: 24, bottom: 24),
    );
  });
}
