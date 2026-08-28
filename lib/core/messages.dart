/// Persian error messages thrown by the data layer (repositories and the
/// database). These live in `lib/core/` — not `lib/app/app_strings.dart` —
/// so that `lib/core/database/app_database.dart` and the feature
/// repositories under `lib/features/*/data/` don't have to import upward
/// into `lib/app/`. `AppStrings` re-exports these constants by reference so
/// presentation code and tests can keep using a single uniform
/// `AppStrings.errorX` naming without duplicating the literals.
abstract final class CoreMessages {
  static const errorAmountNegative = 'مبلغ نمی‌تواند منفی باشد';
  static const errorCategoryRequired = 'دسته‌بندی هزینه الزامی است';
  static const errorScheduleFlockRequired = 'یادآوری باید به یک گله متصل باشد';
  static const errorScheduleTitleRequired = 'عنوان یادآوری الزامی است';
  static const errorDailyLogFlockDateRequired =
      'ثبت روزانه به گله و تاریخ نیاز دارد';
  static const errorFlockAlreadyActive = 'در حال حاضر یک گله فعال دارید';
  static const errorFlockNotFound = 'گله مورد نظر یافت نشد';
  static const errorFlockNotActive = 'فقط گله فعال را می‌توان تکمیل کرد';
}
