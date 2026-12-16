@Tags(['remote'])
library;

import 'package:data_shared/data_shared.dart';
import 'package:domain_shared/domain_shared.dart';
import 'package:flutter_test/flutter_test.dart';

/// A real wiring test against the backend. Needs the backend running on 5080:
///   dotnet run --project src/Zabbat.Presentation
/// and run it with: flutter test test/remote_wiring_test.dart --tags remote
void main() {
  const base = String.fromEnvironment('API_BASE_URL', defaultValue: 'http://localhost:5080');

  test('login + customer requests + settings over the real API', () async {
    final api = RemoteBackend(baseUrl: base);
    final login = await api.login('customer@test.com', '123456');
    final user = login.when(ok: (u) => u, err: (f) => throw StateError('login failed: ${f.message}'));
    expect(user.name.isNotEmpty, true);

    final list = await api.customerRequests(user.id);
    list.when(
      ok: (l) => print('OK requests=${l.length} first=${l.isEmpty ? '-' : '${l.first.serviceType} / ${l.first.status}'}'),
      err: (f) => throw StateError('customerRequests failed: ${f.message}'),
    );
    final settings = await api.settings();
    print('settings fee=${settings.visitFee} rule=${settings.visitFeeRule} note=${settings.visitFeeNote}');
  });

  test('session persists: login then a fresh instance restores it from the store', () async {
    final store = MemorySessionStore();
    final first = RemoteBackend(baseUrl: base, sessionStore: store);
    final user = (await first.login('customer@test.com', '123456')).when(ok: (u) => u, err: (f) => throw StateError('login failed: ${f.message}'));
    expect(await store.read(), isNotNull, reason: 'التوكن لازم يتخزن بعد الدخول');

    // A fresh app (as if the user closed and reopened it): same storage, no login.
    final second = RemoteBackend(baseUrl: base, sessionStore: store);
    final restored = await second.restoreSession();
    expect(restored, isNotNull, reason: 'الجلسة لازم ترجع من التخزين');
    expect(restored!.id, user.id);
    expect(restored.email, user.email);

    // Signing out wipes the stored token.
    await second.logout();
    expect(await store.read(), isNull);

    // Corrupt token in storage -> no session, and it deletes itself.
    await store.save('not-a-real-token');
    final third = RemoteBackend(baseUrl: base, sessionStore: store);
    expect(await third.restoreSession(), isNull);
    expect(await store.read(), isNull);
  });

  test('profile editing over the real API: name, address, email with OTP, contact phones', () async {
    final api = RemoteBackend(baseUrl: base);
    final user = (await api.login('customer@test.com', '123456')).when(ok: (u) => u, err: (f) => throw StateError('login failed: ${f.message}'));

    // Name and address directly.
    final saved = (await api.updateProfile(fullName: 'أحمد عبد الفتاح', defaultAddress: 'شارع الجيش، المنصورة'))
        .when(ok: (u) => u, err: (f) => throw StateError('updateProfile failed: ${f.message}'));
    expect(saved.name, 'أحمد عبد الفتاح');
    expect(saved.defaultAddress, 'شارع الجيش، المنصورة');
    expect(saved.phone, user.phone, reason: 'الرقم مايتغيرش لوحده');

    // Contact numbers: add, set default, edit, delete.
    final stamp = DateTime.now().millisecondsSinceEpoch % 100000000;
    final newPhone = '010${stamp.toString().padLeft(8, '0')}';
    final added = (await api.addPhone(phone: newPhone, label: 'اختبار')).when(ok: (l) => l, err: (f) => throw StateError('addPhone failed: ${f.message}'));
    final mine = added.where((p) => p.phone == newPhone).firstOrNull;
    expect(mine, isNotNull, reason: 'الرقم الجديد لازم يظهر في القائمة');
    final asDefault = (await api.updatePhone(mine!.id, phone: newPhone, label: 'اختبار', isDefault: true))
        .when(ok: (l) => l, err: (f) => throw StateError('updatePhone failed: ${f.message}'));
    expect(asDefault.where((p) => p.isDefault).length, 1, reason: 'رقم واحد بس افتراضي');
    expect(asDefault.firstWhere((p) => p.isDefault).id, mine.id);
    final afterDelete = (await api.deletePhone(mine.id)).when(ok: (l) => l, err: (f) => throw StateError('deletePhone failed: ${f.message}'));
    expect(afterDelete.any((p) => p.id == mine.id), false);

    // The email with a real code from the backend.
    final newEmail = 'qa.$stamp@zabbat.test';
    final mailChallenge = (await api.requestEmailChange(newEmail)).when(ok: (c) => c, err: (f) => throw StateError('email request failed: ${f.message}'));
    final withMail = (await api.verifyEmailChange(newEmail, mailChallenge.devCode!))
        .when(ok: (u) => u, err: (f) => throw StateError('email verify failed: ${f.message}'));
    expect(withMail.email, newEmail);

    // Sign in with the new email, and the old token still works.
    final relogin = await api.login(newEmail, '123456');
    expect(relogin.when(ok: (u) => u.email, err: (_) => ''), newEmail);
    final stillWorks = await api.customerRequests(withMail.id);
    expect(stillWorks.when(ok: (l) => l.length, err: (f) => throw StateError('old session broke: ${f.message}')), greaterThanOrEqualTo(0));

    // Put the email back so the test leaves the database unchanged.
    final backMail = (await api.requestEmailChange(user.email)).when(ok: (c) => c, err: (f) => throw StateError('restore email request failed: ${f.message}'));
    final restored = (await api.verifyEmailChange(user.email, backMail.devCode!))
        .when(ok: (u) => u, err: (f) => throw StateError('restore email verify failed: ${f.message}'));
    expect(restored.email, user.email);
  });

  test('password reset over the real API: request a code, then set a new password', () async {
    final api = RemoteBackend(baseUrl: base);
    final user = (await api.login('customer@test.com', '123456')).when(ok: (u) => u, err: (f) => throw StateError('login failed: ${f.message}'));
    final challenge = (await api.requestPasswordReset(user.email)).when(ok: (c) => c, err: (f) => throw StateError('reset request failed: ${f.message}'));
    final bad = await api.resetPassword(email: user.email, code: '0000', newPassword: '123456');
    expect(bad.when(ok: (_) => '', err: (f) => f.message).isNotEmpty, true);
    await api.resetPassword(email: user.email, code: challenge.devCode!, newPassword: '123456');
    final again = await api.login(user.email, '123456');
    expect(again.when(ok: (u) => u.email, err: (f) => throw StateError('login after reset failed: ${f.message}')), user.email);
  });

  test('sign-up on the real API returns a pending account, and login is blocked until confirmed', () async {
    final api = RemoteBackend(baseUrl: base);
    final stamp = DateTime.now().millisecondsSinceEpoch % 1000000;
    final email = 'new.$stamp@zabbat.test';
    final pending = (await api.register(RegisterData(name: 'عميل جديد', email: email, password: 'pass1234')))
        .when(ok: (o) => o, err: (f) => throw StateError('register failed: ${f.message}'));
    expect(pending.needsVerification, true);
    expect(pending.email, email);

    // An unconfirmed account cannot sign in, and the failure carries the code the app routes on.
    final blocked = await api.login(email, 'pass1234');
    expect(blocked.when(ok: (_) => '', err: (f) => f.code), 'email_not_verified');

    // Confirming needs the code from the mailbox, which this test cannot read, so it stops here.
    // A full run of the flow is done by hand against a backend whose SMTP sink is visible.
  });

  test('إنشاء طلب برقم تواصل مكتوب وقت الطلب على الباك الحقيقي', () async {
    final api = RemoteBackend(baseUrl: base);
    final user = (await api.login('customer@test.com', '123456')).when(ok: (u) => u, err: (f) => throw StateError('login failed: ${f.message}'));
    final services = (await api.activeServices()).when(ok: (l) => l, err: (f) => throw StateError('trades failed: ${f.message}'));
    expect(services, isNotEmpty, reason: 'لازم يكون فيه مهنة مفعّلة');
    final typed = '01099990000';
    final created = (await api.createRequest(
      customer: user,
      serviceType: services.first,
      details: 'اختبار رقم التواصل',
      address: 'شارع الجيش، المنصورة',
      contactPhone: typed,
    ))
        .when(ok: (r) => r, err: (f) => throw StateError('createRequest failed: ${f.message}'));
    expect(created.customerPhone, typed, reason: 'الرقم المكتوب لازم يتخزن على الطلب');
    expect(created.address, 'شارع الجيش، المنصورة');
    final cancelled = (await api.cancelRequest(created.id)).when(ok: (r) => r, err: (f) => throw StateError('cancel failed: ${f.message}'));
    expect(cancelled.status, RequestStatus.cancelled);
  });
}
