import '../core/format/persian_numerals.dart';
import '../core/messages.dart';

abstract final class AppStrings {
  static const lossLabelPrefix = 'زیان: ';
  static const reportsLossBalance = 'زیان این بازه';
  static const reportsProfitBalance = 'سود این بازه';
  static String profitOrLossLabelPrefix(bool isLoss) =>
      isLoss ? lossLabelPrefix : dashboardProfitLabelPrefix;
  static const dailyLogHeaderTitle = 'ثبت وضعیت گله';
  static const financeEditTitle = 'ویرایش تراکنش';
  static const previousMonth = 'ماه قبل';
  static const nextMonth = 'ماه بعد';
  static const reportsOverview = 'نمای کلی مزرعه';
  static const reportsBalance = 'تراز مالی این بازه';
  static const reportsIncome = 'درآمد';
  static const reportsExpenses = 'هزینه';
  static const lockWelcome = 'به مرغداری خوش آمدید';
  static const lockWelcomeHint = 'مدیریت مزرعه، با خیال آسوده';
  static const lockEntryHint = 'برای ورود، رمز خود را وارد کنید';
  static const lockPrivacyHint = 'اطلاعات مزرعه روی همین گوشی نگهداری می‌شود';

  static const financeNewEntry = 'اطلاعات تراکنش';
  static const cycleOfPrefix = 'روز از ';
  static const home = 'خانه';
  static const record = 'ثبت';
  static const recordTitle = 'چه چیزی ثبت می‌کنید؟';
  static const recordDaily = 'ثبت روزانه';
  static const recordExpense = 'ثبت هزینه';
  static const recordIncome = 'ثبت درآمد';
  static const recordSale = 'ثبت فروش';

  // Sales screen (staged sales of a cycle).
  static const saleTitle = 'فروش مرغ';
  static const saleNewTitle = 'فروش جدید';
  static const saleEditTitle = 'ویرایش فروش';
  static const saleDateLabelPrefix = 'تاریخ فروش: ';
  static const salePickDateTooltip = 'انتخاب تاریخ فروش';
  static const saleRemainingBirdsLabelPrefix = 'پرندهٔ زنده: ';
  static const saleOfInfix = ' از ';
  static const saleFormSectionTitle = 'مشخصات فروش';
  static const saleBirdsLabel = 'تعداد پرندهٔ فروخته‌شده';
  static const saleBirdsUnit = 'قطعه';
  static const saleWeightLabel = 'وزن کل بار (اختیاری)';
  static const saleWeightUnit = 'کیلوگرم';
  static const saleWeightHelper =
      'وزن کل همین بار را بنویسید، نه میانگین هر مرغ.';
  static const saleAmountLabel = 'مبلغ کل فروش';
  static const saleAmountHelper = 'کل پولی که برای همین بار دریافت می‌کنید.';
  static const saleNoteLabel = 'توضیح (اختیاری)';
  static const saleListTitle = 'فروش‌های ثبت‌شده';
  static const saleNoSalesMessage = 'هنوز فروشی ثبت نشده است';
  static const salePerKgSuffix = ' برای هر کیلو';
  static const saleSavedSnackbar = 'فروش ثبت شد';
  static const saleUpdatedSnackbar = 'فروش اصلاح شد';
  static const saleUpdateAction = 'اصلاح فروش';
  static const saleCancelEditAction = 'انصراف از ویرایش';
  static const saleEditTooltip = 'ویرایش فروش';
  static const saleDeleteTooltip = 'حذف فروش';
  static const saleDeleteConfirmTitle = 'حذف فروش';
  static const saleDeleteConfirmMessage =
      'این فروش و درآمد ثبت‌شده برای آن حذف می‌شود و پرندگانش به موجودی برمی‌گردند. ادامه می‌دهید؟';
  static const saleDeleteConfirmAction = 'حذف';
  static const saleDeleteCancelAction = 'انصراف';
  static const saleValidationError = 'تعداد و مبلغ فروش را درست وارد کنید';
  static const saleSaveError = 'ذخیرهٔ فروش انجام نشد';
  static const saleDeleteFailedSnackbar = 'حذف فروش انجام نشد';
  static const saleFetchError = 'خواندن فروش‌ها ممکن نشد';
  static const saleAdoptAction = 'درآمد قبلاً ثبت شده';
  static const saleAdoptSheetTitle = 'درآمد ثبت‌شده را انتخاب کنید';
  static const saleAdoptEmptyMessage = 'درآمد بدون فروش پیدا نشد';
  static const saleAdoptedNotePrefix = 'مبلغ از درآمد ثبت‌شده: ';
  static const saleAdoptClearAction = 'برداشتن انتخاب';
  static const retry = 'تلاش دوباره';
  static const dailyLogMainGroup = 'اطلاعات اصلی امروز';
  static const dailyLogOptionalGroup = 'اطلاعات تکمیلی (اختیاری)';
  static const dailyLogLoadError =
      'اطلاعات این روز دریافت نشد؛ دوباره تلاش کنید.';
  static const dailyLogSaveError = 'ذخیره انجام نشد؛ اطلاعات شما حفظ شده است.';
  static const todayRecorded = 'امروز ثبت شد';
  static const todayUnrecorded = 'امروز ثبت نشده';
  static const todayEdit = 'مشاهده و ویرایش';
  static const todayHint =
      'با ثبت دان، آب و تلفات، وضعیت گله را دقیق‌تر دنبال کنید.';
  static const dayOfCycle = 'روز دوره';
  static const farmOverview = 'وضعیت گله';

  static const insufficientData = 'اطلاعات کافی نیست';
  static const logToday = 'ثبت امروز';
  static const save = 'ذخیره';
  static const comingSoonSuffix = ' (به‌زودی)';

