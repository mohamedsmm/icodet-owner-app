/// Mock payloads for the /owner/* endpoints, shaped exactly like BACKEND.md.
///
/// Everything here is temporary: once the owner routes are live on production
/// the mock is only reached for a route the server still answers 404 to.
class MockOwnerApi {
  const MockOwnerApi._();

  static Map<String, dynamic>? handle(String path, Map<String, dynamic>? query) {
    if (path == '/pos/notifications') {
      return {
        'current_page': 1,
        'data': _notifications,
        'per_page': 20,
        'total': _notifications.length,
        'last_page': 1,
        'next_page_url': null,
        'prev_page_url': null,
      };
    }
    if (RegExp(r'^/pos/notifications/[^/]+/read$').hasMatch(path)) {
      return {'success': true};
    }
    if (path == '/platform/config') {
      return {
        'branch': {
          'id': 1,
          'name': 'المعادي',
          'address': '١٢ شارع ٩، المعادي، القاهرة',
        },
        'restaurant': {
          'cr_number': '123456',
          'vat_number': '300123456700003',
        },
      };
    }
    if (path == '/platform/branch') {
      return {
        'success': true,
        'branch': {'id': 1, 'name': 'فرع المعادي'},
      };
    }
    if (path == '/owner/license') {
      return _license;
    }
    if (path == '/pos/restaurant') {
      return {'restaurant': _restaurant};
    }
    if (path == '/pos/tax-settings') {
      return _taxSettings;
    }
    if (path == '/receipt-settings' || path == '/platform/receipt-settings') {
      return _receiptSettings;
    }
    if (path == '/pos/branches') {
      return {'branches': _branchesMock};
    }
    if (path == '/owner/overview') {
      return overview(branchId: _int(query?['branch_id']));
    }
    if (path.startsWith('/owner/settings/')) {
      final section = path.split('/').last;
      return _settings[section] ?? const {};
    }
    if (path == '/owner/sessions') {
      // The live server has no sessions route; the section reads devices.
      return {
        'devices': [
          {
            'id': '1',
            'name': 'iPhone 15 Pro',
            'last_used_at': DateTime.now().toIso8601String(),
            'current': true,
          },
          {
            'id': '2',
            'name': 'iPad Air',
            'last_used_at': DateTime.now()
                .subtract(const Duration(days: 2))
                .toIso8601String(),
            'current': false,
          },
        ],
      };
    }
    if (RegExp(r'^/owner/sessions/[^/]+$').hasMatch(path)) {
      return {'status': 'ok'};
    }
    if (RegExp(r'^/owner/devices/[^/]+/suspend$').hasMatch(path)) {
      return {'status': 'ok'};
    }
    if (path == '/owner/devices/pair') {
      return {'status': 'ok'};
    }
    if (path == '/owner/devices') {
      return {'devices': _devices, 'plan': _plan};
    }
    if (RegExp(r'^/owner/devices/\d+/(approve|decline|suspend|resume|sync)$')
        .hasMatch(path)) {
      return {'status': 'ok'};
    }
    if (path == '/owner/devices/activation-codes') {
      return {
        'code': 'K7M4P2QX',
        'expires_at':
            DateTime.now().add(const Duration(minutes: 10)).toIso8601String(),
        'share_text':
            'كود تفعيل جهاز iCodet: K7M4-P2QX، صالح لمدة 10 دقائق.',
      };
    }
    if (path == '/owner/staff') {
      return {'staff': _staff};
    }
    if (path == '/pos/roles') {
      return {
        'roles': [
          {'id': 1, 'name': 'cashier', 'display_name': 'كاشير'},
          {'id': 2, 'name': 'waiter', 'display_name': 'ويتر'},
          {'id': 3, 'name': 'branch_manager', 'display_name': 'مدير فرع'},
        ],
      };
    }
    if (path == '/pos/staff') {
      return {'staff': _staff};
    }
    if (RegExp(r'^/owner/staff/\d+/active$').hasMatch(path)) {
      return {'status': 'ok'};
    }
    if (RegExp(r'^/owner/staff/\d+/activation-code$').hasMatch(path)) {
      return {
        'code': 'ABCD2345',
        'expires_at':
            DateTime.now().add(const Duration(minutes: 30)).toIso8601String(),
        'share_text':
            'كود دخول iCodet POS: ABCD2345، صالح 30 دقيقة ولمرة واحدة.',
      };
    }
    if (path == '/owner/shifts') {
      return {'shifts': _shifts};
    }
    final shiftDetail = RegExp(r'^/owner/shifts/(\d+)$').firstMatch(path);
    if (shiftDetail != null) {
      final id = int.parse(shiftDetail.group(1)!);
      return _shifts.firstWhere(
        (shift) => shift['id'] == id,
        orElse: () => _shifts.first,
      );
    }
    if (RegExp(r'^/owner/shifts/\d+/(approve|request-explanation|request-close)$')
        .hasMatch(path)) {
      return {'status': 'ok'};
    }
    if (path == '/owner/menu/items') {
      return {
        'branch': {'id': 1, 'name': 'المعادي'},
        'items': _items,
      };
    }
    if (RegExp(r'^/owner/menu/items/\d+$').hasMatch(path)) {
      return {'status': 'ok'};
    }
    if (path == '/owner/reports/sales') {
      return salesReport(period: (query?['period'] ?? 'week').toString());
    }
    if (path == '/owner/approval-requests') {
      final decided = query?['status'] == 'decided';
      return {
        'requests': decided ? _decided : _pending,
        'generated_at': DateTime.now().toIso8601String(),
      };
    }
    if (RegExp(r'^/owner/approval-requests/[^/]+/decide$').hasMatch(path)) {
      return {'status': 'ok'};
    }
    return null;
  }

