import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations;
import 'package:intl/intl.dart' as intl;

import 'app_localizations_ar.dart';
import 'app_localizations_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppL10n
/// returned by `AppL10n.of(context)`.
///
/// Applications need to include `AppL10n.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppL10n.localizationsDelegates,
///   supportedLocales: AppL10n.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppL10n.supportedLocales
/// property.
abstract class AppL10n {
  AppL10n(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppL10n of(BuildContext context) {
    return Localizations.of<AppL10n>(context, AppL10n)!;
  }

  static const LocalizationsDelegate<AppL10n> delegate = _AppL10nDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegates.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        ...GlobalMaterialLocalizations.delegates,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('ar'),
    Locale('en'),
  ];

  /// No description provided for @appName.
  ///
  /// In ar, this message translates to:
  /// **'iCodet Owner'**
  String get appName;

  /// No description provided for @brandName.
  ///
  /// In ar, this message translates to:
  /// **'iCodet'**
  String get brandName;

  /// No description provided for @loginTitle.
  ///
  /// In ar, this message translates to:
  /// **'تسجيل الدخول'**
  String get loginTitle;

  /// No description provided for @loginSubtitle.
  ///
  /// In ar, this message translates to:
  /// **'بحساب المطعم على iCodet POS'**
  String get loginSubtitle;

  /// No description provided for @identifierLabel.
  ///
  /// In ar, this message translates to:
  /// **'رقم الموبايل أو البريد الإلكتروني'**
  String get identifierLabel;

  /// No description provided for @identifierHint.
  ///
  /// In ar, this message translates to:
  /// **'01xxxxxxxxx أو name@example.com'**
  String get identifierHint;

  /// No description provided for @passwordLabel.
  ///
  /// In ar, this message translates to:
  /// **'كلمة المرور'**
  String get passwordLabel;

  /// No description provided for @loginAction.
  ///
  /// In ar, this message translates to:
  /// **'دخول'**
  String get loginAction;

  /// No description provided for @loginDemo.
  ///
  /// In ar, this message translates to:
  /// **'تجربة ببيانات تجريبية'**
  String get loginDemo;

  /// No description provided for @errInvalidCredentials.
  ///
  /// In ar, this message translates to:
  /// **'بيانات الدخول غير صحيحة'**
  String get errInvalidCredentials;

  /// No description provided for @errNetwork.
  ///
  /// In ar, this message translates to:
  /// **'لا يوجد اتصال بالإنترنت'**
  String get errNetwork;

  /// No description provided for @errGeneric.
  ///
  /// In ar, this message translates to:
  /// **'حدث خطأ. حاول مرة أخرى'**
  String get errGeneric;

  /// No description provided for @errIdentifierRequired.
  ///
  /// In ar, this message translates to:
  /// **'أدخل رقم الموبايل أو البريد الإلكتروني'**
  String get errIdentifierRequired;

  /// No description provided for @errPasswordRequired.
  ///
  /// In ar, this message translates to:
  /// **'أدخل كلمة المرور'**
  String get errPasswordRequired;

  /// No description provided for @greetingMorning.
  ///
  /// In ar, this message translates to:
  /// **'صباح الخير، {name}'**
  String greetingMorning(String name);

  /// No description provided for @greetingAfternoon.
  ///
  /// In ar, this message translates to:
  /// **'مساء الخير، {name}'**
  String greetingAfternoon(String name);

  /// No description provided for @greetingEvening.
  ///
  /// In ar, this message translates to:
  /// **'مساء الخير، {name}'**
  String greetingEvening(String name);

  /// No description provided for @tabToday.
  ///
  /// In ar, this message translates to:
  /// **'اليوم'**
  String get tabToday;

  /// No description provided for @tabApprovals.
  ///
  /// In ar, this message translates to:
  /// **'الموافقات'**
  String get tabApprovals;

  /// No description provided for @tabReports.
  ///
  /// In ar, this message translates to:
  /// **'التقارير'**
  String get tabReports;

  /// No description provided for @tabMenu.
  ///
  /// In ar, this message translates to:
  /// **'المنيو'**
  String get tabMenu;

  /// No description provided for @tabMore.
  ///
  /// In ar, this message translates to:
  /// **'المزيد'**
  String get tabMore;

  /// No description provided for @allBranches.
  ///
  /// In ar, this message translates to:
  /// **'كل الفروع'**
  String get allBranches;

  /// No description provided for @liveSales.
  ///
  /// In ar, this message translates to:
  /// **'مبيعات اليوم · مباشر'**
  String get liveSales;

  /// No description provided for @deltaVsYesterday.
  ///
  /// In ar, this message translates to:
  /// **'{pct}% عن أمس'**
  String deltaVsYesterday(String pct);

  /// No description provided for @sameWeekdayAvg.
  ///
  /// In ar, this message translates to:
  /// **'متوسط آخر 4 أيام زي النهاردة: {amount}'**
  String sameWeekdayAvg(String amount);

  /// No description provided for @statOrders.
  ///
  /// In ar, this message translates to:
  /// **'الطلبات'**
  String get statOrders;

  /// No description provided for @statAvgTicket.
  ///
  /// In ar, this message translates to:
  /// **'متوسط الفاتورة'**
  String get statAvgTicket;

  /// No description provided for @statBusyTables.
  ///
  /// In ar, this message translates to:
  /// **'طاولات مشغولة'**
  String get statBusyTables;

  /// No description provided for @currency.
  ///
  /// In ar, this message translates to:
  /// **'ج.م'**
  String get currency;

  /// No description provided for @alertPendingApprovals.
  ///
  /// In ar, this message translates to:
  /// **'{count} طلبات بانتظار ردك'**
  String alertPendingApprovals(int count);

  /// No description provided for @alertPendingSub.
  ///
  /// In ar, this message translates to:
  /// **'الكاشير ينتظر · أقربها تنتهي بعد {time}'**
  String alertPendingSub(String time);

  /// No description provided for @alertFraud.
  ///
  /// In ar, this message translates to:
  /// **'{count} تنبيه تلاعب بحاجة لمراجعة'**
  String alertFraud(int count);

  /// No description provided for @alertShortage.
  ///
  /// In ar, this message translates to:
  /// **'عجز {amount} في خزنة {branch}'**
  String alertShortage(String amount, String branch);

  /// No description provided for @alertShortageSub.
  ///
  /// In ar, this message translates to:
  /// **'شيفت {cashier}'**
  String alertShortageSub(String cashier);

  /// No description provided for @alertStockLow.
  ///
  /// In ar, this message translates to:
  /// **'{count} أصناف في المخزن ستنتهي قريبًا'**
  String alertStockLow(int count);

  /// No description provided for @alertDevicesPending.
  ///
  /// In ar, this message translates to:
  /// **'{count} جهاز جديد بانتظار موافقتك'**
  String alertDevicesPending(int count);

  /// No description provided for @alertDeviceOffline.
  ///
  /// In ar, this message translates to:
  /// **'جهاز {branch} غير متصل'**
  String alertDeviceOffline(String branch);

  /// No description provided for @alertDeviceOfflineSub.
  ///
  /// In ar, this message translates to:
  /// **'آخر مزامنة {time}'**
  String alertDeviceOfflineSub(String time);