  // Dashboard
  static const dashboardTitle = 'داشبورد';
  static const dashboardAccountTooltip = 'حساب مزرعه';
  static const dashboardFetchError = 'خطا در دریافت اطلاعات';
  static const dashboardEmptyMessage = 'هنوز گله‌ای ثبت نشده است';
  static const dashboardCreateFirstFlockAction = 'ایجاد اولین گله';
  static const dashboardEmptyHint = 'برای شروع، اولین گله خود را ثبت کنید.';
  static const dashboardInitialBirdsLabelPrefix = 'پرندگان اولیه: ';
  static const dashboardArrivalDateLabelPrefix = 'تاریخ ورود جوجه: ';
  static const dashboardEditArrivalDateTooltip = 'ویرایش تاریخ ورود';
  static const dashboardEditInitialBirdsTooltip = 'ویرایش تعداد جوجه';
  static const dashboardEditInitialBirdsDialogTitle = 'ویرایش تعداد اولیه جوجه';
  static const dashboardEditInitialBirdsSaveAction = 'ذخیره';
  static const dashboardEditInitialBirdsCancelAction = 'انصراف';
  static const dashboardLiveBirdsLabel = 'پرندگان زنده';
  static const dashboardCumulativeMortalityLabel = 'تلفات تجمعی';
  static const dashboardFeedPerBirdLabel = 'دان به ازای هر پرنده';
  static const dashboardFeedPerBirdUnitSuffix = ' کیلوگرم';
  static const dashboardOperationsSectionTitle = 'عملیات';
  static const dashboardLogTodayAction = 'ثبت روزانه';
  static const dashboardFinanceAction = 'مالی';
  static const dashboardFlockHistoryAction = 'تاریخچه گله‌ها';
  static const dashboardCloseCycleAction = 'پایان دوره';
  static const dashboardEditFailed = 'اصلاح انجام نشد';
  static const dashboardCreateNewFlockAction = 'ایجاد گله جدید';
  static const dashboardRemindersSectionTitle = 'یادآوری‌ها';
  static const dashboardRemindersCompleteAction = 'انجام شد';
  static const dashboardRemindersViewAllAction = 'همه یادآوری‌ها';
  static const dashboardRemindersNoneMessage = 'یادآوری فعالی وجود ندارد';
  static const dashboardFinanceSummarySectionTitle = 'خلاصه مالی';
  static const dashboardProfitLabelPrefix = 'سود: ';

  // Flock history
  static const flockHistoryTitle = 'تاریخچه گله‌ها';
  static const flockHistoryFetchError = 'خطا در دریافت تاریخچه';
  static const flockHistoryEmptyMessage = 'هنوز گله‌ای ثبت نشده است';
  static const flockHistoryBackAction = 'بازگشت';
  static const flockHistoryBirdsCountUnitSuffix = ' قطعه';
  static const flockHistoryStatusActive = 'فعال';
  static const flockHistoryStatusCompleted = 'تکمیل‌شده';
  static const flockHistoryCompleteFlockAction = 'تکمیل گله';
  static const flockHistorySoldKgUnitSuffix = ' کیلوگرم';
  static const flockHistorySummarySeparator = ' · ';
  static const flockHistorySalesAction = 'فروش‌ها';

  // Flock closeout
  static const flockCloseoutTitle = 'تکمیل گله';
  static const flockCloseoutFlockLabelPrefix = 'گله: ';
  static const flockCloseoutLiveBirdsLabelPrefix = 'پرندگان زنده: ';
  static const flockCloseoutSalesSectionTitle = 'خلاصهٔ دوره';
  static const flockCloseoutMoneySectionTitle = 'خلاصهٔ مالی';
  static const flockCloseoutSalesCountLabel = 'تعداد فروش';
  static const flockCloseoutSoldBirdsLabel = 'پرندهٔ فروخته‌شده';
  static const flockCloseoutSoldBirdsUnit = 'قطعه';
  static const flockCloseoutSoldKgLabel = 'وزن کل فروش';
  static const flockCloseoutSoldKgUnit = 'کیلوگرم';
  static const flockCloseoutInsufficientData = 'اطلاعات ناکافی';
  static const flockCloseoutWeightHint =
      'ⓘ وزن فروش‌ها کامل ثبت نشده است؛ بدون آن ضریب تبدیل غذایی و هزینه هر کیلوگرم قابل محاسبه نخواهد بود.';
  static const flockCloseoutRemainingBirdsLabel = 'پرندهٔ باقی‌مانده';
  static const flockCloseoutExpensesLabel = 'جمع هزینه‌ها';
  static const flockCloseoutIncomeLabel = 'جمع درآمد';
  static const flockCloseoutBirdsRemainMessage =
      'هنوز پرنده‌ای در سالن مانده است. فروش یا تلف‌شدهٔ باقی‌مانده را ثبت کنید، بعد دوره را ببندید.';
  static const flockCloseoutOpenSalesAction = 'ثبت فروش';
  static const flockCloseoutDateLabelPrefix = 'تاریخ پایان دوره: ';
  static const flockCloseoutPickDateTooltip = 'انتخاب تاریخ پایان';
  static const flockCloseoutLoadError = 'خواندن اطلاعات پایان دوره ممکن نشد';
  static const flockCloseoutConfirmTitle = 'تکمیل گله؟';
  static const flockCloseoutConfirmMessagePrefix = 'با تکمیل «';
  static const flockCloseoutConfirmMessageMiddle = '» با ';
  static const flockCloseoutConfirmMessageSuffix =
      ' پرنده فروخته‌شده، این چرخه برای همیشه بسته می‌شود.';
  static const flockCloseoutConfirmAction = 'تکمیل';
  static const flockCloseoutCancelAction = 'انصراف';

  // Flock create
  static const flockCreateTitle = 'ایجاد گله';
  static const flockCreateNameLabel = 'نام گله';
  static const flockCreateBirdsLabel = 'تعداد جوجه';
  static const flockCreateBirdsUnit = 'قطعه';
  static const flockCreateInvalidBirdsError = 'تعداد جوجه معتبر نیست';
  static const flockCreateArrivalDateLabelPrefix = 'تاریخ ورود جوجه: ';

  // Daily log
  static const dailyLogTitle = 'ثبت روزانه';
  static const dailyLogDateLabelPrefix = 'تاریخ: ';
  static const dailyLogMortalityLabel = 'تلفات';
  static const dailyLogBirdsUnit = 'قطعه';
  static const dailyLogFeedLabel = 'دان';
  static const dailyLogFeedHelper = 'دان مصرف‌شدهٔ همین روز را بنویسید.';
  static const dailyLogWaterLabel = 'آب';
  static const dailyLogTemperatureLabel = 'دمای سالن';
  static const dailyLogTemperatureUnit = 'درجه';
  static const dailyLogWeightGainLabel = 'افزایش وزن';
  static const dailyLogWeightGainUnit = 'کیلوگرم';
  static const dailyLogStepperMinus10 = '−۱۰';
  static const dailyLogStepperMinus1 = '−۱';
  static const dailyLogStepperPlus1 = '+۱';
  static const dailyLogStepperPlus10 = '+۱۰';
  static const dailyLogInvalidValuesError = 'مقادیر ثبت‌شده معتبر نیستند';
  static const dailyLogSavedSnackbar = 'ثبت شد';

