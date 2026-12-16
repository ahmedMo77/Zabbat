import 'dart:io';

import 'support/fonts.dart';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_app/app/app.dart';
import 'package:mobile_app/app/di.dart';
import 'package:mobile_app/core/format.dart';

Future<void> _pumpFor(WidgetTester tester, int seconds) async {
  for (var i = 0; i < seconds * 2; i++) {
    await tester.pump(const Duration(milliseconds: 500));
  }
}

void main() {
  setUpAll(() async {
    final loader = FontLoader('packages/ui_kit/Tajawal');
    for (final w in ['Regular', 'Medium', 'Bold', 'ExtraBold']) {
      final bytes = File(uiKitFontPath('Tajawal-$w.ttf')).readAsBytesSync();
      loader.addFont(Future.value(ByteData.view(bytes.buffer)));
    }
    await loader.load();
  });

  test('rating counts pluralise in Arabic', () {
    expect(ratingsCountLabel(1), 'تقييم واحد');
    expect(ratingsCountLabel(2), 'تقييمين');
    expect(ratingsCountLabel(5), '5 تقييمات');
    expect(ratingsCountLabel(12), '12 تقييم');
  });

  testWidgets('the technician ratings tab shows the real average, count and comments', (tester) async {
    tester.view.physicalSize = const Size(900, 1800);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);

    await setupDi(useMock: true);
    await tester.pumpWidget(const HomeFixApp());
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    await tester.tap(find.text('تخطي'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField).at(0), 'technician@test.com');
    await tester.enterText(find.byType(TextField).at(1), '123456');
    await tester.tap(find.widgetWithText(FilledButton, 'دخول'));
    await _pumpFor(tester, 3);

    await tester.tap(find.text('تقييمات'));
    await _pumpFor(tester, 2);

    // Six rated jobs in the mock, average 4.33: the tab reads them from the summary call, not
    // from whatever the request list happens to hold.
    expect(find.text('4.3'), findsWidgets);
    expect(find.text('6 تقييمات'), findsOneWidget);
    // The newest comment comes first, with its stars and the customer's name.
    expect(find.text('الشغلانة اتحلت من أول مرة'), findsOneWidget);
    expect(find.textContaining('محمود حسن'), findsWidgets);
  });
}
