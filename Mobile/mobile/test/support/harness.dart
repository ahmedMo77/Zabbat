import 'dart:io';

import 'fonts.dart';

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

/// A mock backend that records every call coming from the screen, and can fail or return empty lists.
/// This is what lets the test prove the button is wired to the right call with the right argument.
class RecordingBackend extends MockBackend {
  final calls = <String>[];

  /// The names of the calls that will fail. `failOnce` fails only once.
  final failing = <String>{};
  final failOnce = <String>{};
  bool emptyLists = false;

  /// Ids the list call leaves out, so a test can prove the details screen still opens them.
  final dropFromList = <String>{};

  /// A hand-built job list for the technician screens, when a test needs rows the seed does not have.
  List<ServiceRequest>? jobsOverride;
  static const failure = Failure('مفيش اتصال بالسيرفر. جرّب تاني.');

  bool _fails(String name) {
    if (failing.contains(name)) return true;
    return failOnce.remove(name);
  }

  Future<Result<ServiceRequest>> _wrap(String name, String log, Future<Result<ServiceRequest>> Function() real) {
    calls.add(log);
    if (_fails(name)) return Future.value(const Err(failure));
    return real();
  }

  @override
  Future<Result<List<ServiceRequest>>> customerRequests(String customerId) {
    if (_fails('list')) return Future.value(const Err(failure));
    if (emptyLists) return Future.value(const Ok(<ServiceRequest>[]));
    return super.customerRequests(customerId).then((r) => r.when(
          ok: (list) => Ok(list.where((x) => !dropFromList.contains(x.id)).toList()),
          err: (f) => Err(f),
        ));
  }


  @override
  Future<Result<List<ServiceRequest>>> technicianJobs(String technicianId) {
    if (_fails('list')) return Future.value(const Err(failure));
    if (emptyLists) return Future.value(const Ok(<ServiceRequest>[]));
    if (jobsOverride != null) return Future.value(Ok(jobsOverride!));
    return super.technicianJobs(technicianId);
  }

  @override
  Future<Result<ServiceRequest>> quotePrice(String id, num quotedAmount, String? note) =>
      _wrap('quote', 'quote:$id:$quotedAmount', () => super.quotePrice(id, quotedAmount, note));

  @override
  Future<Result<ServiceRequest>> finishJob(String id, num amount) => _wrap('collect', 'collect:$id:$amount', () => super.finishJob(id, amount));

  @override
  Future<Result<ServiceRequest>> confirmCollectedAmount(String id, num amount) =>
      _wrap('confirm', 'confirm:$id:$amount', () => super.confirmCollectedAmount(id, amount));

  /// Like the real backend: an objection moves the request to "under admin review".
  @override
  Future<Result<ServiceRequest>> disputeAmount(String id) => _wrap('dispute', 'dispute:$id', () async {
        await super.disputeAmount(id);
        return updateStatus(id, RequestStatus.priceDisputed);
      });

  @override
  Future<Result<ServiceRequest>> acceptQuote(String id) => _wrap('accept', 'accept:$id', () => super.acceptQuote(id));

  @override
  Future<Result<ServiceRequest>> refuseQuote(String id) => _wrap('refuse', 'refuse:$id', () => super.refuseQuote(id));

  @override
  Future<Result<ServiceRequest>> cancelRequest(String id) => _wrap('cancel', 'cancel:$id', () => super.cancelRequest(id));

  @override
  Future<Result<ServiceRequest>> rateRequest(String id, int stars, String comment) =>
      _wrap('rate', 'rate:$id:$stars:$comment', () => super.rateRequest(id, stars, comment));
}

void loadTajawal() {
  setUpAll(() async {
    final loader = FontLoader('packages/ui_kit/Tajawal');
    for (final w in ['Regular', 'Medium', 'Bold', 'ExtraBold']) {
      final bytes = File(uiKitFontPath('Tajawal-$w.ttf')).readAsBytesSync();
      loader.addFont(Future.value(ByteData.view(bytes.buffer)));
    }
    await loader.load();
  });
}

/// Prepares the UI: a wide screen (the test has no real font in narrow rows),
/// light or dark theme, and a recording backend. Returns the backend so the test can drive it.
Future<RecordingBackend> setup(WidgetTester tester, {bool dark = false, ThemeMode? themeMode, void Function(RecordingBackend b)? seed}) async {
  tester.view.physicalSize = const Size(1400, 2400);
  tester.view.devicePixelRatio = 2;
  tester.platformDispatcher.platformBrightnessTestValue = dark ? Brightness.dark : Brightness.light;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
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
  // The app reads its theme choice from here. Tests still set the platform brightness above, so a
  // dark test also proves the app ignores that preference unless the switch says otherwise.
  sl.registerSingleton<ThemeController>(ThemeController()..value = themeMode ?? (dark ? ThemeMode.dark : ThemeMode.light));
  if (seed != null) {
    await tester.runAsync(() async => seed(b));
  }
  return b;
}

/// Runs the mock backend calls (which have a delay) outside the fake clock.
Future<void> seedStatus(WidgetTester tester, RecordingBackend b, String id, List<RequestStatus> steps) async {
  for (final s in steps) {
    await tester.runAsync(() => b.updateStatus(id, s));
  }
}

Future<void> settle(WidgetTester tester) async {
  await tester.pump(const Duration(seconds: 1));
  await tester.pumpAndSettle();
}

Future<void> login(WidgetTester tester, String user) async {
  await tester.pumpWidget(const HomeFixApp());
  await tester.pump(const Duration(seconds: 2));
  await tester.pumpAndSettle();
  await tester.tap(find.text('تخطي'));
  await tester.pumpAndSettle();
  await tester.enterText(find.byType(TextField).at(0), user);
  await tester.enterText(find.byType(TextField).at(1), '123456');
  await tester.tap(find.widgetWithText(FilledButton, 'دخول'));
  await tester.pumpAndSettle(const Duration(seconds: 2));
  await settle(tester);
}

Future<void> customerOpens(WidgetTester tester, String details) async {
  await tester.tap(find.text('طلباتي').last);
  await settle(tester);
  await tester.tap(find.text(details).first);
  await settle(tester);
}

Future<void> technicianOpens(WidgetTester tester, String details) async {
  final f = find.text(details);
  await tester.tap(f.first);
  await settle(tester);
}

/// Every visible text is currently on one line.
String screenText(WidgetTester tester) => [
      for (final t in tester.widgetList<Text>(find.byType(Text))) t.data ?? t.textSpan?.toPlainText() ?? '',
    ].join(' | ');

const customerR3 = 'تسريب تحت الحوض'; // awaitingConfirmation، المبلغ 350
const technicianR1 = 'فيشة بتفرقع في المطبخ'; // assigned للفني t1