  static Map<String, dynamic> salesReport({String period = 'week'}) {
    final isDay = period == 'day';
    final isMonth = period == 'month';
    final series = isDay
        ? const [
            ['12م', 2100, 2400],
            ['2م', 5400, 4900],
            ['4م', 6900, 6100],
            ['6م', 9800, 8700],
            ['8م', 14200, 12300],
            ['9م', 9850, 8700],
          ]
        : isMonth
            ? const [
                ['أ1', 251000, 244000],
                ['أ2', 268400, 251300],
                ['أ3', 274100, 259900],
                ['أ4', 282000, 257000],
              ]
            : const [
                ['سبت', 39000, 37500],
                ['حد', 31500, 33100],
                ['اتنين', 33800, 30200],
                ['تلات', 35200, 34900],
                ['أربع', 41900, 38800],
                ['خميس', 52300, 47100],
                ['جمعة', 48250, 46400],
              ];
    final gross = series.fold<num>(0, (sum, row) => sum + (row[1] as num));
    final previousNet = series.fold<num>(0, (sum, row) => sum + (row[2] as num));
    final discounts = (gross * 0.031).roundToDouble();
    final refunds = (gross * 0.012).roundToDouble();
    final net = gross - discounts - refunds;
    final tax = (net * 0.14).roundToDouble();
    final orders = isDay ? 186 : isMonth ? 4380 : 1214;

    return {
      'period': {
        'from': DateTime.now().toIso8601String(),
        'to': DateTime.now().toIso8601String(),
        'label': isDay ? 'اليوم' : isMonth ? 'الشهر' : 'الأسبوع',
      },
      'summary': {
        'gross': gross,
        'discounts': discounts,
        'refunds': refunds,
        'net': net,
        'tax': tax,
        'cost': null,
        'profit': null,
        'orders': orders,
        'avg_ticket': (net / orders).roundToDouble(),
      },
      'previous': {
        'net': previousNet,
        'orders': (orders * 0.92).round(),
        'avg_ticket': (previousNet / (orders * 0.92)).roundToDouble(),
        'discounts': (previousNet * 0.028).roundToDouble(),
        'refunds': (previousNet * 0.015).roundToDouble(),
      },
      'series': [
        for (final row in series)
          {'label': row[0], 'value': row[1], 'previous': row[2]},
      ],
      'order_types': [
        {'key': 'dine_in', 'sales': (net * 0.46).roundToDouble(), 'pct': 46},
        {'key': 'takeaway', 'sales': (net * 0.22).roundToDouble(), 'pct': 22},
        {'key': 'delivery', 'sales': (net * 0.19).roundToDouble(), 'pct': 19},
        {'key': 'apps', 'sales': (net * 0.13).roundToDouble(), 'pct': 13},
      ],
      'payment_methods': [
        {'key': 'cash', 'sales': (net * 0.58).roundToDouble(), 'pct': 58},
        {'key': 'card', 'sales': (net * 0.31).roundToDouble(), 'pct': 31},
        {'key': 'wallet', 'sales': (net * 0.11).roundToDouble(), 'pct': 11},
      ],
      'branches': const [
        {'id': 1, 'name': 'المعادي', 'sales': 21400.0, 'delta_pct': 8},
        {'id': 2, 'name': 'مدينة نصر', 'sales': 18250.0, 'delta_pct': 21},
        {'id': 3, 'name': 'الشيخ زايد', 'sales': 8600.0, 'delta_pct': -6},
      ],
      'items': const [
        {'id': 1, 'name': 'شاورما فراخ', 'qty': 64, 'sales': 5440.0, 'cost': null, 'profit': null, 'margin_pct': null},
        {'id': 2, 'name': 'شاورما لحمة', 'qty': 41, 'sales': 4510.0, 'cost': null, 'profit': null, 'margin_pct': null},
        {'id': 3, 'name': 'وجبة عائلية', 'qty': 31, 'sales': 13020.0, 'cost': null, 'profit': null, 'margin_pct': null},
        {'id': 4, 'name': 'وجبة فراخ مشوية', 'qty': 22, 'sales': 3960.0, 'cost': null, 'profit': null, 'margin_pct': null},
        {'id': 5, 'name': 'بيبسي', 'qty': 96, 'sales': 1920.0, 'cost': null, 'profit': null, 'margin_pct': null},
        {'id': 6, 'name': 'عصير مانجا', 'qty': 28, 'sales': 1260.0, 'cost': null, 'profit': null, 'margin_pct': null},
      ],
      'staff': const [
        {'id': 1, 'name': 'سارة أحمد', 'sales': 18600.0, 'orders': 64, 'discount_pct': 2.1, 'cancels': 1, 'flag': false},
        {'id': 2, 'name': 'كريم حسن', 'sales': 15900.0, 'orders': 52, 'discount_pct': 6.8, 'cancels': 7, 'flag': true},
        {'id': 3, 'name': 'محمود علي', 'sales': 13200.0, 'orders': 48, 'discount_pct': 1.4, 'cancels': 0, 'flag': false},
        {'id': 4, 'name': 'منى سمير', 'sales': 7100.0, 'orders': 22, 'discount_pct': 0.9, 'cancels': 0, 'flag': false},
      ],
      'heatmap': {
        'days': const ['سبت', 'حد', 'اتنين', 'تلات', 'أربع', 'خميس', 'جمعة'],
        'hours': const [12, 13, 14, 15, 16, 17, 18, 19, 20, 21, 22, 23],
        'values': const [
          [900, 1400, 1800, 1300, 900, 1000, 1400, 1900, 2400, 2600, 2000, 1100],
          [700, 1100, 1400, 1000, 700, 800, 1100, 1500, 1900, 2000, 1600, 900],
          [650, 1000, 1300, 950, 650, 750, 1000, 1400, 1800, 1900, 1500, 850],
          [700, 1100, 1400, 1000, 700, 800, 1100, 1500, 1900, 2000, 1600, 900],
          [800, 1300, 1650, 1200, 800, 950, 1300, 1800, 2200, 2400, 1900, 1050],
          [1000, 1600, 2000, 1450, 1000, 1150, 1600, 2150, 2700, 2900, 2300, 1300],
          [950, 1500, 1900, 1400, 950, 1100, 1500, 2050, 2600, 2750, 2200, 1200],
        ],
      },
    };
  }

