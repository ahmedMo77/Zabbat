import 'package:core_shared/core_shared.dart';
import 'package:data_shared/data_shared.dart';
import 'package:domain_shared/domain_shared.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_app/core/fees.dart';
import 'package:mobile_app/core/format.dart';
import 'package:mobile_app/core/status_labels.dart';
import 'package:mobile_app/features/customer_requests/presentation/requests_cubit.dart';

import 'support/harness.dart';

AppUser _user(Result<AppUser> r) => r.when(ok: (u) => u, err: (f) => throw StateError(f.message));
ServiceRequest _req(Result<ServiceRequest> r) => r.when(ok: (u) => u, err: (f) => throw StateError(f.message));

void main() {
  group('money rules in the mock backend', () {
    test('equal confirmation closes the order with the confirmed amount', () async {
      final b = MockBackend();
      final r = _req(await b.confirmCollectedAmount('r3', 350));
      expect(r.status, RequestStatus.closed);
      expect(r.confirmedAmount, 350);
    });

    test('a smaller figure becomes a dispute with a negative delta', () async {
      final b = MockBackend();
      final r = _req(await b.confirmCollectedAmount('r3', 300));
      expect(r.status, RequestStatus.priceDisputed);
      expect(r.conflictDelta, -50);
      expect(r.conflictReason, 'amount_mismatch');
    });

    test('a larger figure becomes a dispute with a positive delta', () async {
      final b = MockBackend();
      final r = _req(await b.confirmCollectedAmount('r3', 400));
      expect(r.status, RequestStatus.priceDisputed);
      expect(r.conflictDelta, 50);
    });

    test('the technician figure is never changed by the customer confirmation', () async {
      final b = MockBackend();
      final r = _req(await b.confirmCollectedAmount('r3', 300));
      expect(r.collectedAmount, 350);
    });

    test('the rating lands on a closed request and never moves its status', () async {
      final b = MockBackend();
      await b.confirmCollectedAmount('r3', 350);
      final rated = _req(await b.rateRequest('r3', 4, 'شغل نضيف'));
      expect(rated.status, RequestStatus.closed);
      expect(rated.rating, 4);
      expect(rated.reviewNote, 'شغل نضيف');
    });

    test('the rating lands on a price dispute too and the dispute stays open', () async {
      final b = MockBackend();
      await b.confirmCollectedAmount('r3', 300); // different amount -> dispute
      final rated = _req(await b.rateRequest('r3', 5, ''));
      expect(rated.status, RequestStatus.priceDisputed);
      expect(rated.rating, 5);
    });

    test('rating before the confirmation, a second rating and a star out of range all fail', () async {
      final b = MockBackend();
      // r1 is not confirmed yet.
      expect(await b.rateRequest('r1', 5, ''), isA<Err<ServiceRequest>>());
      await b.confirmCollectedAmount('r3', 350);
      expect(await b.rateRequest('r3', 0, ''), isA<Err<ServiceRequest>>());
      expect(await b.rateRequest('r3', 6, ''), isA<Err<ServiceRequest>>());
      expect(await b.rateRequest('r3', 5, ''), isA<Ok<ServiceRequest>>());
      expect(await b.rateRequest('r3', 3, ''), isA<Err<ServiceRequest>>(), reason: 'already rated');
    });

    test('finish records the technician amount and waits for the customer', () async {
      final b = MockBackend();
      final r = _req(await b.finishJob('r1', 275));
      expect(r.status, RequestStatus.awaitingConfirmation);
      expect(r.collectedAmount, 275);
    });

    test('unknown order ids fail cleanly for every money call', () async {
      final b = MockBackend();
      for (final res in [
        await b.confirmCollectedAmount('nope', 1),
        await b.finishJob('nope', 1),
        await b.quotePrice('nope', 1, null),
        await b.acceptQuote('nope'),
        await b.refuseQuote('nope'),
        await b.disputeAmount('nope'),
      ]) {
        expect(res, isA<Err<ServiceRequest>>());
      }
    });

    test('only pending or assigned orders can be cancelled', () async {
      final b = MockBackend();
      expect(_req(await b.cancelRequest('r1')).status, RequestStatus.cancelled);
      expect(_req(await b.cancelRequest('r3')).status, RequestStatus.awaitingConfirmation);
    });

    test('a customer sees only his own orders and a technician only his own jobs', () async {
      final b = MockBackend();
      final c = _user(await b.login('customer@test.com', '123456'));
      final t = _user(await b.login('technician@test.com', '123456'));
      final mine = await b.customerRequests(c.id);
      final jobs = await b.technicianJobs(t.id);
      mine.when(ok: (l) => expect(l.every((r) => r.customerId == c.id), isTrue), err: (_) => fail('err'));
      jobs.when(ok: (l) => expect(l.every((r) => r.technicianId == t.id), isTrue), err: (_) => fail('err'));
    });

    test('a wrong password and an unknown user are refused', () async {
      final b = MockBackend();
      expect(await b.login('customer@test.com', 'wrong-pass'), isA<Err<AppUser>>());
      expect(await b.login('nobody@test.com', '123456'), isA<Err<AppUser>>());
    });

    test('a suspended technician cannot log in', () async {
      final b = MockBackend();
      expect(await b.login('suspended@test.com', '123456'), isA<Err<AppUser>>());
    });
  });

  group('RequestsCubit', () {
    late RecordingBackend b;
    late RequestsCubit cubit;
    setUp(() async {
      b = RecordingBackend();
      cubit = RequestsCubit(b, _user(await b.login('customer@test.com', '123456')));
    });
    tearDown(() => cubit.close());

    test('load fills the list', () async {
      await cubit.load();
      expect(cubit.state.items, isNotEmpty);
      expect(cubit.state.error, isNull);
      expect(cubit.state.loading, isFalse);
    });

    test('a failed load keeps the list it had and reports the error', () async {
      await cubit.load();
      final before = cubit.state.items.length;
      b.failing.add('list');
      await cubit.load();
      expect(cubit.state.items.length, before);
      expect(cubit.state.error, RecordingBackend.failure.message);
    });

    test('each new failure bumps errorSeq so the message shows again', () async {
      b.failing.add('list');
      await cubit.load();
      final first = cubit.state.errorSeq;
      await cubit.load();
      expect(cubit.state.errorSeq, greaterThan(first));
    });

    test('a successful load after a failure clears the error', () async {
      b.failing.add('list');
      await cubit.load();
      b.failing.clear();
      await cubit.load();
      expect(cubit.state.error, isNull);
      expect(cubit.state.items, isNotEmpty);
    });

    test('a failed action keeps items and sets the error', () async {
      await cubit.load();
      b.failOnce.add('confirm');
      await cubit.confirmAmount('r3', 350);
      expect(cubit.state.items, isNotEmpty);
      expect(cubit.state.error, isNotNull);
      expect(cubit.state.items.firstWhere((r) => r.id == 'r3').status, RequestStatus.awaitingConfirmation);
    });

    test('confirm, dispute, finish and cancel each hit exactly one repository call', () async {
      await cubit.load();
      await cubit.confirmAmount('r3', 350);
      await cubit.dispute('r1');
      await cubit.finish('r1', 11);
      await cubit.cancel('r1');
      expect(b.calls, ['confirm:r3:350', 'dispute:r1', 'collect:r1:11', 'cancel:r1']);
    });

    test('leaving the screen while an action is in flight does not throw', () async {
      await cubit.load();
      final f = cubit.confirmAmount('r3', 350);
      await cubit.close();
      await f;
      await Future<void>.delayed(const Duration(milliseconds: 800));
    });
  });

  group('fees wording', () {
    test('every rule has a distinct short and long explanation', () {
      final short = VisitFeeRule.values.map(feePolicyShort).toSet();
      final long = VisitFeeRule.values.map(feePolicyExplain).toSet();
      expect(short.length, VisitFeeRule.values.length);
      expect(long.length, VisitFeeRule.values.length);
    });

    test('the fee line states the amount once', () {
      final line = feeLine(const AppSettings(visitFee: 100, visitFeeRule: VisitFeeRule.add, visitFeeNote: ''));
      expect('100'.allMatches(line).length, 1);
    });

    test('collectedLine differs per rule', () async {
      final b = MockBackend();
      final c = _user(await b.login('customer@test.com', '123456'));
      final lines = <String>{};
      for (final rule in VisitFeeRule.values) {
        b.visitFeeRule = rule;
        final r = _req(await b.createRequest(customer: c, serviceType: 'كهربا', details: 'x', address: 'y', contactPhone: '01000000001'));
        expect(r.visitFeeRule, rule);
        lines.add(collectedLine(r));
      }
      expect(lines.length, VisitFeeRule.values.length);
    });
  });

  group('status rules', () {
    test('every status has a label and none is empty', () {
      for (final s in RequestStatus.values) {
        expect(statusLabel(s), isNotEmpty);
      }
    });

    test('ended statuses are not active and not workable', () {
      for (final s in [RequestStatus.finished, RequestStatus.closed, RequestStatus.cancelled, RequestStatus.resolvedByAdmin, RequestStatus.declinedRepair, RequestStatus.quoteRefused]) {
        expect(isActive(s), isFalse, reason: '$s');
        expect(isWorkable(s), isFalse, reason: '$s');
      }
    });

    test('disputed and awaiting-confirmation are active but not workable', () {
      for (final s in [RequestStatus.priceDisputed, RequestStatus.awaitingConfirmation]) {
        expect(isActive(s), isTrue);
        expect(isWorkable(s), isFalse);
      }
    });

    test('in-flight statuses are workable', () {
      for (final s in [RequestStatus.assigned, RequestStatus.onTheWay, RequestStatus.arrived, RequestStatus.inProgress]) {
        expect(isWorkable(s), isTrue, reason: '$s');
      }
    });
  });

  group('formatting and validation', () {
    test('egp rounds and writes the unit once', () {
      expect(egp(350), '350 جنيه');
      expect(egp(99.6), '100 جنيه');
      expect(egp(0), '0 جنيه');
    });

    test('dayLabel names today, tomorrow and yesterday', () {
      final now = DateTime(2026, 12, 5, 12);
      expect(dayLabel(now, now), 'النهارده');
      expect(dayLabel(now.add(const Duration(days: 1)), now), 'بكرة');
      expect(dayLabel(now.subtract(const Duration(days: 1)), now), 'امبارح');
    });

    test('timeOf uses 12-hour time with ص and م', () {
      expect(timeOf(DateTime(2026, 1, 1, 0, 5)), '12:05 ص');
      expect(timeOf(DateTime(2026, 1, 1, 13, 30)), '1:30 م');
      expect(timeOf(DateTime(2026, 1, 1, 12, 0)), '12:00 م');
    });

    test('ago uses correct Arabic counts', () {
      final now = DateTime(2026, 12, 5, 12);
      expect(ago(now, now), 'دلوقتي');
      expect(ago(now.subtract(const Duration(hours: 2)), now), 'من ساعتين');
      expect(ago(now.subtract(const Duration(minutes: 1)), now), 'من دقيقة');
      expect(ago(now.subtract(const Duration(days: 3)), now), 'من 3 أيام');
    });

    test('email validation', () {
      expect(emailError(''), isNotNull);
      expect(emailError('a@b'), isNotNull);
      expect(emailError('a@b.com'), isNull);
    });

    test('password validation', () {
      expect(passwordError(''), isNotNull);
      expect(passwordError('12345'), isNotNull);
      expect(passwordError('123456'), isNull);
      expect(passwordError('x' * 101, forNew: true), isNotNull);
    });

    test('phone validation', () {
      expect(phoneError(''), isNotNull);
      expect(phoneError('0100475702'), isNotNull);
      expect(phoneError('01004757025'), isNull);
      expect(phoneError('0100-475-7025'), isNull);
      expect(phoneError('abc12345'), isNotNull);
      expect(phoneError('+201000000000'), isNull);
    });
  });
}