  // Settings
  static const settingsTitle = 'تنظیمات';
  static const updateTitle = 'به‌روزرسانی برنامه';
  static const updateDisabled = 'به‌روزرسانی خودکار هنوز فعال نشده است.';
  static const updateWaiting = 'بررسی خودکار در انتظار اجراست.';
  static const updateChecking = 'در حال بررسی نسخهٔ جدید…';
  static const updateDownloading = 'در حال دانلود به‌روزرسانی…';
  static const updateUpToDate = 'برنامه به‌روز است.';
  static const updateError =
      'بررسی یا دانلود انجام نشد. با اتصال به اینترنت دوباره تلاش می‌شود.';
  static const updateAutomaticHint =
      'نسخهٔ جدید به‌صورت خودکار دانلود می‌شود. نصب با تأیید شما انجام می‌شود.';
  static const updateInstall = 'نصب نسخهٔ جدید';
  static const updateCheck = 'بررسی به‌روزرسانی';
  static const updateReadyBanner = 'نسخهٔ جدید آمادهٔ نصب است.';
  static const updatePermissionRequired =
      'اجازهٔ نصب را برای این برنامه فعال کنید، سپس برگردید و دوباره «نصب نسخهٔ جدید» را بزنید.';
  static const updateInstallFailed =
      'نصب باز نشد. دوباره تلاش کنید یا به بخش به‌روزرسانی در تنظیمات بروید.';
  static String updateReady(String version) => 'نسخهٔ $version آمادهٔ نصب است.';
  static const updatePromptTitle = 'نسخهٔ جدید برنامه آمده است';
  static const updatePromptLater = 'بعداً';
  static String updatePromptBody(String version) =>
      'نسخهٔ $version دانلود شده و آمادهٔ نصب است. برای به‌روزرسانی، نصب را تأیید کنید.';
  static const settingsAppearanceSectionTitle = 'ظاهر برنامه';
  static const settingsTextSizeLabel = 'اندازهٔ متن';
  static const settingsVersionLabel = 'نسخهٔ برنامه';
  static const settingsTextSizeSmall = 'کوچک';
  static const settingsTextSizeNormal = 'معمولی';
  static const settingsTextSizeLarge = 'بزرگ';
  static const settingsTextSizePreview = 'پیش‌نمایش اندازهٔ متن';
  static const settingsTextSizeSaveFailed =
      'ذخیرهٔ اندازهٔ متن انجام نشد. دوباره تلاش کنید.';
  static const settingsBiometricEnabledCaption = 'ورود با اثر انگشت فعال است';
  static const settingsPasswordEnabledCaption = 'ورود با رمز عبور فعال است';
  static const settingsUnitsSectionTitle = 'واحدها';
  static const settingsSecuritySectionTitle = 'امنیت و ورود';
  static const settingsCurrencyUnitLabel = 'واحد نمایش مبلغ';
  static const settingsCurrencyToman = 'تومان';
  static const settingsCurrencyRial = 'ریال';
  static const settingsFeedUnitLabel = 'واحد خوراک';
  static const settingsWaterUnitLabel = 'واحد آب';
  static const settingsEnableBiometricLabel = 'فعال‌سازی اثر انگشت';
  static const settingsChangePinLabel = 'تغییر رمز عبور';
  static const settingsChangePinSubtitle =
      'تعیین رمز عبور جدید برای ورود به برنامه';
  static const settingsBackupSectionTitle = 'پشتیبان‌گیری و بازیابی';
  static const settingsBackupEncryptedLabel = 'پشتیبان‌گیری رمزگذاری‌شده';
  static const settingsBackupSubtitle =
      'ذخیره یا بازیابی فایل رمزگذاری‌شدهٔ اطلاعات همهٔ مرغداری‌ها';
  static const settingsCurrencyUpdateFailedSnackbar =
      'ذخیره واحد نمایش مبلغ انجام نشد';
  static const settingsFeedUnitUpdateFailedSnackbar =
      'ذخیره واحد خوراک انجام نشد';
  static const settingsWaterUnitUpdateFailedSnackbar =
      'ذخیره واحد آب انجام نشد';
  static const settingsBiometricUnavailableSnackbar =
      'اثر انگشت در این دستگاه در دسترس نیست';

