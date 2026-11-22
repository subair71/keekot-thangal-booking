import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:keekot_thangal/core/widgets/adaptive_presentation.dart';

void main() {
  testWidgets(
    'date picker respects the booking window, closures and cancellation',
    (tester) async {
      final first = DateTime(2030, 2, 2);
      final closed = DateTime(2030, 2, 3);
      final last = DateTime(2030, 2, 7);
      DateTime? result;
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () async {
                  result = await pickMaqamDate(
                    context: context,
                    initialDate: first,
                    firstDate: first,
                    lastDate: last,
                    selectableDayPredicate: (day) => day != closed,
                  );
                },
                child: const Text('Calendar'),
              ),
            ),
          ),
        ),
      );
      final button = find.text('Calendar');
      await tester.tap(button);
      await tester.pumpAndSettle();
      final ios = usesCupertino(tester.element(button));
      if (ios) {
        final picker = tester.widget<CupertinoDatePicker>(
          find.byType(CupertinoDatePicker),
        );
        expect(picker.minimumDate, first);
        expect(picker.maximumDate, last);
        expect(picker.selectableDayPredicate!(closed), isFalse);
      } else {
        final picker = tester.widget<DatePickerDialog>(
          find.byType(DatePickerDialog),
        );
        expect(picker.selectableDayPredicate!(closed), isFalse);
      }
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(result, isNull);
      await tester.tap(button);
      await tester.pumpAndSettle();
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      expect(result, first);
    },
    variant: const TargetPlatformVariant({
      TargetPlatform.iOS,
      TargetPlatform.android,
    }),
  );
}
