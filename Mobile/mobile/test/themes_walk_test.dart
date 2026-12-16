import 'package:domain_shared/domain_shared.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/harness.dart';

/// Walks every tab and every detail screen in both themes. Any overflow or exception fails the test.
void main() {
  loadTajawal();

  for (final dark in [false, true]) {
    final theme = dark ? 'dark' : 'light';

    testWidgets('customer walks every tab and order state [$theme]', (tester) async {
      final b = await setup(tester, dark: dark);
      await login(tester, 'customer@test.com');
      for (final tab in ['طلباتي', 'إشعارات', 'حسابي', 'الرئيسية']) {
        await tester.tap(find.text(tab).last);
        await settle(tester);
      }
      // The request surfaces in every status, as the customer sees them.
      for (final status in RequestStatus.values) {
        await tester.runAsync(() => b.updateStatus('r1', status));
        await tester.tap(find.text('طلباتي').last);
        await settle(tester);
        await tester.tap(find.text('الجارية').first);
        await settle(tester);
        final inCurrent = find.text(technicianR1);
        if (inCurrent.evaluate().isEmpty) {
          await tester.tap(find.text('السابقة'));
          await settle(tester);
        }
        await tester.tap(find.text(technicianR1).first);
        await settle(tester);
        expect(find.byType(Scaffold), findsWidgets, reason: 'details screen for $status');
        tester.state<NavigatorState>(find.byType(Navigator).first).pop();
        await settle(tester);
      }
    });

    testWidgets('technician walks every tab and job state [$theme]', (tester) async {
      final b = await setup(tester, dark: dark);
      await login(tester, 'technician@test.com');
      for (final tab in ['جدولي', 'ملخص', 'تقييمات', 'حسابي', 'اليوم']) {
        await tester.tap(find.text(tab).last);
        await settle(tester);
      }
      for (final status in RequestStatus.values) {
        await tester.runAsync(() => b.updateStatus('r1', status));
        await tester.tap(find.text('جدولي').last);
        await settle(tester);
        await tester.tap(find.text('اليوم').last);
        await settle(tester);
        final f = find.text(technicianR1);
        if (f.evaluate().isEmpty) continue; // الطلب خرج من القايمة الجارية، وده صح لحالات الإنهاء
        await tester.tap(f.first);
        await settle(tester);
        expect(find.byType(Scaffold), findsWidgets, reason: 'job screen for $status');
        tester.state<NavigatorState>(find.byType(Navigator).first).pop();
        await settle(tester);
      }
    });
  }
}