  // Reports
  static const reportsTitle = 'گزارش‌ها';
  static const reportsFetchError = 'خطا در دریافت گزارش‌ها';
  static const reportsNoFlockMessage =
      'برای مشاهده گزارش، ابتدا یک گله ایجاد کنید.';
  static const reportsPeriodDaily = 'روزانه';
  static const reportsPeriodWeekly = 'هفتگی';
  static const reportsPeriodMonthly = 'ماهانه';
  static const reportsPeriodYearly = 'سالانه';
  static const reportsPeriodCustom = 'بازه دلخواه';
  static const reportsCustomRangeDefaultLabel = 'انتخاب بازه';
  static const reportsPreviousPeriodTooltip = 'دوره قبل';
  static const reportsNextPeriodTooltip = 'دوره بعد';
  static const reportsPickPeriodTooltip = 'انتخاب تاریخ';
  static const reportsDayTransactionsSectionTitle = 'تراکنش‌های این روز';
  static const reportsNoEntriesForDayMessage =
      'در این روز تراکنشی ثبت نشده است.';
  static const reportsFlockPerformanceSectionTitle = 'عملکرد گله';
  static const reportsInitialBirdsLabelPrefix = 'پرندگان اولیه: ';
  static const reportsLiveBirdsLabelPrefix = 'پرندگان زنده: ';
  static const reportsMortalityInPeriodLabelPrefix = 'تلفات در دوره: ';
  static const reportsMortalityTrendChartTitle = 'روند تلفات';
  static const reportsMortalityTrendChartDescription =
      'تعداد تلفات ثبت‌شده در هر بازه، برای تشخیص سریع روزها یا هفته‌های غیرعادی';
  static const reportsPerformanceSectionTitle = 'عملکرد و بازدهی';
  static const reportsFcrLabelPrefix = 'ضریب تبدیل غذایی: ';
  static const reportsCostPerKgLabelPrefix = 'هزینه هر کیلوگرم: ';
  static const reportsCostPerBirdLabelPrefix = 'هزینه هر پرنده: ';
  static const reportsDailySectionTitle = 'گزارش روزانه';
  static const reportsNoDailyRecordsMessage =
      'در این دوره گزارش روزانه‌ای ثبت نشده است.';
  static const reportsRecordedDaysLabelPrefix = 'تعداد روزهای ثبت‌شده: ';
  static const reportsFeedConsumedLabelPrefix = 'مصرف دان: ';
  static const reportsFeedConsumedUnitSuffix = ' کیلوگرم';
  static const reportsWaterConsumedLabelPrefix = 'مصرف آب: ';
  static const reportsWaterConsumedUnitSuffix = ' لیتر';
  static const reportsFinanceSectionTitle = 'گزارش مالی';
  static const reportsIncomeLabelPrefix = 'درآمد: ';
  static const reportsExpensesLabelPrefix = 'هزینه: ';
  static const reportsProfitLossLabelPrefix = 'سود/زیان: ';
  static const reportsTrendChartTitle = 'روند درآمد و هزینه';
  static const reportsTrendChartDescription =
      'مقایسه‌ی درآمد و هزینه در طول بازه، برای دیدن روند سودآوری';
  static const reportsIncomeLegendLabel = 'درآمد';
  static const reportsExpenseLegendLabel = 'هزینه';
  static const reportsChartWeekLabelPrefix = 'هفته ';
  static const reportsCategoryChartTitle = 'هزینه به تفکیک دسته';
  static const reportsCategoryChartDescription =
      'سهم هر دسته از کل هزینه‌ها؛ فهرست زیر نمودار مبلغ دقیق هر دسته را نشان می‌دهد';
  static const reportsOtherCategoryLabel = 'سایر دسته‌ها';
  static const reportsCategorySheetTotalPrefix = 'جمع این دسته: ';
  static const reportsCategoryRowHint = 'معاملات این دسته را نشان بده';
  static const reportsChartsNoDataMessage =
      'اطلاعات مالی کافی برای نمودار در این دوره وجود ندارد.';
  static const reportsMortalityChartNoDataMessage =
      'اطلاعات تلفات برای نمودار در این دوره ثبت نشده است.';
  static const reportsTrendChartSemanticsLabel =
      'نمودار ستونی مقایسه‌ی درآمد و هزینه در هر بازه';
  static const reportsMortalityTrendChartSemanticsLabel =
      'نمودار خطی تلفات در هر بازه';
  static const reportsCategoryChartSemanticsLabel =
      'نمودار حلقه‌ای سهم هر دسته از هزینه‌ها';
  static const reportsCategoryTableCategoryHeader = 'دسته';
  static const reportsCategoryTableAmountHeader = 'مبلغ';
  // Financial report (part 3, slice A). `reportsFinanceSectionTitle` above is
  // still printed by the PDF; the screen uses the records title below.
  static const reportsRecordsSectionTitle = 'نتیجه بر اساس ثبت‌ها';
  static const reportsRecordsSubtitle =
      'بر اساس تاریخ هر معامله؛ شامل معاملات تسویه‌نشده و بررسی‌نشده';
  static const reportsTrendSectionTitle = 'روند مالی';
  static const reportsCashFlowSectionTitle = 'دریافت و پرداخت';
  static const reportsCashFlowSubtitle =
      'بر اساس تاریخ سند دریافت یا پرداخت در این بازه؛ موجودی بانکی نیست';
  static const reportsReceivedLabelPrefix = 'دریافت‌شده: ';
  static const reportsPaidLabelPrefix = 'پرداخت‌شده: ';
  static const reportsNetReceivedLabelPrefix = 'خالص دریافتی: ';
  static const reportsNetPaidLabelPrefix = 'خالص پرداختی: ';
  static const reportsNetZeroLabelPrefix = 'گردش خالص: ';
  static const reportsBalancesTitlePrefix = 'طلب و بدهی تا ';
  static const reportsBalancesSubtitle =
      'شامل معاملات پیش از این بازه که هنوز تسویه نشده‌اند';
  static const reportsBalancesCycleSubtitle =
      'فقط معاملات همین دوره؛ شامل معاملات پیش از این بازه که هنوز تسویه نشده‌اند';
  static const reportsReceivableLabelPrefix = 'طلب شما: ';
  static const reportsPayableLabelPrefix = 'بدهی شما: ';
  static String reportsOverdueLabelPrefix(int count) =>
      'سررسیدگذشته: ${toPersianDigits('$count')} معامله، ';
  static const reportsNoBalanceMessage = 'طلب یا بدهی بازی نیست.';
  static const reportsUnreviewedTitle = 'معاملات بررسی‌نشدهٔ این بازه';
  static const reportsUnreviewedExplain =
      'این معاملات در دریافت و پرداخت و در طلب و بدهی نیامده‌اند. وضعیتشان را در صفحهٔ مالی تعیین کنید.';
  static String reportsUnreviewedIncomeLabelPrefix(int count) =>
      'درآمد: ${toPersianDigits('$count')} مورد، ';
  static String reportsUnreviewedExpenseLabelPrefix(int count) =>
      'هزینه: ${toPersianDigits('$count')} مورد، ';
  static const reportsMoreChartsTitle = 'نمودارهای مالی بیشتر';
  static const reportsCumulativeChartTitle = 'نتیجهٔ تجمعی';
  static const reportsCumulativeChartDescription =
      'خط توپر: نتیجه بر اساس ثبت‌ها. خط‌چین: پول واقعی (دریافت منهای پرداخت). هر دو از ابتدای بازه جمع زده می‌شوند.';
  static const reportsCumulativeRecordsLegend = 'بر اساس ثبت‌ها';
  static const reportsCumulativeMoneyLegend = 'پول واقعی';
  static const reportsCumulativeChartSemanticsLabel =
      'نمودار خطی نتیجهٔ تجمعی بر اساس ثبت‌ها و پول واقعی';
  static const reportsFarmComparisonTitle = 'مقایسهٔ مرغداری‌ها';
  static const reportsFarmComparisonDescription =
      'نتیجهٔ هر مرغداری بر اساس ثبت‌ها در این بازه';
  // Karnameh (part 3, slice B).
  static const reportsKarnamehPeriodPrefix = 'این بازه: ';
  static const reportsKarnamehDayPrefix = 'این روز: ';
  static const reportsKarnamehOf = ' از ';
  static const reportsKarnamehDaysRecordedSuffix = ' روز ثبت‌شده';
  static const reportsKarnamehFlockDaysRecordedSuffix = ' روزِ گله ثبت‌شده';
  static const reportsKarnamehMissingSuffix = ' روز بدون ثبت';
  static const reportsKarnamehSalesSuffix = ' فروش';
  static const reportsKarnamehMedicationSuffix = ' واکسن/دارو انجام‌شده';
  static const reportsKarnamehExpensesSuffix = ' هزینه';
  static const reportsKarnamehNoActiveFlock = 'در این بازه گله‌ای فعال نبود';
  static const reportsEventsRowLabelPrefix = 'رویدادهای این بازه: ';
  static const reportsKarnamehSeparator = ' · ';
  static const reportEventLetterArrival = 'ج';
  static const reportEventLetterCloseout = 'پ';
  static const reportEventLetterSale = 'ف';
  static const reportEventLetterMedication = 'و';
  static const reportEventLetterHighMortality = 'ت';
  static const reportEventNameArrival = 'جوجه‌ریزی';
  static const reportEventNameCloseout = 'پایان دوره';
  static const reportEventNameSale = 'فروش';
  static const reportEventNameMedication = 'واکسن/دارو انجام‌شده';
  static const reportEventNameHighMortality = 'تلفات زیاد';
  static const reportsEventBirdsSuffix = ' پرنده';
  static const reportsEventDeadSuffix = ' قطعه تلفات';
  static const reportsEventInitialBirdsPrefix = 'تعداد اولیه: ';
  static const reportsEventScheduledOnPrefix = 'روز برنامه: ';
  static const reportsEventCloseoutDetail = 'پایان دوره';
  static const reportsEventsSheetTitle = 'رویدادهای این بازه';
  static const reportsEventsNoneMessage = 'در این بازه رویدادی ثبت نشده است.';
  static const reportsRecordedFlockDaysLabelPrefix =
      'تعداد روزِ گلهٔ ثبت‌شده: ';
  static const reportsPdfEventsDateHeader = 'تاریخ';
  static const reportsPdfEventsKindHeader = 'رویداد';
  static const reportsPdfEventsDetailHeader = 'جزئیات';
  static const reportsPdfEventsFarmHeader = 'مرغداری';
  static const reportsExportPdfAction = 'خروجی PDF';
  static const reportsExportPdfError = 'ساخت فایل PDF با خطا مواجه شد';

