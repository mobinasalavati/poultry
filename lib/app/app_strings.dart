import '../core/messages.dart';

abstract final class AppStrings {
  static const insufficientData = 'اطلاعات کافی نیست';
  static const logToday = 'ثبت امروز';
  static const save = 'ذخیره';

  // Errors surfaced to the farmer (re-exported from CoreMessages —
  // see lib/core/messages.dart for why). Presentation code can use AppStrings.errorX
  // uniformly once screens are rewired (currently only CoreMessages is used directly).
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
