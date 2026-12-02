import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:poultryfarm/app/app_strings.dart';
import 'package:poultryfarm/features/farms/application/farm_controller.dart';
import 'package:poultryfarm/features/farms/application/farm_selection_controller.dart';
import 'package:poultryfarm/features/farms/data/farm_repository.dart';
import 'package:poultryfarm/features/farms/domain/farm_models.dart';
import 'package:poultryfarm/features/farms/domain/farm_overview.dart';
import 'package:poultryfarm/features/farms/presentation/farm_management_screen.dart';
import 'package:poultryfarm/features/flocks/domain/flock_models.dart';

import '../../../support/farm_fakes.dart';

/// Records calls and throws [failWith] from every mutation when it is set.
final class _ManagedRepository implements FarmRepository {
  _ManagedRepository(this.overviews);

  final List<FarmOverview> overviews;
  final calls = <String>[];
  Object? failWith;

  void _record(String call) {
    calls.add(call);
    final error = failWith;
    if (error != null) throw error;
  }

  @override
  Stream<List<FarmOverview>> watchOverviews() => Stream.value(overviews);

  @override
  Future<Farm> create(FarmDraft draft) async {
    _record('create ${draft.name} ${draft.kind.name}');
    return fakeFarm('new', name: draft.name, kind: draft.kind);
  }

  @override
  Future<void> update(FarmId id, {String? name, FarmKind? kind}) async =>
      _record('update ${id.value} $name ${kind?.name}');

  @override
  Future<void> archive(FarmId id) async => _record('archive ${id.value}');

  @override
  Future<void> reactivate(FarmId id) async => _record('reactivate ${id.value}');

  @override
  Future<void> delete(FarmId id) async => _record('delete ${id.value}');

  @override
  Future<List<Farm>> all() async => [for (final o in overviews) o.farm];

  @override
  Stream<List<Farm>> watchAll() =>
      Stream.value([for (final o in overviews) o.farm]);

  @override
  Future<Farm?> byId(FarmId id) async =>
      overviews.where((o) => o.farm.id == id).firstOrNull?.farm;

  @override
  Future<String?> notificationLabelForFlock(FlockId flockId) async => null;
}

FarmOverview overview(
  String id, {
  int flockCount = 0,
  FarmStatus status = FarmStatus.active,
  FarmKind kind = FarmKind.owned,
}) => FarmOverview(
  farm: fakeFarm(id, status: status, kind: kind),
  activeFlock: null,
  liveBirds: null,
  flockCount: flockCount,
);

Future<(_ManagedRepository, FarmSelectionController)> pump(
  WidgetTester tester,
  List<FarmOverview> overviews, {
  bool emptyState = false,
}) async {
  final repository = _ManagedRepository(overviews);
  final selection = FarmSelectionController(
    farms: repository,
    store: FakeFarmSelectionStore(),
  );
  await tester.runAsync(selection.start);
  await tester.pumpWidget(
    MaterialApp(
      home: FarmManagementScreen(
        controller: FarmController(repository),
        selection: selection,
        emptyState: emptyState,
      ),
    ),
  );
  await tester.pump();
  addTearDown(() => tester.runAsync(selection.dispose));
  return (repository, selection);
}

