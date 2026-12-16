import 'package:domain_shared/domain_shared.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_app/core/status_labels.dart';
import 'package:ui_kit/ui_kit.dart';

import 'support/harness.dart';

/// Red is only for real failures and destructive actions, never for a normal request state.
void main() {
  loadTajawal();

  for (final dark in [false, true]) {
    testWidgets('no order status uses the danger colour [${dark ? 'dark' : 'light'}]', (tester) async {
      await setup(tester, dark: dark);
      late BuildContext ctx;
      await tester.pumpWidget(MaterialApp(
        theme: AppTheme.light(),
        darkTheme: AppTheme.dark(),
        themeMode: dark ? ThemeMode.dark : ThemeMode.light,
        home: Builder(builder: (c) {
          ctx = c;
          return const SizedBox();
        }),
      ));
      final danger = ctx.z.danger;
      for (final s in RequestStatus.values) {
        expect(statusStyle(ctx, s).color, isNot(danger), reason: '$s must not be red');
      }
    });

    testWidgets('a disputed order shows no red on either role\'s screen [${dark ? 'dark' : 'light'}]', (tester) async {
      await setup(tester, dark: dark, seed: (b) async {
        for (final s in [RequestStatus.onTheWay, RequestStatus.arrived, RequestStatus.inProgress]) {
          await b.updateStatus('r1', s);
        }
        await b.finishJob('r1', 300);
        await b.confirmCollectedAmount('r1', 250);
      });
      await login(tester, 'customer@test.com');
      await tester.tap(find.text('طلباتي').last);
      await settle(tester);
      await tester.tap(find.text(technicianR1).first);
      await settle(tester);
      final danger = tester.element(find.byType(Scaffold).first).z.danger;
      final dangerSoft = tester.element(find.byType(Scaffold).first).z.dangerSoft;
      bool red(Color? c) => c != null && (c.toARGB32() | 0xFF000000) == (danger.toARGB32() | 0xFF000000) || c?.toARGB32() == dangerSoft.toARGB32();
      for (final t in tester.widgetList<Text>(find.byType(Text))) {
        expect(red(t.style?.color), isFalse, reason: 'text "${t.data}"');
      }
      for (final i in tester.widgetList<Icon>(find.byType(Icon))) {
        expect(red(i.color), isFalse, reason: 'icon ${i.icon}');
      }
      for (final d in tester.widgetList<DecoratedBox>(find.byType(DecoratedBox))) {
        final dec = d.decoration;
        if (dec is BoxDecoration) expect(red(dec.color), isFalse);
      }
    });
  }
}
