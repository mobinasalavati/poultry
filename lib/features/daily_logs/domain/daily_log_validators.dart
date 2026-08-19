import '../../../core/validation.dart';
import 'daily_log_models.dart';

ValidationResult validateDailyLog({
  required int currentLiveBirds,
  required DailyLogDraft draft,
}) {
  final errors = <String>[];
  if (currentLiveBirds < 0) {
    errors.add('تعداد پرنده زنده نامعتبر است');
  }
  if (draft.mortalityCount < 0) {
    errors.add('تلفات نمی‌تواند منفی باشد');
  } else if (draft.mortalityCount > currentLiveBirds) {
    errors.add('تلفات نمی‌تواند بیشتر از پرندگان زنده باشد');
  }
  if (draft.feedKg < 0) {
    errors.add('مقدار دان نمی‌تواند منفی باشد');
  }
  if (draft.waterLiters < 0) {
    errors.add('مقدار آب نمی‌تواند منفی باشد');
  }
  if (draft.liveWeightGainKg != null && draft.liveWeightGainKg! < 0) {
    errors.add('افزایش وزن نمی‌تواند منفی باشد');
  }
  if (draft.temperatureCelsius != null &&
      (draft.temperatureCelsius! < -50 || draft.temperatureCelsius! > 60)) {
    errors.add('دمای ثبت‌شده خارج از محدوده قابل قبول است');
  }

  return errors.isEmpty
      ? const ValidationResult.valid()
      : ValidationResult.invalid(errors);
}
