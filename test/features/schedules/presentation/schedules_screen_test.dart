import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:poultryfarm/app/app_strings.dart';
import 'package:poultryfarm/core/notifications/notification_scheduler.dart';
import 'package:poultryfarm/features/flocks/domain/flock_models.dart';
import 'package:poultryfarm/features/schedules/application/schedule_controller.dart';
import 'package:poultryfarm/features/schedules/data/schedule_repository.dart';
import 'package:poultryfarm/features/schedules/domain/schedule_models.dart';
import 'package:poultryfarm/features/schedules/presentation/schedules_screen.dart';

void main() {
  const flockId = FlockId('flock-1');

  late _FakeScheduleRepository repository;
  late ScheduleController controller;

  setUp(() {
    repository = _FakeScheduleRepository();
    controller = ScheduleController(
      repository: repository,
      scheduler: NotificationScheduler(_FakeNotificationService()),
    );
    addTearDown(repository.dispose);
  });

  Widget app({Future<bool> Function()? permission}) => MaterialApp(
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: SchedulesScreen(
            controller: controller,
            flockId: flockId,
            checkNotificationPermission: permission ?? () async => false,
          ),
        ),
      );

  // The screen's initState starts an async permission check and subscribes to
  // a stream; its StreamBuilder + the modal-sheet route animations mean
  // pumpAndSettle can spin forever. Drain with a few bounded pumps instead.
  Future<void> settle(WidgetTester tester) async {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pump(const Duration(milliseconds: 350));
  }

  testWidgets('overdue items sort first and carry the rust marker',
      (tester) async {
    repository.seed(
      title: 'بررسی وزن‌گیری',
      scheduledAt: DateTime.now().add(const Duration(days: 10)),
    );
    repository.seed(
      title: 'بررسی واکسن',
      scheduledAt: DateTime.now().subtract(const Duration(days: 3)),
    );

    await tester.pumpWidget(app());
    await settle(tester);

    final overdueDy = tester.getTopLeft(find.text('بررسی واکسن')).dy;
    final upcomingDy = tester.getTopLeft(find.text('بررسی وزن‌گیری')).dy;
    expect(overdueDy, lessThan(upcomingDy));
    expect(find.byKey(const Key('schedule-overdue-marker')), findsOneWidget);
  });

  testWidgets('tapping انجام شد completes the item and drops it from the list',
      (tester) async {
    final item = repository.seed(
      title: 'بررسی واکسن',
      scheduledAt: DateTime.now().add(const Duration(days: 5)),
    );

    await tester.pumpWidget(app());
    await settle(tester);
    expect(find.text('بررسی واکسن'), findsOneWidget);

    await tester.tap(find.text(AppStrings.schedulesCompleteAction));
    await settle(tester);

    expect(find.text('بررسی واکسن'), findsNothing);
    expect(repository.items.any((i) => i.id == item.id), isFalse);
  });

  testWidgets('لغو asks for confirmation, then cancels the item on confirm',
      (tester) async {
    final item = repository.seed(
      title: 'بررسی واکسن',
      scheduledAt: DateTime.now().add(const Duration(days: 5)),
    );

    await tester.pumpWidget(app());
    await settle(tester);

    await tester.tap(find.text(AppStrings.schedulesCancelAction));
    await tester.pump();
    expect(find.byType(AlertDialog), findsOneWidget);
    expect(find.text(AppStrings.schedulesCancelConfirmTitle), findsOneWidget);

    await tester.tap(find.text(AppStrings.schedulesCancelConfirmAction));
    await settle(tester);

    expect(find.text('بررسی واکسن'), findsNothing);
    expect(repository.items.any((i) => i.id == item.id), isFalse);
  });

  testWidgets('dismissing the لغو confirmation keeps the item', (tester) async {
    final item = repository.seed(
      title: 'بررسی واکسن',
      scheduledAt: DateTime.now().add(const Duration(days: 5)),
    );

    await tester.pumpWidget(app());
    await settle(tester);

    await tester.tap(find.text(AppStrings.schedulesCancelAction));
    await tester.pump();
    await tester.tap(find.text(AppStrings.schedulesCancelDismissAction));
    await settle(tester);

    expect(find.text('بررسی واکسن'), findsOneWidget);
    expect(repository.items.single.id, item.id);
  });

  testWidgets('renders the notifications-denied banner when permission is false',
      (tester) async {
    await tester.pumpWidget(app(permission: () async => false));
    await settle(tester);

    expect(
      find.text(AppStrings.schedulesNotificationsDeniedBanner),
      findsOneWidget,
    );
  });

  testWidgets('hides the banner when notification permission is granted',
      (tester) async {
    await tester.pumpWidget(app(permission: () async => true));
    await settle(tester);

    expect(
      find.text(AppStrings.schedulesNotificationsDeniedBanner),
      findsNothing,
    );
  });

  testWidgets(
      'submitting the add form with a blank title shows an inline error and '
      'adds nothing', (tester) async {
    await tester.pumpWidget(app());
    await settle(tester);

    await tester.tap(find.text(AppStrings.schedulesAddAction));
    await settle(tester);
    expect(find.text(AppStrings.schedulesAddSheetTitle), findsOneWidget);

    await tester.tap(find.text(AppStrings.schedulesAddSubmitAction));
    await settle(tester);

    expect(find.text(AppStrings.errorScheduleTitleRequired), findsOneWidget);
    expect(repository.items, isEmpty);
  });

  testWidgets('adding a reminder with a title creates a pending item',
      (tester) async {
    await tester.pumpWidget(app());
    await settle(tester);

    await tester.tap(find.text(AppStrings.schedulesAddAction));
    await settle(tester);

    await tester.enterText(find.byType(TextField), 'بررسی واکسن');
    await tester.tap(find.text(AppStrings.schedulesAddSubmitAction));
    await settle(tester);

    expect(find.text('بررسی واکسن'), findsOneWidget);
    expect(repository.items, hasLength(1));
    expect(repository.items.single.title, 'بررسی واکسن');
    expect(repository.items.single.status, ScheduleStatus.pending);
  });
}

