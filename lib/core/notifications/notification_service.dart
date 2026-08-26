abstract interface class NotificationService {
  Future<void> schedule({
    required int id,
    required String title,
    required DateTime scheduledAt,
  });

  Future<void> cancel(int id);
}
