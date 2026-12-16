import 'dart:io';

import 'support/fonts.dart';

import 'package:core_shared/core_shared.dart';
import 'package:data_shared/data_shared.dart';
import 'package:domain_shared/domain_shared.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:mobile_app/app/app.dart';
import 'package:mobile_app/app/theme_controller.dart';
import 'package:mobile_app/features/auth/presentation/auth_cubit.dart';

/// Wider screen here because the test has no real Tajawal font in narrow rows.
/// A mock backend that records every call coming from the screen. This proves the button is wired to the right call
/// with the right argument, not just that the screen renders.
class RecordingBackend extends MockBackend {
  final calls = <String>[];

  @override
  Future<Result<ServiceRequest>> quotePrice(String id, num quotedAmount, String? note) {
    calls.add('quote:$id:$quotedAmount');
    return super.quotePrice(id, quotedAmount, note);
  }

  @override
  Future<Result<ServiceRequest>> updateStatus(String id, RequestStatus status) {
    calls.add('status:$id:${status.name}');
    return super.updateStatus(id, status);
  }

  @override
  Future<Result<ServiceRequest>> finishJob(String id, num amount) {
    calls.add('collect:$id:$amount');
    return super.finishJob(id, amount);
  }

  @override
  Future<Result<ServiceRequest>> confirmCollectedAmount(String id, num amount) {
    calls.add('confirm:$id:$amount');
    return super.confirmCollectedAmount(id, amount);
  }

  @override
  Future<Result<ServiceRequest>> disputeAmount(String id) {
    calls.add('dispute:$id');
    return super.disputeAmount(id);
  }

  @override
  Future<Result<ServiceRequest>> acceptQuote(String id) {
    calls.add('accept:$id');
    return super.acceptQuote(id);
  }

  @override
  Future<Result<ServiceRequest>> refuseQuote(String id) {
    calls.add('refuse:$id');
    return super.refuseQuote(id);
  }
}

Future<RecordingBackend> _setup(WidgetTester tester) async {
  tester.view.physicalSize = const Size(1400, 2400);
  tester.view.devicePixelRatio = 2;
  addTearDown(tester.view.reset);
  addTearDown(() async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
  });
  final b = RecordingBackend();
  final sl = GetIt.instance;
  await sl.reset();
  sl.registerSingleton<AuthRepository>(b);
  sl.registerSingleton<RequestRepository>(b);
  sl.registerSingleton<ProfileRepository>(b);
  sl.registerSingleton<SettingsRepository>(b);
  sl.registerSingleton<TechnicianRepository>(b);
  sl.registerSingleton<AuthCubit>(AuthCubit(sl()));
  sl.registerSingleton<ThemeController>(ThemeController());
  return b;
}

Future<void> _login(WidgetTester tester, String user) async {
  await tester.pumpWidget(const HomeFixApp());
  await tester.pump(const Duration(seconds: 2));
  await tester.pumpAndSettle();
  await tester.tap(find.text('تخطي'));
  await tester.pumpAndSettle();
  await tester.enterText(find.byType(TextField).at(0), user);
  await tester.enterText(find.byType(TextField).at(1), '123456');
  await tester.tap(find.widgetWithText(FilledButton, 'دخول'));
  await tester.pumpAndSettle(const Duration(seconds: 2));
}

Future<void> _customerOpens(WidgetTester tester, String details) async {
  await tester.tap(find.text('طلباتي').last);
  await tester.pumpAndSettle();
  await tester.tap(find.text(details).first);
  await tester.pumpAndSettle(const Duration(seconds: 2));
}

Future<void> _technicianOpens(WidgetTester tester, String details) async {
  final f = find.text(details);
  await tester.tap(f.first);
  await tester.pump(const Duration(seconds: 1));
  await tester.pump(const Duration(seconds: 1));
  await tester.pumpAndSettle();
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

  testWidgets('customer taps "أكّد المبلغ" with the collected amount: confirm reaches the client with 350', (tester) async {
    final b = await _setup(tester);
    await _login(tester, 'customer@test.com');
    await _customerOpens(tester, 'تسريب تحت الحوض');
    await tester.tap(find.text('أكّد المبلغ'));
    await tester.pumpAndSettle();
    expect(find.text('المبلغ اللي دفعته'), findsOneWidget);
    await tester.tap(find.text('تأكيد المبلغ'));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(b.calls, ['confirm:r3:350']);
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('customer enters a different amount: the typed figure (300), not the technician figure, is sent', (tester) async {
    final b = await _setup(tester);
    await _login(tester, 'customer@test.com');
    await _customerOpens(tester, 'تسريب تحت الحوض');
    await tester.tap(find.text('أكّد المبلغ'));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextField, 'المبلغ بالجنيه'), '300');
    await tester.tap(find.text('تأكيد المبلغ'));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(b.calls, ['confirm:r3:300']);
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('customer taps "عندي اعتراض على المبلغ" then sends it: dispute call for the right order', (tester) async {
    final b = await _setup(tester);
    await _login(tester, 'customer@test.com');
    await _customerOpens(tester, 'تسريب تحت الحوض');
    await tester.tap(find.text('عندي اعتراض على المبلغ'));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(b.calls, isEmpty, reason: 'nothing is sent before the customer confirms the dialog');
    await tester.tap(find.text('ابعت الاعتراض'));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(b.calls, ['dispute:r3']);
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('technician taps "ابدأ التصليح" at the customer: the job starts without a quote', (tester) async {
    final b = await _setup(tester);
    await tester.runAsync(() => b.updateStatus('r1', RequestStatus.onTheWay));
    await tester.runAsync(() => b.updateStatus('r1', RequestStatus.arrived));
    b.calls.clear();
    await _login(tester, 'technician@test.com');
    await _technicianOpens(tester, 'فيشة بتفرقع في المطبخ');
    await tester.tap(find.text('ابدأ التصليح'));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(b.calls, ['status:r1:inProgress']);
    expect(find.text('سجّل سعر التصليح'), findsNothing, reason: 'the price is recorded once, after the work');
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('technician taps "خلّصت، سجّل المبلغ", types 400: collected amount reaches the client with 400', (tester) async {
    final b = await _setup(tester);
    for (final s in [RequestStatus.onTheWay, RequestStatus.arrived, RequestStatus.inProgress]) {
      await tester.runAsync(() => b.updateStatus('r1', s));
    }
    b.calls.clear();
    await _login(tester, 'technician@test.com');
    await _technicianOpens(tester, 'فيشة بتفرقع في المطبخ');
    await tester.tap(find.text('خلّصت، سجّل المبلغ'));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextField, 'المبلغ بالجنيه'), '400');
    await tester.tap(find.text('إرسال للعميل'));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(b.calls, ['collect:r1:400']);
    await tester.pump(const Duration(seconds: 1));
  });
}
