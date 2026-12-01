import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:poultryfarm/app/app_strings.dart';
import 'package:poultryfarm/app/record_entry.dart';

void main() {
  for (final choice in {
    AppStrings.recordDaily: RecordEntryKind.dailyLog,
    AppStrings.recordExpense: RecordEntryKind.expense,
    AppStrings.recordIncome: RecordEntryKind.income,
  }.entries) {
    testWidgets('record picker returns ${choice.value}', (tester) async {
      RecordEntryKind? result;
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () async {
                  result = await showRecordEntryPicker(context);
                },
                child: const Text('open'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      await tester.tap(find.text(choice.key));
      await tester.pumpAndSettle();
      expect(result, choice.value);
    });
  }
  testWidgets('dismissing the picker does not choose an entry', (tester) async {
    RecordEntryKind? result;
    var completed = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () async {
                result = await showRecordEntryPicker(context);
                completed = true;
              },
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();
    expect(completed, isTrue);
    expect(result, isNull);
  });
}