  // Finance
  static const financeTitle = 'مالی';
  static const financeExpenseLabel = 'هزینه';
  static const financeIncomeLabel = 'درآمد';
  static const financeItemLabelExpense = 'شرح';
  static const financeItemLabelIncome = 'شرح فروش';
  static const financeCategoryLabelExpense = 'دسته‌بندی هزینه';
  static const financeCategoryLabelIncome = 'دسته‌بندی درآمد';
  static const financeAmountLabel = 'مبلغ';
  static const financePaymentMethodLabel = 'روش پرداخت';
  static const financePaymentMethodCash = 'نقدی';
  static const financePaymentMethodCheck = 'چک';
  static const financePaymentMethodCredit = 'نسیه';
  static const financeValidationError = 'شرح، دسته‌بندی و مبلغ را وارد کنید';
  static const financeSavedSnackbar = 'ثبت شد';
  static const financeRecentEntriesTitle = 'ثبت‌های اخیر';
  static const financeNoEntriesMessage = 'هنوز هیچ ثبتی وجود ندارد.';
  static const financeFetchError = 'خطا در دریافت ثبت‌های مالی';
  static const financeDeleteFailedSnackbar = 'حذف ثبت انجام نشد';
  static const financeSaleOwnedNote = 'این ورودی از صفحهٔ فروش ثبت شده است';
  static const financeDeleteConfirmTitle = 'حذف این ثبت؟';
  static const financeDeleteConfirmMessagePrefix = 'مورد «';
  static const financeDeleteConfirmMessageMiddle = '» به مبلغ ';
  static const financeDeleteConfirmMessageSuffix = ' برای همیشه حذف می‌شود.';
  static const financeDeleteConfirmAction = 'حذف';
  static const financeDeleteCancelAction = 'انصراف';
  static const financeImportAction = 'درون‌ریزی از اکسل';
  static const financeImportScreenTitle = 'درون‌ریزی از اکسل';
  static const financeImportPaymentMethodHint =
      'برای همهٔ ردیف‌های این فایل استفاده می‌شود.';
  static const financeImportPickFileAction = 'انتخاب فایل اکسل';
  static const financeImportSummaryReadySuffix = ' ردیف آماده';
  static const financeImportSummarySeparator = '، ';
  static const financeImportSummarySkippedSuffix = ' ردیف رد شد';
  static const financeImportRowLabelPrefix = 'ردیف ';
  static const financeImportConfirmAction = 'تأیید و ثبت';
  static const financeImportCancelPreviewAction = 'انتخاب فایل دیگر';
  static const financeImportSuccessSnackbar = 'درون‌ریزی انجام شد';
  static const financeImportGenericError = 'خطا در خواندن فایل';
  static const financeEntryDateLabelPrefix = 'تاریخ: ';
  static const financePickDateTooltip = 'انتخاب تاریخ';
  static const financeEditTooltip = 'ویرایش';
  static const financeUpdateAction = 'به‌روزرسانی';
  static const financeUpdatedSnackbar = 'به‌روزرسانی شد';
  static const financeUpdateFailedSnackbar = 'به‌روزرسانی انجام نشد';
  static const financeCancelEditAction = 'لغو ویرایش';

  // Onboarding
  static const onboardingTitle = 'راه‌اندازی مزرعه';
  static const onboardingIntro = 'اطلاعات اولیه مزرعه را وارد کنید.';
  static const onboardingFarmNameLabel = 'نام مزرعه';
  static const onboardingPinLabel = 'رمز عبور حداقل چهار رقم';
  static const onboardingSaveAction = 'ذخیره و شروع';
  static const onboardingGenericError = 'راه‌اندازی انجام نشد';
  static const onboardingAppName = 'مرغداری';
  static const onboardingAppTagline = 'مدیریت روزانه مرغداری گوشتی';
  static const onboardingCurrencyUnitLabel = 'واحد نمایش مبلغ';
  static const onboardingCurrencyToman = 'تومان';
  static const onboardingCurrencyRial = 'ریال';
  static const onboardingFeedUnitLabel = 'واحد خوراک';
  static const onboardingWaterUnitLabel = 'واحد آب';
  static const onboardingEnableBiometricLabel = 'فعال‌سازی اثر انگشت';
  static const onboardingBiometricFallbackHint =
      'با رمز عبور هم می‌توانید وارد شوید';

  // Lock screen
  static const lockAppTitle = 'مرغداری';
  static const lockPinLabel = 'رمز عبور';
  static const lockSubmitAction = 'ورود';
  static const lockBiometricRetryAction = 'ورود با اثر انگشت';
  static const lockWrongPinError = 'رمز عبور نادرست است';
  static const lockRateLimitedMessagePrefix = 'به دلیل تلاش‌های ناموفق، تا ';
  static const lockRateLimitedMessageSuffix = ' ثانیه دیگر صبر کنید';

  // Set new PIN screen
  static const setNewPinTitle = 'تعیین رمز عبور جدید';
  static const setNewPinExplanation =
      'در حال حاضر هیچ رمز عبوری ذخیره نشده است. این حالت زمانی پیش می‌آید که '
      'حافظهٔ امن گوشی پاک شده باشد (پاک شدن اطلاعات برنامه یا بازگردانی روی '
      'گوشی جدید). اطلاعات مزرعه سالم است و باز هم در دسترس است؛ اکنون یک رمز '
      'عبور جدید تعیین کنید.';
  static const setNewPinLabel = 'رمز عبور حداقل چهار رقم';
  static const setNewPinConfirmLabel = 'تکرار رمز عبور';
  static const setNewPinSubmitAction = 'ذخیرهٔ رمز عبور';
  static const setNewPinMismatchError = 'رمز عبور و تکرار آن یکسان نیستند';
  static const setNewPinTooShortError = 'رمز عبور باید حداقل چهار رقم باشد';

  // Change PIN screen
  static const changePinTitle = 'تغییر رمز عبور';
  static const changePinCurrentLabel = 'رمز عبور فعلی';
  static const changePinNewLabel = 'رمز عبور جدید حداقل چهار رقم';
  static const changePinConfirmLabel = 'تکرار رمز عبور جدید';
  static const changePinSubmitAction = 'ذخیرهٔ رمز عبور جدید';
  static const changePinMismatchError = 'رمز عبور جدید و تکرار آن یکسان نیستند';
  static const changePinWrongCurrentError = 'رمز عبور فعلی نادرست است';
  static const changePinTooShortError =
      'رمز عبور جدید باید حداقل چهار رقم باشد';
  static const changePinSuccessSnackbar = 'رمز عبور تغییر کرد';

