import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:poultryfarm/app/app_strings.dart';
import 'package:poultryfarm/features/farms/domain/farm_models.dart';
import 'package:poultryfarm/features/farms/domain/farm_overview.dart';
import 'package:poultryfarm/features/farms/presentation/farm_selector.dart';
import 'package:poultryfarm/features/flocks/domain/flock_models.dart';

import '../../../support/farm_fakes.dart';

FarmOverview overview(
  String id, {
  String? flockName,
  int? liveBirds,
  FarmStatus status = FarmStatus.active,
  FarmKind kind = FarmKind.owned,
}) => FarmOverview(
  farm: fakeFarm(id, kind: kind, status: status),
  activeFlock: flockName == null
      ? null
      : Flock(
          id: FlockId('flock-$id'),
          farmId: FarmId(id),
          name: flockName,
          initialBirds: 1000,
          arrivalDate: DateTime.now().toUtc(),
          status: FlockStatus.active,
        ),
  liveBirds: liveBirds,
  flockCount: flockName == null ? 0 : 1,
);

Future<void> pump(
  WidgetTester tester, {
  required List<FarmOverview> overviews,
  required String current,
  ValueChanged<FarmId>? onSelect,
  VoidCallback? onNewFarm,
  VoidCallback? onManage,
}) => tester.pumpWidget(
  MaterialApp(
    home: Scaffold(
      appBar: AppBar(
        title: FarmSelectorButton(
          current: fakeFarm(current),
          overviews: Stream.value(overviews),
          onSelect: onSelect ?? (_) {},
          onNewFarm: onNewFarm ?? () {},
          onManage: onManage ?? () {},
        ),
      ),
    ),
  ),
);

void main() {
  testWidgets('one active farm shows only its name and is not tappable', (
    tester,
  ) async {
    await pump(tester, overviews: [overview('a')], current: 'a');
    await tester.pump();

    expect(find.text('مرغداری a'), findsOneWidget);
    expect(find.byIcon(Icons.expand_more), findsNothing);

    await tester.tap(find.text('مرغداری a'));
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.farmSelectorTitle), findsNothing);
  });

  testWidgets('archived farms do not make the selector tappable', (
    tester,
  ) async {
    await pump(
      tester,
      overviews: [
        overview('a'),
        overview('b', status: FarmStatus.archived),
      ],
      current: 'a',
    );
    await tester.pump();

    expect(find.byIcon(Icons.expand_more), findsNothing);
  });

  testWidgets('two active farms open a sheet with each farm summary', (
    tester,
  ) async {
    final picked = <FarmId>[];
    await pump(
      tester,
      overviews: [
        overview('a', flockName: 'دوره ۱', liveBirds: 980),
        overview('b', kind: FarmKind.rented),
        overview('c', status: FarmStatus.archived),
      ],
      current: 'a',
      onSelect: picked.add,
    );
    await tester.pump();

    await tester.tap(find.byIcon(Icons.expand_more));
    await tester.pumpAndSettle();

    expect(find.text(AppStrings.farmSelectorTitle), findsOneWidget);
    expect(find.text('دوره ۱'), findsOneWidget);
    expect(find.textContaining('۹۸۰'), findsOneWidget);
    expect(find.text(AppStrings.farmNoActiveFlock), findsOneWidget);
    expect(find.text(AppStrings.farmKindRented), findsOneWidget);
    expect(find.text('مرغداری c'), findsNothing);

    await tester.tap(find.text('مرغداری b'));
    await tester.pumpAndSettle();

    expect(picked, [const FarmId('b')]);
    expect(find.text(AppStrings.farmSelectorTitle), findsNothing);
  });

  testWidgets('the sheet footer offers a new farm and farm management', (
    tester,
  ) async {
    var newFarm = 0;
    var manage = 0;
    await pump(
      tester,
      overviews: [overview('a'), overview('b')],
      current: 'a',
      onNewFarm: () => newFarm++,
      onManage: () => manage++,
    );
    await tester.pump();

    await tester.tap(find.byIcon(Icons.expand_more));
    await tester.pumpAndSettle();
    await tester.tap(find.text(AppStrings.farmNewAction));
    await tester.pumpAndSettle();
    expect(newFarm, 1);

    await tester.tap(find.byIcon(Icons.expand_more));
    await tester.pumpAndSettle();
    await tester.tap(find.text(AppStrings.farmManageAction));
    await tester.pumpAndSettle();
    expect(manage, 1);
  });
}
