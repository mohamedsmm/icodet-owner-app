import 'dart:math' as math;

/// The customer receipt, as the server holds it.
///
/// The keys and their defaults mirror the Windows till (`receipt_options.dart`),
/// so the preview here and the paper the till prints are the same document.
class ReceiptSettings {
  const ReceiptSettings([this.json = const {}]);

  final Map<String, dynamic> json;

  /// Every switch the server stores, in the order the receipt prints them.
  static const List<String> flags = [
    'show_restaurant_logo',
    'show_restaurant_name',
    'show_branch_name',
    'show_branch_address',
    'show_cr_number',
    'show_vat_number',
    'show_order_type',
    'show_table_number',
    'show_total_guest',
    'show_waiter',
    'show_customer_name',
    'show_customer_phone',
    'show_customer_address',
    'show_tax',
    'show_payment_details',
    'show_payment_status',
    'show_payment_qr_code',
  ];

  /// What the till prints when the server has never been asked.
  static const Set<String> _onByDefault = {
    'show_restaurant_name',
    'show_branch_address',
    'show_order_type',
    'show_table_number',
    'show_total_guest',
    'show_customer_name',
    'show_customer_phone',
    'show_customer_address',
    'show_tax',
    'show_payment_details',
  };

  static const List<String> qrChoices = ['none', 'menu', 'payment'];

  Map<String, dynamic> get _extras =>
      json['receipt_extras'] is Map
          ? Map<String, dynamic>.from(json['receipt_extras'] as Map)
          : <String, dynamic>{};

  Map<String, dynamic> get profile => json['profile'] is Map
      ? Map<String, dynamic>.from(json['profile'] as Map)
      : <String, dynamic>{};

  bool shows(String flag) {
    final value = json[flag];
    if (value is bool) return value;
    return _onByDefault.contains(flag);
  }

  bool get english {
    final languages = json['receipt_languages'];
    if (languages is List && languages.isNotEmpty) return languages.first == 'en';
    return false;
  }

  String get footerText => (json['footer_text'] ?? '').toString();

  bool extraFlag(String key, {bool fallback = false}) {
    final value = _extras[key];
    return value is bool ? value : fallback;
  }

  bool get greeting => extraFlag('greeting', fallback: true);
  bool get savings => extraFlag('savings', fallback: true);
  bool get bestSeller => extraFlag('best_seller');
  bool get pickupStub => extraFlag('pickup_stub');

  String get qr {
    final value = (_extras['qr'] ?? 'none').toString();
    return qrChoices.contains(value) ? value : 'none';
  }

  String get signature => (_extras['signature'] ?? '').toString();

  List<String> get dailyLines {
    final raw = _extras['daily_lines'];
    if (raw is! List) return const [];
    return [
      for (final line in raw)
        if (line.toString().trim().isNotEmpty) line.toString().trim(),
    ];
  }

  ReceiptCoupon? get coupon => ReceiptCoupon.fromJson(_extras['coupon']);

  ReceiptLoyalty? get loyalty => ReceiptLoyalty.fromJson(_extras['loyalty']);

  String get restaurantName => (profile['restaurant_name'] ?? '').toString();
  String get logoUrl => (profile['logo_url'] ?? '').toString();
  String get menuUrl => (profile['menu_url'] ?? '').toString();
  String get phone => (profile['phone'] ?? '').toString();
  String get branchName => (profile['branch_name'] ?? '').toString();
  String get branchAddress => (profile['branch_address'] ?? '').toString();
  String get vatNumber => (profile['vat_number'] ?? '').toString();
  String get crNumber => (profile['cr_number'] ?? '').toString();
  String get paymentQrUrl => (json['payment_qr_code_url'] ?? '').toString();

  /// The line printed today: the same on every receipt of the day.
  String? dailyLine(DateTime day) {
    final lines = dailyLines;
    if (lines.isEmpty) return null;
    final dayNumber = DateTime.utc(day.year, day.month, day.day)
            .millisecondsSinceEpoch ~/
        Duration.millisecondsPerDay;
    return lines[dayNumber % lines.length];
  }

  ReceiptSettings withFlag(String flag, bool on) =>
      ReceiptSettings({...json, flag: on});

  ReceiptSettings withExtra(String key, Object? value) =>
      ReceiptSettings({...json, 'receipt_extras': {..._extras, key: value}});