  static List<Map<String, Object?>> get _pending {
    final now = DateTime.now();
    return [
      {
        'uuid': 'demo-1',
        'action': 'discount',
        'amount': 310.0,
        'order_id': 1043,
        'reason': 'عميل دائم، تأخر الطلب 40 دقيقة',
        'meta': {'table': 'طاولة 7'},
        'cashier': 'سارة',
        'branch': 'المعادي',
        'status': 'pending',
        'expires_at': now.add(const Duration(seconds: 252)).toIso8601String(),
        'created_at': now.subtract(const Duration(seconds: 48)).toIso8601String(),
      },
      {
        'uuid': 'demo-2',
        'action': 'cancel_paid',
        'amount': 485.0,
        'order_id': 1039,
        'reason': 'العميل ألغى قبل التحضير',
        'meta': {'table': 'تيك أواي'},
        'cashier': 'كريم',
        'branch': 'مدينة نصر',
        'status': 'pending',
        'expires_at': now.add(const Duration(seconds: 167)).toIso8601String(),
        'created_at': now.subtract(const Duration(seconds: 133)).toIso8601String(),
      },
      {
        'uuid': 'demo-3',
        'action': 'refund',
        'amount': 120.0,
        'order_id': 1021,
        'reason': null,
        'meta': {'table': 'بطاقة'},
        'cashier': 'سارة',
        'branch': 'المعادي',
        'status': 'pending',
        'expires_at': now.add(const Duration(seconds: 58)).toIso8601String(),
        'created_at': now.subtract(const Duration(seconds: 242)).toIso8601String(),
      },
    ];
  }

