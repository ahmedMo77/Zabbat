import 'package:domain_shared/domain_shared.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/harness.dart';

/// The states shown on failure: empty list, failed call, and retry.
void main() {
  loadTajawal();
  const failText = 'مفيش اتصال بالسيرفر. جرّب تاني.';

  for (final dark in [false, true]) {
    final theme = dark ? 'dark' : 'light';

    group('empty and failed lists [$theme]', () {
      testWidgets('customer with no orders sees the empty state, not an error', (tester) async {
        await setup(tester, dark: dark, seed: (b) => b.emptyLists = true);
        await login(tester, 'customer@test.com');
        await tester.tap(find.text('طلباتي').last);
        await settle(tester);
        expect(find.text('مفيش طلبات جارية'), findsOneWidget);
        expect(find.text('مقدرناش نحمّل البيانات'), findsNothing);
      });

      testWidgets('customer: a failed load shows an error with "حاول تاني", never "no orders"', (tester) async {
        await setup(tester, dark: dark, seed: (b) => b.failing.add('list'));
        await login(tester, 'customer@test.com');
        await tester.tap(find.text('طلباتي').last);
        await settle(tester);
        expect(find.text('مقدرناش نحمّل البيانات'), findsOneWidget);
        expect(find.text(failText), findsOneWidget);
        expect(find.text('مفيش طلبات جارية'), findsNothing);
      });

      testWidgets('customer: retry after a failed load shows the orders', (tester) async {
        final b = await setup(tester, dark: dark, seed: (b) => b.failing.add('list'));
        await login(tester, 'customer@test.com');
        await tester.tap(find.text('طلباتي').last);
        await settle(tester);
        b.failing.clear();
        await tester.tap(find.text('حاول تاني'));
        await settle(tester);
        expect(find.text('مقدرناش نحمّل البيانات'), findsNothing);
        expect(find.text(technicianR1), findsWidgets);
      });

      testWidgets('technician with no jobs sees the empty state, not an error', (tester) async {
        await setup(tester, dark: dark, seed: (b) => b.emptyLists = true);
        await login(tester, 'technician@test.com');
        expect(find.text('مقدرناش نحمّل البيانات'), findsNothing);
        expect(screenText(tester), contains('مفيش'));
      });

      testWidgets('technician: a failed load shows the error and retry brings the jobs back', (tester) async {
        final b = await setup(tester, dark: dark, seed: (b) => b.failing.add('list'));
        await login(tester, 'technician@test.com');
        expect(find.text('مقدرناش نحمّل البيانات'), findsOneWidget);
        expect(find.text('الشغلانة الجاية'), findsNothing);
        b.failing.clear();
        await tester.tap(find.text('حاول تاني'));
        await settle(tester);
        expect(find.text('مقدرناش نحمّل البيانات'), findsNothing);
        expect(find.text(technicianR1), findsOneWidget);
      });

      testWidgets('technician schedule tab: a failed load shows the error', (tester) async {
        await setup(tester, dark: dark, seed: (b) => b.failing.add('list'));
        await login(tester, 'technician@test.com');
        await tester.tap(find.text('جدولي').last);
        await settle(tester);
        expect(find.text('مقدرناش نحمّل البيانات'), findsWidgets);
        expect(find.text('مفيش مواعيد جاية'), findsNothing);
      });

      testWidgets('a refresh that fails keeps the orders already on screen', (tester) async {
        final b = await setup(tester, dark: dark);
        await login(tester, 'customer@test.com');
        await tester.tap(find.text('طلباتي').last);
        await settle(tester);
        expect(find.text(technicianR1), findsWidgets);
        b.failOnce.add('list');
        await tester.tap(find.text('الرئيسية').last);
        await settle(tester);
        await tester.tap(find.text('طلباتي').last);
        await settle(tester);
        expect(find.text(technicianR1), findsWidgets);
        expect(find.text('مقدرناش نحمّل البيانات'), findsNothing);
      });
    });

    group('failed money calls [$theme]', () {
      testWidgets('confirm fails: the customer is told, the order stays unconfirmed, retry works', (tester) async {
        final b = await setup(tester, dark: dark);
        await login(tester, 'customer@test.com');
        await customerOpens(tester, customerR3);
        b.failOnce.add('confirm');
        await tester.tap(find.text('أكّد المبلغ'));
        await settle(tester);
        await tester.tap(find.text('تأكيد المبلغ'));
        await tester.pump(const Duration(seconds: 1));
        await tester.pump();
        expect(find.text(failText), findsOneWidget);
        expect(find.text('أكّد المبلغ'), findsOneWidget, reason: 'nothing was confirmed, the button must still be there');
        expect(b.calls, ['confirm:r3:350']);
        await tester.pumpAndSettle();
        await tester.tap(find.text('أكّد المبلغ'));
        await settle(tester);
        await tester.tap(find.text('تأكيد المبلغ'));
        await settle(tester);
        expect(b.calls, ['confirm:r3:350', 'confirm:r3:350']);
        expect(find.text('أكّد المبلغ'), findsNothing);
      });

      testWidgets('dispute fails: the customer is told and the dispute button stays', (tester) async {
        final b = await setup(tester, dark: dark);
        await login(tester, 'customer@test.com');
        await customerOpens(tester, customerR3);
        b.failOnce.add('dispute');
        await tester.tap(find.text('عندي اعتراض على المبلغ'));
        await settle(tester);
        await tester.tap(find.text('ابعت الاعتراض'));
        await tester.pump(const Duration(seconds: 1));
        await tester.pump();
        expect(find.text(failText), findsOneWidget);
        expect(find.text('عندي اعتراض على المبلغ'), findsOneWidget);
      });

      testWidgets('technician amount call fails: he is told and the finish button stays', (tester) async {
        final b = await setup(tester, dark: dark);
        await seedStatus(tester, b, 'r1', [RequestStatus.onTheWay, RequestStatus.arrived, RequestStatus.inProgress]);
        await login(tester, 'technician@test.com');
        await technicianOpens(tester, technicianR1);
        b.failOnce.add('collect');
        await tester.tap(find.text('خلّصت، سجّل المبلغ'));
        await settle(tester);
        await tester.enterText(find.widgetWithText(TextField, 'المبلغ بالجنيه'), '400');
        await tester.tap(find.text('إرسال للعميل'));
        await tester.pump(const Duration(seconds: 1));
        await tester.pump();
        expect(find.text(failText), findsOneWidget);
        expect(find.text('خلّصت، سجّل المبلغ'), findsOneWidget);
        expect(b.calls, ['collect:r1:400']);
      });

    });
  }
}