  // License activation
  static const licenseActivationTitle = 'فعال‌سازی مجوز';
  static const licenseInstallationSectionTitle = 'شناسه این دستگاه';
  static const licenseInstallationHint =
      'این شناسه را برای دریافت یا انتقال مجوز به پشتیبانی ارسال کنید.';
  static const licenseCopyInstallationIdAction = 'کپی شناسه دستگاه';
  static const licenseInstallationCopiedSnackbar = 'شناسه دستگاه کپی شد';
  static const licenseActivationSectionTitle = 'ورود کد مجوز';
  static const licenseActivationInstructions =
      'کد مجوز یا کد انتقال خریداری‌شده را وارد کنید.';
  static const licenseActivationCodeLabel = 'کد مجوز یا انتقال';
  static const licenseActivationAction = 'فعال‌سازی';
  static const licenseActivationSuccessMessage = 'فعال‌سازی موفق شد';
  static const licenseActivationInvalidFormatMessage =
      'قالب کد مجوز معتبر نیست';
  static const licenseInvalidSignatureMessage = 'امضای کد مجوز معتبر نیست';
  static const licenseUnsupportedEntitlementMessage =
      'نوع مجوز پشتیبانی نمی‌شود';
  static const licenseExpiredMessage = 'مهلت این مجوز به پایان رسیده است';
  static const licenseWrongInstallationMessage =
      'این کد متعلق به دستگاه دیگری است';
  static const licenseBackupSectionTitle = 'دسترسی به اطلاعات مزرعه';
  static const licenseBackupHint =
      'اطلاعات شما محفوظ است. در صورت نیاز می‌توانید پیش از فعال‌سازی، نسخه پشتیبان تهیه کنید.';
  static const licenseBackupAction = 'تهیه نسخه پشتیبان';

  // Backup
  static const backupScreenTitle = 'پشتیبان‌گیری';
  static const backupExportSectionTitle = 'تهیه نسخه پشتیبان';
  static const backupPasswordLabel = 'رمز پشتیبان (حداقل ۸ نویسه)';
  static const backupPasswordConfirmLabel = 'تکرار رمز پشتیبان';
  static const backupExportPasswordHint =
      'این رمز جدا از رمز ورود برنامه است. اگر آن را فراموش کنید، نسخه پشتیبان قابل بازیابی نیست.';
  static const backupExportAction = 'ذخیره نسخه پشتیبان';
  static const backupPasswordMismatchError =
      'رمز پشتیبان و تکرار آن یکسان نیستند';
  static const backupPasswordTooShortError =
      'رمز پشتیبان باید حداقل ۸ نویسه باشد';
  static const backupExportSuccessMessage =
      'نسخه پشتیبان با موفقیت ذخیره شد. این فایل از این پس خارج از کنترل برنامه است؛ آن را در جای امنی نگهداری کنید.';
  static const backupRestoreSectionTitle = 'بازیابی از نسخه پشتیبان';
  static const backupRestoreWarning = 'اطلاعات فعلی جایگزین می‌شود.';
  static const backupPickFileAction = 'انتخاب فایل';
  static const backupRestorePasswordLabel = 'رمز نسخه پشتیبان';
  static const backupRestorePasswordDialogTitle =
      'رمز نسخه پشتیبان را وارد کنید';
  static const backupRestoreSummaryTitle = 'بازیابی این نسخه پشتیبان؟';
  static const backupRestoreSummaryExportedAtPrefix = 'تاریخ تهیه: ';
  static const backupRestoreSummaryFlockCountPrefix = 'تعداد گله‌ها: ';
  static const backupRestoreSummaryActiveFlockCountPrefix = 'گله‌های فعال: ';
  static const backupRestoreConfirmAction = 'بازیابی';
  static const backupRestoreCancelAction = 'انصراف';
  static const backupRestorePinLabel = 'رمز عبور فعلی برنامه';
  static const backupRestorePinDialogTitle =
      'برای تایید بازیابی، رمز عبور برنامه را وارد کنید';
  static const backupRestoreSuccessMessage =
      'بازیابی با موفقیت انجام شد. برنامه را ببندید و دوباره باز کنید.';
  static const backupErrorUnreadableOrWrongPassword =
      'رمز پشتیبان نادرست است یا فایل قابل خواندن نیست';
  static const backupErrorInvalidFormat = 'این فایل یک نسخه پشتیبان معتبر نیست';
  static const backupErrorTooManyActiveFlocks =
      'این نسخه پشتیبان بیش از یک گله فعال دارد و قابل بازیابی نیست';
  static const backupErrorWrongPin =
      'رمز عبور فعلی نادرست است؛ هیچ تغییری اعمال نشد';
  static const backupErrorGeneric = 'خطایی رخ داد؛ دوباره تلاش کنید';
  static const backupDialogConfirmAction = 'تایید';
  static const backupDialogCancelAction = 'انصراف';

  // Schedules screen
  static const schedulesTitle = 'برنامه‌ها و یادآوری‌ها';
  static const schedulesAddAction = 'افزودن یادآوری';
  static const schedulesListSectionTitle = 'یادآوری‌های فعال';
  static const schedulesEmptyMessage = 'هنوز هیچ یادآوری‌ای ثبت نشده است.';
  static const schedulesFetchError = 'خطا در دریافت یادآوری‌ها';
  static const schedulesCompleteAction = 'انجام شد';
  static const schedulesCancelAction = 'لغو';
  static const schedulesCancelConfirmTitle = 'لغو این یادآوری؟';
  static const schedulesCancelConfirmMessagePrefix = 'یادآوری «';
  static const schedulesCancelConfirmMessageSuffix = '» لغو می‌شود.';
  static const schedulesCancelConfirmAction = 'لغو یادآوری';
  static const schedulesCancelDismissAction = 'انصراف';
  static const schedulesAddSheetTitle = 'یادآوری جدید';
  static const schedulesAddTitleLabel = 'عنوان یادآوری';
  static const schedulesAddDateLabel = 'تاریخ';
  static const schedulesAddSubmitAction = 'ثبت یادآوری';
  static const schedulesKindHealth = 'سلامت';
  static const schedulesKindMedication = 'دارو و واکسن';
  static const schedulesKindPayment = 'پرداخت';
  static const schedulesKindCustom = 'سایر';
  static const schedulesNotificationsDeniedBanner =
      'اجازهٔ نمایش اعلان داده نشده است؛ یادآوری‌ها فقط داخل برنامه نمایش '
      'داده می‌شوند، نه به صورت اعلان سیستم.';

