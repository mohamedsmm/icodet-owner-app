// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppL10nEn extends AppL10n {
  AppL10nEn([String locale = 'en']) : super(locale);

  @override
  String get appName => 'iCodet Owner';

  @override
  String get brandName => 'iCodet';

  @override
  String get loginTitle => 'Sign in';

  @override
  String get loginSubtitle => 'With your iCodet POS restaurant account';

  @override
  String get identifierLabel => 'Mobile number or email';

  @override
  String get identifierHint => '01xxxxxxxxx or name@example.com';

  @override
  String get passwordLabel => 'Password';

  @override
  String get loginAction => 'Sign in';

  @override
  String get loginDemo => 'Try with demo data';

  @override
  String get errInvalidCredentials => 'Wrong sign-in details';

  @override
  String get errNetwork => 'No internet connection';

  @override
  String get errGeneric => 'Something went wrong. Try again';

  @override
  String get errIdentifierRequired => 'Enter your mobile number or email';

  @override
  String get errPasswordRequired => 'Enter your password';

  @override
  String greetingMorning(String name) {
    return 'Good morning, $name';
  }

  @override
  String greetingAfternoon(String name) {
    return 'Good afternoon, $name';
  }

  @override
  String greetingEvening(String name) {
    return 'Good evening, $name';
  }

  @override
  String get tabToday => 'Today';

  @override
  String get tabApprovals => 'Approvals';

  @override
  String get tabReports => 'Reports';

  @override
  String get tabMenu => 'Menu';

  @override
  String get tabMore => 'More';

  @override
  String get allBranches => 'All branches';

  @override
  String get liveSales => 'Today\'s sales · live';

  @override
  String deltaVsYesterday(String pct) {
    return '$pct% vs yesterday';
  }

  @override
  String forecastEndOfDay(String amount) {
    return 'Expected close $amount';
  }

  @override
  String get statOrders => 'Orders';

  @override
  String get statAvgTicket => 'Avg ticket';

  @override
  String get statBusyTables => 'Busy tables';

  @override
  String get currency => 'EGP';

  @override
  String alertPendingApprovals(int count) {
    return '$count requests waiting for you';
  }

  @override
  String alertPendingSub(String time) {
    return 'The cashier is waiting · nearest ends in $time';
  }

  @override
  String alertFraud(int count) {
    return '$count fraud alerts need review';
  }

  @override
  String alertShortage(String amount, String branch) {
    return 'Shortage $amount in $branch drawer';
  }

  @override
  String alertShortageSub(String cashier) {
    return '$cashier\'s shift';
  }

  @override
  String alertStockLow(int count) {
    return '$count items will run out soon';
  }

  @override
  String alertDevicesPending(int count) {
    return '$count new device waiting for approval';
  }

  @override
  String alertDeviceOffline(String branch) {
    return '$branch device is offline';
  }

  @override
  String alertDeviceOfflineSub(String time) {
    return 'Last sync $time';
  }

  @override
  String get branchesNow => 'Branches now';

  @override
  String get branchesNowHint => 'Tap a branch';

  @override
  String updatedAgo(String time) {
    return 'Updated $time ago';
  }

  @override
  String get updatedNow => 'Updated just now';

  @override
  String timeSeconds(int n) {
    return '${n}s';
  }

  @override
  String timeMinutes(int n) {
    return '${n}m';
  }

  @override
  String timeHours(int n) {
    return '${n}h';
  }

  @override
  String timeDays(int n) {
    return '${n}d';
  }

  @override
  String get mockDataBadge => 'Demo data';

  @override
  String get retry => 'Retry';

  @override
  String get comingSoon => 'Coming soon';

  @override
  String get emptyApprovals => 'No requests';

  @override
  String get signedOut => 'Signed out';

  @override
  String get notifications => 'Notifications';

  @override
  String get switchBranch => 'Choose branch';

  @override
  String get cancel => 'Cancel';

  @override
  String get offlineBanner => 'No connection · showing last saved data';

  @override
  String get todayLoadFailed => 'Could not load today';

  @override
  String approvalsWaiting(int count) {
    return '$count waiting';
  }

  @override
  String get approvalsNone => 'No requests';

  @override
  String get approvalsSubtitle =>
      'The cashier is waiting. A request expires on its own.';

  @override
  String get actionApprove => 'Approve';

  @override
  String get actionReject => 'Reject';

  @override
  String get toastApproved => 'Approved and the cashier was told';

  @override
  String get toastRejected => 'Rejected and the cashier was told';

  @override
  String get toastAlreadyDecided => 'This request was already answered';

  @override
  String get toastExpired => 'The request timed out';

  @override
  String get toastFailed => 'Could not send the answer';

  @override
  String get decidedToday => 'Today\'s decisions';

  @override
  String get statusApproved => 'Approved';

  @override
  String get statusRejected => 'Rejected';

  @override
  String get statusExpired => 'Timed out';

  @override
  String get statusPending => 'Waiting';

  @override
  String get approvalsEmptyTitle => 'All clear';

  @override
  String get approvalsEmptySub =>
      'You will get a notification when a cashier asks.';

  @override
  String get typeDiscount => 'Discount above the limit';

  @override
  String get typeCancelPaid => 'Cancel a paid order';

  @override
  String get typeRefund => 'Refund';

  @override
  String get typeOther => 'Approval request';

  @override
  String get confirmBiometricTitle => 'Confirm request';

  @override
  String get confirmBiometricBody =>
      'Large requests are confirmed with biometrics. Biometric confirmation lands in a coming update, so this is a temporary manual confirm.';

  @override
  String get confirmAction => 'Confirm';

  @override
  String minutesShort(int n) {
    return '$n min';
  }

  @override
  String secondsShort(int n) {
    return '${n}s';
  }
}