  /// The url the upload endpoint answered with. Nothing is derived here.
  ReceiptSettings withPaymentQrUrl(String url) =>
      ReceiptSettings({...json, 'payment_qr_code_url': url});

  ReceiptSettings withLogoUrl(String url) => ReceiptSettings({
        ...json,
        'profile': {...profile, 'logo_url': url},
      });

  ReceiptSettings withFooter(String text) =>
      ReceiptSettings({...json, 'footer_text': text});

  ReceiptSettings withEnglish(bool english) => ReceiptSettings({
        ...json,
        'receipt_languages': [english ? 'en' : 'ar'],
      });

  ReceiptSettings withDailyLines(List<String> lines) => withExtra(
        'daily_lines',
        [
          for (final line in lines)
            if (line.trim().isNotEmpty) line.trim(),
        ],
      );

  /// What the owner app may change. The header and the best sellers stay the
  /// server's, exactly as the till sends them back.
  Map<String, dynamic> toServer() => {
        for (final flag in flags) flag: shows(flag),
        'footer_text': footerText,
        'receipt_languages': [english ? 'en' : 'ar'],
        'receipt_extras': {
          'greeting': greeting,
          'savings': savings,
          'best_seller': bestSeller,
          'pickup_stub': pickupStub,
          'qr': qr,
          'signature': signature,
          'daily_lines': dailyLines,
          'coupon': coupon?.toJson(),
          'loyalty': loyalty?.toJson(),
        },
      };
}

class ReceiptCoupon {
  const ReceiptCoupon({
    required this.code,
    required this.percent,
    required this.days,
    this.minOrder,
  });

  final String code;
  final int percent;
  final int days;
  final double? minOrder;

  static ReceiptCoupon? fromJson(Object? value) {
    if (value is! Map) return null;
    final code = (value['code'] ?? '').toString().trim();
    final percent = int.tryParse('${value['percent'] ?? ''}') ?? 0;
    if (code.isEmpty || percent <= 0) return null;
    final minOrder = value['min_order'];
    return ReceiptCoupon(
      code: code,
      percent: percent,
      days: int.tryParse('${value['days'] ?? ''}') ?? 7,
      minOrder: minOrder is num
          ? minOrder.toDouble()
          : double.tryParse('$minOrder'),
    );
  }

  Map<String, Object?> toJson() => {
        'code': code,
        'percent': percent,
        'days': days,
        'min_order': minOrder,
      };

  /// The server's own limits: percent 1-90, days 1-365.
  ReceiptCoupon clamped() => ReceiptCoupon(
        code: code,
        percent: percent.clamp(1, 90),
        days: days.clamp(1, 365),
        minOrder: minOrder,
      );
}

class ReceiptLoyalty {
  const ReceiptLoyalty({required this.goal, required this.reward});

  final int goal;
  final String reward;

  static ReceiptLoyalty? fromJson(Object? value) {
    if (value is! Map) return null;
    final goal = int.tryParse('${value['goal'] ?? ''}') ?? 0;
    final reward = (value['reward'] ?? '').toString().trim();
    if (goal < 2 || reward.isEmpty) return null;
    return ReceiptLoyalty(goal: goal, reward: reward);
  }

  Map<String, Object?> toJson() => {'goal': goal, 'reward': reward};

  /// The server accepts a goal between 2 and 30.
  ReceiptLoyalty clamped() =>
      ReceiptLoyalty(goal: goal.clamp(2, 30), reward: reward);
}

/// The words printed on the paper, in the language the receipt is set to.
class ReceiptWords {
  const ReceiptWords({required this.english});

  final bool english;

  String _pick(String arabic, String latin) => english ? latin : arabic;

