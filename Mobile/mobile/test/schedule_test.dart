import 'package:domain_shared/domain_shared.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_app/core/status_labels.dart';

import 'support/harness.dart';

/// جدولي lists the technician's open jobs, whatever their status and whether or not the admin gave
/// them an arrival time, and اليوم counts exactly the same set.
void main() {
  loadTajawal();

  ServiceRequest job(String id, String details, RequestStatus status, {DateTime? arrival}) => ServiceRequest(
        id: id,
        serviceType: 'كهربا',
        details: details,
        address: 'شارع الجيش، المنصورة',
        visitFee: 100,
        visitFeeRule: VisitFeeRule.add,
        status: status,
        customerId: 'c1',
        customerName: 'عميل $id',
        customerPhone: '01000000000',
        createdAt: DateTime.now().subtract(const Duration(days: 2)),
        expectedArrival: arrival,
      );

  List<ServiceRequest> rows() => [
        // No arrival at all: the admin assigned it without a time.
        job('j1', 'تركيب نجفة من غير ميعاد', RequestStatus.assigned),
        // A normal dated job.
        job('j2', 'فيشة بتفرقع', RequestStatus.assigned, arrival: DateTime.now().add(const Duration(hours: 2))),
        // Waiting on the customer's confirmation: still on his plate.
        job('j3', 'تسريب تحت الحوض', RequestStatus.awaitingConfirmation),
        // In a dispute with the customer: also still on his plate.
        job('j4', 'سلك مكشوف', RequestStatus.priceDisputed),
      ];

  testWidgets('a job with no arrival date appears in جدولي', (tester) async {
    final b = await setup(tester, dark: false);
    b.jobsOverride = [job('j9', 'شغل من غير ميعاد', RequestStatus.assigned)];
    await login(tester, 'technician@test.com');
    await tester.tap(find.text('جدولي').last);
    await settle(tester);
    expect(find.text('مفيش شغل مفتوح عندك'), findsNothing);
    expect(screenText(tester), contains('شغل من غير ميعاد'));
  });

  testWidgets('اليوم and جدولي count the same jobs', (tester) async {
    final b = await setup(tester, dark: false);
    b.jobsOverride = rows();
    await login(tester, 'technician@test.com');
    await settle(tester);
    // Four open jobs: undated, dated, awaiting confirmation and disputed.
    expect(find.text('عندك 4 شغلات مفتوحة'), findsOneWidget);
    expect(find.text('شغل مفتوح'), findsOneWidget);
    await tester.tap(find.text('جدولي').last);
    await settle(tester);
    expect(find.byType(StatusPill), findsNWidgets(4), reason: 'the same four jobs, one card each');
    final texts = screenText(tester);
    for (final d in ['تركيب نجفة من غير ميعاد', 'فيشة بتفرقع', 'تسريب تحت الحوض', 'سلك مكشوف']) {
      expect(texts, contains(d));
    }
  });

  testWidgets('a disputed and an awaiting job stay visible on جدولي', (tester) async {
    final b = await setup(tester, dark: false);
    b.jobsOverride = rows();
    await login(tester, 'technician@test.com');
    await tester.tap(find.text('جدولي').last);
    await settle(tester);
    final texts = screenText(tester);
    expect(texts, contains('سلك مكشوف'));
    expect(texts, contains('تسريب تحت الحوض'));
  });

  testWidgets('no open jobs: جدولي says so and اليوم says the same', (tester) async {
    final b = await setup(tester, dark: false);
    b.jobsOverride = [
      job('c1', 'شغلانة اتقفلت', RequestStatus.closed),
      job('c2', 'طلب ملغي', RequestStatus.cancelled),
    ];
    await login(tester, 'technician@test.com');
    await settle(tester);
    expect(find.text('مفيش شغل مفتوح عندك دلوقتي'), findsOneWidget);
    await tester.tap(find.text('جدولي').last);
    await settle(tester);
    expect(find.text('مفيش شغل مفتوح عندك'), findsOneWidget);
  });
}