  /// No description provided for @branchesNow.
  ///
  /// In ar, this message translates to:
  /// **'الفروع الآن'**
  String get branchesNow;

  /// No description provided for @branchesNowHint.
  ///
  /// In ar, this message translates to:
  /// **'اضغط على فرع'**
  String get branchesNowHint;

  /// No description provided for @updatedAgo.
  ///
  /// In ar, this message translates to:
  /// **'آخر تحديث منذ {time}'**
  String updatedAgo(String time);

  /// No description provided for @updatedNow.
  ///
  /// In ar, this message translates to:
  /// **'تم التحديث الآن'**
  String get updatedNow;

  /// No description provided for @timeSeconds.
  ///
  /// In ar, this message translates to:
  /// **'{n} ثانية'**
  String timeSeconds(int n);

  /// No description provided for @timeMinutes.
  ///
  /// In ar, this message translates to:
  /// **'{n} دقيقة'**
  String timeMinutes(int n);

  /// No description provided for @timeHours.
  ///
  /// In ar, this message translates to:
  /// **'{n} ساعة'**
  String timeHours(int n);

  /// No description provided for @timeDays.
  ///
  /// In ar, this message translates to:
  /// **'{n} يوم'**
  String timeDays(int n);

  /// No description provided for @mockDataBadge.
  ///
  /// In ar, this message translates to:
  /// **'بيانات تجريبية'**
  String get mockDataBadge;

  /// No description provided for @retry.
  ///
  /// In ar, this message translates to:
  /// **'إعادة المحاولة'**
  String get retry;

  /// No description provided for @comingSoon.
  ///
  /// In ar, this message translates to:
  /// **'قريبًا'**
  String get comingSoon;

  /// No description provided for @emptyApprovals.
  ///
  /// In ar, this message translates to:
  /// **'لا توجد طلبات'**
  String get emptyApprovals;

  /// No description provided for @signedOut.
  ///
  /// In ar, this message translates to:
  /// **'تم تسجيل الخروج'**
  String get signedOut;

  /// No description provided for @notifications.
  ///
  /// In ar, this message translates to:
  /// **'الإشعارات'**
  String get notifications;

  /// No description provided for @switchBranch.
  ///
  /// In ar, this message translates to:
  /// **'اختر الفرع'**
  String get switchBranch;

  /// No description provided for @cancel.
  ///
  /// In ar, this message translates to:
  /// **'إلغاء'**
  String get cancel;

  /// No description provided for @offlineBanner.
  ///
  /// In ar, this message translates to:
  /// **'لا يوجد اتصال · تُعرض آخر بيانات محفوظة'**
  String get offlineBanner;

  /// No description provided for @todayLoadFailed.
  ///
  /// In ar, this message translates to:
  /// **'تعذّر تحميل بيانات اليوم'**
  String get todayLoadFailed;

  /// No description provided for @approvalsWaiting.
  ///
  /// In ar, this message translates to:
  /// **'{count} في الانتظار'**
  String approvalsWaiting(int count);

  /// No description provided for @approvalsNone.
  ///
  /// In ar, this message translates to:
  /// **'لا توجد طلبات'**
  String get approvalsNone;

  /// No description provided for @approvalsSubtitle.
  ///
  /// In ar, this message translates to:
  /// **'الكاشير ينتظر ردك. الطلب يُلغى تلقائيًا بعد انتهاء المهلة.'**
  String get approvalsSubtitle;

  /// No description provided for @actionApprove.
  ///
  /// In ar, this message translates to:
  /// **'موافقة'**
  String get actionApprove;

  /// No description provided for @actionReject.
  ///
  /// In ar, this message translates to:
  /// **'رفض'**
  String get actionReject;

  /// No description provided for @toastApproved.
  ///
  /// In ar, this message translates to:
  /// **'تمت الموافقة وأُبلغ الكاشير'**
  String get toastApproved;

  /// No description provided for @toastRejected.
  ///
  /// In ar, this message translates to:
  /// **'تم الرفض وأُبلغ الكاشير'**
  String get toastRejected;

  /// No description provided for @toastAlreadyDecided.
  ///
  /// In ar, this message translates to:
  /// **'تم الرد على الطلب مسبقًا'**
  String get toastAlreadyDecided;

  /// No description provided for @toastExpired.
  ///
  /// In ar, this message translates to:
  /// **'انتهت مهلة الطلب'**
  String get toastExpired;

  /// No description provided for @toastFailed.
  ///
  /// In ar, this message translates to:
  /// **'تعذر إرسال الرد'**
  String get toastFailed;

  /// No description provided for @decidedToday.
  ///
  /// In ar, this message translates to:
  /// **'قرارات اليوم'**
  String get decidedToday;

  /// No description provided for @statusApproved.
  ///
  /// In ar, this message translates to:
  /// **'وافقت'**
  String get statusApproved;

  /// No description provided for @statusRejected.
  ///
  /// In ar, this message translates to:
  /// **'رفضت'**
  String get statusRejected;

  /// No description provided for @statusExpired.
  ///
  /// In ar, this message translates to:
  /// **'انتهت المهلة'**
  String get statusExpired;

  /// No description provided for @statusPending.
  ///
  /// In ar, this message translates to:
  /// **'بانتظار الرد'**
  String get statusPending;

  /// No description provided for @approvalsEmptyTitle.
  ///
  /// In ar, this message translates to:
  /// **'كل شيء على ما يرام'**
  String get approvalsEmptyTitle;

  /// No description provided for @approvalsEmptySub.
  ///
  /// In ar, this message translates to:
  /// **'عندما يطلب الكاشير موافقة سيصلك إشعار.'**
  String get approvalsEmptySub;

  /// No description provided for @typeDiscount.
  ///
  /// In ar, this message translates to:
  /// **'خصم أكبر من الحد'**
  String get typeDiscount;

  /// No description provided for @typeCancelPaid.
  ///
  /// In ar, this message translates to:
  /// **'إلغاء طلب مدفوع'**
  String get typeCancelPaid;

  /// No description provided for @typeRefund.
  ///
  /// In ar, this message translates to:
  /// **'استرجاع'**
  String get typeRefund;

  /// No description provided for @typeOther.
  ///
  /// In ar, this message translates to:
  /// **'طلب موافقة'**
  String get typeOther;

  /// No description provided for @confirmBiometricTitle.
  ///
  /// In ar, this message translates to:
  /// **'تأكيد الطلب'**
  String get confirmBiometricTitle;

  /// No description provided for @confirmBiometricBody.
  ///
  /// In ar, this message translates to:
  /// **'الطلبات الكبيرة تُؤكَّد بالبصمة. تأكيد البصمة سيُضاف في تحديث قادم، وهذه الخطوة تأكيد يدوي مؤقت.'**
  String get confirmBiometricBody;

  /// No description provided for @confirmAction.
  ///
  /// In ar, this message translates to:
  /// **'تأكيد'**
  String get confirmAction;

  /// No description provided for @minutesShort.
  ///
  /// In ar, this message translates to:
  /// **'{n} دقيقة'**
  String minutesShort(int n);

