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
  String forecastEndOfDay(String amount) {
    return 'متوقع تقفل على $amount';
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
    return 'أجهزة الباقة $used/$limit';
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
}