  String get orderNo => _pick('رقم الطلب', 'Order No.');
  String get date => _pick('التاريخ', 'Date');
  String get time => _pick('الوقت', 'Time');
  String get table => _pick('الطاولة', 'Table');
  String get guests => _pick('الضيوف', 'Guests');
  String get cashier => _pick('الكاشير', 'Cashier');
  String get quantity => _pick('ك', 'Qty');
  String get item => _pick('الصنف', 'Item');
  String get amount => _pick('المبلغ', 'Amount');
  String get each => _pick('للواحدة', 'each');
  String get bestSeller => _pick('الأكثر طلبًا', 'Best seller');
  String get subtotal => _pick('المجموع', 'Subtotal');
  String get discount => _pick('الخصم', 'Discount');
  String get service => _pick('الخدمة', 'Service');
  String get tax => _pick('الضريبة', 'Tax');
  String get delivery => _pick('التوصيل', 'Delivery');
  String get total => _pick('الإجمالي', 'Total');
  String get currency => _pick('ج.م', 'EGP');
  String get paid => _pick('مدفوع', 'PAID');
  String get unpaid => _pick('غير مدفوع', 'UNPAID');
  String get change => _pick('الباقي للعميل', 'Change');
  String get due => _pick('المستحق', 'Amount due');
  String get deliverTo => _pick('التوصيل إلى', 'Deliver to');
  String get customer => _pick('العميل', 'Customer');
  String get thanks => _pick('شكرًا لزيارتكم', 'Thank you for visiting');
  String get pickupStub => _pick('قسيمة الاستلام', 'Pickup stub');
  String get pickupHint => _pick('أظهرها عند الاستلام', 'Show it at the counter');
  String get nextVisitCoupon =>
      _pick('كوبون زيارتك القادمة', 'Next visit coupon');
  String get off => _pick('خصم', 'OFF');
  String get menuQrTitle =>
      _pick('اطلب أونلاين في المرة القادمة', 'Order online next time');
  String get menuQrHint => _pick('امسح الكود لفتح المنيو.', 'Scan to open the menu.');
  String get paymentQrTitle => _pick('ادفع بالكود', 'Pay by QR');
  String get paymentQrHint =>
      _pick('امسح الكود من تطبيق البنك.', 'Scan it with your bank app.');

  String greeting(String name, DateTime at) {
    if (at.hour < 12) return _pick('صباح الخير يا $name', 'Good morning, $name');
    if (at.hour < 17) return _pick('نهارك سعيد يا $name', 'Good afternoon, $name');
    return _pick('مساء الخير يا $name', 'Good evening, $name');
  }

  String saved(String amount) =>
      _pick('وفّرت اليوم $amount $currency', 'You saved $amount $currency today');

  String loyaltyLeft(int left, String reward) => left == 0
      ? _pick('مبروك! هذه الزيارة عليها $reward', 'Congrats! This visit earns you $reward')
      : _pick('باقٍ $left زيارات وتحصل على $reward', '$left more visits to get $reward');

  String loyaltyInvite(int goal, String reward) => _pick(
        'سجّل رقمك مع الكاشير: كل $goal زيارات تحصل على $reward',
        'Leave your number: every $goal visits earn you $reward',
      );

  String coupon({required String validUntil, String? minOrder}) => minOrder == null
      ? _pick('على أي طلب · صالح حتى $validUntil', 'On any order · valid until $validUntil')
      : _pick(
          'على أي طلب فوق $minOrder $currency · صالح حتى $validUntil',
          'On any order over $minOrder $currency · valid until $validUntil',
        );

  /// The counter at the end of `ORD_2026_12_13_2315_00004` is what people call out.
  static String shortNumber(String number) {
    final tail = number.split(RegExp(r'[_\-/ ]')).last;
    final counter = int.tryParse(tail);
    return counter == null ? number : '$counter';
  }

  static String day(DateTime at) =>
      '${at.day.toString().padLeft(2, '0')}/${at.month.toString().padLeft(2, '0')}/${at.year}';

  static String clock(DateTime at, {bool english = false}) {
    final hour = at.hour % 12 == 0 ? 12 : at.hour % 12;
    final minute = at.minute.toString().padLeft(2, '0');
    final suffix = at.hour < 12
        ? (english ? 'AM' : 'ص')
        : (english ? 'PM' : 'م');
    return '$hour:$minute $suffix';
  }

  /// Grouping-free money, the way the paper prints it.
  static String money(double value) {
    final negative = value < 0;
    final fixed = value.abs().toStringAsFixed(2);
    final parts = fixed.split('.');
    return '${negative ? '−' : ''}${parts[0]}.${parts[1]}';
  }

  /// `12.5` → `12.5`, `12.0` → `12`.
  static String plain(double value) =>
      value == value.roundToDouble() ? '${value.round()}' : '$value';

  static int clampInt(int value, int low, int high) =>
      math.min(high, math.max(low, value));
}