/// A `StreamController`-backed fake wrapped by a real [ScheduleController]:
/// real controller logic, faked persistence. Mirrors the repo's widget-test
/// convention (see `finance_screen_test.dart`, `dashboard_screen_test.dart`)
/// — no real Drift, so no bare DB futures to stall the `testWidgets` clock.
final class _FakeScheduleRepository implements ScheduleRepository {
  final List<ScheduleItem> _items = [];
  var _nextId = 0;

  late final StreamController<List<ScheduleItem>> _controller =
      StreamController<List<ScheduleItem>>.broadcast(onListen: _emit);

  List<ScheduleItem> get items => List.unmodifiable(_items);

  void _emit() => _controller.add(List.unmodifiable(_items));

  void dispose() => _controller.close();

  /// Synchronous arrange seam — add an item straight to the list before
  /// `pumpWidget`, with no `await` on persistence.
  ScheduleItem seed({
    required String title,
    required DateTime scheduledAt,
    ScheduleKind kind = ScheduleKind.medication,
  }) {
    final item = ScheduleItem(
      id: ScheduleItemId('sched-${_nextId++}'),
      flockId: const FlockId('flock-1'),
      kind: kind,
      title: title,
      scheduledAt: scheduledAt,
      status: ScheduleStatus.pending,
    );
    _items.add(item);
    _emit();
    return item;
  }

  @override
  Future<ScheduleItem> save(ScheduleDraft draft) async {
    if (draft.flockId == null) {
      throw ArgumentError(AppStrings.errorScheduleFlockRequired);
    }
    if (draft.title.trim().isEmpty) {
      throw ArgumentError(AppStrings.errorScheduleTitleRequired);
    }
    final item = ScheduleItem(
      id: ScheduleItemId('sched-${_nextId++}'),
      flockId: draft.flockId!,
      kind: draft.kind,
      title: draft.title.trim(),
      scheduledAt: draft.scheduledAt,
      status: ScheduleStatus.pending,
    );
    _items.add(item);
    _emit();
    return item;
  }

  @override
  Stream<List<ScheduleItem>> watchActive(FlockId flockId) => _controller.stream;

  @override
  Future<void> complete(ScheduleItemId id) async {
    _items.removeWhere((i) => i.id == id);
    _emit();
  }

  @override
  Future<void> cancel(ScheduleItemId id) async {
    _items.removeWhere((i) => i.id == id);
    _emit();
  }
}

final class _FakeNotificationService implements NotificationService {
  @override
  Future<void> cancel(int id) async {}

  @override
  Future<void> schedule({
    required int id,
    required String title,
    required DateTime scheduledAt,
  }) async {}
}
