// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Arabic (`ar`).
class AppL10nAr extends AppL10n {
  AppL10nAr([String locale = 'ar']) : super(locale);

  @override
  String get appName => 'iCodet Owner';

  @override
  String get brandName => 'iCodet';

  @override
  String get loginTitle => 'تسجيل الدخول';

  @override
  String get loginSubtitle => 'بحساب المطعم على iCodet POS';

  @override
  String get identifierLabel => 'رقم الموبايل أو البريد الإلكتروني';

  @override
  String get identifierHint => '01xxxxxxxxx أو name@example.com';

  @override
  String get passwordLabel => 'كلمة المرور';

  @override
  String get loginAction => 'دخول';

  @override
  String get loginDemo => 'تجربة ببيانات تجريبية';

  @override
  String get errInvalidCredentials => 'بيانات الدخول غير صحيحة';

  @override
  String get errNetwork => 'لا يوجد اتصال بالإنترنت';

  @override
  String get errGeneric => 'حدث خطأ. حاول مرة أخرى';

  @override
  String get errIdentifierRequired => 'أدخل رقم الموبايل أو البريد الإلكتروني';

  @override
  String get errPasswordRequired => 'أدخل كلمة المرور';

  @override
  String greetingMorning(String name) {
    return 'صباح الخير، $name';
  }

  @override
  String greetingAfternoon(String name) {
    return 'مساء الخير، $name';
  }

  @override
  String greetingEvening(String name) {
    return 'مساء الخير، $name';
  }

  @override
  String get tabToday => 'اليوم';

  @override
  String get tabApprovals => 'الموافقات';

  @override
  String get tabReports => 'التقارير';

  @override
  String get tabMenu => 'المنيو';

  @override
  String get tabMore => 'المزيد';

  @override
  String get allBranches => 'كل الفروع';

  @override
  String get liveSales => 'مبيعات اليوم · مباشر';

  @override
  String deltaVsYesterday(String pct) {
    return '$pct% عن أمس';
  }

  @override
  String sameWeekdayAvg(String amount) {
    return 'متوسط آخر 4 أيام زي النهاردة: $amount';
  }

  @override
  String get statOrders => 'الطلبات';

  @override
  String get statAvgTicket => 'متوسط الفاتورة';

  @override
  String get statBusyTables => 'طاولات مشغولة';

  @override
  String get currency => 'ج.م';

  @override
  String alertPendingApprovals(int count) {
    return '$count طلبات بانتظار ردك';
  }

  @override
  String alertPendingSub(String time) {
    return 'الكاشير ينتظر · أقربها تنتهي بعد $time';
  }

  @override
  String alertFraud(int count) {
    return '$count تنبيه تلاعب بحاجة لمراجعة';
  }

  @override
  String alertShortage(String amount, String branch) {
    return 'عجز $amount في خزنة $branch';
  }

  @override
  String alertShortageSub(String cashier) {
    return 'شيفت $cashier';
  }

  @override
  String alertStockLow(int count) {
    return '$count أصناف في المخزن ستنتهي قريبًا';
  }

  @override
  String alertDevicesPending(int count) {
    return '$count جهاز جديد بانتظار موافقتك';
  }

  @override
  String alertDeviceOffline(String branch) {
    return 'جهاز $branch غير متصل';
  }

  @override
  String alertDeviceOfflineSub(String time) {
    return 'آخر مزامنة $time';
  }

  @override
  String get branchesNow => 'الفروع الآن';

  @override
  String get branchesNowHint => 'اضغط على فرع';

  @override
  String updatedAgo(String time) {
    return 'آخر تحديث منذ $time';
  }

  @override
  String get updatedNow => 'تم التحديث الآن';

  @override
  String timeSeconds(int n) {
    return '$n ثانية';
  }

  @override
  String timeMinutes(int n) {
    return '$n دقيقة';
  }

  @override
  String timeHours(int n) {
    return '$n ساعة';
  }

  @override
  String timeDays(int n) {
    return '$n يوم';
  }

  @override
  String get mockDataBadge => 'بيانات تجريبية';

  @override
  String get retry => 'إعادة المحاولة';

  @override
  String get comingSoon => 'قريبًا';

  @override
  String get emptyApprovals => 'لا توجد طلبات';

  @override
  String get signedOut => 'تم تسجيل الخروج';