  /// No description provided for @secondsShort.
  ///
  /// In ar, this message translates to:
  /// **'{n} ثانية'**
  String secondsShort(int n);

  /// No description provided for @reportNetSales.
  ///
  /// In ar, this message translates to:
  /// **'صافي المبيعات'**
  String get reportNetSales;

  /// No description provided for @reportVsPrevious.
  ///
  /// In ar, this message translates to:
  /// **'{pct}% عن الفترة السابقة'**
  String reportVsPrevious(String pct);

  /// No description provided for @reportNoPrevious.
  ///
  /// In ar, this message translates to:
  /// **'لا توجد فترة سابقة للمقارنة'**
  String get reportNoPrevious;

  /// No description provided for @statProfit.
  ///
  /// In ar, this message translates to:
  /// **'الربح التقديري'**
  String get statProfit;

  /// No description provided for @statDiscounts.
  ///
  /// In ar, this message translates to:
  /// **'الخصومات'**
  String get statDiscounts;

  /// No description provided for @statRefunds.
  ///
  /// In ar, this message translates to:
  /// **'المرتجعات'**
  String get statRefunds;

  /// No description provided for @statTax.
  ///
  /// In ar, this message translates to:
  /// **'الضريبة'**
  String get statTax;

  /// No description provided for @notAvailable.
  ///
  /// In ar, this message translates to:
  /// **'غير متاح'**
  String get notAvailable;

  /// No description provided for @grossToNet.
  ///
  /// In ar, this message translates to:
  /// **'من الإجمالي إلى الصافي'**
  String get grossToNet;

  /// No description provided for @labelGross.
  ///
  /// In ar, this message translates to:
  /// **'الإجمالي'**
  String get labelGross;

  /// No description provided for @labelDiscounts.
  ///
  /// In ar, this message translates to:
  /// **'الخصومات'**
  String get labelDiscounts;

  /// No description provided for @labelRefunds.
  ///
  /// In ar, this message translates to:
  /// **'المرتجعات'**
  String get labelRefunds;

  /// No description provided for @labelNet.
  ///
  /// In ar, this message translates to:
  /// **'الصافي'**
  String get labelNet;

  /// No description provided for @labelCost.
  ///
  /// In ar, this message translates to:
  /// **'التكلفة'**
  String get labelCost;

  /// No description provided for @labelTax.
  ///
  /// In ar, this message translates to:
  /// **'الضريبة'**
  String get labelTax;

  /// No description provided for @labelProfit.
  ///
  /// In ar, this message translates to:
  /// **'الربح التقديري'**
  String get labelProfit;

  /// No description provided for @orderTypes.
  ///
  /// In ar, this message translates to:
  /// **'أنواع الطلبات'**
  String get orderTypes;

  /// No description provided for @paymentMethods.
  ///
  /// In ar, this message translates to:
  /// **'طرق الدفع'**
  String get paymentMethods;

  /// No description provided for @branchCompare.
  ///
  /// In ar, this message translates to:
  /// **'مقارنة الفروع'**
  String get branchCompare;

  /// No description provided for @sectionSales.
  ///
  /// In ar, this message translates to:
  /// **'المبيعات'**
  String get sectionSales;

  /// No description provided for @sectionItems.
  ///
  /// In ar, this message translates to:
  /// **'الأصناف'**
  String get sectionItems;

  /// No description provided for @sectionStaff.
  ///
  /// In ar, this message translates to:
  /// **'الموظفين'**
  String get sectionStaff;

  /// No description provided for @sectionHours.
  ///
  /// In ar, this message translates to:
  /// **'ساعات الذروة'**
  String get sectionHours;

  /// No description provided for @periodDay.
  ///
  /// In ar, this message translates to:
  /// **'اليوم'**
  String get periodDay;

  /// No description provided for @periodWeek.
  ///
  /// In ar, this message translates to:
  /// **'الأسبوع'**
  String get periodWeek;

  /// No description provided for @periodMonth.
  ///
  /// In ar, this message translates to:
  /// **'الشهر'**
  String get periodMonth;

  /// No description provided for @exportAction.
  ///
  /// In ar, this message translates to:
  /// **'تصدير'**
  String get exportAction;

  /// No description provided for @orderTypeDineIn.
  ///
  /// In ar, this message translates to:
  /// **'صالة'**
  String get orderTypeDineIn;

  /// No description provided for @orderTypeTakeaway.
  ///
  /// In ar, this message translates to:
  /// **'تيك أواي'**
  String get orderTypeTakeaway;

  /// No description provided for @orderTypeDelivery.
  ///
  /// In ar, this message translates to:
  /// **'دليفري'**
  String get orderTypeDelivery;

  /// No description provided for @orderTypeApps.
  ///
  /// In ar, this message translates to:
  /// **'تطبيقات'**
  String get orderTypeApps;

  /// No description provided for @payCash.
  ///
  /// In ar, this message translates to:
  /// **'كاش'**
  String get payCash;

  /// No description provided for @payCard.
  ///
  /// In ar, this message translates to:
  /// **'بطاقة'**
  String get payCard;

  /// No description provided for @payWallet.
  ///
  /// In ar, this message translates to:
  /// **'محافظ'**
  String get payWallet;

  /// No description provided for @currentPeriod.
  ///
  /// In ar, this message translates to:
  /// **'الحالي'**
  String get currentPeriod;

  /// No description provided for @previousPeriod.
  ///
  /// In ar, this message translates to:
  /// **'السابق'**
  String get previousPeriod;

  /// No description provided for @sortBestSelling.
  ///
  /// In ar, this message translates to:
  /// **'الأكثر مبيعًا'**
  String get sortBestSelling;

  /// No description provided for @sortMostProfit.
  ///
  /// In ar, this message translates to:
  /// **'الأعلى ربحًا'**
  String get sortMostProfit;

  /// No description provided for @sortLowestMargin.
  ///
  /// In ar, this message translates to:
  /// **'الأقل هامش'**
  String get sortLowestMargin;

  /// No description provided for @marginLabel.
  ///
  /// In ar, this message translates to:
  /// **'الهامش'**
  String get marginLabel;

  /// No description provided for @itemQtyLabel.
  ///
  /// In ar, this message translates to:
  /// **'الكمية'**
  String get itemQtyLabel;

  /// No description provided for @staffDiscountsLabel.
  ///
  /// In ar, this message translates to:
  /// **'الخصومات'**
  String get staffDiscountsLabel;

  /// No description provided for @staffCancelsLabel.
  ///
  /// In ar, this message translates to:
  /// **'الإلغاءات'**
  String get staffCancelsLabel;

  /// No description provided for @flagReview.
  ///
  /// In ar, this message translates to:
  /// **'أعلى من الطبيعي · راجع التنبيه'**
  String get flagReview;

  /// No description provided for @busiestTime.
  ///
  /// In ar, this message translates to:
  /// **'أزحم وقت'**
  String get busiestTime;

  /// No description provided for @quietestTime.
  ///
  /// In ar, this message translates to:
  /// **'أهدأ وقت'**
  String get quietestTime;

  /// No description provided for @heatmapHint.
  ///
  /// In ar, this message translates to:
  /// **'اضغط على مربع لمعرفة قيمته'**
  String get heatmapHint;

