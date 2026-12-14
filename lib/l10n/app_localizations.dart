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

  /// No description provided for @forecastEndOfDay.
  ///
  /// In ar, this message translates to:
  /// **'متوقع تقفل على {amount}'**
  String forecastEndOfDay(String amount);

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