  static const Map<String, Map<String, Object?>> _settings = {
    'approvals': {
      'discount_threshold_percent': 15,
      'approval_wait_minutes': 5,
      'cancel_paid_requires_approval': true,
      'refund_requires_approval': true,
      'biometric_for_big': true,
    },
    'cash': {
      'shortage_tolerance': 200.0,
      'blind_count': false,
      'force_day_close': true,
    },
    'notifications': {
      'shortage': true,
      'fraud': true,
      'device_offline': true,
      'stock': true,
      'daily_report': true,
      'daily_report_at': '23:00',
      'quiet': true,
      'quiet_from': '01:00',
      'quiet_to': '08:00',
    },
    'approvers': {
      'approvers': [
        {'user_id': 4, 'branch_id': 2, 'can_approve': true, 'name': 'منى سمير'},
        {'user_id': 2, 'branch_id': 1, 'can_approve': false, 'name': 'محمود علي'},
      ],
    },
  };

  static Map<String, Object?> get _license => {
        'state': 'expiring_soon',
        'locked_reason': null,
        'restaurant_status': 'active',
        'package': 'Pro',
        'package_type': 'monthly',
        'expires_at': DateTime.now()
            .add(const Duration(days: 9, hours: 12))
            .toUtc()
            .toIso8601String(),
        'grace_days': 7,
        'pos_enabled': true,
        'mode': 'online',
        'renewal_url_hint': 'dashboard',
        'usage': {
          'branches': 3,
          'devices': 4,
          'devices_limit': 6,
          'staff': 12,
        },
      };

  static List<Map<String, Object?>> get _notifications => [
        {
          'id': 'n1',
          'type': r'App\Notifications\OwnerApprovalRequestNotification',
          'data': {
            'title': 'طلب موافقة · خصم 15%',
            'body': 'سارة أحمد طلبت خصم 15% على فاتورة 420 ج.م',
            'branch': 'المعادي',
          },
          'created_at': DateTime.now()
              .subtract(const Duration(minutes: 2))
              .toIso8601String(),
          'read_at': null,
        },
        {
          'id': 'n2',
          'type': r'App\Notifications\OwnerDeviceOfflineNotification',
          'data': {
            'title': 'جهاز فصل · كاشير 2',
            'body': 'كاشير 2 في فرع مدينة نصر مش متصل من 12 دقيقة',
            'branch': 'مدينة نصر',
          },
          'created_at': DateTime.now()
              .subtract(const Duration(minutes: 25))
              .toIso8601String(),
          'read_at': null,
        },
        {
          'id': 'n3',
          'type': r'App\Notifications\OwnerSalesDropNotification',
          'data': {
            'title': 'المبيعات نزلت 18%',
            'body': 'مبيعات فرع الشيخ زايد أقل من نفس الوقت امبارح',
            'branch': 'الشيخ زايد',
          },
          'created_at': DateTime.now()
              .subtract(const Duration(hours: 2))
              .toIso8601String(),
          'read_at': DateTime.now()
              .subtract(const Duration(hours: 1))
              .toIso8601String(),
        },
      ];