  /// No description provided for @noData.
  ///
  /// In ar, this message translates to:
  /// **'لا توجد بيانات'**
  String get noData;

  /// No description provided for @menuHiddenCount.
  ///
  /// In ar, this message translates to:
  /// **'{count} صنف مخفي'**
  String menuHiddenCount(int count);

  /// No description provided for @menuAllAvailable.
  ///
  /// In ar, this message translates to:
  /// **'كل الأصناف متاحة'**
  String get menuAllAvailable;

  /// No description provided for @searchItemHint.
  ///
  /// In ar, this message translates to:
  /// **'ابحث عن صنف'**
  String get searchItemHint;

  /// No description provided for @menuAllCategories.
  ///
  /// In ar, this message translates to:
  /// **'الكل'**
  String get menuAllCategories;

  /// No description provided for @editPriceTitle.
  ///
  /// In ar, this message translates to:
  /// **'تعديل السعر'**
  String get editPriceTitle;

  /// No description provided for @priceError.
  ///
  /// In ar, this message translates to:
  /// **'أدخل سعرًا أكبر من صفر'**
  String get priceError;

  /// No description provided for @saveAction.
  ///
  /// In ar, this message translates to:
  /// **'حفظ'**
  String get saveAction;

  /// No description provided for @priceLabel.
  ///
  /// In ar, this message translates to:
  /// **'السعر'**
  String get priceLabel;

  /// No description provided for @menuSyncNote.
  ///
  /// In ar, this message translates to:
  /// **'أي تغيير يصل كل أجهزة الكاشير في ثوانٍ'**
  String get menuSyncNote;

  /// No description provided for @toastItemHidden.
  ///
  /// In ar, this message translates to:
  /// **'الصنف أصبح غير متاح'**
  String get toastItemHidden;

  /// No description provided for @toastItemShown.
  ///
  /// In ar, this message translates to:
  /// **'الصنف أصبح متاحًا'**
  String get toastItemShown;

  /// No description provided for @toastPriceSaved.
  ///
  /// In ar, this message translates to:
  /// **'تم حفظ السعر'**
  String get toastPriceSaved;

  /// No description provided for @menuEmpty.
  ///
  /// In ar, this message translates to:
  /// **'لا توجد أصناف مطابقة'**
  String get menuEmpty;

  /// No description provided for @shiftsTitle.
  ///
  /// In ar, this message translates to:
  /// **'الشيفتات والخزنة'**
  String get shiftsTitle;

  /// No description provided for @shiftsOpen.
  ///
  /// In ar, this message translates to:
  /// **'مفتوحة'**
  String get shiftsOpen;

  /// No description provided for @shiftsClosed.
  ///
  /// In ar, this message translates to:
  /// **'مقفولة اليوم'**
  String get shiftsClosed;

  /// No description provided for @shiftShortage.
  ///
  /// In ar, this message translates to:
  /// **'عجز {amount}'**
  String shiftShortage(String amount);

  /// No description provided for @shiftSurplus.
  ///
  /// In ar, this message translates to:
  /// **'زيادة {amount}'**
  String shiftSurplus(String amount);

  /// No description provided for @shiftMatch.
  ///
  /// In ar, this message translates to:
  /// **'مطابق'**
  String get shiftMatch;

  /// No description provided for @withinTolerance.
  ///
  /// In ar, this message translates to:
  /// **'في حدود المسموح'**
  String get withinTolerance;

  /// No description provided for @shiftExpected.
  ///
  /// In ar, this message translates to:
  /// **'المتوقع'**
  String get shiftExpected;

  /// No description provided for @shiftCounted.
  ///
  /// In ar, this message translates to:
  /// **'المعدود'**
  String get shiftCounted;

  /// No description provided for @shiftCashIn.
  ///
  /// In ar, this message translates to:
  /// **'رصيد البداية'**
  String get shiftCashIn;

  /// No description provided for @shiftCashSales.
  ///
  /// In ar, this message translates to:
  /// **'مبيعات كاش'**
  String get shiftCashSales;

  /// No description provided for @shiftCashOut.
  ///
  /// In ar, this message translates to:
  /// **'المصروفات'**
  String get shiftCashOut;

  /// No description provided for @shiftOrders.
  ///
  /// In ar, this message translates to:
  /// **'عدد الطلبات'**
  String get shiftOrders;

  /// No description provided for @actionApproveShift.
  ///
  /// In ar, this message translates to:
  /// **'اعتمد الشيفت'**
  String get actionApproveShift;

  /// No description provided for @actionRequestExplanation.
  ///
  /// In ar, this message translates to:
  /// **'اطلب تفسير'**
  String get actionRequestExplanation;

  /// No description provided for @actionRequestClose.
  ///
  /// In ar, this message translates to:
  /// **'اطلب قفل الشيفت'**
  String get actionRequestClose;

  /// No description provided for @toastShiftApproved.
  ///
  /// In ar, this message translates to:
  /// **'تم اعتماد الشيفت'**
  String get toastShiftApproved;

  /// No description provided for @toastExplanationSent.
  ///
  /// In ar, this message translates to:
  /// **'تم إرسال الطلب للكاشير'**
  String get toastExplanationSent;

  /// No description provided for @toastCloseRequested.
  ///
  /// In ar, this message translates to:
  /// **'تم إرسال طلب القفل'**
  String get toastCloseRequested;

  /// No description provided for @shiftApproveTitle.
  ///
  /// In ar, this message translates to:
  /// **'اعتماد الشيفت؟'**
  String get shiftApproveTitle;

  /// No description provided for @shiftApproveBody.
  ///
  /// In ar, this message translates to:
  /// **'سيتم اعتماد العجز أو المطابقة كما هي.'**
  String get shiftApproveBody;

  /// No description provided for @shiftCloseTitle.
  ///
  /// In ar, this message translates to:
  /// **'طلب قفل الشيفت؟'**
  String get shiftCloseTitle;

  /// No description provided for @shiftCloseBody.
  ///
  /// In ar, this message translates to:
  /// **'سيصل طلب للكاشير لقفل الشيفت.'**
  String get shiftCloseBody;

  /// No description provided for @shiftsEmpty.
  ///
  /// In ar, this message translates to:
  /// **'لا توجد شيفتات اليوم'**
  String get shiftsEmpty;

  /// No description provided for @staffTitle.
  ///
  /// In ar, this message translates to:
  /// **'الموظفين'**
  String get staffTitle;

  /// No description provided for @staffAdd.
  ///
  /// In ar, this message translates to:
  /// **'إضافة موظف'**
  String get staffAdd;

  /// No description provided for @staffSearchHint.
  ///
  /// In ar, this message translates to:
  /// **'ابحث بالاسم'**
  String get staffSearchHint;

  /// No description provided for @staffDeactivateTitle.
  ///
  /// In ar, this message translates to:
  /// **'إيقاف الموظف؟'**
  String get staffDeactivateTitle;

  /// No description provided for @staffDeactivateBody.
  ///
  /// In ar, this message translates to:
  /// **'سيتم إخراجه من كل الأجهزة وإغلاق رمزه فورًا.'**
  String get staffDeactivateBody;

  /// No description provided for @staffActive.
  ///
  /// In ar, this message translates to:
  /// **'نشط'**
  String get staffActive;

