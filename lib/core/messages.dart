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
  static const errorFlockAlreadyActive = 'این مرغداری یک گلهٔ فعال دارد';
  static const errorMigrationMultipleActiveFlocks =
      'پایگاه داده بیش از یک گلهٔ فعال دارد؛ برای ارتقا ابتدا یکی از آن‌ها را ببندید';

  /// Name given to the farm the v2 -> v3 migration creates when the profile
  /// has no usable display name.
  static const defaultFarmName = 'مرغداری ۱';
  static const errorFarmNameRequired = 'نام مرغداری الزامی است';
  static const errorFarmNameDuplicate = 'مرغداری فعال دیگری با این نام دارید';
  static const errorFarmKindRequired =
      'نوع مرغداری (ملکی یا اجاره‌ای) را انتخاب کنید';
  static const errorFarmNotFound = 'مرغداری مورد نظر یافت نشد';
  static const errorFarmArchiveActiveFlock =
      'مرغداری دارای دورهٔ فعال را نمی‌توان بایگانی کرد';
  static const errorFarmDeleteHasFlocks =
      'مرغداری دارای سابقه را نمی‌توان حذف کرد؛ آن را بایگانی کنید';
  static const errorFlockNotFound = 'گله مورد نظر یافت نشد';
  static const errorFlockNotActive = 'فقط گله فعال را می‌توان تکمیل کرد';
  static const errorInitialBirdsInvalid =
      'تعداد اولیه جوجه‌ها باید بیشتر از صفر باشد';

  // Staged sales and cycle close-out.
  static const errorSaleBirdsInvalid =
      'تعداد پرندهٔ فروخته‌شده باید بیشتر از صفر باشد';
  static const errorSaleAmountInvalid = 'مبلغ فروش باید بیشتر از صفر باشد';
  static const errorSaleWeightInvalid = 'وزن کل باید بیشتر از صفر باشد';
  static const errorSaleBeforeArrival =
      'تاریخ فروش نمی‌تواند پیش از ورود جوجه‌ها باشد';
  static const errorSaleInFuture = 'تاریخ فروش نمی‌تواند در آینده باشد';
  static const errorSaleDueBeforeSale =
      'سررسید نمی‌تواند پیش از تاریخ فروش باشد';
  static const errorStockNegative =
      'تعداد پرندهٔ زنده در پایان یکی از روزها منفی می‌شود؛ تعداد یا تاریخ را بررسی کنید';
  static const errorSaleFlockNotActive = 'فروش فقط برای گلهٔ فعال ثبت می‌شود';
  static const errorSaleNotFound = 'فروش مورد نظر یافت نشد';
  static const errorSaleAdoptInvalid = 'این درآمد را نمی‌توان به فروش وصل کرد';
  static const errorEntryOwnedBySale =
      'این ورودی از صفحهٔ فروش ثبت شده است؛ از همان‌جا ویرایش یا حذفش کنید';
  static const errorSaleCompletedEditLimited =
      'پس از پایان دوره فقط مبلغ و توضیح فروش قابل اصلاح است';
  static const errorArrivalAfterRecords =
      'تاریخ ورود نمی‌تواند بعد از اولین ثبت روزانه یا فروش باشد';
  static const errorCloseoutBirdsRemain =
      'تا وقتی پرندهٔ زنده باقی است دوره بسته نمی‌شود؛ فروش یا تلفات را ثبت کنید';
  static const errorCloseoutBeforeLastRecord =
      'تاریخ پایان دوره نمی‌تواند پیش از آخرین ثبت روزانه یا فروش باشد';
  static const errorCloseoutInFuture =
      'تاریخ پایان دوره نمی‌تواند در آینده باشد';

  static const errorCounterpartyNameRequired = 'نام طرف حساب را وارد کنید';
  static const errorCounterpartyNotFound = 'طرف حساب یافت نشد';
  static const errorCounterpartyArchived = 'این طرف حساب بایگانی شده است';
  static const errorCounterpartyRequiredForBalance =
      'برای مبلغ باقی‌مانده، طرف حساب را انتخاب کنید';
  static const errorInitialPaymentExceedsTotal =
      'مبلغ پرداخت‌شده نمی‌تواند از مبلغ کل بیشتر باشد';
  static const errorPartialPaymentRange =
      'در پرداخت بخشی، مبلغ پرداخت‌شده باید بیشتر از صفر و کمتر از مبلغ کل باشد';
  static const errorInitialPaymentNegative =
      'مبلغ پرداخت‌شده نمی‌تواند منفی باشد';
  static const errorDealDueBeforeEntry =
      'سررسید نمی‌تواند پیش از تاریخ معامله باشد';
  static const errorEntryDirectionLocked =
      'جهت معامله پس از تعیین وضعیت تسویه قابل تغییر نیست';
  static const errorSettlementAmountInvalid =
      'مبلغ سند و سهم هر معامله باید بیشتر از صفر باشد';
  static const errorSettlementSharesMismatch =
      'جمع سهم‌ها با مبلغ سند برابر نیست';
  static const errorSettlementOverRemaining =
      'سهم یک معامله از مانده‌اش بیشتر است';
  static const errorSettlementBeforeDeal =
      'تاریخ تسویه نمی‌تواند پیش از تاریخ معامله باشد';
  static const errorSettlementInFuture =
      'تاریخ تسویه نمی‌تواند در آینده باشد';
  static const errorSettlementPartyMismatch =
      'این معامله متعلق به طرف حساب دیگری است';
  static const errorSettlementDirectionMismatch =
      'جهت معامله با نوع سند نمی‌خواند';
  static const errorSettlementNotTracked =
      'تسویهٔ این معامله هنوز بررسی نشده است';
  static const errorSettlementNotFound = 'سند یافت نشد';
  static const errorEntryHasSettlements =
      'این معامله تسویه دارد؛ ابتدا تسویه‌ها را اصلاح یا حذف کنید';
  static const errorEntryAlreadyTracked =
      'وضعیت تسویهٔ این معامله قبلاً تعیین شده است';
  static const errorSettlementInvalidData = 'اطلاعات تسویه نامعتبر است';

  static const errorFinanceImportInvalidFile ='فایل اکسل معتبر نیست';
  static const errorFinanceImportEmptyFile = 'فایل انتخاب‌شده هیچ ردیف داده‌ای ندارد';
  static const errorFinanceImportBadDate = 'تاریخ قابل خواندن نیست';
  static const errorFinanceImportBadAmount = 'مبلغ نامعتبر یا صفر است';
  static const errorFinanceImportBadUnit = 'واحد نامعتبر است';

  /// User-visible name and description of the single Android notification
  /// channel that carries vaccination/medication reminders. Shown in the OS
  /// notification settings, so they must be Persian and live here rather than
  /// as inline literals in `lib/core/notifications/`.
  static const notificationChannelName = 'یادآوری‌های مزرعه';
  static const notificationChannelDescription =
      'یادآوری‌های واکسیناسیون و دارودهی گله';

  /// Prepended to a reminder's title when the farmer has several active farms,
  /// so a notification says which farm it is about.
  static String notificationFarmPrefix(String farm) => '$farm: ';
}