  static const Map<String, Object?> _restaurant = {
    'id': 1,
    'name': 'مطعم الريف',
    'address': '١٢ شارع ٩، المعادي، القاهرة',
    'phone_code': '+20',
    'phone_number': '1001234567',
    'email': 'hello@icodet.net',
    'timezone': 'Africa/Cairo',
    'date_format': 'd/m/Y',
    'time_format': '12',
    'show_veg': true,
    'show_halal': false,
  };

  static const Map<String, Object?> _taxSettings = {
    'tax_mode': 'inclusive',
    'tax_inclusive': true,
    'include_charges_in_tax_base': false,
    'tax_percent': 14,
    'service_charge_percent': 12,
  };

  static const Map<String, Object?> _receiptSettings = {
    'show_logo': true,
    'show_qr': true,
    'show_cashier': true,
    'show_table': true,
    'show_tax_number': false,
    'footer_text': 'شكرًا لزيارتكم، نتشرف بخدمتكم تاني.',
    'receipt_languages': 'ar, en',
    'receipt_extras': {
      'qr': 'payment',
      'greeting': true,
      'savings': true,
      'best_seller': false,
      'signature': false,
      'daily_lines': ['عرض الغداء', 'خصم 10% على الحلو'],
      'coupon': 'WELCOME10',
      'loyalty': 'اجمع 10 نقاط مع كل طلب',
    },
  };

  static const List<Map<String, Object?>> _branchesMock = [
    {'id': 1, 'name': 'المعادي'},
    {'id': 2, 'name': 'مدينة نصر'},
    {'id': 3, 'name': 'الشيخ زايد'},
  ];

  static const Map<String, Object?> _plan = {
    'devices_used': 4,
    'devices_limit': 6,
  };

  static List<Map<String, Object?>> get _devices => [
        {
          'id': 1,
          'name': 'كاشير 1',
          'branch': 'المعادي',
          'status': 'active',
          'last_seen_at': DateTime.now()
              .subtract(const Duration(seconds: 8))
              .toIso8601String(),
        },
        {
          'id': 2,
          'name': 'كاشير 2',
          'branch': 'المعادي',
          'status': 'active',
          'last_seen_at': DateTime.now()
              .subtract(const Duration(seconds: 3))
              .toIso8601String(),
        },
        {
          'id': 3,
          'name': 'كاشير 1',
          'branch': 'مدينة نصر',
          'status': 'active',
          'last_seen_at': DateTime.now()
              .subtract(const Duration(seconds: 30))
              .toIso8601String(),
        },
        {
          'id': 9,
          'name': 'كاشير 1',
          'branch': 'الشيخ زايد',
          'status': 'offline',
          'last_seen_at': DateTime.now()
              .subtract(const Duration(minutes: 47))
              .toIso8601String(),
          'pending_orders': 6,
        },
        {
          'id': 10,
          'name': 'DESKTOP-4F2K',
          'branch': 'مدينة نصر',
          'status': 'pending',
          'os': 'Windows 11',
          'requested_by': 'كريم حسن',
          'city': 'القاهرة',
          'last_seen_at': DateTime.now().toIso8601String(),
        },
      ];

  static const List<Map<String, Object?>> _staff = [
    {'id': 1, 'name': 'سارة أحمد', 'role': 'كاشير', 'branch': 'المعادي', 'active': true, 'mobile': '01011112222'},
    {'id': 2, 'name': 'محمود علي', 'role': 'كاشير', 'branch': 'المعادي', 'active': true, 'mobile': '01022223333'},
    {'id': 3, 'name': 'كريم حسن', 'role': 'كاشير', 'branch': 'مدينة نصر', 'active': true, 'mobile': '01033334444'},
    {'id': 4, 'name': 'منى سمير', 'role': 'مدير فرع', 'branch': 'مدينة نصر', 'active': true, 'mobile': '01044445555'},
    {'id': 5, 'name': 'يوسف عادل', 'role': 'ويتر', 'branch': 'الشيخ زايد', 'active': false, 'mobile': '01055556666'},
  ];