  /// No description provided for @staffInactive.
  ///
  /// In ar, this message translates to:
  /// **'موقوف'**
  String get staffInactive;

  /// No description provided for @staffLoginCode.
  ///
  /// In ar, this message translates to:
  /// **'كود الدخول'**
  String get staffLoginCode;

  /// No description provided for @staffCodeTitle.
  ///
  /// In ar, this message translates to:
  /// **'كود دخول {name}'**
  String staffCodeTitle(String name);

  /// No description provided for @copyAction.
  ///
  /// In ar, this message translates to:
  /// **'نسخ'**
  String get copyAction;

  /// No description provided for @toastCopied.
  ///
  /// In ar, this message translates to:
  /// **'تم النسخ'**
  String get toastCopied;

  /// No description provided for @staffAddTitle.
  ///
  /// In ar, this message translates to:
  /// **'موظف جديد'**
  String get staffAddTitle;

  /// No description provided for @fieldName.
  ///
  /// In ar, this message translates to:
  /// **'الاسم'**
  String get fieldName;

  /// No description provided for @fieldMobile.
  ///
  /// In ar, this message translates to:
  /// **'الموبايل'**
  String get fieldMobile;

  /// No description provided for @mobileError.
  ///
  /// In ar, this message translates to:
  /// **'أدخل رقمًا صحيحًا يبدأ بـ 01'**
  String get mobileError;

  /// No description provided for @roleLabel.
  ///
  /// In ar, this message translates to:
  /// **'الوظيفة'**
  String get roleLabel;

  /// No description provided for @branchLabel.
  ///
  /// In ar, this message translates to:
  /// **'الفرع'**
  String get branchLabel;

  /// No description provided for @toastStaffAdded.
  ///
  /// In ar, this message translates to:
  /// **'تمت إضافة الموظف'**
  String get toastStaffAdded;

  /// No description provided for @toastStaffActive.
  ///
  /// In ar, this message translates to:
  /// **'تم تفعيل الموظف'**
  String get toastStaffActive;

  /// No description provided for @toastStaffInactive.
  ///
  /// In ar, this message translates to:
  /// **'تم إيقاف الموظف'**
  String get toastStaffInactive;

  /// No description provided for @codeValidFor.
  ///
  /// In ar, this message translates to:
  /// **'صالح لمدة {time}'**
  String codeValidFor(String time);

  /// No description provided for @staffEmpty.
  ///
  /// In ar, this message translates to:
  /// **'لا يوجد موظفون مطابقون'**
  String get staffEmpty;

  /// No description provided for @roleCashier.
  ///
  /// In ar, this message translates to:
  /// **'كاشير'**
  String get roleCashier;

  /// No description provided for @roleWaiter.
  ///
  /// In ar, this message translates to:
  /// **'ويتر'**
  String get roleWaiter;

  /// No description provided for @roleManager.
  ///
  /// In ar, this message translates to:
  /// **'مدير فرع'**
  String get roleManager;

  /// No description provided for @devicesTitle.
  ///
  /// In ar, this message translates to:
  /// **'الأجهزة'**
  String get devicesTitle;

  /// No description provided for @devicesPlan.
  ///
  /// In ar, this message translates to:
  /// **'أجهزة الباقة {used} من {limit}'**
  String devicesPlan(int used, int limit);

  /// No description provided for @devicesPending.
  ///
  /// In ar, this message translates to:
  /// **'بانتظار موافقتك'**
  String get devicesPending;

  /// No description provided for @devicesList.
  ///
  /// In ar, this message translates to:
  /// **'الأجهزة المسجلة'**
  String get devicesList;

  /// No description provided for @devicesAdd.
  ///
  /// In ar, this message translates to:
  /// **'إضافة جهاز'**
  String get devicesAdd;

  /// No description provided for @addByCode.
  ///
  /// In ar, this message translates to:
  /// **'كود تفعيل'**
  String get addByCode;

  /// No description provided for @addByQr.
  ///
  /// In ar, this message translates to:
  /// **'مسح QR'**
  String get addByQr;

  /// No description provided for @deviceApprove.
  ///
  /// In ar, this message translates to:
  /// **'موافقة'**
  String get deviceApprove;

  /// No description provided for @deviceDecline.
  ///
  /// In ar, this message translates to:
  /// **'رفض'**
  String get deviceDecline;

  /// No description provided for @deviceSync.
  ///
  /// In ar, this message translates to:
  /// **'مزامنة'**
  String get deviceSync;

  /// No description provided for @deviceSuspend.
  ///
  /// In ar, this message translates to:
  /// **'إيقاف'**
  String get deviceSuspend;

  /// No description provided for @deviceResume.
  ///
  /// In ar, this message translates to:
  /// **'تفعيل'**
  String get deviceResume;

  /// No description provided for @deviceOffline.
  ///
  /// In ar, this message translates to:
  /// **'غير متصل'**
  String get deviceOffline;

  /// No description provided for @deviceOnline.
  ///
  /// In ar, this message translates to:
  /// **'متصل'**
  String get deviceOnline;

  /// No description provided for @deviceLastSync.
  ///
  /// In ar, this message translates to:
  /// **'آخر مزامنة {time}'**
  String deviceLastSync(String time);

  /// No description provided for @devicePendingOrders.
  ///
  /// In ar, this message translates to:
  /// **'{count} طلبات معلقة'**
  String devicePendingOrders(int count);

  /// No description provided for @deviceSuspendTitle.
  ///
  /// In ar, this message translates to:
  /// **'إيقاف الجهاز؟'**
  String get deviceSuspendTitle;

  /// No description provided for @deviceSuspendBody.
  ///
  /// In ar, this message translates to:
  /// **'هيتقفل ومش هيقدر يستقبل طلبات لحد ما ترجّعه.'**
  String get deviceSuspendBody;

  /// No description provided for @activationCodeTitle.
  ///
  /// In ar, this message translates to:
  /// **'كود تفعيل جهاز'**
  String get activationCodeTitle;

  /// No description provided for @planLimitReached.
  ///
  /// In ar, this message translates to:
  /// **'وصلت لحد أجهزة الباقة'**
  String get planLimitReached;

  /// No description provided for @shareAction.
  ///
  /// In ar, this message translates to:
  /// **'مشاركة'**
  String get shareAction;

  /// No description provided for @devicesEmpty.
  ///
  /// In ar, this message translates to:
  /// **'لا توجد أجهزة'**
  String get devicesEmpty;

  /// No description provided for @fieldEmail.
  ///
  /// In ar, this message translates to:
  /// **'البريد الإلكتروني'**
  String get fieldEmail;

  /// No description provided for @emailError.
  ///
  /// In ar, this message translates to:
  /// **'أدخل بريدًا إلكترونيًا صحيحًا'**
  String get emailError;

  /// No description provided for @fieldPassword.
  ///
  /// In ar, this message translates to:
  /// **'كلمة المرور'**
  String get fieldPassword;

  /// No description provided for @passwordHint.
  ///
  /// In ar, this message translates to:
  /// **'8 أحرف على الأقل'**
  String get passwordHint;

