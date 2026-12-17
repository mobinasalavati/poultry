import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:poultryfarm/app/app_strings.dart';
import 'package:poultryfarm/app/app_text_settings.dart';
import 'package:poultryfarm/core/security/key_store.dart';
import 'package:poultryfarm/features/settings/data/text_size_store.dart';
import 'package:poultryfarm/features/settings/domain/app_text_size.dart';
import 'package:poultryfarm/features/settings/presentation/text_size_settings.dart';

import '../support/fakes.dart';

void main() {
  test('stored sizes survive creation of a new preference store', () async {
    final keys = FakeKeyStore();
    for (final size in AppTextSize.values) {
      await TextSizeStore(keys).write(size);
      expect(await TextSizeStore(keys).read(), size);
    }
  });

  test('missing or unknown stored sizes default to normal', () async {
    final keys = FakeKeyStore();
    expect(await TextSizeStore(keys).read(), AppTextSize.normal);
    await keys.write('app_text_size', 'unsupported-size');
    expect(await TextSizeStore(keys).read(), AppTextSize.normal);
  });

  testWidgets('a failed save retains the previous size and shows an error', (
    tester,
  ) async {
    await tester.pumpWidget(
      AppTextSettings(
        store: TextSizeStore(
          _ControlledKeyStore(
            readResult: Future.value('small'),
            failWrites: true,
          ),
        ),
        child: const MaterialApp(home: Scaffold(body: TextSizeSettings())),
      ),
    );
    await tester.pumpAndSettle();

    // Left-to-right test app: the right end of the slider is the largest size.
    final rect = tester.getRect(find.byType(Slider));
    await tester.tapAt(Offset(rect.right - 24, rect.center.dy));
    await tester.pumpAndSettle();

    final slider = tester.widget<Slider>(find.byType(Slider));
    expect(slider.value, AppTextSize.small.index.toDouble());
    expect(find.text(AppStrings.settingsTextSizeSaveFailed), findsOneWidget);
  });

  testWidgets('an unreadable preference does not block normal-size settings', (
    tester,
  ) async {
    await tester.pumpWidget(
      AppTextSettings(
        store: TextSizeStore(
          _ControlledKeyStore(readResult: Future.value(null), failReads: true),
        ),
        child: const MaterialApp(home: Scaffold(body: TextSizeSettings())),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      tester.widget<Slider>(find.byType(Slider)).value,
      AppTextSize.normal.index.toDouble(),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('a delayed initial read cannot overwrite a new selection', (
    tester,
  ) async {
    final read = Completer<String?>();
    late AppTextSettingsScope settings;
    await tester.pumpWidget(
      AppTextSettings(
        store: TextSizeStore(_ControlledKeyStore(readResult: read.future)),
        child: Builder(
          builder: (context) {
            settings = AppTextSettingsScope.maybeOf(context)!;
            return const SizedBox.shrink();
          },
        ),
      ),
    );

    expect(await settings.updateSize(AppTextSize.large), isTrue);
    await tester.pump();
    read.complete('small');
    await tester.pump();
    expect(settings.size, AppTextSize.large);
  });
}

final class _ControlledKeyStore implements SecureKeyStore {
  _ControlledKeyStore({
    required this.readResult,
    this.failWrites = false,
    this.failReads = false,
  });

  final Future<String?> readResult;
  final bool failWrites;
  final bool failReads;

  @override
  Future<String?> read(String key) async {
    if (failReads) throw StateError('read failed');
    return readResult;
  }

  @override
  Future<void> write(String key, String value) async {
    if (failWrites) throw StateError('write failed');
  }

  @override
  Future<void> delete(String key) async {}
}
