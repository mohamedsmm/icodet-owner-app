import 'package:material_ui/material_ui.dart';

import 'package:owner/api/models/receipt_settings.dart';

/// The receipt as the till prints it, in the same order as
/// `receipt_paper.dart` on the Windows till: header, greeting, order badge,
/// facts, items, totals, payment, savings, customer, loyalty, daily line,
/// signature, coupon, QR, thanks and footer, pickup stub, sign-off.
///
/// The order numbers are a sample: the preview has no order to print. Every
/// other line comes from the settings the owner is editing.
class ReceiptPreview extends StatelessWidget {
  const ReceiptPreview({super.key, required this.settings, this.at});

  final ReceiptSettings settings;
  final DateTime? at;

  @override
  Widget build(BuildContext context) {
    final english = settings.english;
    final words = ReceiptWords(english: english);
    final now = at ?? DateTime(2026, 12, 14, 14, 35);
    return Directionality(
      textDirection: english ? TextDirection.ltr : TextDirection.rtl,
      child: Container(
        width: double.infinity,
        color: Colors.white,
        padding: const EdgeInsets.fromLTRB(14, 16, 14, 18),
        child: DefaultTextStyle(
          // Merge with the app style so the paper keeps the app's Arabic font;
          // a bare TextStyle printed the receipt in tofu boxes.
          style: DefaultTextStyle.of(context).style.copyWith(
                color: const Color(0xFF000000),
                fontSize: 12,
                height: 1.45,
              ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (_anyHeader) _header(words),
              if (settings.greeting && settings.shows('show_customer_name'))
                Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: Text(
                    words.greeting('أحمد', now),
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                        fontSize: 15, fontWeight: FontWeight.w600),
                  ),
                ),
              const SizedBox(height: 10),
              _orderBadge(words),
              const SizedBox(height: 8),
              _facts(words, now),
              const _Dashed(),
              _items(words),
              const _Rule(thickness: 1),
              ..._totals(words),
              ..._payment(words),
              if (settings.savings) _savings(words),
              if (_showCustomer) _customer(words),
              if (settings.loyalty != null) ...[
                const _Dashed(),
                _loyalty(words, settings.loyalty!),
              ],
              if (settings.dailyLine(now) != null) _quote(settings.dailyLine(now)!),
              if (settings.signature.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: Text(
                    settings.signature,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                        fontSize: 14, fontWeight: FontWeight.w500),
                  ),
                ),
              if (settings.coupon != null) _coupon(words, settings.coupon!, now),
              if (settings.qr != 'none') ...[
                const _Dashed(),
                _qr(words),
              ],
              const SizedBox(height: 10),
              // The footer is the owner's own closing line and takes the place
              // of the default thank-you. Printing both put the same sentence
              // twice on the customer's receipt.
              if (settings.footerText.isEmpty)
                Text(words.thanks,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                        fontSize: 12, fontWeight: FontWeight.w500))
              else
                Text(settings.footerText,
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 10.5)),
              if (settings.pickupStub) _pickupStub(words),
              const _Rule(thickness: 1),
              Center(
                child: Text('iCodet · SMART RESTAURANT SOLUTIONS',
                    textDirection: TextDirection.ltr,
                    style: const TextStyle(fontSize: 8.5, letterSpacing: 1.2)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  bool get _anyHeader =>
      settings.shows('show_restaurant_logo') ||
      (settings.shows('show_restaurant_name') && settings.restaurantName.isNotEmpty) ||
      _headerDetails.isNotEmpty;

  String get _headerDetails => [
        if (settings.shows('show_branch_name') && settings.branchName.isNotEmpty)
          settings.branchName,
        if (settings.shows('show_branch_address') &&
            settings.branchAddress.isNotEmpty)
          settings.branchAddress,
      ].join(' · ');

  String get _headerIds => [
        if (settings.phone.isNotEmpty) settings.phone,
        if (settings.shows('show_vat_number') && settings.vatNumber.isNotEmpty)
          'الضريبة ${settings.vatNumber}',
        if (settings.shows('show_cr_number') && settings.crNumber.isNotEmpty)
          'CR ${settings.crNumber}',
      ].join(' · ');

  Widget _header(ReceiptWords words) {
    final initials = settings.restaurantName
        .split(RegExp(r'\s+'))
        .where((word) => word.isNotEmpty)
        .take(2)
        .map((word) => word.characters.first)
        .join();
    return Container(
      padding: const EdgeInsets.only(bottom: 10),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: Color(0xFF000000), width: 1.6)),
      ),
      child: Row(
        children: [
          if (settings.shows('show_restaurant_logo')) ...[
            Container(
              width: 44,
              height: 44,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                border: Border.all(color: const Color(0xFF000000), width: 1.6),
                borderRadius: BorderRadius.circular(12),
              ),
              child: _mark(settings.logoUrl, initials),
            ),
            const SizedBox(width: 10),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (settings.shows('show_restaurant_name') &&
                    settings.restaurantName.isNotEmpty)
                  Text(settings.restaurantName,
                      style: const TextStyle(
                          fontSize: 16, fontWeight: FontWeight.w600, height: 1.2)),
                if (_headerDetails.isNotEmpty)
                  Text(_headerDetails, style: const TextStyle(fontSize: 9.5)),
                if (_headerIds.isNotEmpty)
                  Text(_headerIds,
                      textDirection: TextDirection.ltr,
                      style: const TextStyle(fontSize: 9.5)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _orderBadge(ReceiptWords words) {
    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: const Color(0xFF000000), width: 1.4),
        borderRadius: BorderRadius.circular(9),
      ),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Column(
                  children: [
                    Text(words.orderNo, style: const TextStyle(fontSize: 9)),
                    const Text('42',
                        textDirection: TextDirection.ltr,
                        style: TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.w600,
                            height: 1.1)),
                  ],
                ),
              ),
            ),
            if (settings.shows('show_order_type'))
              Container(
                color: const Color(0xFF000000),
                padding: const EdgeInsets.symmetric(horizontal: 12),
                alignment: Alignment.center,
                child: Text('صالة',
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.w600)),
              ),
          ],
        ),
      ),
    );
  }

  Widget _facts(ReceiptWords words, DateTime now) {
    final facts = <(String, String)>[
      (words.date, ReceiptWords.day(now)),
      (words.time, ReceiptWords.clock(now, english: settings.english)),
      if (settings.shows('show_table_number')) (words.table, 'طاولة 7'),
      if (settings.shows('show_total_guest')) (words.guests, '3'),
      (words.cashier, 'محمود'),
    ];
    // A Wrap, not a Row: five facts do not fit the paper width on a phone, and
    // an overflowing row is exactly what the owner must never see.
    return Wrap(
      spacing: 12,
      runSpacing: 6,
      children: [
        for (final (label, value) in facts)
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: const TextStyle(fontSize: 9)),
              Text(
                value,
                // A date must not break across two lines on the paper.
                softWrap: false,
                maxLines: 1,
                style: const TextStyle(
                    fontSize: 11, fontWeight: FontWeight.w500),
              ),
            ],
          ),
      ],
    );
  }

  Widget _items(ReceiptWords words) {
    const small = TextStyle(fontSize: 9.5);
    Widget row(Widget quantity, Widget name, Widget amount) => Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(width: 30, child: quantity),
            Expanded(child: name),
            SizedBox(
              width: 64,
              child: Align(
                  alignment: AlignmentDirectional.centerEnd, child: amount),
            ),
          ],
        );
    final items = <(int, String, double, double)>[
      (2, 'شاورما لحم', 95, 190),
      (1, 'عصير مانجو', 45, 45),
      (1, 'برجر دجاج', 50, 50),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.only(bottom: 4),
          margin: const EdgeInsets.only(bottom: 6),
          decoration: const BoxDecoration(
            border: Border(
                bottom: BorderSide(color: Color(0xFF000000), width: 0.8)),
          ),
          child: DefaultTextStyle.merge(
            style: const TextStyle(fontSize: 9, fontWeight: FontWeight.w600),
            child: row(Text(words.quantity), Text(words.item), Text(words.amount)),
          ),
        ),
        for (final (index, item) in items.indexed)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: row(
              Text('${item.$1}×',
                  style: const TextStyle(
                      fontSize: 12, fontWeight: FontWeight.w500)),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(item.$2,
                            style: const TextStyle(fontSize: 12)),
                      ),
                      if (settings.bestSeller && index == 0) ...[
                        const SizedBox(width: 4),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 4, vertical: 1),
                          decoration: BoxDecoration(
                            border: Border.all(
                                color: const Color(0xFF000000), width: 0.8),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(words.bestSeller,
                              style: const TextStyle(fontSize: 7.5)),
                        ),
                      ],
                    ],
                  ),
                  if (item.$1 > 1)
                    Text('${ReceiptWords.money(item.$3)} ${words.each}',
                        style: small),
                ],
              ),
              Text(ReceiptWords.money(item.$4),
                  textDirection: TextDirection.ltr,
                  style: const TextStyle(fontSize: 12)),
            ),
          ),
      ],
    );
  }

  List<Widget> _totals(ReceiptWords words) {
    Widget line(String label, String value, {bool minus = false}) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 1.5),
          child: Row(children: [
            Expanded(child: Text(label, style: const TextStyle(fontSize: 11))),
            Text('${minus ? '−' : ''}$value',
                textDirection: TextDirection.ltr,
                style: const TextStyle(fontSize: 11)),
          ]),
        );
    const tax = 37.80;
    return [
      line(words.subtotal, '285.00'),
      line(words.discount, '15.00', minus: true),
      if (settings.shows('show_tax')) line(words.tax, ReceiptWords.money(tax)),
      const _Rule(thickness: 2),
      Row(
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        children: [
          Expanded(
            child: Text(words.total,
                style:
                    const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
          ),
          Text('307.80',
              textDirection: TextDirection.ltr,
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w600)),
          const SizedBox(width: 4),
          Text(words.currency, style: const TextStyle(fontSize: 10)),
        ],
      ),
      const _Rule(thickness: 2),
    ];
  }

  List<Widget> _payment(ReceiptWords words) {
    final details = settings.shows('show_payment_details');
    final status = settings.shows('show_payment_status');
    if (!details && !status) return const [];
    return [
      if (status)
        Center(
          child: Container(
            margin: const EdgeInsets.symmetric(vertical: 5),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
            decoration: BoxDecoration(
              color: const Color(0xFF000000),
              borderRadius: BorderRadius.circular(5),
            ),
            child: Text(words.paid,
                style: TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w600)),
          ),
        ),
      if (details) ...[
        Row(children: [
          Expanded(
              child: Text('كاش', style: const TextStyle(fontSize: 11))),
          Text('350.00',
              textDirection: TextDirection.ltr,
              style: const TextStyle(fontSize: 11)),
        ]),
        Row(children: [
          Expanded(
              child: Text(words.change,
                  style: const TextStyle(
                      fontSize: 11, fontWeight: FontWeight.w600))),
          Text('42.20',
              textDirection: TextDirection.ltr,
              style: const TextStyle(
                  fontSize: 11, fontWeight: FontWeight.w600)),
        ]),
      ],
    ];
  }

  Widget _savings(ReceiptWords words) => Container(
        margin: const EdgeInsets.only(top: 9),
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
        decoration: BoxDecoration(
          border: Border.all(color: const Color(0xFF000000), width: 1.4),
          borderRadius: BorderRadius.circular(9),
        ),
        child: Row(children: [
          Container(
            width: 24,
            height: 24,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
                color: Color(0xFF000000), shape: BoxShape.circle),
            child: Text('%',
                style: TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w600)),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(words.saved('15.00'),
                style: const TextStyle(
                    fontSize: 11, fontWeight: FontWeight.w500)),
          ),
        ]),
      );

  bool get _showCustomer =>
      settings.shows('show_customer_name') ||
      settings.shows('show_customer_phone') ||
      settings.shows('show_customer_address');

  Widget _customer(ReceiptWords words) {
    final parts = [
      if (settings.shows('show_customer_name')) 'أحمد محمود',
      if (settings.shows('show_customer_phone')) '0100 000 0000',
    ].join(' · ');
    return Container(
      margin: const EdgeInsets.only(top: 9),
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
      decoration: BoxDecoration(
        border: Border.all(color: const Color(0xFF000000), width: 1.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(words.customer,
              style: const TextStyle(
                  fontSize: 9, fontWeight: FontWeight.w600)),
          if (parts.isNotEmpty)
            Text(parts,
                style: const TextStyle(
                    fontSize: 12, fontWeight: FontWeight.w600)),
          if (settings.shows('show_customer_address'))
            const Text('شارع الجمهورية، السويس',
                style: TextStyle(fontSize: 10.5)),
        ],
      ),
    );
  }

  Widget _loyalty(ReceiptWords words, ReceiptLoyalty loyalty) {
    const stamped = 3;
    return Column(children: [
      Wrap(
        spacing: 5,
        runSpacing: 5,
        alignment: WrapAlignment.center,
        children: [
          for (var i = 1; i <= loyalty.goal; i++)
            Container(
              width: 18,
              height: 18,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: i <= stamped ? const Color(0xFF000000) : Colors.white,
                shape: BoxShape.circle,
                border:
                    Border.all(color: const Color(0xFF000000), width: 1.4),
              ),
              child: i <= stamped
                  ? const Icon(Icons.star, size: 9, color: Colors.white)
                  : Text('$i', style: const TextStyle(fontSize: 8.5)),
            ),
        ],
      ),
      const SizedBox(height: 5),
      Text(words.loyaltyLeft(loyalty.goal - stamped, loyalty.reward),
          textAlign: TextAlign.center, style: const TextStyle(fontSize: 10.5)),
    ]);
  }

  Widget _quote(String line) => Container(
        margin: const EdgeInsets.only(top: 9),
        padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 8),
        decoration: BoxDecoration(
          border: Border.all(color: const Color(0xFF000000), width: 1.4),
          borderRadius: BorderRadius.circular(9),
        ),
        child: Text(line,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 11)),
      );

  Widget _coupon(ReceiptWords words, ReceiptCoupon coupon, DateTime now) {
    final until = now.add(Duration(days: coupon.days));
    final minOrder = coupon.minOrder;
    return Container(
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.all(9),
      decoration: BoxDecoration(
        border: Border.all(color: const Color(0xFF000000), width: 1.4),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(children: [
        Column(children: [
          Text('${coupon.percent}%',
              textDirection: TextDirection.ltr,
              style: const TextStyle(
                  fontSize: 24, fontWeight: FontWeight.w600, height: 1)),
          Text(words.off, style: const TextStyle(fontSize: 9)),
        ]),
        Container(
            width: 1.4,
            height: 34,
            color: const Color(0xFF000000),
            margin: const EdgeInsets.symmetric(horizontal: 9)),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(words.nextVisitCoupon,
                style: const TextStyle(
                    fontSize: 11, fontWeight: FontWeight.w600)),
            Text(
              words.coupon(
                validUntil: ReceiptWords.day(until),
                minOrder: minOrder == null || minOrder <= 0
                    ? null
                    : minOrder.toStringAsFixed(0),
              ),
              style: const TextStyle(fontSize: 9.5),
            ),
          ]),
        ),
      ]),
    );
  }

  /// The restaurant's own logo once the server has one, and the initials the
  /// paper printed before. A picture that does not load leaves the initials in
  /// place rather than an empty box.
  Widget _mark(String url, String initials) {
    final fallback = Text(initials,
        style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600));
    final link = url.trim();
    if (link.isEmpty) return fallback;
    return Padding(
      padding: const EdgeInsets.all(3),
      child: Image.network(
        link,
        fit: BoxFit.contain,
        errorBuilder: (_, _, _) => fallback,
        loadingBuilder: (_, child, progress) =>
            progress == null ? child : fallback,
      ),
    );
  }

  Widget _qr(ReceiptWords words) {
    final menu = settings.qr == 'menu';
    // A payment code is the owner's own picture, so it is printed as it was
    // uploaded; the menu code is drawn from the menu link instead.
    final uploaded = settings.paymentQrUrl.trim();
    final drawn = menu || uploaded.isEmpty;
    return Row(children: [
      Container(
        width: 58,
        height: 58,
        alignment: Alignment.center,
        color: drawn ? const Color(0xFF000000) : const Color(0xFFFFFFFF),
        child: drawn
            ? const Icon(Icons.qr_code_2, size: 46, color: Colors.white)
            : Image.network(
                uploaded,
                fit: BoxFit.contain,
                errorBuilder: (_, _, _) =>
                    const Icon(Icons.qr_code_2, size: 46, color: Colors.black),
              ),
      ),
      const SizedBox(width: 9),
      Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(menu ? words.menuQrTitle : words.paymentQrTitle,
              style:
                  const TextStyle(fontSize: 11, fontWeight: FontWeight.w600)),
          Text(menu ? words.menuQrHint : words.paymentQrHint,
              style: const TextStyle(fontSize: 9.5)),
        ]),
      ),
    ]);
  }

  Widget _pickupStub(ReceiptWords words) => Padding(
        padding: const EdgeInsets.only(top: 10),
        child: Column(children: [
          const _Dashed(),
          Row(children: [
            Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(words.pickupStub,
                        style: const TextStyle(
                            fontSize: 11, fontWeight: FontWeight.w500)),
                    Text(words.pickupHint,
                        style: const TextStyle(fontSize: 9)),
                  ]),
            ),
            Text('42',
                textDirection: TextDirection.ltr,
                style: const TextStyle(
                    fontSize: 26, fontWeight: FontWeight.w600, height: 1)),
          ]),
          const SizedBox(height: 8),
        ]),
      );
}

class _Rule extends StatelessWidget {
  const _Rule({required this.thickness});

  final double thickness;

  @override
  Widget build(BuildContext context) => Container(
        height: thickness,
        color: const Color(0xFF000000),
        margin: const EdgeInsets.symmetric(vertical: 4),
      );
}

class _Dashed extends StatelessWidget {
  const _Dashed();

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, constraints) {
          const dash = 4.0;
          final count = (constraints.maxWidth / (dash * 2)).floor();
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                for (var i = 0; i < count; i++)
                  Container(
                      width: dash, height: 1, color: const Color(0xFF000000)),
              ],
            ),
          );
        },
      );
}
