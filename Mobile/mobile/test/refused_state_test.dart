import 'package:domain_shared/domain_shared.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'support/harness.dart';

/// The refused ending: the customer must be able to open his own request, see that it closed with
/// only the visit fee charged, and get no rating offer (the server refuses one on that ending).
void main() {
  loadTajawal();

  Future<void> refuse(WidgetTester tester, RecordingBackend b, String id) async {
    await tester.runAsync(() => b.updateStatus(id, RequestStatus.onTheWay));
    await tester.runAsync(() => b.updateStatus(id, RequestStatus.arrived));
    await tester.runAsync(() => b.declineRepair(id));
  }

  for (final dark in [false, true]) {
    final theme = dark ? 'dark' : 'light';

    testWidgets('refused request opens from the list and shows the visit fee only [$theme]', (tester) async {
      final b = await setup(tester, dark: dark);
      await refuse(tester, b, 'r1');
      await login(tester, 'customer@test.com');
      await tester.tap(find.text('طلباتي').last);
      await settle(tester);
      await tester.tap(find.text('السابقة').first);
      await settle(tester);
      await tester.tap(find.text(technicianR1).first);
      await settle(tester);
      expect(screenText(tester), contains('الطلب اتقفل بعد الفحص'));
      expect(screenText(tester), contains('اللي اتحسب عليك'));
      expect(screenText(tester), contains('100'));
      expect(find.text('قيّم الفني'), findsNothing, reason: 'no rating on the refused ending');
      expect(find.text('أكّد المبلغ'), findsNothing);
    });
  }

  testWidgets('a refused request missing from the list still opens by id', (tester) async {
    final b = await setup(tester, dark: false);
    await refuse(tester, b, 'r1');
    b.dropFromList.add('r1');
    await login(tester, 'customer@test.com');
    final ctx = tester.element(find.byType(Scaffold).first);
    GoRouter.of(ctx).push('/customer/request/r1');
    await settle(tester);
    // The list leaves r1 out, so the screen can only be here because it was fetched by id.
    expect(screenText(tester), contains('الطلب اتقفل بعد الفحص'));
    expect(find.text('حدّث'), findsNothing);
  });
}