  @override
  String get notifications => 'الإشعارات';

  @override
  String get switchBranch => 'اختر الفرع';

  @override
  String get cancel => 'إلغاء';

  @override
  String get offlineBanner => 'لا يوجد اتصال · تُعرض آخر بيانات محفوظة';

  @override
  String get todayLoadFailed => 'تعذّر تحميل بيانات اليوم';

  @override
  String approvalsWaiting(int count) {
    return '$count في الانتظار';
  }

  @override
  String get approvalsNone => 'لا توجد طلبات';

  @override
  String get approvalsSubtitle =>
      'الكاشير ينتظر ردك. الطلب يُلغى تلقائيًا بعد انتهاء المهلة.';

  @override
  String get actionApprove => 'موافقة';

  @override
  String get actionReject => 'رفض';

  @override
  String get toastApproved => 'تمت الموافقة وأُبلغ الكاشير';

  @override
  String get toastRejected => 'تم الرفض وأُبلغ الكاشير';

  @override
  String get toastAlreadyDecided => 'تم الرد على الطلب مسبقًا';

  @override
  String get toastExpired => 'انتهت مهلة الطلب';

  @override
  String get toastFailed => 'تعذر إرسال الرد';

  @override
  String get decidedToday => 'قرارات اليوم';

  @override
  String get statusApproved => 'وافقت';

  @override
  String get statusRejected => 'رفضت';

  @override
  String get statusExpired => 'انتهت المهلة';

  @override
  String get statusPending => 'بانتظار الرد';

  @override
  String get approvalsEmptyTitle => 'كل شيء على ما يرام';

  @override
  String get approvalsEmptySub => 'عندما يطلب الكاشير موافقة سيصلك إشعار.';

  @override
  String get typeDiscount => 'خصم أكبر من الحد';

  @override
  String get typeCancelPaid => 'إلغاء طلب مدفوع';

  @override
  String get typeRefund => 'استرجاع';

  @override
  String get typeOther => 'طلب موافقة';

  @override
  String get confirmBiometricTitle => 'تأكيد الطلب';

  @override
  String get confirmBiometricBody =>
      'الطلبات الكبيرة تُؤكَّد بالبصمة. تأكيد البصمة سيُضاف في تحديث قادم، وهذه الخطوة تأكيد يدوي مؤقت.';

  @override
  String get confirmAction => 'تأكيد';

  @override
  String minutesShort(int n) {
    return '$n دقيقة';
  }

  @override
  String secondsShort(int n) {
    return '$n ثانية';
  }

  @override
  String get reportNetSales => 'صافي المبيعات';

  @override
  String reportVsPrevious(String pct) {
    return '$pct% عن الفترة السابقة';
  }

  @override
  String get reportNoPrevious => 'لا توجد فترة سابقة للمقارنة';

  @override
  String get statProfit => 'الربح التقديري';

  @override
  String get statDiscounts => 'الخصومات';

  @override
  String get statRefunds => 'المرتجعات';

  @override
  String get statTax => 'الضريبة';

  @override
  String get notAvailable => 'غير متاح';

  @override
  String get grossToNet => 'من الإجمالي إلى الصافي';

  @override
  String get labelGross => 'الإجمالي';

  @override
  String get labelDiscounts => 'الخصومات';

  @override
  String get labelRefunds => 'المرتجعات';

  @override
  String get labelNet => 'الصافي';

  @override
  String get labelCost => 'التكلفة';

  @override
  String get labelTax => 'الضريبة';

  @override
  String get labelProfit => 'الربح التقديري';

  @override
  String get orderTypes => 'أنواع الطلبات';

  @override
  String get paymentMethods => 'طرق الدفع';

  @override
  String get branchCompare => 'مقارنة الفروع';

  @override
  String get sectionSales => 'المبيعات';

  @override
  String get sectionItems => 'الأصناف';

  @override
  String get sectionStaff => 'الموظفين';

  @override
  String get sectionHours => 'ساعات الذروة';

  @override
  String get periodDay => 'اليوم';

  @override
  String get periodWeek => 'الأسبوع';

  @override
  String get periodMonth => 'الشهر';

  @override
  String get exportAction => 'تصدير';

  @override
  String get orderTypeDineIn => 'صالة';

  @override
  String get orderTypeTakeaway => 'تيك أواي';

  @override
  String get orderTypeDelivery => 'دليفري';

