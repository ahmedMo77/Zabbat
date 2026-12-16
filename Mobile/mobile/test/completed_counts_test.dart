import 'package:domain_shared/domain_shared.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_app/core/status_labels.dart';

import 'support/harness.dart';

/// A request counts as completed whatever the server called the ending: Closed, the legacy
/// Completed (mapped to closed when the row is read) or ResolvedByAdmin after a dispute.
void main() {
  loadTajawal();

  ServiceRequest row(String id, RequestStatus status, {DateTime? createdAt, DateTime? closedAt, num? collected}) => ServiceRequest(
        id: id,
        serviceType: 'كهربا',
        details: 'تفاصيل',
        address: 'عنوان',
        visitFee: 100,
        visitFeeRule: VisitFeeRule.add,
        status: status,
        customerId: 'c1',
        customerName: 'عميل',
        customerPhone: '01000000000',
        createdAt: createdAt ?? DateTime(2026, 12, 1),
        closedAt: closedAt,
        collectedAmount: collected,
      );

  group('the completed predicate', () {
    test('closed, legacy finished and admin-resolved all count', () {
      expect(isCompleted(RequestStatus.closed), isTrue);
      expect(isCompleted(RequestStatus.finished), isTrue, reason: 'the legacy Completed ending');
      expect(isCompleted(RequestStatus.resolvedByAdmin), isTrue);
    });

    test('a refused, disputed, cancelled or live request does not count as completed', () {
      for (final s in [
        RequestStatus.declinedRepair,
        RequestStatus.quoteRefused,
        RequestStatus.priceDisputed,
        RequestStatus.cancelled,
        RequestStatus.pending,
        RequestStatus.awaitingConfirmation,
        RequestStatus.inProgress,
      ]) {
        expect(isCompleted(s), isFalse, reason: '$s');
      }
    });

    test('a closed row and a legacy finished row both count, together', () {
      final items = [
        row('a', RequestStatus.closed, closedAt: DateTime(2026, 12, 14)),
        row('b', RequestStatus.finished, closedAt: DateTime(2026, 12, 13)),
        row('c', RequestStatus.resolvedByAdmin, closedAt: DateTime(2026, 12, 12)),
        row('d', RequestStatus.declinedRepair, closedAt: DateTime(2026, 12, 12)),
        row('e', RequestStatus.pending),
      ];
      expect(completedCount(items), 3);
      expect(completedSince(items, DateTime(2026, 12, 13)), 2);
    });

    test('the week window uses when the work ended, not when it was ordered', () {
      // Ordered 20 days ago, closed yesterday: it belongs to this week.
      final old = row('a', RequestStatus.closed, createdAt: DateTime(2026, 11, 20), closedAt: DateTime(2026, 12, 14));
      expect(completedSince([old], DateTime(2026, 12, 9)), 1);
      // Ordered yesterday, closed 20 days ago (a backfilled row): it does not.
      final backfilled = row('b', RequestStatus.closed, createdAt: DateTime(2026, 12, 14), closedAt: DateTime(2026, 11, 24));
      expect(completedSince([backfilled], DateTime(2026, 12, 9)), 0);
      // No closedAt at all (an older row): the creation time is the fallback.
      final legacy = row('c', RequestStatus.finished, createdAt: DateTime(2026, 12, 14));
      expect(completedSince([legacy], DateTime(2026, 12, 9)), 1);
    });
  });

  testWidgets('the customer account tab counts a closed request as completed', (tester) async {
    final b = await setup(tester, dark: false);
    await tester.runAsync(() => b.confirmCollectedAmount('r3', 350));
    await login(tester, 'customer@test.com');
    await tester.tap(find.text('حسابي').last);
    await settle(tester);
    final texts = screenText(tester);
    expect(texts, contains('مكتمل'));
    // This customer has r3 (now Closed) plus r4 and r5 (the legacy Finished ending). All three
    // count, which is the whole point: a closed row and a legacy finished row together.
    expect(find.text('3'), findsWidgets, reason: 'closed + two legacy finished rows');
  });
}
