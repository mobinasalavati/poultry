import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:poultryfarm/app/design/entry_header.dart';
import 'package:poultryfarm/app/design/tokens.dart';

Widget _header({String? contextLabel}) => MaterialApp(
  home: Scaffold(
    body: EntryHeader(
      title: 'عنوان',
      subtitle: 'زیرعنوان',
      icon: Icons.edit_note,
      contextLabel: contextLabel,
    ),
  ),
);

void main() {
  testWidgets('shows the context label under the subtitle in paperRaised', (
    tester,
  ) async {
    await tester.pumpWidget(_header(contextLabel: 'مرغداری شمال · دوره ۱'));

    final label = tester.widget<Text>(find.text('مرغداری شمال · دوره ۱'));
    expect(label.style?.color, AppColors.paperRaised);
    expect(
      tester.getTopLeft(find.text('مرغداری شمال · دوره ۱')).dy,
      greaterThan(tester.getTopLeft(find.text('زیرعنوان')).dy),
    );
  });

  testWidgets('renders exactly as before when there is no context label', (
    tester,
  ) async {
    await tester.pumpWidget(_header());

    expect(find.byType(Text), findsNWidgets(2));
  });
}