  @override
  String get orderTypeApps => 'تطبيقات';

  @override
  String get payCash => 'كاش';

  @override
  String get payCard => 'بطاقة';

  @override
  String get payWallet => 'محافظ';

  @override
  String get currentPeriod => 'الحالي';

  @override
  String get previousPeriod => 'السابق';

  @override
  String get sortBestSelling => 'الأكثر مبيعًا';

  @override
  String get sortMostProfit => 'الأعلى ربحًا';

  @override
  String get sortLowestMargin => 'الأقل هامش';

  @override
  String get marginLabel => 'الهامش';

  @override
  String get itemQtyLabel => 'الكمية';

  @override
  String get staffDiscountsLabel => 'الخصومات';

  @override
  String get staffCancelsLabel => 'الإلغاءات';

  @override
  String get flagReview => 'أعلى من الطبيعي · راجع التنبيه';

  @override
  String get busiestTime => 'أزحم وقت';

  @override
  String get quietestTime => 'أهدأ وقت';

  @override
  String get heatmapHint => 'اضغط على مربع لمعرفة قيمته';

  @override
  String get noData => 'لا توجد بيانات';

  @override
  String menuHiddenCount(int count) {
    return '$count صنف مخفي';
  }

  @override
  String get menuAllAvailable => 'كل الأصناف متاحة';

  @override
  String get searchItemHint => 'ابحث عن صنف';

  @override
  String get menuAllCategories => 'الكل';

  @override
  String get editPriceTitle => 'تعديل السعر';

  @override
  String get priceError => 'أدخل سعرًا أكبر من صفر';

  @override
  String get saveAction => 'حفظ';

  @override
  String get priceLabel => 'السعر';

  @override
  String get menuSyncNote => 'أي تغيير يصل كل أجهزة الكاشير في ثوانٍ';

  @override
  String get toastItemHidden => 'الصنف أصبح غير متاح';

  @override
  String get toastItemShown => 'الصنف أصبح متاحًا';

  @override
  String get toastPriceSaved => 'تم حفظ السعر';

  @override
  String get menuEmpty => 'لا توجد أصناف مطابقة';

  @override
  String get shiftsTitle => 'الشيفتات والخزنة';

  @override
  String get shiftsOpen => 'مفتوحة';

  @override
  String get shiftsClosed => 'مقفولة اليوم';

  @override
  String shiftShortage(String amount) {
    return 'عجز $amount';
  }

  @override
  String shiftSurplus(String amount) {
    return 'زيادة $amount';
  }

  @override
  String get shiftMatch => 'مطابق';

  @override
  String get withinTolerance => 'في حدود المسموح';

  @override
  String get shiftExpected => 'المتوقع';

  @override
  String get shiftCounted => 'المعدود';

  @override
  String get shiftCashIn => 'رصيد البداية';

  @override
  String get shiftCashSales => 'مبيعات كاش';

  @override
  String get shiftCashOut => 'المصروفات';

  @override
  String get shiftOrders => 'عدد الطلبات';

  @override
  String get actionApproveShift => 'اعتمد الشيفت';

  @override
  String get actionRequestExplanation => 'اطلب تفسير';

  @override
  String get actionRequestClose => 'اطلب قفل الشيفت';

  @override
  String get toastShiftApproved => 'تم اعتماد الشيفت';

  @override
  String get toastExplanationSent => 'تم إرسال الطلب للكاشير';

  @override
  String get toastCloseRequested => 'تم إرسال طلب القفل';

  @override
  String get shiftApproveTitle => 'اعتماد الشيفت؟';

  @override
  String get shiftApproveBody => 'سيتم اعتماد العجز أو المطابقة كما هي.';

  @override
  String get shiftCloseTitle => 'طلب قفل الشيفت؟';

  @override
  String get shiftCloseBody => 'سيصل طلب للكاشير لقفل الشيفت.';

  @override
  String get shiftsEmpty => 'لا توجد شيفتات اليوم';

  @override
  String get staffTitle => 'الموظفين';

  @override
  String get staffAdd => 'إضافة موظف';

  @override
  String get staffSearchHint => 'ابحث بالاسم';

  @override
  String get staffDeactivateTitle => 'إيقاف الموظف؟';

  @override
  String get staffDeactivateBody =>
      'سيتم إخراجه من كل الأجهزة وإغلاق رمزه فورًا.';