  /// No description provided for @passwordError.
  ///
  /// In ar, this message translates to:
  /// **'كلمة المرور 8 أحرف على الأقل'**
  String get passwordError;

  /// No description provided for @settingsTitle.
  ///
  /// In ar, this message translates to:
  /// **'الإعدادات'**
  String get settingsTitle;

  /// No description provided for @settingsApprovals.
  ///
  /// In ar, this message translates to:
  /// **'الموافقات'**
  String get settingsApprovals;

  /// No description provided for @settingsCash.
  ///
  /// In ar, this message translates to:
  /// **'الخزنة'**
  String get settingsCash;

  /// No description provided for @settingsNotifications.
  ///
  /// In ar, this message translates to:
  /// **'التنبيهات'**
  String get settingsNotifications;

  /// No description provided for @settingsRestaurant.
  ///
  /// In ar, this message translates to:
  /// **'المطعم والفروع'**
  String get settingsRestaurant;

  /// No description provided for @settingsSecurity.
  ///
  /// In ar, this message translates to:
  /// **'الأمان والمديرين'**
  String get settingsSecurity;

  /// No description provided for @settingsLook.
  ///
  /// In ar, this message translates to:
  /// **'الشكل واللغة'**
  String get settingsLook;

  /// No description provided for @discountThreshold.
  ///
  /// In ar, this message translates to:
  /// **'حد الخصم الذي يحتاج موافقة'**
  String get discountThreshold;

  /// No description provided for @waitMinutes.
  ///
  /// In ar, this message translates to:
  /// **'مهلة الرد'**
  String get waitMinutes;

  /// No description provided for @cancelNeedsApproval.
  ///
  /// In ar, this message translates to:
  /// **'إلغاء المدفوع يحتاج موافقة'**
  String get cancelNeedsApproval;

  /// No description provided for @refundNeedsApproval.
  ///
  /// In ar, this message translates to:
  /// **'الاسترجاع يحتاج موافقة'**
  String get refundNeedsApproval;

  /// No description provided for @biometricForBig.
  ///
  /// In ar, this message translates to:
  /// **'البصمة للموافقات الكبيرة'**
  String get biometricForBig;

  /// No description provided for @shortageTolerance.
  ///
  /// In ar, this message translates to:
  /// **'العجز المسموح'**
  String get shortageTolerance;

  /// No description provided for @blindCount.
  ///
  /// In ar, this message translates to:
  /// **'العدّ الأعمى'**
  String get blindCount;

  /// No description provided for @forceDayClose.
  ///
  /// In ar, this message translates to:
  /// **'قفل اليوم الإجباري'**
  String get forceDayClose;

  /// No description provided for @notifShortage.
  ///
  /// In ar, this message translates to:
  /// **'عجز الخزنة'**
  String get notifShortage;

  /// No description provided for @notifFraud.
  ///
  /// In ar, this message translates to:
  /// **'التلاعب'**
  String get notifFraud;

  /// No description provided for @notifDeviceOffline.
  ///
  /// In ar, this message translates to:
  /// **'جهاز غير متصل'**
  String get notifDeviceOffline;

  /// No description provided for @notifStock.
  ///
  /// In ar, this message translates to:
  /// **'المخزون'**
  String get notifStock;

  /// No description provided for @notifDailyReport.
  ///
  /// In ar, this message translates to:
  /// **'تقرير آخر اليوم'**
  String get notifDailyReport;

  /// No description provided for @quietHours.
  ///
  /// In ar, this message translates to:
  /// **'وقت الهدوء'**
  String get quietHours;

  /// No description provided for @unsavedTitle.
  ///
  /// In ar, this message translates to:
  /// **'تجاهل التغييرات؟'**
  String get unsavedTitle;

  /// No description provided for @unsavedBody.
  ///
  /// In ar, this message translates to:
  /// **'هناك تغييرات لم تُحفظ.'**
  String get unsavedBody;

  /// No description provided for @discard.
  ///
  /// In ar, this message translates to:
  /// **'تجاهل'**
  String get discard;

  /// No description provided for @savedToDevices.
  ///
  /// In ar, this message translates to:
  /// **'تم الحفظ ووصل للأجهزة'**
  String get savedToDevices;

  /// No description provided for @settingsLoadFailed.
  ///
  /// In ar, this message translates to:
  /// **'تعذّر تحميل الإعدادات'**
  String get settingsLoadFailed;

  /// No description provided for @scanQrTitle.
  ///
  /// In ar, this message translates to:
  /// **'مسح رمز الجهاز'**
  String get scanQrTitle;

  /// No description provided for @scanQrHint.
  ///
  /// In ar, this message translates to:
  /// **'وجّه الكاميرا نحو الرمز الظاهر على شاشة الكاشير'**
  String get scanQrHint;

  /// No description provided for @scanQrInvalid.
  ///
  /// In ar, this message translates to:
  /// **'هذا الرمز ليس رمز جهاز iCodet'**
  String get scanQrInvalid;

  /// No description provided for @scanQrFound.
  ///
  /// In ar, this message translates to:
  /// **'تم العثور على الجهاز'**
  String get scanQrFound;

  /// No description provided for @cameraDenied.
  ///
  /// In ar, this message translates to:
  /// **'التطبيق محتاج إذن الكاميرا عشان يمسح الرمز.'**
  String get cameraDenied;

  /// No description provided for @openSettings.
  ///
  /// In ar, this message translates to:
  /// **'افتح إعدادات الموبايل'**
  String get openSettings;

  /// No description provided for @pairDeviceTitle.
  ///
  /// In ar, this message translates to:
  /// **'إضافة الجهاز'**
  String get pairDeviceTitle;

  /// No description provided for @pairDeviceName.
  ///
  /// In ar, this message translates to:
  /// **'اسم الجهاز'**
  String get pairDeviceName;

  /// No description provided for @pairAction.
  ///
  /// In ar, this message translates to:
  /// **'إضافة الجهاز'**
  String get pairAction;

  /// No description provided for @toastDeviceAdded.
  ///
  /// In ar, this message translates to:
  /// **'تمت إضافة الجهاز'**
  String get toastDeviceAdded;

  /// No description provided for @pairCameraRequired.
  ///
  /// In ar, this message translates to:
  /// **'الكاميرا مش متاحة'**
  String get pairCameraRequired;

  /// No description provided for @rsTabInfo.
  ///
  /// In ar, this message translates to:
  /// **'بيانات المطعم'**
  String get rsTabInfo;

  /// No description provided for @rsTabTax.
  ///
  /// In ar, this message translates to:
  /// **'الضرائب'**
  String get rsTabTax;

  /// No description provided for @rsTabReceipt.
  ///
  /// In ar, this message translates to:
  /// **'الإيصال'**
  String get rsTabReceipt;

  /// No description provided for @rsTabBranches.
  ///
  /// In ar, this message translates to:
  /// **'الفروع'**
  String get rsTabBranches;

  /// No description provided for @rsName.
  ///
  /// In ar, this message translates to:
  /// **'اسم المطعم'**
  String get rsName;

  /// No description provided for @rsAddress.
  ///
  /// In ar, this message translates to:
  /// **'العنوان'**
  String get rsAddress;

  /// No description provided for @rsPhone.
  ///
  /// In ar, this message translates to:
  /// **'الهاتف'**
  String get rsPhone;

