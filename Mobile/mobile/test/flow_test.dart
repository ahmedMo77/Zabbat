import 'package:data_shared/data_shared.dart';
import 'package:domain_shared/domain_shared.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('visit fee is snapshotted from admin settings on create', () async {
    final b = MockBackend();
    final login = await b.login('customer@test.com', '123456');
    final user = login.when(ok: (u) => u, err: (f) => throw StateError(f.message));
    final created = await b.createRequest(customer: user, serviceType: 'كهربا', details: 'x', address: 'y', contactPhone: '01000000001');
    final req = created.when(ok: (r) => r, err: (f) => throw StateError(f.message));
    expect(req.status, RequestStatus.pending);
    expect(req.visitFee, 100);
    b.visitFee = 150; // snapshot: الطلب القديم يفضل بسعره
    expect(req.visitFee, 100);
    final settings = await b.settings();
    expect(settings.visitFee, 150);
    expect(settings.visitFeeRule, VisitFeeRule.add);
  });

  test('technician records the amount, customer confirms and rates', () async {
    final b = MockBackend();
    // r1 is assigned to technician t1
    for (final s in [RequestStatus.onTheWay, RequestStatus.arrived, RequestStatus.inProgress]) {
      await b.updateStatus('r1', s);
    }
    final recorded = await b.finishJob('r1', 300);
    final mid = recorded.when(ok: (r) => r, err: (f) => throw StateError(f.message));
    expect(mid.status, RequestStatus.awaitingConfirmation);
    expect(mid.collectedAmount, 300);
    expect(mid.collected, 0); // لسه مستني تأكيد العميل

    final confirmed = await b.confirmCollectedAmount('r1', 300);
    final closed = confirmed.when(ok: (r) => r, err: (f) => throw StateError(f.message));
    expect(closed.status, RequestStatus.closed);

    final done = await b.rateRequest('r1', 5, 'تمام');
    final fin = done.when(ok: (r) => r, err: (f) => throw StateError(f.message));
    expect(fin.status, RequestStatus.closed, reason: 'the rating leaves the status alone');
    expect(fin.rating, 5);
    expect(fin.collected, 300);
  });

  test('declined repair closes the request with the visit fee only', () async {
    final b = MockBackend();
    await b.updateStatus('r2', RequestStatus.arrived);
    final r = await b.declineRepair('r2');
    final out = r.when(ok: (x) => x, err: (f) => throw StateError(f.message));
    expect(out.status, RequestStatus.declinedRepair);
    expect(out.collected, 100);
  });

  test('customer can cancel only before the technician moves', () async {
    final b = MockBackend();
    final login = await b.login('customer@test.com', '123456');
    final user = login.when(ok: (u) => u, err: (f) => throw StateError(f.message));
    final created = await b.createRequest(customer: user, serviceType: 'نجارة', details: 'باب', address: 'البيت', contactPhone: '01000000001');
    final req = created.when(ok: (x) => x, err: (f) => throw StateError(f.message));
    expect(req.canCancel, true);
    final cancelled = await b.cancelRequest(req.id);
    expect(cancelled.when(ok: (x) => x.status, err: (_) => null), RequestStatus.cancelled);

    // r12 has the technician on the way: cancellation is not allowed
    final onWay = await b.cancelRequest('r12');
    expect(onWay.when(ok: (x) => x.status, err: (_) => null), RequestStatus.onTheWay);
  });

  test('disputing the amount keeps the request waiting for confirmation', () async {
    final b = MockBackend();
    final r = await b.disputeAmount('r3');
    final out = r.when(ok: (x) => x, err: (f) => throw StateError(f.message));
    expect(out.priceDisputed, true);
    expect(out.status, RequestStatus.awaitingConfirmation);
  });

  test('suspended technician cannot log in; reactivating restores it', () async {
    final b = MockBackend();
    final blocked = await b.login('suspended@test.com', '123456');
    expect(blocked.when(ok: (_) => null, err: (f) => f.message), 'حسابك موقوف. كلّم الإدارة.');
    b.suspended.remove('t9');
    final ok = await b.login('suspended@test.com', '123456');
    expect(ok.when(ok: (u) => u.id, err: (_) => null), 't9');
  });

  test('services come from the admin list', () async {
    final b = MockBackend();
    b.services.add('دهانات');
    final list = await b.activeServices();
    expect(list.when(ok: (l) => l.contains('دهانات'), err: (_) => false), true);
  });

  test('technician profile carries the details the customer sees', () async {
    final b = MockBackend();
    final t = await b.technician('t1');
    expect(t?.name, 'محمد الكهربائي');
    expect(t!.reviews.isNotEmpty, true);
    expect(t.completedJobs > 0, true);
  });

  test('الدخول بالإيميل بس، وأرقام التواصل ليها رقم افتراضي واحد', () async {
    final b = MockBackend();

    // The mobile number is no longer a login identity.
    final byPhone = await b.login('01000000001', '123456');
    expect(byPhone.when(ok: (_) => true, err: (_) => false), false);

    final login = await b.login('customer@test.com', '123456');
    final user = login.when(ok: (u) => u, err: (f) => throw StateError(f.message));
    final start = (await b.phones()).when(ok: (l) => l, err: (f) => throw StateError(f.message));
    expect(start.where((p) => p.isDefault).length, 1, reason: 'رقم افتراضي واحد بس');

    final added = (await b.addPhone(phone: '01055550000', label: 'اختبار', isDefault: true))
        .when(ok: (l) => l, err: (f) => throw StateError(f.message));
    expect(added.where((p) => p.isDefault).length, 1);
    expect(added.first.phone, '01055550000', reason: 'الافتراضي بيتعرض الأول');

    final afterDelete = (await b.deletePhone(added.first.id)).when(ok: (l) => l, err: (f) => throw StateError(f.message));
    expect(afterDelete.any((p) => p.phone == '01055550000'), false);
    expect(afterDelete.where((p) => p.isDefault).length, 1, reason: 'مسح الافتراضي بيرجّع الافتراضي لرقم تاني');

    // A duplicate number is rejected.
    final dup = await b.addPhone(phone: '01000000001');
    expect(dup.when(ok: (_) => '', err: (f) => f.message).isNotEmpty, true);
    expect(user.email, 'customer@test.com');
  });
}