  @override
  String get staffActive => 'نشط';

  @override
  String get staffInactive => 'موقوف';

  @override
  String get staffLoginCode => 'كود الدخول';

  @override
  String staffCodeTitle(String name) {
    return 'كود دخول $name';
  }

  @override
  String get copyAction => 'نسخ';

  @override
  String get toastCopied => 'تم النسخ';

  @override
  String get staffAddTitle => 'موظف جديد';

  @override
  String get fieldName => 'الاسم';

  @override
  String get fieldMobile => 'الموبايل';

  @override
  String get mobileError => 'أدخل رقمًا صحيحًا يبدأ بـ 01';

  @override
  String get roleLabel => 'الوظيفة';

  @override
  String get branchLabel => 'الفرع';

  @override
  String get toastStaffAdded => 'تمت إضافة الموظف';

  @override
  String get toastStaffActive => 'تم تفعيل الموظف';

  @override
  String get toastStaffInactive => 'تم إيقاف الموظف';

  @override
  String codeValidFor(String time) {
    return 'صالح لمدة $time';
  }

  @override
  String get staffEmpty => 'لا يوجد موظفون مطابقون';

  @override
  String get roleCashier => 'كاشير';

  @override
  String get roleWaiter => 'ويتر';

  @override
  String get roleManager => 'مدير فرع';

  @override
  String get devicesTitle => 'الأجهزة';

  @override
  String devicesPlan(int used, int limit) {
    return 'أجهزة الباقة $used من $limit';
  }

  @override
  String get devicesPending => 'بانتظار موافقتك';

  @override
  String get devicesList => 'الأجهزة المسجلة';

  @override
  String get devicesAdd => 'إضافة جهاز';

  @override
  String get addByCode => 'كود تفعيل';

  @override
  String get addByQr => 'مسح QR';

  @override
  String get deviceApprove => 'موافقة';

  @override
  String get deviceDecline => 'رفض';

  @override
  String get deviceSync => 'مزامنة';

  @override
  String get deviceSuspend => 'إيقاف';

  @override
  String get deviceResume => 'تفعيل';

  @override
  String get deviceOffline => 'غير متصل';

  @override
  String get deviceOnline => 'متصل';

  @override
  String deviceLastSync(String time) {
    return 'آخر مزامنة $time';
  }

  @override
  String devicePendingOrders(int count) {
    return '$count طلبات معلقة';
  }

  @override
  String get deviceSuspendTitle => 'إيقاف الجهاز؟';

  @override
  String get deviceSuspendBody =>
      'هيتقفل ومش هيقدر يستقبل طلبات لحد ما ترجّعه.';

  @override
  String get activationCodeTitle => 'كود تفعيل جهاز';

  @override
  String get planLimitReached => 'وصلت لحد أجهزة الباقة';

  @override
  String get shareAction => 'مشاركة';

  @override
  String get devicesEmpty => 'لا توجد أجهزة';

  @override
  String get fieldEmail => 'البريد الإلكتروني';

  @override
  String get emailError => 'أدخل بريدًا إلكترونيًا صحيحًا';

  @override
  String get fieldPassword => 'كلمة المرور';

  @override
  String get passwordHint => '8 أحرف على الأقل';

  @override
  String get passwordError => 'كلمة المرور 8 أحرف على الأقل';

  @override
  String get settingsTitle => 'الإعدادات';

  @override
  String get settingsApprovals => 'الموافقات';

  @override
  String get settingsCash => 'الخزنة';

  @override
  String get settingsNotifications => 'التنبيهات';

  @override
  String get settingsRestaurant => 'المطعم والفروع';

  @override
  String get settingsSecurity => 'الأمان والمديرين';

  @override
  String get settingsLook => 'الشكل واللغة';

  @override
  String get discountThreshold => 'حد الخصم الذي يحتاج موافقة';

  @override
  String get waitMinutes => 'مهلة الرد';

  @override
  String get cancelNeedsApproval => 'إلغاء المدفوع يحتاج موافقة';

  @override
  String get refundNeedsApproval => 'الاسترجاع يحتاج موافقة';

  @override
  String get biometricForBig => 'البصمة للموافقات الكبيرة';

  @override
  String get shortageTolerance => 'العجز المسموح';

  @override
  String get blindCount => 'العدّ الأعمى';

