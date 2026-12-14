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
  String sameWeekdayAvg(String amount) {
    return 'متوسط آخر 4 أيام زي النهاردة: $amount';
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

  @override
  String get reportNetSales => 'Net sales';

  @override
  String reportVsPrevious(String pct) {
    return '$pct% vs previous period';
  }

  @override
  String get reportNoPrevious => 'No previous period to compare';

  @override
  String get statProfit => 'Est. profit';

  @override
  String get statDiscounts => 'Discounts';

  @override
  String get statRefunds => 'Refunds';

  @override
  String get statTax => 'Tax';

  @override
  String get notAvailable => 'Not available';

  @override
  String get grossToNet => 'Gross to net';

  @override
  String get labelGross => 'Gross';

  @override
  String get labelDiscounts => 'Discounts';

  @override
  String get labelRefunds => 'Refunds';

  @override
  String get labelNet => 'Net';

  @override
  String get labelCost => 'Cost';

  @override
  String get labelTax => 'Tax';

  @override
  String get labelProfit => 'Est. profit';

  @override
  String get orderTypes => 'Order types';

  @override
  String get paymentMethods => 'Payment methods';

  @override
  String get branchCompare => 'Branch comparison';

  @override
  String get sectionSales => 'Sales';

  @override
  String get sectionItems => 'Items';

  @override
  String get sectionStaff => 'Staff';

  @override
  String get sectionHours => 'Peak hours';

  @override
  String get periodDay => 'Today';

  @override
  String get periodWeek => 'Week';

  @override
  String get periodMonth => 'Month';

  @override
  String get exportAction => 'Export';

  @override
  String get orderTypeDineIn => 'Dine in';

  @override
  String get orderTypeTakeaway => 'Takeaway';

  @override
  String get orderTypeDelivery => 'Delivery';

  @override
  String get orderTypeApps => 'Apps';

  @override
  String get payCash => 'Cash';

  @override
  String get payCard => 'Card';

  @override
  String get payWallet => 'Wallets';

  @override
  String get currentPeriod => 'Current';

  @override
  String get previousPeriod => 'Previous';

  @override
  String get sortBestSelling => 'Best selling';

  @override
  String get sortMostProfit => 'Most profit';

  @override
  String get sortLowestMargin => 'Lowest margin';

  @override
  String get marginLabel => 'Margin';

  @override
  String get itemQtyLabel => 'Qty';

  @override
  String get staffDiscountsLabel => 'Discounts';

  @override
  String get staffCancelsLabel => 'Cancels';

  @override
  String get flagReview => 'Above normal · review the alert';

  @override
  String get busiestTime => 'Busiest';

  @override
  String get quietestTime => 'Quietest';

  @override
  String get heatmapHint => 'Tap a square to see its value';

  @override
  String get noData => 'No data';

  @override
  String menuHiddenCount(int count) {
    return '$count hidden items';
  }

  @override
  String get menuAllAvailable => 'All items available';

  @override
  String get searchItemHint => 'Search items';

  @override
  String get menuAllCategories => 'All';

  @override
  String get editPriceTitle => 'Edit price';

  @override
  String get priceError => 'Enter a price above zero';

  @override
  String get saveAction => 'Save';

  @override
  String get priceLabel => 'Price';

  @override
  String get menuSyncNote =>
      'Every change reaches all cashier devices within seconds';

  @override
  String get toastItemHidden => 'Item is now hidden';

  @override
  String get toastItemShown => 'Item is now available';

  @override
  String get toastPriceSaved => 'Price saved';

  @override
  String get menuEmpty => 'No matching items';

  @override
  String get shiftsTitle => 'Shifts & cash';

  @override
  String get shiftsOpen => 'Open';

  @override
  String get shiftsClosed => 'Closed today';

  @override
  String shiftShortage(String amount) {
    return 'Shortage $amount';
  }

  @override
  String shiftSurplus(String amount) {
    return 'Surplus $amount';
  }

  @override
  String get shiftMatch => 'Matched';

  @override
  String get withinTolerance => 'Within the allowed limit';

  @override
  String get shiftExpected => 'Expected';

  @override
  String get shiftCounted => 'Counted';

  @override
  String get shiftCashIn => 'Opening balance';

  @override
  String get shiftCashSales => 'Cash sales';

  @override
  String get shiftCashOut => 'Expenses';

  @override
  String get shiftOrders => 'Orders';

  @override
  String get actionApproveShift => 'Approve shift';

  @override
  String get actionRequestExplanation => 'Ask for an explanation';

  @override
  String get actionRequestClose => 'Ask to close';

  @override
  String get toastShiftApproved => 'Shift approved';

  @override
  String get toastExplanationSent => 'Request sent to the cashier';

  @override
  String get toastCloseRequested => 'Close request sent';

  @override
  String get shiftApproveTitle => 'Approve this shift?';

  @override
  String get shiftApproveBody =>
      'The shortage or match is recorded as it stands.';

  @override
  String get shiftCloseTitle => 'Ask to close the shift?';

  @override
  String get shiftCloseBody => 'The cashier gets a request to close the shift.';

  @override
  String get shiftsEmpty => 'No shifts today';

  @override
  String get staffTitle => 'Staff';

  @override
  String get staffAdd => 'Add staff';

  @override
  String get staffSearchHint => 'Search by name';

  @override
  String get staffDeactivateTitle => 'Deactivate this staff member?';

  @override
  String get staffDeactivateBody =>
      'They are signed out of every device and their PIN is closed.';

  @override
  String get staffActive => 'Active';

  @override
  String get staffInactive => 'Inactive';

  @override
  String get staffLoginCode => 'Login code';

  @override
  String staffCodeTitle(String name) {
    return '$name\'s login code';
  }

  @override
  String get copyAction => 'Copy';

  @override
  String get toastCopied => 'Copied';

  @override
  String get staffAddTitle => 'New staff member';

  @override
  String get fieldName => 'Name';

  @override
  String get fieldMobile => 'Mobile';

  @override
  String get mobileError => 'Enter a number starting with 01';

  @override
  String get roleLabel => 'Role';

  @override
  String get branchLabel => 'Branch';

  @override
  String get toastStaffAdded => 'Staff member added';

  @override
  String get toastStaffActive => 'Staff member activated';

  @override
  String get toastStaffInactive => 'Staff member deactivated';

  @override
  String codeValidFor(String time) {
    return 'Valid for $time';
  }

  @override
  String get staffEmpty => 'No matching staff';

  @override
  String get roleCashier => 'Cashier';

  @override
  String get roleWaiter => 'Waiter';

  @override
  String get roleManager => 'Branch manager';

  @override
  String get devicesTitle => 'Devices';

  @override
  String devicesPlan(int used, int limit) {
    return 'Plan devices $used of $limit';
  }

  @override
  String get devicesPending => 'Waiting for you';

  @override
  String get devicesList => 'Registered devices';

  @override
  String get devicesAdd => 'Add device';

  @override
  String get addByCode => 'Activation code';

  @override
  String get addByQr => 'Scan QR';

  @override
  String get deviceApprove => 'Approve';

  @override
  String get deviceDecline => 'Decline';

  @override
  String get deviceSync => 'Sync';

  @override
  String get deviceSuspend => 'Suspend';

  @override
  String get deviceResume => 'Resume';

  @override
  String get deviceOffline => 'Offline';

  @override
  String get deviceOnline => 'Online';

  @override
  String deviceLastSync(String time) {
    return 'Last sync $time';
  }

  @override
  String devicePendingOrders(int count) {
    return '$count pending orders';
  }

  @override
  String get deviceSuspendTitle => 'Suspend this device?';

  @override
  String get deviceSuspendBody =>
      'It locks and stops taking orders until you resume it.';

  @override
  String get activationCodeTitle => 'Device activation code';

  @override
  String get planLimitReached => 'You reached the plan device limit';

  @override
  String get shareAction => 'Share';

  @override
  String get devicesEmpty => 'No devices';

  @override
  String get fieldEmail => 'Email';

  @override
  String get emailError => 'Enter a valid email';

  @override
  String get fieldPassword => 'Password';

  @override
  String get passwordHint => 'At least 8 characters';

  @override
  String get passwordError => 'Password must be at least 8 characters';

  @override
  String get settingsTitle => 'Settings';

  @override
  String get settingsApprovals => 'Approvals';

  @override
  String get settingsCash => 'Cash';

  @override
  String get settingsNotifications => 'Notifications';

  @override
  String get settingsRestaurant => 'Restaurant & branches';

  @override
  String get settingsSecurity => 'Security & managers';

  @override
  String get settingsLook => 'Look & language';

  @override
  String get discountThreshold => 'Discount that needs approval';

  @override
  String get waitMinutes => 'Answer window';

  @override
  String get cancelNeedsApproval => 'Cancelling a paid order needs approval';

  @override
  String get refundNeedsApproval => 'Refunds need approval';

  @override
  String get biometricForBig => 'Biometrics for big approvals';

  @override
  String get shortageTolerance => 'Allowed shortage';

  @override
  String get blindCount => 'Blind count';

  @override
  String get forceDayClose => 'Force day close';

  @override
  String get notifShortage => 'Drawer shortage';

  @override
  String get notifFraud => 'Fraud';

  @override
  String get notifDeviceOffline => 'Device offline';

  @override
  String get notifStock => 'Stock';

  @override
  String get notifDailyReport => 'End of day report';

  @override
  String get quietHours => 'Quiet hours';

  @override
  String get unsavedTitle => 'Discard changes?';

  @override
  String get unsavedBody => 'There are unsaved changes.';

  @override
  String get discard => 'Discard';

  @override
  String get savedToDevices => 'Saved and sent to the devices';

  @override
  String get settingsLoadFailed => 'Could not load the settings';

  @override
  String get scanQrTitle => 'Scan device code';

  @override
  String get scanQrHint => 'Point the camera at the code on the cashier screen';

  @override
  String get scanQrInvalid => 'This is not an iCodet device code';

  @override
  String get scanQrFound => 'Device found';

  @override
  String get cameraDenied =>
      'The app needs camera permission to scan the code.';

  @override
  String get openSettings => 'Open phone settings';

  @override
  String get pairDeviceTitle => 'Add device';

  @override
  String get pairDeviceName => 'Device name';

  @override
  String get pairAction => 'Add device';

  @override
  String get toastDeviceAdded => 'Device added';

  @override
  String get pairCameraRequired => 'Camera not available';

  @override
  String get rsTabInfo => 'Restaurant';

  @override
  String get rsTabTax => 'Taxes';

  @override
  String get rsTabReceipt => 'Receipt';

  @override
  String get rsTabBranches => 'Branches';

  @override
  String get rsName => 'Restaurant name';

  @override
  String get rsAddress => 'Address';

  @override
  String get rsPhone => 'Phone';

  @override
  String get rsEmail => 'Email';

  @override
  String get rsTimezone => 'Timezone';

  @override
  String get rsDateFormat => 'Date format';

  @override
  String get rsTimeFormat => 'Time format';

  @override
  String get rsShowVeg => 'Show veg icon';

  @override
  String get rsShowHalal => 'Show halal icon';

  @override
  String get rsTaxMode => 'Tax mode';

  @override
  String get rsTaxModeInclusive => 'Price includes tax';

  @override
  String get rsTaxModeExclusive => 'Tax added to price';

  @override
  String get rsTaxInclusive => 'Prices include tax';

  @override
  String get rsIncludeCharges => 'Include service charge in tax base';

  @override
  String get rsTaxPercent => 'Tax percent';

  @override
  String get rsServicePercent => 'Service charge percent';

  @override
  String get rsReadOnly => 'Read-only here; edit from the web dashboard.';

  @override
  String get rsFooter => 'Receipt footer text';

  @override
  String get rsLanguages => 'Receipt languages';

  @override
  String get rsQr => 'QR code on receipt';

  @override
  String get rsExtras => 'Receipt extras';

  @override
  String get branchesEmpty => 'No branches';

  @override
  String get rsQrNone => 'None';

  @override
  String get rsQrMenu => 'Menu';

  @override
  String get rsQrPayment => 'Payment';

  @override
  String get licenseTitle => 'Subscription';

  @override
  String get licenseStateActive => 'Active';

  @override
  String get licenseStateExpiring => 'Expiring soon';

  @override
  String get licenseStateGrace => 'Grace period';

  @override
  String get licenseStateLocked => 'Suspended';

  @override
  String get licenseLockedAccount =>
      'The account is suspended. Contact support.';

  @override
  String get licenseLockedPlan => 'The plan expired. Renew from the dashboard.';

  @override
  String get licenseMonthly => 'Monthly plan';

  @override
  String get licenseYearly => 'Yearly plan';

  @override
  String get licenseExpires => 'Ends on';

  @override
  String get licenseNoExpiry => 'No end date';

  @override
  String get licenseEndsToday => 'Ends today';

  @override
  String licenseDaysLeft(int days) {
    return '$days days left';
  }

  @override
  String licenseDaysOverdue(int days) {
    return '$days days overdue';
  }

  @override
  String licenseGrace(int days) {
    return '$days-day grace period';
  }

  @override
  String get licenseGraceBody =>
      'You are in the grace period. Renew before the account stops.';

  @override
  String get licenseUsage => 'Usage';

  @override
  String get licenseBranches => 'Branches';

  @override
  String get licenseDevices => 'Devices';

  @override
  String get licenseStaff => 'Staff';

  @override
  String get licenseNoLimit => 'No limit';

  @override
  String get licenseMode => 'Run mode';

  @override
  String get licenseModeOnline => 'Online';

  @override
  String get licenseModeOffline => 'Offline';

  @override
  String get licensePos => 'Point of sale';

  @override
  String get licensePosOn => 'Enabled';

  @override
  String get licensePosOff => 'Disabled';

  @override
  String get licenseRestaurantStatus => 'Restaurant status';

  @override
  String get licenseRenew =>
      'Renewal happens on the web dashboard, not in the app.';

  @override
  String get branchEditTitle => 'Edit branch';

  @override
  String get branchNameLabel => 'Branch name';

  @override
  String get branchAddressLabel => 'Address';

  @override
  String get branchCrLabel => 'Commercial registration';

  @override
  String get branchVatLabel => 'VAT number';

  @override
  String get branchEditCurrent => 'Edit';

  @override
  String get branchCurrent => 'Current branch';

  @override
  String get widgetTitle => 'Home-screen widget';

  @override
  String get widgetSalesLabel => 'Today\'s net sales';

  @override
  String widgetOrders(int count) {
    return '$count orders';
  }

  @override
  String get widgetAdd => 'Add the widget to the home screen';

  @override
  String get widgetHint =>
      'The widget shows today\'s sales and refreshes whenever you open the app.';

  @override
  String get approvalsLoadFailed => 'Could not load approvals';

  @override
  String get alertsTitle => 'Alerts';

  @override
  String alertsUnread(int count) {
    return '$count new';
  }

  @override
  String get alertsEmpty => 'No new alerts';

  @override
  String get alertsEmptyHint =>
      'Approvals and important alerts show up here and in the notification shade.';

  @override
  String get alertsLoadFailed => 'Could not load alerts';

  @override
  String get alertsPreviewTitle => 'How the notification looks';

  @override
  String get alertsPreviewNotifTitle => 'Approval request · 15% discount';

  @override
  String get alertsPreviewNotifBody => 'Sara asked for 15% off a 420 EGP bill';

  @override
  String get alertsPreviewBranch => 'Maadi branch';

  @override
  String get alertsPreviewHint =>
      'The alert arrives immediately in the shade and stays until you decide; once you approve or reject from it, it shows the outcome.';

  @override
  String statBusyTablesValue(int busy, int total) {
    return '$busy of $total';
  }

  @override
  String get menuLoadFailed => 'Could not load the menu';

  @override
  String get staffLoadFailed => 'Could not load staff';

  @override
  String get devicesLoadFailed => 'Could not load devices';

  @override
  String get shiftsLoadFailed => 'Could not load shifts';

  @override
  String get reportsLoadFailed => 'Could not load the report';
}