  static const List<Map<String, Object?>> _shifts = [
    {
      'id': 1,
      'cashier': 'محمود علي',
      'branch': 'المعادي',
      'is_open': false,
      'expected': 14820.0,
      'counted': 14500.0,
      'cash_in': 500.0,
      'cash_out': 260.0,
      'cash_sales': 13980.0,
      'orders': 64,
      'approved': false,
      'tolerance': 200.0,
      'opened_at': '2026-12-14T09:00:00+02:00',
      'closed_at': '2026-12-14T20:50:00+02:00',
    },
    {
      'id': 2,
      'cashier': 'سارة أحمد',
      'branch': 'المعادي',
      'is_open': true,
      'expected': 6580.0,
      'cash_in': 300.0,
      'cash_out': 0.0,
      'cash_sales': 6280.0,
      'orders': 18,
      'approved': false,
      'tolerance': 200.0,
      'opened_at': '2026-12-14T16:00:00+02:00',
    },
    {
      'id': 3,
      'cashier': 'كريم حسن',
      'branch': 'مدينة نصر',
      'is_open': true,
      'expected': 11240.0,
      'cash_in': 500.0,
      'cash_out': 120.0,
      'cash_sales': 10860.0,
      'orders': 52,
      'approved': false,
      'tolerance': 200.0,
      'opened_at': '2026-12-14T12:00:00+02:00',
    },
    {
      'id': 4,
      'cashier': 'منى سمير',
      'branch': 'مدينة نصر',
      'is_open': false,
      'expected': 4100.0,
      'counted': 4100.0,
      'cash_in': 500.0,
      'cash_out': 0.0,
      'cash_sales': 3600.0,
      'orders': 21,
      'approved': true,
      'tolerance': 200.0,
      'opened_at': '2026-12-14T08:00:00+02:00',
      'closed_at': '2026-12-14T12:05:00+02:00',
    },
  ];

  static const List<Map<String, Object?>> _items = [
    {'id': 1, 'name': 'شاورما فراخ', 'category_id': 1, 'category': 'ساندوتشات', 'price': 85.0, 'cost': null, 'available': true},
    {'id': 2, 'name': 'شاورما لحمة', 'category_id': 1, 'category': 'ساندوتشات', 'price': 110.0, 'cost': null, 'available': true},
    {'id': 3, 'name': 'كريسبي', 'category_id': 1, 'category': 'ساندوتشات', 'price': 95.0, 'cost': null, 'available': false},
    {'id': 4, 'name': 'وجبة عائلية', 'category_id': 2, 'category': 'وجبات', 'price': 420.0, 'cost': null, 'available': true},
    {'id': 5, 'name': 'وجبة فراخ مشوية', 'category_id': 2, 'category': 'وجبات', 'price': 180.0, 'cost': null, 'available': true},
    {'id': 6, 'name': 'بيبسي', 'category_id': 3, 'category': 'مشروبات', 'price': 20.0, 'cost': null, 'available': true},
    {'id': 7, 'name': 'عصير مانجا', 'category_id': 3, 'category': 'مشروبات', 'price': 45.0, 'cost': null, 'available': true},
    {'id': 8, 'name': 'أم علي', 'category_id': 4, 'category': 'حلويات', 'price': 60.0, 'cost': null, 'available': true},
  ];

  static const List<Map<String, Object?>> _decided = [
    {
      'uuid': 'demo-4',
      'action': 'discount',
      'amount': 90.0,
      'order_id': 1012,
      'status': 'approved',
      'decided_at': '2026-12-14T14:15:00+02:00',
    },
    {
      'uuid': 'demo-5',
      'action': 'cancel_paid',
      'amount': 610.0,
      'order_id': 1008,
      'status': 'rejected',
      'decided_at': '2026-12-14T13:40:00+02:00',
    },
    {
      'uuid': 'demo-6',
      'action': 'refund',
      'amount': 75.0,
      'order_id': 1004,
      'status': 'expired',
      'decided_at': '2026-12-14T13:05:00+02:00',
    },
  ];