  @override
  String get forceDayClose => 'قفل اليوم الإجباري';

  @override
  String get notifShortage => 'عجز الخزنة';

  @override
  String get notifFraud => 'التلاعب';

  @override
  String get notifDeviceOffline => 'جهاز غير متصل';

  @override
  String get notifStock => 'المخزون';

  @override
  String get notifDailyReport => 'تقرير آخر اليوم';

  @override
  String get quietHours => 'وقت الهدوء';

  @override
  String get unsavedTitle => 'تجاهل التغييرات؟';

  @override
  String get unsavedBody => 'هناك تغييرات لم تُحفظ.';

  @override
  String get discard => 'تجاهل';

  @override
  String get savedToDevices => 'تم الحفظ ووصل للأجهزة';

  @override
  String get settingsLoadFailed => 'تعذّر تحميل الإعدادات';

  @override
  String get scanQrTitle => 'مسح رمز الجهاز';

  @override
  String get scanQrHint => 'وجّه الكاميرا نحو الرمز الظاهر على شاشة الكاشير';

  @override
  String get scanQrInvalid => 'هذا الرمز ليس رمز جهاز iCodet';

  @override
  String get scanQrFound => 'تم العثور على الجهاز';

  @override
  String get cameraDenied => 'التطبيق محتاج إذن الكاميرا عشان يمسح الرمز.';

  @override
  String get openSettings => 'افتح إعدادات الموبايل';

  @override
  String get pairDeviceTitle => 'إضافة الجهاز';

  @override
  String get pairDeviceName => 'اسم الجهاز';

  @override
  String get pairAction => 'إضافة الجهاز';

  @override
  String get toastDeviceAdded => 'تمت إضافة الجهاز';

  @override
  String get pairCameraRequired => 'الكاميرا مش متاحة';

  @override
  String get rsTabInfo => 'بيانات المطعم';

  @override
  String get rsTabTax => 'الضرائب';

  @override
  String get rsTabReceipt => 'الإيصال';

  @override
  String get rsTabBranches => 'الفروع';

  @override
  String get rsName => 'اسم المطعم';

  @override
  String get rsAddress => 'العنوان';

  @override
  String get rsPhone => 'الهاتف';

  @override
  String get rsEmail => 'البريد الإلكتروني';

  @override
  String get rsTimezone => 'المنطقة الزمنية';

  @override
  String get rsDateFormat => 'صيغة التاريخ';

  @override
  String get rsTimeFormat => 'صيغة الوقت';

  @override
  String get rsShowVeg => 'إظهار أيقونة نباتي';

  @override
  String get rsShowHalal => 'إظهار أيقونة حلال';

  @override
  String get rsTaxMode => 'طريقة حساب الضريبة';

  @override
  String get rsTaxModeInclusive => 'السعر شامل الضريبة';

  @override
  String get rsTaxModeExclusive => 'الضريبة تُضاف على السعر';

  @override
  String get rsTaxInclusive => 'الأسعار شاملة الضريبة';

  @override
  String get rsIncludeCharges => 'إدخال رسوم الخدمة في وعاء الضريبة';

  @override
  String get rsTaxPercent => 'نسبة الضريبة';

  @override
  String get rsServicePercent => 'نسبة رسوم الخدمة';

  @override
  String get rsReadOnly => 'القيم دي للعرض فقط، بتتعدل من لوحة الويب.';

  @override
  String get rsFooter => 'نص أسفل الإيصال';

  @override
  String get rsLanguages => 'لغات الإيصال';

  @override
  String get rsQr => 'كود QR على الإيصال';

  @override
  String get rsExtras => 'إضافات الإيصال';

  @override
  String get branchesEmpty => 'لا توجد فروع';

  @override
  String get rsQrNone => 'بدون';

  @override
  String get rsQrMenu => 'المنيو';

  @override
  String get rsQrPayment => 'الدفع';

  @override
  String get licenseTitle => 'الاشتراك';

  @override
  String get licenseStateActive => 'نشط';

  @override
  String get licenseStateExpiring => 'ينتهي قريبًا';

  @override
  String get licenseStateGrace => 'فترة سماح';

  @override
  String get licenseStateLocked => 'موقوف';

  @override
  String get licenseLockedAccount => 'الحساب موقوف، تواصل مع الدعم.';

  @override
  String get licenseLockedPlan => 'الاشتراك انتهى، جدد من لوحة التحكم.';

