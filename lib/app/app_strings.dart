import '../core/messages.dart';

abstract final class AppStrings {
  static const insufficientData = 'اطلاعات کافی نیست';
  static const logToday = 'ثبت امروز';
  static const save = 'ذخیره';

  // Errors surfaced to the farmer.
  // The data-layer-thrown ones live in `lib/core/messages.dart` (so
  // lib/core doesn't have to import upward into lib/app); they are
  // re-exported here so presentation code and tests can keep referencing
  // one uniform `AppStrings.errorX` naming without a second literal copy.
  static const errorAmountNegative = CoreMessages.errorAmountNegative;
  static const errorCategoryRequired = CoreMessages.errorCategoryRequired;
  static const errorScheduleFlockRequired =
      CoreMessages.errorScheduleFlockRequired;
  static const errorScheduleTitleRequired =
      CoreMessages.errorScheduleTitleRequired;
  static const errorDailyLogFlockDateRequired =
      CoreMessages.errorDailyLogFlockDateRequired;
  static const errorFlockAlreadyActive = CoreMessages.errorFlockAlreadyActive;
  static const errorFlockNotFound = CoreMessages.errorFlockNotFound;
  static const errorFlockNotActive = CoreMessages.errorFlockNotActive;
  static const errorStartupFailed = 'راه‌اندازی برنامه انجام نشد';
  static const errorStartupHint =
      'برنامه را ببندید و دوباره باز کنید. اگر مشکل ادامه داشت با پشتیبانی تماس بگیرید.';
}
