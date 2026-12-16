import 'package:core_shared/core_shared.dart';
import 'package:domain_shared/domain_shared.dart';

/// An in-memory mock backend so we can work on the UI before the API is ready.
/// Demo accounts: customer@test.com and technician@test.com, password 123456, and the OTP is 1234.
class MockBackend
    implements
        AuthRepository,
        RequestRepository,
        ProfileRepository,
        SettingsRepository,
        TechnicianRepository {
  MockBackend() {
    final now = DateTime.now();
    ServiceRequest mk(
      String id,
      String type,
      String details,
      RequestStatus st, {
      required String cid,
      required String cname,
      String? tid,
      String? tname,
      num? collected,
      int? rating,
      String? note,
      required Duration ago,
      DateTime? arrival,
    }) =>
        ServiceRequest(
          id: id,
          serviceType: type,
          details: details,
          address: 'دمياط الجديدة، الحي الأول',
          visitFee: visitFee,
          visitFeeRule: visitFeeRule,
          status: st,
          customerId: cid,
          customerName: cname,
          customerPhone: '0100000${cid.substring(1).padLeft(4, '0')}',
          createdAt: now.subtract(ago),
          technicianId: tid,
          technicianName: tname,
          technicianPhone: tid == null ? null : technicianPhone(tid),
          collectedAmount: collected,
          rating: rating,
          reviewNote: note,
          expectedArrival: arrival,
        );
    _requests.addAll([
      mk('r1', 'كهربا', 'فيشة بتفرقع في المطبخ', RequestStatus.assigned, cid: 'c1', cname: 'عميل تجريبي', tid: 't1', tname: 'محمد الكهربائي', ago: const Duration(hours: 3), arrival: now.add(const Duration(hours: 2))),
      mk('r2', 'كهربا', 'تركيب نجفة في الصالة', RequestStatus.assigned, cid: 'c2', cname: 'منى عبد الله', tid: 't1', tname: 'محمد الكهربائي', ago: const Duration(hours: 20), arrival: DateTime(now.year, now.month, now.day, 11).add(const Duration(days: 1))),
      mk('r3', 'سباكة', 'تسريب تحت الحوض', RequestStatus.awaitingConfirmation, cid: 'c1', cname: 'عميل تجريبي', tid: 't2', tname: 'إسلام السباك', collected: 350, ago: const Duration(days: 1)),
      mk('r12', 'تكييف', 'صيانة دورية للتكييف', RequestStatus.onTheWay, cid: 'c1', cname: 'عميل تجريبي', tid: 't3', tname: 'كريم للتكييف', ago: const Duration(hours: 5)),
      mk('r4', 'تكييف', 'التكييف مش بيبرد', RequestStatus.finished, cid: 'c1', cname: 'عميل تجريبي', tid: 't3', tname: 'كريم للتكييف', collected: 450, rating: 5, note: 'شغل ممتاز وفي الميعاد', ago: const Duration(days: 6)),
      mk('r5', 'كهربا', 'الكهربا بتقطع كل شوية', RequestStatus.finished, cid: 'c1', cname: 'عميل تجريبي', tid: 't1', tname: 'محمد الكهربائي', collected: 280, rating: 4, note: 'محترم ونضيف', ago: const Duration(days: 12)),
      mk('r6', 'كهربا', 'سلك مكشوف في الحمام', RequestStatus.finished, cid: 'c3', cname: 'محمود حسن', tid: 't1', tname: 'محمد الكهربائي', collected: 200, rating: 5, note: 'الشغلانة اتحلت من أول مرة', ago: const Duration(days: 1, hours: 4)),
      mk('r7', 'كهربا', 'تركيب سخان كهربا', RequestStatus.finished, cid: 'c4', cname: 'سارة إبراهيم', tid: 't1', tname: 'محمد الكهربائي', collected: 320, rating: 5, ago: const Duration(days: 2, hours: 2)),
      mk('r8', 'كهربا', 'مفتاح الإنارة عطلان', RequestStatus.finished, cid: 'c5', cname: 'يوسف علي', tid: 't1', tname: 'محمد الكهربائي', collected: 150, rating: 4, note: 'اتأخر شوية بس الشغل نضيف', ago: const Duration(days: 3)),
      mk('r9', 'كهربا', 'عدّاد بيفصل', RequestStatus.declinedRepair, cid: 'c6', cname: 'هدى مصطفى', tid: 't1', tname: 'محمد الكهربائي', ago: const Duration(days: 4)),
      mk('r10', 'كهربا', 'تأسيس غرفة جديدة', RequestStatus.finished, cid: 'c7', cname: 'كريم عادل', tid: 't1', tname: 'محمد الكهربائي', collected: 600, rating: 3, note: 'عاوز تحسين في الالتزام بالميعاد', ago: const Duration(days: 5)),
      mk('r11', 'كهربا', 'صيانة لوحة الكهربا', RequestStatus.finished, cid: 'c8', cname: 'نهى فؤاد', tid: 't1', tname: 'محمد الكهربائي', collected: 260, rating: 5, note: 'تعامل راقي وسعر مناسب', ago: const Duration(days: 8)),
      mk('r13', 'سباكة', 'سيفون الحمام عطلان', RequestStatus.cancelled, cid: 'c1', cname: 'عميل تجريبي', ago: const Duration(days: 2, hours: 6)),
    ]);
  }

  /// Admin settings (in the real app these come from the API).
  num visitFee = 100;
  VisitFeeRule visitFeeRule = VisitFeeRule.add;

  /// An optional admin note shown to the customer alongside the visit fee.
  String visitFeeNote = 'سعر الفحص بيتحسب لوحده، وسعر التصليح بيتحدد بعد ما الفني يشوف المشكلة.';

  @override
  Future<AppSettings> settings() async => AppSettings(visitFee: visitFee, visitFeeRule: visitFeeRule, visitFeeNote: visitFeeNote);

  final _addresses = <String, List<UserAddress>>{
    'c1': [
      const UserAddress(id: 'a1', label: 'البيت', text: 'دمياط الجديدة، الحي الأول، عمارة 12'),
      const UserAddress(id: 'a2', label: 'الشغل', text: 'دمياط الجديدة، المنطقة الصناعية'),
    ],
  };
  final _phones = <String, List<ContactPhone>>{
    'c1': [
      const ContactPhone(id: 'p1', phone: '01000000001', label: 'الموبايل', isDefault: true),
      const ContactPhone(id: 'p2', phone: '01099887766', label: 'الشغل'),
    ],
  };
  final _saved = <String, Set<String>>{'c1': {'t3'}};
  final _availability = <String, bool>{};

  @override
  Future<List<UserAddress>> addresses(String userId) async => List.of(_addresses[userId] ?? const []);

  @override
  Future<UserAddress> addAddress(String userId, String label, String text) async {
    final a = UserAddress(id: 'a${DateTime.now().microsecondsSinceEpoch}', label: label, text: text);
    _addresses.putIfAbsent(userId, () => []).add(a);
    return a;
  }

  @override
  Future<void> removeAddress(String userId, String addressId) async => _addresses[userId]?.removeWhere((a) => a.id == addressId);

  @override
  Future<Set<String>> savedTechnicianIds(String customerId) async => Set.of(_saved[customerId] ?? const {});

  @override
  Future<void> toggleSavedTechnician(String customerId, String technicianId) async {
    final s = _saved.putIfAbsent(customerId, () => {});
    s.contains(technicianId) ? s.remove(technicianId) : s.add(technicianId);
  }

  @override
  Future<bool> isAvailable(String technicianId) async => _availability[technicianId] ?? true;

  @override
  Future<void> setAvailable(String technicianId, bool value) async => _availability[technicianId] = value;

  static String technicianPhone(String id) => '0101111000${id.substring(1)}';

  /// Technician profiles. The admin creates them, and the customer sees this profile in request details.
  final _technicians = <String, Technician>{
    't1': Technician(
      id: 't1',
      name: 'محمد الكهربائي',
      phone: technicianPhone('t1'),
      serviceType: 'كهربا',
      rating: 4.6,
      completedJobs: 132,
      experienceYears: 9,
      area: 'دمياط الجديدة والمنصورة',
      bio: 'فني كهربا معتمد، متخصص في لوحات الكهربا والأعطال المفاجئة. بيشتغل بضمان على الشغل.',
      reviews: [
        TechnicianReview(rating: 5, customerName: 'نهى فؤاد', createdAt: DateTime.now().subtract(const Duration(days: 8)), note: 'تعامل راقي وسعر مناسب'),
        TechnicianReview(rating: 4, customerName: 'يوسف علي', createdAt: DateTime.now().subtract(const Duration(days: 3)), note: 'اتأخر شوية بس الشغل نضيف'),
        TechnicianReview(rating: 5, customerName: 'محمود حسن', createdAt: DateTime.now().subtract(const Duration(days: 1)), note: 'الشغلانة اتحلت من أول مرة'),
      ],
    ),
    't2': Technician(
      id: 't2',
      name: 'إسلام السباك',
      phone: technicianPhone('t2'),
      serviceType: 'سباكة',
      rating: 4.8,
      completedJobs: 88,
      experienceYears: 6,
      area: 'دمياط الجديدة',
      bio: 'سباك محترف في التسريبات والسخانات، وبيمشي بمواعيده.',
      reviews: [
        TechnicianReview(rating: 5, customerName: 'منى عبد الله', createdAt: DateTime.now().subtract(const Duration(days: 2)), note: 'جه في نفس اليوم وحل التسريب'),
      ],
    ),
    't3': Technician(
      id: 't3',
      name: 'كريم للتكييف',
      phone: technicianPhone('t3'),
      serviceType: 'تكييف',
      rating: 4.9,
      completedJobs: 64,
      experienceYears: 5,
      area: 'دمياط الجديدة وجمصة',
      bio: 'تركيب وصيانة تكييفات بكل الماركات، وفحص غاز مجاني مع الصيانة.',
      reviews: [
        TechnicianReview(rating: 5, customerName: 'عميل تجريبي', createdAt: DateTime.now().subtract(const Duration(days: 6)), note: 'شغل ممتاز وفي الميعاد'),
      ],
    ),
  };

  @override
  Future<Technician?> technician(String id) async => _technicians[id];

  @override
  Future<List<Technician>> techniciansByIds(Iterable<String> ids) async => [for (final id in ids) if (_technicians[id] != null) _technicians[id]!];

  final _users = <String, AppUser>{
    'customer@test.com': const AppUser(id: 'c1', name: 'عميل تجريبي', email: 'customer@test.com', phone: '01000000001', role: UserRole.customer),
    'technician@test.com': const AppUser(id: 't1', name: 'محمد الكهربائي', email: 'technician@test.com', phone: '01000000002', role: UserRole.technician),
    'suspended@test.com': const AppUser(id: 't9', name: 'فني موقوف', email: 'suspended@test.com', phone: '01000000009', role: UserRole.technician),
  };

  /// Suspended technicians (the admin suspends and re-enables). A suspended account does not pass login.
  final suspended = <String>{'t9'};

  /// The trades enabled by the admin.
  List<String> services = ['كهربا', 'سباكة', 'نجارة', 'تكييف'];

  @override
  Future<Result<List<String>>> activeServices() async {
    await _delay();
    return Ok(List.of(services));
  }

  final _requests = <ServiceRequest>[];

  Future<void> _delay() => Future<void>.delayed(const Duration(milliseconds: 300));

  /// Every account's password. The default is 123456, and it changes through password reset.
  final _passwords = <String, String>{
    'customer@test.com': '123456',
    'technician@test.com': '123456',
    'suspended@test.com': '123456',
  };

  /// The password-reset code sent for each email (in the real app it is dropped after use).
  final _resetCodes = <String, String>{};

  @override
  Future<Result<AppUser>> login(String email, String password) async {
    await _delay();
    final key = email.trim().toLowerCase();
    // A sign-up that was never confirmed cannot sign in; the app routes it to the code screen.
    if (_pending.containsKey(key)) {
      return const Err(Failure('الإيميل ده لسه ما اتأكدش. اكتب الكود اللي بعتناه، أو ابعته تاني.', code: 'email_not_verified'));
    }
    final user = _users.values.where((u) => u.email.toLowerCase() == key).firstOrNull;
    if (user == null || _passwords[user.email] != password) {
      return const Err(Failure('الإيميل أو الباسورد غلط'));
    }
    if (suspended.contains(user.id)) {
      return const Err(Failure('حسابك موقوف. كلّم الإدارة.'));
    }
    _current = user;
    return Ok(user);
  }

  /// Sign-ups waiting for their email code, and the code sent for each of them.
  final _pending = <String, RegisterData>{};
  final _signupCodes = <String, String>{};

  @override
  Future<Result<RegisterOutcome>> register(RegisterData data) async {
    await _delay();
    final email = data.email.trim();
    final key = email.toLowerCase();
    if (_users.values.any((u) => u.email.toLowerCase() == key) || _pending.containsKey(key)) {
      return const Err(Failure('الإيميل ده مستخدم في حساب تاني.'));
    }
    _pending[key] = data;
    _signupCodes[key] = '1234';
    return Ok(RegisterOutcome.pendingVerification(email: email, expiresInMinutes: 10));
  }

  @override
  Future<Result<AppUser>> confirmRegistration({required String email, required String code}) async {
    await _delay();
    final key = email.trim().toLowerCase();
    final pending = _pending[key];
    if (pending == null) {
      final known = _users.values.any((u) => u.email.toLowerCase() == key);
      if (known) {
        return const Err(Failure(
          'الإيميل ده متأكد خلاص. سجّل دخول بالباسورد بتاعك.',
          code: 'email_already_confirmed',
        ));
      }
      return const Err(Failure('مفيش حساب مستني تأكيد بالإيميل ده.'));
    }
    if (_signupCodes[key] != code.trim()) return const Err(Failure('الكود غلط أو انتهت صلاحيته.'));
    final user = AppUser(id: 'c${_users.length + 1}', name: pending.name.trim(), email: pending.email.trim(), role: UserRole.customer);
    _users[pending.email.trim()] = user;
    _passwords[pending.email.trim()] = pending.password;
    _pending.remove(key);
    _signupCodes.remove(key);
    _current = user;
    return Ok(user);
  }

  @override
  Future<Result<void>> resendRegistrationCode(String email) async {
    await _delay();
    final key = email.trim().toLowerCase();
    if (!_pending.containsKey(key)) return const Err(Failure('مفيش حساب مستني تأكيد بالإيميل ده.'));
    _signupCodes[key] = '1234';
    return const Ok(null);
  }

  @override
  Future<Result<OtpChallenge>> requestPasswordReset(String email) async {
    await _delay();
    final key = email.trim().toLowerCase();
    final user = _users.values.where((u) => u.email.toLowerCase() == key).firstOrNull;
    // We still return success when the email does not exist, so nobody can discover who is registered.
    if (user != null) _resetCodes[user.email] = '1234';
    return const Ok(OtpChallenge(expiresInMinutes: 10, devCode: '1234'));
  }

  @override
  Future<Result<void>> resetPassword({required String email, required String code, required String newPassword}) async {
    await _delay();
    final key = email.trim().toLowerCase();
    final user = _users.values.where((u) => u.email.toLowerCase() == key).firstOrNull;
    if (user == null) return const Err(Failure('الإيميل ده مش مسجّل عندنا.'));
    if (_resetCodes[user.email] == null || _resetCodes[user.email] != code.trim()) {
      return const Err(Failure('الكود غلط أو انتهت صلاحيته.'));
    }
    if (newPassword.length < 6) return const Err(Failure('الباسورد لازم 6 حروف أو أرقام على الأقل.'));
    _passwords[user.email] = newPassword;
    _resetCodes.remove(user.email);
    return const Ok(null);
  }

  @override
  Future<Result<void>> changePassword({required String currentPassword, required String newPassword}) async {
    await _delay();
    final u = _current;
    if (u == null) return const Err(Failure('لازم تسجّل دخول الأول.'));
    if (_passwords[u.email] != currentPassword) return const Err(Failure('الباسورد الحالي غلط.'));
    if (newPassword.length < 6) return const Err(Failure('الباسورد الجديد لازم 6 حروف أو أرقام على الأقل.'));
    _passwords[u.email] = newPassword;
    return const Ok(null);
  }

  @override
  Future<AppUser?> restoreSession() async => null;

  @override
  Future<void> logout() async {}

  @override
  Future<Result<ServiceRequest>> createRequest({
    required AppUser customer,
    required String serviceType,
    required String details,
    required String address,
    required String contactPhone,
  }) async {
    await _delay();
    final r = ServiceRequest(
      id: 'r${_requests.length + 1}',
      serviceType: serviceType,
      details: details,
      address: address,
      visitFee: visitFee, // snapshot
      visitFeeRule: visitFeeRule,
      status: RequestStatus.pending,
      customerId: customer.id,
      customerName: customer.name,
      customerPhone: contactPhone.trim(),
      createdAt: DateTime.now(),
    );
    _requests.add(r);
    return Ok(r);
  }

  @override
  Future<Result<ServiceRequest>> requestById(String id) async {
    await _delay();
    final i = _requests.indexWhere((r) => r.id == id);
    if (i < 0) return const Err(Failure('الطلب مش موجود'));
    return Ok(_requests[i]);
  }

  @override
  Future<Result<List<ServiceRequest>>> customerRequests(String customerId) async {
    await _delay();
    return Ok(_requests.where((r) => r.customerId == customerId).toList()..sort((a, b) => b.createdAt.compareTo(a.createdAt)));
  }

  /// Same shape as the real summary endpoint: the average and the count cover every rated job
  /// of this technician, and the newest comments come back with it.
  @override
  Future<Result<TechnicianRatings>> myRatings() async {
    await _delay();
    final u = _current;
    if (u == null) return const Err(Failure('لازم تسجّل دخول الأول.'));
    final rated = _requests.where((r) => r.technicianId == u.id && r.rating != null).toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    if (rated.isEmpty) return const Ok(TechnicianRatings.empty());
    final total = rated.fold<num>(0, (s, r) => s + r.rating!);
    return Ok(TechnicianRatings(
      average: total / rated.length,
      count: rated.length,
      recent: [
        for (final r in rated.take(10))
          TechnicianRating(
            requestNumber: r.number,
            stars: r.rating!,
            customerName: r.customerName ?? '',
            createdAt: r.createdAt,
            comment: r.reviewNote?.trim(),
          ),
      ],
    ));
  }

  @override
  Future<Result<List<ServiceRequest>>> technicianJobs(String technicianId) async {
    await _delay();
    return Ok(_requests.where((r) => r.technicianId == technicianId).toList()..sort((a, b) => b.createdAt.compareTo(a.createdAt)));
  }

  Result<ServiceRequest> _update(String id, ServiceRequest Function(ServiceRequest) f) {
    final i = _requests.indexWhere((r) => r.id == id);
    if (i < 0) return const Err(Failure('الطلب مش موجود'));
    _requests[i] = f(_requests[i]);
    return Ok(_requests[i]);
  }

  @override
  Future<Result<ServiceRequest>> updateStatus(String id, RequestStatus status) async {
    await _delay();
    return _update(id, (r) => r.copyWith(status: status, closedAt: _closedAtFor(status)));
  }

  /// The mock closes a request when it reaches an ending, the way the API stamps closedAt.
  DateTime? _closedAtFor(RequestStatus s) => switch (s) {
        RequestStatus.closed ||
        RequestStatus.finished ||
        RequestStatus.resolvedByAdmin ||
        RequestStatus.declinedRepair ||
        RequestStatus.quoteRefused ||
        RequestStatus.priceDisputed ||
        RequestStatus.cancelled =>
          DateTime.now(),
        _ => null,
      };

  @override
  Future<Result<ServiceRequest>> quotePrice(String id, num quotedAmount, String? note) async {
    await _delay();
    return _update(id, (r) => r.copyWith(status: RequestStatus.quoted, quotedAmount: quotedAmount));
  }

  @override
  Future<Result<ServiceRequest>> acceptQuote(String id) async {
    await _delay();
    return _update(id, (r) => r.copyWith(status: RequestStatus.inProgress));
  }

  @override
  Future<Result<ServiceRequest>> refuseQuote(String id) async {
    await _delay();
    return _update(id, (r) => r.copyWith(status: RequestStatus.quoteRefused));
  }

  @override
  Future<Result<ServiceRequest>> confirmCollectedAmount(String id, num amount) async {
    await _delay();
    return _update(id, (r) {
      final collected = r.collectedAmount ?? 0;
      if (amount == collected) {
        return r.copyWith(status: RequestStatus.closed, confirmedAmount: amount, customerConfirmed: true, closedAt: DateTime.now());
      }
      return r.copyWith(
        status: RequestStatus.priceDisputed,
        confirmedAmount: amount,
        customerConfirmed: true,
        conflictReason: 'amount_mismatch',
        conflictDelta: amount - collected,
        closedAt: DateTime.now(),
      );
    });
  }

  @override
  Future<Result<ServiceRequest>> declineRepair(String id) async {
    await _delay();
    return _update(id, (r) {
      if (r.status != RequestStatus.arrived && r.status != RequestStatus.inProgress) {
        return r;
      }
      return r.copyWith(status: RequestStatus.declinedRepair, closedAt: DateTime.now());
    });
  }

  @override
  Future<Result<ServiceRequest>> finishJob(String id, num amount) async {
    await _delay();
    return _update(id, (r) => r.copyWith(status: RequestStatus.awaitingConfirmation, collectedAmount: amount));
  }

  @override
  Future<Result<ServiceRequest>> rateRequest(String id, int stars, String comment) async {
    await _delay();
    final i = _requests.indexWhere((r) => r.id == id);
    if (i < 0) return const Err(Failure('الطلب مش موجود'));
    final current = _requests[i];
    // Like the server: rating only after the customer confirmed the amount, and only once.
    if (current.status != RequestStatus.closed && current.status != RequestStatus.priceDisputed) {
      return const Err(Failure('لازم تأكد المبلغ الأول قبل ما تقيّم.', code: 'rating_before_confirmation'));
    }
    if (current.rating != null) {
      return const Err(Failure('الطلب ده اتقيّم خلاص.', code: 'already_rated'));
    }
    if (stars < 1 || stars > 5) {
      return const Err(Failure('التقييم من 1 لـ 5 نجوم.', code: 'rating_out_of_range'));
    }
    // The rating never moves the status: a closed request stays closed and a dispute stays disputed.
    return _update(id, (r) => r.copyWith(rating: stars, reviewNote: comment));
  }

  @override
  Future<Result<ServiceRequest>> disputeAmount(String id) async {
    await _delay();
    return _update(id, (r) => r.copyWith(priceDisputed: true));
  }

  @override
  Future<Result<ServiceRequest>> cancelRequest(String id) async {
    await _delay();
    return _update(id, (r) => r.canCancel ? r.copyWith(status: RequestStatus.cancelled) : r);
  }

  // ------------------------------------------------------- profile edits

  AppUser? _current;

  @override
  Future<Result<AppUser>> updateProfile({required String fullName, required String defaultAddress}) async {
    await _delay();
    final u = _current;
    if (u == null) return const Err(Failure('لازم تسجّل دخول الأول.'));
    final updated = u.copyWith(name: fullName.trim(), defaultAddress: defaultAddress.trim());
    _replaceUser(u, updated);
    return Ok(updated);
  }

  // ---------------------------------------------------- contact numbers

  String? get _uid => _current?.id;

  /// The default is always first in the list, the rest in the order they were added.
  List<ContactPhone> _sorted(String uid) {
    final l = List.of(_phones[uid] ?? const <ContactPhone>[]);
    l.sort((a, b) => a.isDefault == b.isDefault ? 0 : (a.isDefault ? -1 : 1));
    return l;
  }

  void _makeDefault(String uid, String? id) {
    final l = _phones[uid];
    if (l == null) return;
    for (var i = 0; i < l.length; i++) {
      l[i] = l[i].copyWith(isDefault: l[i].id == id);
    }
  }

  @override
  Future<Result<List<ContactPhone>>> phones() async {
    await _delay();
    final uid = _uid;
    if (uid == null) return const Err(Failure('لازم تسجّل دخول الأول.'));
    return Ok(_sorted(uid));
  }

  @override
  Future<Result<List<ContactPhone>>> addPhone({required String phone, String label = '', bool isDefault = false}) async {
    await _delay();
    final uid = _uid;
    if (uid == null) return const Err(Failure('لازم تسجّل دخول الأول.'));
    final list = _phones.putIfAbsent(uid, () => []);
    if (list.any((p) => p.phone == phone.trim())) return const Err(Failure('الرقم ده مضاف عندك بالفعل.'));
    final first = list.isEmpty;
    final p = ContactPhone(
      id: 'p${DateTime.now().microsecondsSinceEpoch}',
      phone: phone.trim(),
      label: label.trim(),
      isDefault: first || isDefault,
    );
    list.add(p);
    if (p.isDefault) _makeDefault(uid, p.id);
    return Ok(_sorted(uid));
  }

  @override
  Future<Result<List<ContactPhone>>> updatePhone(String id, {required String phone, String label = '', bool isDefault = false}) async {
    await _delay();
    final uid = _uid;
    if (uid == null) return const Err(Failure('لازم تسجّل دخول الأول.'));
    final list = _phones[uid] ?? [];
    final i = list.indexWhere((p) => p.id == id);
    if (i < 0) return const Err(Failure('الرقم مش موجود.'));
    if (list.any((p) => p.id != id && p.phone == phone.trim())) return const Err(Failure('الرقم ده مضاف عندك بالفعل.'));
    list[i] = list[i].copyWith(phone: phone.trim(), label: label.trim(), isDefault: isDefault || list[i].isDefault);
    if (list[i].isDefault) _makeDefault(uid, id);
    return Ok(_sorted(uid));
  }

  @override
  Future<Result<List<ContactPhone>>> deletePhone(String id) async {
    await _delay();
    final uid = _uid;
    if (uid == null) return const Err(Failure('لازم تسجّل دخول الأول.'));
    final list = _phones[uid] ?? [];
    final wasDefault = list.any((p) => p.id == id && p.isDefault);
    list.removeWhere((p) => p.id == id);
    // If the default is deleted, the first remaining number becomes the default.
    if (wasDefault && list.isNotEmpty) _makeDefault(uid, list.first.id);
    return Ok(_sorted(uid));
  }

  @override
  Future<Result<OtpChallenge>> requestEmailChange(String newEmail) async {
    await _delay();
    final u = _current;
    if (u == null) return const Err(Failure('لازم تسجّل دخول الأول.'));
    if (_users.values.any((x) => x.email.toLowerCase() == newEmail.trim().toLowerCase() && x.id != u.id)) {
      return const Err(Failure('الإيميل ده مستخدم في حساب تاني.'));
    }
    return const Ok(OtpChallenge(expiresInMinutes: 10, devCode: '1234'));
  }

  @override
  Future<Result<AppUser>> verifyEmailChange(String newEmail, String code) async {
    await _delay();
    final u = _current;
    if (u == null) return const Err(Failure('لازم تسجّل دخول الأول.'));
    if (code.trim() != '1234') return const Err(Failure('الكود غلط أو انتهت صلاحيته.'));
    final updated = u.copyWith(email: newEmail.trim());
    _replaceUser(u, updated);
    return Ok(updated);
  }

  void _replaceUser(AppUser old, AppUser updated) {
    _current = updated;
    _users.remove(old.email);
    _users[updated.email] = updated;
  }
}