  // Farms: selector, management screen, form context labels.
  static const farmSelectorTitle = 'انتخاب مرغداری';
  static const farmNewAction = 'مرغداری جدید';
  static const farmManageAction = 'مدیریت مرغداری‌ها';
  static const farmsTitle = 'مرغداری‌ها';
  static const farmsSettingsSubtitle = 'افزودن، ویرایش و بایگانی مرغداری‌ها';
  static const farmKindOwned = 'ملکی';
  static const farmKindRented = 'اجاره‌ای';
  static const farmKindUnspecified = 'تعیین‌نشده';
  static const farmStatusActive = 'فعال';
  static const farmStatusArchived = 'بایگانی‌شده';
  static const farmArchiveAction = 'بایگانی';
  static const farmReactivateAction = 'فعال‌سازی مجدد';
  static const farmDeleteAction = 'حذف';
  static const farmEditAction = 'ویرایش';
  static const farmSaveAction = 'ذخیره';
  static const farmCancelAction = 'انصراف';
  static const farmNameLabel = 'نام مرغداری';
  static const farmKindLabel = 'نوع مرغداری';
  static const farmEditTitle = 'ویرایش مرغداری';
  static const farmNoActiveFlock = 'دورهٔ فعال ندارد';
  static const farmDayPrefix = 'روز ';
  static const farmLiveBirdsSuffix = ' قطعه زنده';
  static const farmSummarySeparator = ' · ';
  static const farmAllArchivedMessage =
      'همهٔ مرغداری‌ها بایگانی شده‌اند. یکی را دوباره فعال کنید یا مرغداری '
      'جدید بسازید.';
  static const farmDeleteConfirmTitle = 'حذف مرغداری';
  static const farmDeleteConfirmBody =
      'این مرغداری برای همیشه حذف می‌شود و برگشت‌پذیر نیست.';
  static const farmContextSeparator = ' · ';

  /// The «مرغداری · گله» line shown on recording forms; [flockName] is
  /// omitted when the form is not about one flock (flock creation).
  static String farmContextLabel(String farmName, [String? flockName]) =>
      flockName == null
      ? farmName
      : farmName + farmContextSeparator + flockName;