  /// No description provided for @rsEmail.
  ///
  /// In ar, this message translates to:
  /// **'البريد الإلكتروني'**
  String get rsEmail;

  /// No description provided for @rsTimezone.
  ///
  /// In ar, this message translates to:
  /// **'المنطقة الزمنية'**
  String get rsTimezone;

  /// No description provided for @rsDateFormat.
  ///
  /// In ar, this message translates to:
  /// **'صيغة التاريخ'**
  String get rsDateFormat;

  /// No description provided for @rsTimeFormat.
  ///
  /// In ar, this message translates to:
  /// **'صيغة الوقت'**
  String get rsTimeFormat;

  /// No description provided for @rsShowVeg.
  ///
  /// In ar, this message translates to:
  /// **'إظهار أيقونة نباتي'**
  String get rsShowVeg;

  /// No description provided for @rsShowHalal.
  ///
  /// In ar, this message translates to:
  /// **'إظهار أيقونة حلال'**
  String get rsShowHalal;

  /// No description provided for @rsTaxMode.
  ///
  /// In ar, this message translates to:
  /// **'طريقة حساب الضريبة'**
  String get rsTaxMode;

  /// No description provided for @rsTaxModeInclusive.
  ///
  /// In ar, this message translates to:
  /// **'السعر شامل الضريبة'**
  String get rsTaxModeInclusive;

  /// No description provided for @rsTaxModeExclusive.
  ///
  /// In ar, this message translates to:
  /// **'الضريبة تُضاف على السعر'**
  String get rsTaxModeExclusive;

  /// No description provided for @rsTaxInclusive.
  ///
  /// In ar, this message translates to:
  /// **'الأسعار شاملة الضريبة'**
  String get rsTaxInclusive;

  /// No description provided for @rsIncludeCharges.
  ///
  /// In ar, this message translates to:
  /// **'إدخال رسوم الخدمة في وعاء الضريبة'**
  String get rsIncludeCharges;

  /// No description provided for @rsTaxPercent.
  ///
  /// In ar, this message translates to:
  /// **'نسبة الضريبة'**
  String get rsTaxPercent;

  /// No description provided for @rsServicePercent.
  ///
  /// In ar, this message translates to:
  /// **'نسبة رسوم الخدمة'**
  String get rsServicePercent;

  /// No description provided for @rsReadOnly.
  ///
  /// In ar, this message translates to:
  /// **'القيم دي للعرض فقط، بتتعدل من لوحة الويب.'**
  String get rsReadOnly;

  /// No description provided for @rsFooter.
  ///
  /// In ar, this message translates to:
  /// **'نص أسفل الإيصال'**
  String get rsFooter;

  /// No description provided for @rsLanguages.
  ///
  /// In ar, this message translates to:
  /// **'لغات الإيصال'**
  String get rsLanguages;

  /// No description provided for @rsQr.
  ///
  /// In ar, this message translates to:
  /// **'كود QR على الإيصال'**
  String get rsQr;

  /// No description provided for @rsExtras.
  ///
  /// In ar, this message translates to:
  /// **'إضافات الإيصال'**
  String get rsExtras;

  /// No description provided for @branchesEmpty.
  ///
  /// In ar, this message translates to:
  /// **'لا توجد فروع'**
  String get branchesEmpty;

  /// No description provided for @rsQrNone.
  ///
  /// In ar, this message translates to:
  /// **'بدون'**
  String get rsQrNone;

  /// No description provided for @rsQrMenu.
  ///
  /// In ar, this message translates to:
  /// **'المنيو'**
  String get rsQrMenu;

  /// No description provided for @rsQrPayment.
  ///
  /// In ar, this message translates to:
  /// **'الدفع'**
  String get rsQrPayment;

  /// No description provided for @licenseTitle.
  ///
  /// In ar, this message translates to:
  /// **'الاشتراك'**
  String get licenseTitle;

  /// No description provided for @licenseStateActive.
  ///
  /// In ar, this message translates to:
  /// **'نشط'**
  String get licenseStateActive;

  /// No description provided for @licenseStateExpiring.
  ///
  /// In ar, this message translates to:
  /// **'ينتهي قريبًا'**
  String get licenseStateExpiring;

  /// No description provided for @licenseStateGrace.
  ///
  /// In ar, this message translates to:
  /// **'فترة سماح'**
  String get licenseStateGrace;

  /// No description provided for @licenseStateLocked.
  ///
  /// In ar, this message translates to:
  /// **'موقوف'**
  String get licenseStateLocked;

  /// No description provided for @licenseLockedAccount.
  ///
  /// In ar, this message translates to:
  /// **'الحساب موقوف، تواصل مع الدعم.'**
  String get licenseLockedAccount;

  /// No description provided for @licenseLockedPlan.
  ///
  /// In ar, this message translates to:
  /// **'الاشتراك انتهى، جدد من لوحة التحكم.'**
  String get licenseLockedPlan;

  /// No description provided for @licenseMonthly.
  ///
  /// In ar, this message translates to:
  /// **'باقة شهرية'**
  String get licenseMonthly;

  /// No description provided for @licenseYearly.
  ///
  /// In ar, this message translates to:
  /// **'باقة سنوية'**
  String get licenseYearly;

  /// No description provided for @licenseExpires.
  ///
  /// In ar, this message translates to:
  /// **'ينتهي في'**
  String get licenseExpires;

  /// No description provided for @licenseNoExpiry.
  ///
  /// In ar, this message translates to:
  /// **'بلا تاريخ انتهاء'**
  String get licenseNoExpiry;

  /// No description provided for @licenseEndsToday.
  ///
  /// In ar, this message translates to:
  /// **'ينتهي النهاردة'**
  String get licenseEndsToday;

  /// No description provided for @licenseDaysLeft.
  ///
  /// In ar, this message translates to:
  /// **'باقي {days} يوم'**
  String licenseDaysLeft(int days);

  /// No description provided for @licenseDaysOverdue.
  ///
  /// In ar, this message translates to:
  /// **'متأخر {days} يوم'**
  String licenseDaysOverdue(int days);

  /// No description provided for @licenseGrace.
  ///
  /// In ar, this message translates to:
  /// **'فترة سماح {days} يوم'**
  String licenseGrace(int days);

  /// No description provided for @licenseGraceBody.
  ///
  /// In ar, this message translates to:
  /// **'الاشتراك في فترة السماح، جدد قبل ما الحساب يتوقف.'**
  String get licenseGraceBody;

  /// No description provided for @licenseUsage.
  ///
  /// In ar, this message translates to:
  /// **'الاستخدام'**
  String get licenseUsage;

  /// No description provided for @licenseBranches.
  ///
  /// In ar, this message translates to:
  /// **'الفروع'**
  String get licenseBranches;

  /// No description provided for @licenseDevices.
  ///
  /// In ar, this message translates to:
  /// **'الأجهزة'**
  String get licenseDevices;

  /// No description provided for @licenseStaff.
  ///
  /// In ar, this message translates to:
  /// **'الموظفين'**
  String get licenseStaff;

  /// No description provided for @licenseNoLimit.
  ///
  /// In ar, this message translates to:
  /// **'بلا حد'**
  String get licenseNoLimit;