  static int? _int(Object? value) {
    if (value == null) return null;
    if (value is int) return value;
    return int.tryParse(value.toString());
  }

  static Map<String, dynamic> overview({int? branchId}) {
    final branches = _branches;
    final selected = branchId == null
        ? null
        : branches.firstWhere(
            (b) => b['id'] == branchId,
            orElse: () => branches.first,
          );
    final sales = selected == null
        ? branches.fold<double>(0, (sum, b) => sum + (b['sales'] as double))
        : selected['sales'] as double;
    final orders = selected == null
        ? branches.fold<int>(0, (sum, b) => sum + (b['orders'] as int))
        : selected['orders'] as int;
    final tablesBusy = selected == null
        ? branches.fold<int>(0, (sum, b) => sum + (b['busy'] as int))
        : selected['busy'] as int;
    final tablesTotal = selected == null
        ? branches.fold<int>(0, (sum, b) => sum + (b['total'] as int))
        : selected['total'] as int;
    final delta = selected == null ? 12 : selected['delta'] as int;

    return {
      'sales': sales,
      'orders': orders,
      'avg_ticket': orders == 0 ? 0 : double.parse((sales / orders).toStringAsFixed(2)),
      'tables': {'busy': tablesBusy, 'total': tablesTotal},
      'vs_yesterday_same_time_pct': delta,
      'forecast_end_of_day': (sales * 1.17 / 100).round() * 100,
      'hourly': _hourly,
      'branches': branches
          .map((b) => {
                'id': b['id'],
                'name': b['name'],
                'sales': b['sales'],
                'delta_pct': b['delta'],
                'shift_open': b['shift_open'],
                'online': b['online'],
              })
          .toList(),
      'alerts': {
        'pending_approvals': 3,
        'nearest_expiry_seconds': 58,
        'fraud_high_open': 2,
        'shortages': [
          {
            'session_id': 1,
            'branch': 'المعادي',
            'cashier': 'محمود',
            'amount': -320.0,
          }
        ],
        'devices_offline': [
          {
            'id': 9,
            'name': 'كاشير 1',
            'branch': 'الشيخ زايد',
            'last_sync_at': DateTime.now()
                .subtract(const Duration(minutes: 47))
                .toIso8601String(),
          }
        ],
        'devices_pending': 1,
        'stock_low': 0,
      },
      'unread_notifications': 3,
      'generated_at': DateTime.now().toIso8601String(),
    };
  }

  static const List<Map<String, Object>> _branches = [
    {
      'id': 1,
      'name': 'المعادي',
      'sales': 21400.0,
      'orders': 82,
      'busy': 7,
      'total': 10,
      'delta': 8,
      'shift_open': true,
      'online': true,
    },
    {
      'id': 2,
      'name': 'مدينة نصر',
      'sales': 18250.0,
      'orders': 68,
      'busy': 5,
      'total': 8,
      'delta': 21,
      'shift_open': true,
      'online': true,
    },
    {
      'id': 3,
      'name': 'الشيخ زايد',
      'sales': 8600.0,
      'orders': 36,
      'busy': 2,
      'total': 4,
      'delta': -6,
      'shift_open': true,
      'online': false,
    },
  ];

  static const List<Map<String, Object>> _hourly = [
    {'hour': 12, 'sales': 2100.0},
    {'hour': 13, 'sales': 3600.0},
    {'hour': 14, 'sales': 4200.0},
    {'hour': 15, 'sales': 2800.0},
    {'hour': 16, 'sales': 1900.0},
    {'hour': 17, 'sales': 2600.0},
    {'hour': 18, 'sales': 3400.0},
    {'hour': 19, 'sales': 4100.0},
    {'hour': 20, 'sales': 5400.0},
    {'hour': 21, 'sales': 6100.0},
    {'hour': 22, 'sales': 4900.0},
    {'hour': 23, 'sales': 3050.0},
  ];
}