  // Reports: farm / cycle filter, all-farms mode, PDF header.
  static const reportsAllFarms = 'همهٔ مرغداری‌ها';
  static const reportsAllFarmsCycleNote =
      'شاخص‌های هر دوره، مانند هزینهٔ هر کیلو، فقط برای یک دوره نمایش داده می‌شود';
  static const reportsCycleActive = 'دورهٔ فعال';
  static const reportsAllFarmsMortalitySectionTitle = 'تلفات';
  static const reportsFilterCycleTitle = 'انتخاب دوره';
  static const reportsPdfGeneratedPrefix = 'تاریخ تهیه: ';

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
  static const errorFarmNameRequired = CoreMessages.errorFarmNameRequired;
  static const errorFarmNameDuplicate = CoreMessages.errorFarmNameDuplicate;
  static const errorFarmKindRequired = CoreMessages.errorFarmKindRequired;
  static const errorFarmNotFound = CoreMessages.errorFarmNotFound;
  static const errorFarmArchiveActiveFlock =
      CoreMessages.errorFarmArchiveActiveFlock;
  static const errorFarmDeleteHasFlocks = CoreMessages.errorFarmDeleteHasFlocks;
  static const errorSaleBirdsInvalid = CoreMessages.errorSaleBirdsInvalid;
  static const errorSaleAmountInvalid = CoreMessages.errorSaleAmountInvalid;
  static const errorSaleWeightInvalid = CoreMessages.errorSaleWeightInvalid;
  static const errorSaleBeforeArrival = CoreMessages.errorSaleBeforeArrival;
  static const errorSaleInFuture = CoreMessages.errorSaleInFuture;
  static const errorSaleDueBeforeSale = CoreMessages.errorSaleDueBeforeSale;
  static const errorStockNegative = CoreMessages.errorStockNegative;
  static const errorSaleFlockNotActive = CoreMessages.errorSaleFlockNotActive;
  static const errorSaleNotFound = CoreMessages.errorSaleNotFound;
  static const errorSaleAdoptInvalid = CoreMessages.errorSaleAdoptInvalid;
  static const errorEntryOwnedBySale = CoreMessages.errorEntryOwnedBySale;
  static const errorSaleCompletedEditLimited =
      CoreMessages.errorSaleCompletedEditLimited;
  static const errorArrivalAfterRecords = CoreMessages.errorArrivalAfterRecords;
  static const errorCloseoutBirdsRemain = CoreMessages.errorCloseoutBirdsRemain;
  static const errorCloseoutBeforeLastRecord =
      CoreMessages.errorCloseoutBeforeLastRecord;
  static const errorCloseoutInFuture = CoreMessages.errorCloseoutInFuture;
  static const errorCounterpartyNameRequired =
      CoreMessages.errorCounterpartyNameRequired;
  static const errorCounterpartyNotFound =
      CoreMessages.errorCounterpartyNotFound;
  static const errorCounterpartyArchived =
      CoreMessages.errorCounterpartyArchived;
  static const errorCounterpartyRequiredForBalance =
      CoreMessages.errorCounterpartyRequiredForBalance;
  static const errorInitialPaymentExceedsTotal =
      CoreMessages.errorInitialPaymentExceedsTotal;
  static const errorPartialPaymentRange = CoreMessages.errorPartialPaymentRange;
  static const errorInitialPaymentNegative =
      CoreMessages.errorInitialPaymentNegative;
  static const errorDealDueBeforeEntry = CoreMessages.errorDealDueBeforeEntry;
  static const errorEntryDirectionLocked =
      CoreMessages.errorEntryDirectionLocked;
  static const errorSettlementAmountInvalid =
      CoreMessages.errorSettlementAmountInvalid;
  static const errorSettlementSharesMismatch =
      CoreMessages.errorSettlementSharesMismatch;
  static const errorSettlementOverRemaining =
      CoreMessages.errorSettlementOverRemaining;
  static const errorSettlementBeforeDeal =
      CoreMessages.errorSettlementBeforeDeal;
  static const errorSettlementInFuture = CoreMessages.errorSettlementInFuture;
  static const errorSettlementPartyMismatch =
      CoreMessages.errorSettlementPartyMismatch;
  static const errorSettlementDirectionMismatch =
      CoreMessages.errorSettlementDirectionMismatch;
  static const errorSettlementNotTracked =
      CoreMessages.errorSettlementNotTracked;
  static const errorSettlementNotFound = CoreMessages.errorSettlementNotFound;
  static const errorEntryHasSettlements = CoreMessages.errorEntryHasSettlements;
  static const errorEntryAlreadyTracked = CoreMessages.errorEntryAlreadyTracked;
  static const errorSettlementInvalidData =
      CoreMessages.errorSettlementInvalidData;
  // Counterparty ledger.
  static const counterpartyListTitle = 'طرف‌های حساب';
  static const counterpartyAddAction = 'طرف حساب جدید';
  static const counterpartyEditTitle = 'ویرایش طرف حساب';
  static const counterpartyNameLabel = 'نام';
  static const counterpartyPhoneLabel = 'تلفن (اختیاری)';
  static const counterpartyNoteLabel = 'یادداشت (اختیاری)';
  static const counterpartyReceivableLabel = 'طلب';
  static const counterpartyPayableLabel = 'بدهی';
  static const counterpartyArchiveAction = 'بایگانی';
  static const counterpartyUnarchiveAction = 'بازگردانی';
  static const counterpartyShowArchived = 'نمایش بایگانی‌شده‌ها';
  static const counterpartyEmpty = 'هنوز طرف حسابی ثبت نشده است';
  static const counterpartySaveAction = 'ذخیره';
  static const counterpartyPickerTitle = 'انتخاب طرف حساب';
  static const counterpartyArchivedBadge = 'بایگانی‌شده';
  static const counterpartyUnreviewedNoteSuffix =
      ' معاملهٔ بررسی‌نشده در این ارقام نیامده‌اند';
  static const counterpartyEditAction = 'ویرایش';
  static const counterpartyOpenDealsTitle = 'معاملات باز';
  static const counterpartyNoOpenDeals = 'معاملهٔ بازی وجود ندارد';
  static const counterpartySettlementsTitle = 'سندهای تسویه';
  static const counterpartyNoSettlements = 'هنوز سندی ثبت نشده است';
  static const dealAmountLabel = 'مبلغ: ';
  static const dealRemainingLabel = 'مانده: ';
  static const dealDueLabel = 'سررسید: ';
  static const dealOverdueBadge = 'سررسیدگذشته';
  static const settlementReceiptTitle = 'ثبت دریافت';
  static const settlementPaymentTitle = 'ثبت پرداخت';
  static const settlementEditTitle = 'ویرایش سند';
  static const settlementDateLabelPrefix = 'تاریخ سند: ';
  static const settlementPickDateTooltip = 'انتخاب تاریخ';
  static const settlementDirectionReceipt = 'دریافت';
  static const settlementDirectionPayment = 'پرداخت';
  static const settlementAmountLabel = 'مبلغ سند';
  static const settlementWholeRemainingAction = 'کل مانده';
  static const settlementMethodLabel = 'روش';
  static const settlementMethodCash = 'نقدی';
  static const settlementMethodTransfer = 'کارت‌به‌کارت';
  static const settlementMethodCheck = 'چک';
  static const settlementMethodOther = 'سایر';
  static const settlementMethodHintCheck =
      'چک تا وصول، تسویهٔ قطعی نیست؛ پس از وصول با تاریخ وصول ثبت کنید';
  static const settlementNoteLabel = 'توضیح (اختیاری)';
  static const settlementDealsTitle = 'سهم هر معامله';
  static const settlementShareLabel = 'سهم';
  static const settlementNoOpenDeals = 'معاملهٔ بازی برای تسویه نیست';
  static const settlementSharesSummaryPrefix = 'جمع سهم‌ها: ';
  static const settlementSharesSummarySeparator = ' از ';
  static const settlementSharesDifferencePrefix = 'اختلاف: ';
  static const settlementMaxAllowedPrefix = 'حداکثر مبلغ قابل ثبت: ';
  static const settlementDeleteAction = 'حذف سند';
  static const settlementDeleteConfirmTitle = 'این سند حذف شود؟';
  static const settlementDeleteConfirmBody =
      'سهم‌های این سند از معاملات برداشته می‌شود و مانده‌ها دوباره محاسبه می‌شوند.';
  static const settlementDeleteConfirmAction = 'حذف';
  static const settlementCancelAction = 'انصراف';
  static const settlementLoadError = 'بارگذاری معاملات انجام نشد';
  // Payment terms of a deal (finance form, sales form, legacy sheet).
  static const dealTermsTitle = 'شرایط پرداخت';
  static const dealModeCashInFull = 'نقدی کامل';
  static const dealModeCredit = 'نسیه';
  static const dealModePartial = 'پرداخت بخشی';
  static const dealCounterpartyLabel = 'طرف حساب';
  static const dealCounterpartyOptionalLabel = 'طرف حساب (اختیاری)';
  static const dealCounterpartyPickHint = 'انتخاب کنید';
  static const dealPaidAmountLabel = 'مبلغ پرداخت‌شده';
  static const dealMethodLabel = 'روش پرداخت';
  static const dealChequeHint = 'چک را پس از وصول از صفحهٔ طرف حساب ثبت کنید';
  static const dealDueDateLabel = 'سررسید';
  static const dealDueDateNotSet = 'تعیین نشده';
  static const dealDueDateClearTooltip = 'حذف سررسید';
  static const dealTotalHelper = 'مبلغ کل معامله جدا از مبلغ پرداخت‌شده است';
  static const dealDueHelper = 'سررسید یعنی موعد تسویه';
  static const financeUnreviewedLabel = 'تسویه بررسی نشده';
  static const financeSettledLabel = 'تسویه‌شده';
  static const financeDecideStatusAction = 'تعیین وضعیت';
  static const financeDirectionLockedHint =
      'جهت معامله پس از تعیین وضعیت تسویه قابل تغییر نیست';
  static const legacySheetTitle = 'تعیین وضعیت تسویه';
  static const legacyPaidOnLabel = 'تاریخ پرداخت: ';
  static const legacyConfirmAction = 'ثبت وضعیت';
  static const legacyFinalNote =
      'این تصمیم نهایی است؛ بعد از ثبت، جهت معامله قابل تغییر نیست';
  static const flockHistoryFinanceAction = 'مالی';
  static const financeImportSettleAllLabel =
      'همه نقدی و تسویه‌شده در تاریخ هر ردیف';
  static const financeImportSettleAllHint =
      'هر ردیف در تاریخ خودش پرداخت‌شده ثبت می‌شود؛ ردیف‌های آینده رد می‌شوند.';
  static const saleBuyerLabel = 'خریدار';
  static const saleBuyerOptionalLabel = 'خریدار (اختیاری)';
  static const saleAdoptedSettlementNote =
      'وضعیت تسویه را از صفحهٔ مالی تعیین کنید';
  static const saleEditDecideStatusNote =
      'وضعیت تسویهٔ این فروش هنوز بررسی نشده است';
  static const dashboardCounterpartiesTooltip = 'طرف‌های حساب';
  static const errorStartupFailed = 'راه‌اندازی برنامه انجام نشد';
  static const errorStartupHint =
      'برنامه را ببندید و دوباره باز کنید. اگر مشکل ادامه داشت با پشتیبانی تماس بگیرید.';
}
