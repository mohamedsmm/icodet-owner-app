import 'package:flutter_test/flutter_test.dart';
import 'package:owner/core/api/mock_owner_api.dart';
import 'package:owner/features/home/domain/overview.dart';

void main() {
  test('parses the overview payload shape from BACKEND.md', () {
    final json = MockOwnerApi.overview();
    final overview = Overview.fromJson(json);

    expect(overview.sales.formatted, '48,250');
    expect(overview.orders, 186);
    expect(overview.tablesBusy, 14);
    expect(overview.tablesTotal, 22);
    expect(overview.vsYesterdayPct, 12);
    expect(overview.hourly.length, 12);
    expect(overview.branches.length, 3);
    expect(overview.branches.first.name, 'المعادي');
    expect(overview.alerts.pendingApprovals, 3);
    expect(overview.alerts.nearestExpirySeconds, 58);
    expect(overview.alerts.shortages.single.amount.isNegative, isTrue);
    expect(overview.alerts.devicesOffline.single.branch, 'الشيخ زايد');
  });

  test('a branch filter narrows the numbers', () {
    final overview = Overview.fromJson(MockOwnerApi.overview(branchId: 2));
    expect(overview.sales.formatted, '18,250');
    expect(overview.orders, 68);
    expect(overview.vsYesterdayPct, 21);
  });

  test('missing fields never throw', () {
    final overview = Overview.fromJson(const {});
    expect(overview.sales.piastres, 0);
    expect(overview.branches, isEmpty);
    expect(overview.alerts.pendingApprovals, 0);
  });
}
