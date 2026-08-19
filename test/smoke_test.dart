import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:poultryfarm/app/app.dart';
import 'package:poultryfarm/app/app_strings.dart';

void main() {
  testWidgets('App is Persian RTL and exposes the required shell', (
    tester,
  ) async {
    await tester.pumpWidget(const ProviderScope(child: App()));

    expect(find.byType(MaterialApp), findsOneWidget);
    expect(
      Directionality.of(tester.element(find.byType(Scaffold))),
      TextDirection.rtl,
    );
    expect(AppStrings.insufficientData, 'اطلاعات کافی نیست');
    expect(AppStrings.logToday, 'ثبت امروز');
    expect(AppStrings.save, 'ذخیره');
  });
}
