import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:poultryfarm/app/app_theme.dart';

void main() {
  testWidgets('every text theme style uses the Persian font family', (tester) async {
    late ThemeData resolvedTheme;

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.build(),
        home: Builder(
          builder: (context) {
            resolvedTheme = Theme.of(context);
            return const SizedBox.shrink();
          },
        ),
      ),
    );

    final textTheme = resolvedTheme.textTheme;

    // headlineLarge and labelMedium are the two styles that the old
    // persian_fonts package's hand-written TextTheme map silently omitted,
    // leaving them in the default Latin (Roboto) font. TextTheme.apply()
    // touches every style, so both must carry the Persian font here.
    expect(textTheme.displayLarge?.fontFamily, 'Vazirmatn');
    expect(textTheme.displayMedium?.fontFamily, 'Vazirmatn');
    expect(textTheme.displaySmall?.fontFamily, 'Vazirmatn');
    expect(textTheme.headlineLarge?.fontFamily, 'Vazirmatn');
    expect(textTheme.headlineMedium?.fontFamily, 'Vazirmatn');
    expect(textTheme.headlineSmall?.fontFamily, 'Vazirmatn');
    expect(textTheme.titleLarge?.fontFamily, 'Vazirmatn');
    expect(textTheme.titleMedium?.fontFamily, 'Vazirmatn');
    expect(textTheme.titleSmall?.fontFamily, 'Vazirmatn');
    expect(textTheme.bodyLarge?.fontFamily, 'Vazirmatn');
    expect(textTheme.bodyMedium?.fontFamily, 'Vazirmatn');
    expect(textTheme.bodySmall?.fontFamily, 'Vazirmatn');
    expect(textTheme.labelLarge?.fontFamily, 'Vazirmatn');
    expect(textTheme.labelMedium?.fontFamily, 'Vazirmatn');
    expect(textTheme.labelSmall?.fontFamily, 'Vazirmatn');
  });

  testWidgets('filled buttons use the bold Persian weight', (tester) async {
    late ThemeData resolvedTheme;

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.build(),
        home: Builder(
          builder: (context) {
            resolvedTheme = Theme.of(context);
            return const SizedBox.shrink();
          },
        ),
      ),
    );

    final buttonTextStyle = resolvedTheme.filledButtonTheme.style?.textStyle
        ?.resolve(<WidgetState>{});

    expect(buttonTextStyle?.fontFamily, 'Vazirmatn');
    expect(buttonTextStyle?.fontWeight, FontWeight.bold);
  });
}