  /// No description provided for @licenseMode.
  ///
  /// In ar, this message translates to:
  /// **'وضع التشغيل'**
  String get licenseMode;

  /// No description provided for @licenseModeOnline.
  ///
  /// In ar, this message translates to:
  /// **'أونلاين'**
  String get licenseModeOnline;

  /// No description provided for @licenseModeOffline.
  ///
  /// In ar, this message translates to:
  /// **'أوفلاين'**
  String get licenseModeOffline;

  /// No description provided for @licensePos.
  ///
  /// In ar, this message translates to:
  /// **'نقاط البيع'**
  String get licensePos;

  /// No description provided for @licensePosOn.
  ///
  /// In ar, this message translates to:
  /// **'مفعّلة'**
  String get licensePosOn;

  /// No description provided for @licensePosOff.
  ///
  /// In ar, this message translates to:
  /// **'موقوفة'**
  String get licensePosOff;

  /// No description provided for @licenseRestaurantStatus.
  ///
  /// In ar, this message translates to:
  /// **'حالة المطعم'**
  String get licenseRestaurantStatus;

  /// No description provided for @licenseRenew.
  ///
  /// In ar, this message translates to:
  /// **'التجديد بيتم من لوحة التحكم على الويب، مش من التطبيق.'**
  String get licenseRenew;

  /// No description provided for @branchEditTitle.
  ///
  /// In ar, this message translates to:
  /// **'تعديل الفرع'**
  String get branchEditTitle;

  /// No description provided for @branchNameLabel.
  ///
  /// In ar, this message translates to:
  /// **'اسم الفرع'**
  String get branchNameLabel;

  /// No description provided for @branchAddressLabel.
  ///
  /// In ar, this message translates to:
  /// **'العنوان'**
  String get branchAddressLabel;

  /// No description provided for @branchCrLabel.
  ///
  /// In ar, this message translates to:
  /// **'السجل التجاري'**
  String get branchCrLabel;

  /// No description provided for @branchVatLabel.
  ///
  /// In ar, this message translates to:
  /// **'الرقم الضريبي'**
  String get branchVatLabel;

  /// No description provided for @branchEditCurrent.
  ///
  /// In ar, this message translates to:
  /// **'تعديل'**
  String get branchEditCurrent;

  /// No description provided for @branchCurrent.
  ///
  /// In ar, this message translates to:
  /// **'الفرع الحالي'**
  String get branchCurrent;

  /// No description provided for @widgetTitle.
  ///
  /// In ar, this message translates to:
  /// **'ودجت الشاشة الرئيسية'**
  String get widgetTitle;

  /// No description provided for @widgetSalesLabel.
  ///
  /// In ar, this message translates to:
  /// **'صافي مبيعات اليوم'**
  String get widgetSalesLabel;

  /// No description provided for @widgetOrders.
  ///
  /// In ar, this message translates to:
  /// **'{count} طلب'**
  String widgetOrders(int count);

  /// No description provided for @widgetAdd.
  ///
  /// In ar, this message translates to:
  /// **'أضف الودجت للشاشة الرئيسية'**
  String get widgetAdd;

  /// No description provided for @widgetHint.
  ///
  /// In ar, this message translates to:
  /// **'الودجت بيعرض مبيعات اليوم، وبيتحدث كل ما تفتح التطبيق.'**
  String get widgetHint;

  /// No description provided for @approvalsLoadFailed.
  ///
  /// In ar, this message translates to:
  /// **'تعذّر تحميل الموافقات'**
  String get approvalsLoadFailed;

  /// No description provided for @alertsTitle.
  ///
  /// In ar, this message translates to:
  /// **'الإشعارات'**
  String get alertsTitle;

  /// No description provided for @alertsUnread.
  ///
  /// In ar, this message translates to:
  /// **'{count} جديد'**
  String alertsUnread(int count);

  /// No description provided for @alertsEmpty.
  ///
  /// In ar, this message translates to:
  /// **'مفيش إشعارات جديدة'**
  String get alertsEmpty;

  /// No description provided for @alertsEmptyHint.
  ///
  /// In ar, this message translates to:
  /// **'أي موافقة أو تنبيه مهم هيظهر هنا وفي شريط الإشعارات.'**
  String get alertsEmptyHint;

  /// No description provided for @alertsLoadFailed.
  ///
  /// In ar, this message translates to:
  /// **'تعذّر تحميل الإشعارات'**
  String get alertsLoadFailed;

  /// No description provided for @alertsPreviewTitle.
  ///
  /// In ar, this message translates to:
  /// **'شكل الإشعار'**
  String get alertsPreviewTitle;

  /// No description provided for @alertsPreviewNotifTitle.
  ///
  /// In ar, this message translates to:
  /// **'طلب موافقة · خصم 15%'**
  String get alertsPreviewNotifTitle;

  /// No description provided for @alertsPreviewNotifBody.
  ///
  /// In ar, this message translates to:
  /// **'سارة أحمد طلبت خصم 15% على فاتورة 420 ج.م'**
  String get alertsPreviewNotifBody;

  /// No description provided for @alertsPreviewBranch.
  ///
  /// In ar, this message translates to:
  /// **'فرع المعادي'**
  String get alertsPreviewBranch;

  /// No description provided for @alertsPreviewHint.
  ///
  /// In ar, this message translates to:
  /// **'الإشعار بييجي فورًا في شريط الإشعارات، وبيفضل في مكانه لحد ما تقرر — ولو وافقت أو رفضت من جواه بيتحدث بالنتيجة.'**
  String get alertsPreviewHint;

  /// No description provided for @statBusyTablesValue.
  ///
  /// In ar, this message translates to:
  /// **'{busy} من {total}'**
  String statBusyTablesValue(int busy, int total);

  /// No description provided for @menuLoadFailed.
  ///
  /// In ar, this message translates to:
  /// **'تعذّر تحميل المنيو'**
  String get menuLoadFailed;

  /// No description provided for @staffLoadFailed.
  ///
  /// In ar, this message translates to:
  /// **'تعذّر تحميل الموظفين'**
  String get staffLoadFailed;

  /// No description provided for @devicesLoadFailed.
  ///
  /// In ar, this message translates to:
  /// **'تعذّر تحميل الأجهزة'**
  String get devicesLoadFailed;

  /// No description provided for @shiftsLoadFailed.
  ///
  /// In ar, this message translates to:
  /// **'تعذّر تحميل الشيفتات'**
  String get shiftsLoadFailed;

  /// No description provided for @reportsLoadFailed.
  ///
  /// In ar, this message translates to:
  /// **'تعذّر تحميل التقرير'**
  String get reportsLoadFailed;
}

class _AppL10nDelegate extends LocalizationsDelegate<AppL10n> {
  const _AppL10nDelegate();

  @override
  Future<AppL10n> load(Locale locale) {
    return SynchronousFuture<AppL10n>(lookupAppL10n(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['ar', 'en'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppL10nDelegate old) => false;
}

AppL10n lookupAppL10n(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'ar':
      return AppL10nAr();
    case 'en':
      return AppL10nEn();
  }

  throw FlutterError(
    'AppL10n.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
