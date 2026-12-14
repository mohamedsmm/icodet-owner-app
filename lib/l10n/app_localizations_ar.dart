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
}
