import 'package:material_ui/material_ui.dart';
import '../support/tp_test_widgets.dart';
import 'package:shared_ui/shared_ui.dart';

void main() {
  testWidgets(
    'TpDeferredForegroundMount shows placeholder until next frame',
    (tester) async {
      var built = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: TpDeferredForegroundMount(
            active: true,
            builder: (_) {
              built++;
              return const Text('ready');
            },
          ),
        ),
      );

      expect(find.text('ready'), findsNothing);
      expect(built, 0);

      await tester.pump();
      await tester.pump();

      expect(find.text('ready'), findsOneWidget);
      expect(built, 1);
    },
  );

  testWidgets(
    'retainWhenInactive keeps child mounted when active goes false',
    (tester) async {
      var built = 0;
      var active = true;

      await tester.pumpWidget(
        MaterialApp(
          home: StatefulBuilder(
            builder: (context, setState) {
              return Column(
                children: [
                  TextButton(
                    onPressed: () => setState(() => active = false),
                    child: const Text('deactivate'),
                  ),
                  Expanded(
                    child: TpDeferredForegroundMount(
                      active: active,
                      retainWhenInactive: true,
                      builder: (_) {
                        built++;
                        return const Text('ready');
                      },
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      );

      await tester.pump();
      await tester.pump();
      expect(find.text('ready'), findsOneWidget);

      await tester.tap(find.text('deactivate'));
      await tester.pump();

      expect(find.text('ready'), findsOneWidget);
    },
  );
}