  @override
  String get licenseMonthly => 'باقة شهرية';

  @override
  String get licenseYearly => 'باقة سنوية';

  @override
  String get licenseExpires => 'ينتهي في';

  @override
  String get licenseNoExpiry => 'بلا تاريخ انتهاء';

  @override
  String get licenseEndsToday => 'ينتهي النهاردة';

  @override
  String licenseDaysLeft(int days) {
    return 'باقي $days يوم';
  }

  @override
  String licenseDaysOverdue(int days) {
    return 'متأخر $days يوم';
  }

  @override
  String licenseGrace(int days) {
    return 'فترة سماح $days يوم';
  }

  @override
  String get licenseGraceBody =>
      'الاشتراك في فترة السماح، جدد قبل ما الحساب يتوقف.';

  @override
  String get licenseUsage => 'الاستخدام';

  @override
  String get licenseBranches => 'الفروع';

  @override
  String get licenseDevices => 'الأجهزة';

  @override
  String get licenseStaff => 'الموظفين';

  @override
  String get licenseNoLimit => 'بلا حد';

  @override
  String get licenseMode => 'وضع التشغيل';

  @override
  String get licenseModeOnline => 'أونلاين';

  @override
  String get licenseModeOffline => 'أوفلاين';

  @override
  String get licensePos => 'نقاط البيع';

  @override
  String get licensePosOn => 'مفعّلة';

  @override
  String get licensePosOff => 'موقوفة';

  @override
  String get licenseRestaurantStatus => 'حالة المطعم';

  @override
  String get licenseRenew =>
      'التجديد بيتم من لوحة التحكم على الويب، مش من التطبيق.';

  @override
  String get branchEditTitle => 'تعديل الفرع';

  @override
  String get branchNameLabel => 'اسم الفرع';

  @override
  String get branchAddressLabel => 'العنوان';

  @override
  String get branchCrLabel => 'السجل التجاري';

  @override
  String get branchVatLabel => 'الرقم الضريبي';

  @override
  String get branchEditCurrent => 'تعديل';

  @override
  String get branchCurrent => 'الفرع الحالي';

  @override
  String get widgetTitle => 'ودجت الشاشة الرئيسية';

  @override
  String get widgetSalesLabel => 'صافي مبيعات اليوم';

  @override
  String widgetOrders(int count) {
    return '$count طلب';
  }

  @override
  String get widgetAdd => 'أضف الودجت للشاشة الرئيسية';

  @override
  String get widgetHint =>
      'الودجت بيعرض مبيعات اليوم، وبيتحدث كل ما تفتح التطبيق.';

  @override
  String get approvalsLoadFailed => 'تعذّر تحميل الموافقات';

  @override
  String get alertsTitle => 'الإشعارات';

  @override
  String alertsUnread(int count) {
    return '$count جديد';
  }

  @override
  String get alertsEmpty => 'مفيش إشعارات جديدة';

  @override
  String get alertsEmptyHint =>
      'أي موافقة أو تنبيه مهم هيظهر هنا وفي شريط الإشعارات.';

  @override
  String get alertsLoadFailed => 'تعذّر تحميل الإشعارات';

  @override
  String get alertsPreviewTitle => 'شكل الإشعار';

  @override
  String get alertsPreviewNotifTitle => 'طلب موافقة · خصم 15%';

  @override
  String get alertsPreviewNotifBody =>
      'سارة أحمد طلبت خصم 15% على فاتورة 420 ج.م';

  @override
  String get alertsPreviewBranch => 'فرع المعادي';

  @override
  String get alertsPreviewHint =>
      'الإشعار بييجي فورًا في شريط الإشعارات، وبيفضل في مكانه لحد ما تقرر — ولو وافقت أو رفضت من جواه بيتحدث بالنتيجة.';

  @override
  String statBusyTablesValue(int busy, int total) {
    return '$busy من $total';
  }

  @override
  String get menuLoadFailed => 'تعذّر تحميل المنيو';

  @override
  String get staffLoadFailed => 'تعذّر تحميل الموظفين';

  @override
  String get devicesLoadFailed => 'تعذّر تحميل الأجهزة';

  @override
  String get shiftsLoadFailed => 'تعذّر تحميل الشيفتات';

  @override
  String get reportsLoadFailed => 'تعذّر تحميل التقرير';
}