void main() {
  testWidgets('lists every farm with its kind and status', (tester) async {
    await pump(tester, [
      overview('a'),
      overview('b', status: FarmStatus.archived),
    ]);

    expect(find.text('مرغداری a'), findsOneWidget);
    expect(find.text('مرغداری b'), findsOneWidget);
    expect(find.text(AppStrings.farmStatusArchived), findsOneWidget);
    expect(find.text(AppStrings.farmAllArchivedMessage), findsNothing);
  });

  testWidgets('the empty state explains that every farm is archived', (
    tester,
  ) async {
    await pump(tester, [
      overview('a', status: FarmStatus.archived),
    ], emptyState: true);

    expect(find.text(AppStrings.farmAllArchivedMessage), findsOneWidget);
  });

  testWidgets('adds a farm with a name and a kind', (tester) async {
    final (repository, _) = await pump(tester, [overview('a')]);

    await tester.tap(find.text(AppStrings.farmNewAction));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'شمال');
    await tester.tap(find.text(AppStrings.farmKindRented));
    await tester.tap(find.text(AppStrings.farmSaveAction));
    await tester.pumpAndSettle();

    expect(repository.calls, contains('create شمال rented'));
    expect(find.text(AppStrings.farmSaveAction), findsNothing);
  });

  testWidgets('a duplicate-name error stays inline in the add dialog', (
    tester,
  ) async {
    final (repository, _) = await pump(tester, [overview('a')]);
    repository.failWith = ArgumentError(AppStrings.errorFarmNameDuplicate);

    await tester.tap(find.text(AppStrings.farmNewAction));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'مرغداری a');
    await tester.tap(find.text(AppStrings.farmSaveAction));
    await tester.pumpAndSettle();

    expect(find.text(AppStrings.errorFarmNameDuplicate), findsOneWidget);
    expect(find.text(AppStrings.farmSaveAction), findsOneWidget);
  });

  testWidgets('edits the name and kind of a farm', (tester) async {
    final (repository, _) = await pump(tester, [overview('a')]);

    await tester.tap(find.text(AppStrings.farmEditAction));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'جنوب');
    await tester.tap(find.text(AppStrings.farmKindRented));
    await tester.tap(find.text(AppStrings.farmSaveAction));
    await tester.pumpAndSettle();

    expect(repository.calls, contains('update a جنوب rented'));
  });

  testWidgets('renaming a farm whose kind is unspecified leaves the kind '
      'alone', (tester) async {
    final (repository, _) = await pump(tester, [
      overview('a', kind: FarmKind.unspecified),
    ]);

    await tester.tap(find.text(AppStrings.farmEditAction));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'جنوب');
    await tester.tap(find.text(AppStrings.farmSaveAction));
    await tester.pumpAndSettle();

    expect(repository.calls, contains('update a جنوب null'));
    expect(find.text(AppStrings.errorFarmKindRequired), findsNothing);
  });

  testWidgets('adding a farm with the kind cleared asks for a kind instead '
      'of guessing owned', (tester) async {
    final (repository, _) = await pump(tester, [overview('a')]);

    await tester.tap(find.text(AppStrings.farmNewAction));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'شمال');
    await tester.tap(
      find.descendant(
        of: find.byType(SegmentedButton<FarmKind>),
        matching: find.text(AppStrings.farmKindOwned),
      ),
    );
    await tester.tap(find.text(AppStrings.farmSaveAction));
    await tester.pumpAndSettle();

    expect(repository.calls.where((c) => c.startsWith('create')), isEmpty);
    expect(find.text(AppStrings.errorFarmKindRequired), findsOneWidget);
  });

  testWidgets('archiving a farm with an active flock shows the refusal', (
    tester,
  ) async {
    final (repository, _) = await pump(tester, [overview('a', flockCount: 1)]);
    repository.failWith = StateError(AppStrings.errorFarmArchiveActiveFlock);

    await tester.tap(find.text(AppStrings.farmArchiveAction));
    await tester.pumpAndSettle();

    expect(find.text(AppStrings.errorFarmArchiveActiveFlock), findsOneWidget);
  });

  testWidgets('reactivates an archived farm', (tester) async {
    final (repository, _) = await pump(tester, [
      overview('a'),
      overview('b', status: FarmStatus.archived),
    ]);

    await tester.tap(find.text(AppStrings.farmReactivateAction));
    await tester.pumpAndSettle();

    expect(repository.calls, contains('reactivate b'));
  });

  testWidgets('delete is offered only for a farm without flocks', (
    tester,
  ) async {
    final (repository, _) = await pump(tester, [
      overview('a', flockCount: 2),
      overview('b'),
    ]);

    expect(find.text(AppStrings.farmDeleteAction), findsOneWidget);

    await tester.tap(find.text(AppStrings.farmDeleteAction));
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.farmDeleteConfirmTitle), findsOneWidget);
    expect(repository.calls, isNot(contains('delete b')));

    await tester.tap(find.text(AppStrings.farmDeleteAction).last);
    await tester.pumpAndSettle();
    expect(repository.calls, contains('delete b'));
  });
}
