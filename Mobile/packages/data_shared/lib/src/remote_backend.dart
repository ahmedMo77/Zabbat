import 'package:core_shared/core_shared.dart';
import 'package:dio/dio.dart';
import 'package:domain_shared/domain_shared.dart';

import 'error_messages.dart';
import 'session_store.dart';

/// A real implementation on the .NET API (Zabbat backend v2).
///
/// Every endpoint the app uses lives here. Nothing is kept in memory: the saved addresses and the
/// favourite technicians live on the server, so they survive a restart and a web refresh.

class RemoteBackend
    implements
        AuthRepository,
        RequestRepository,
        ProfileRepository,
        SettingsRepository,
        TechnicianRepository {
  RemoteBackend({required String baseUrl, SessionStore? sessionStore})
      : _baseUrl = baseUrl,
        _store = sessionStore ?? const SecureSessionStore() {
    _api = ApiClient(baseUrl: baseUrl, tokenProvider: () => _token);
  }

  final String _baseUrl;
  final SessionStore _store;
  late final ApiClient _api;

  String? _token;
  AppUser? _user;

  /// Trade names -> their ids (the app works with names, the API with ids).
  final Map<String, String> _tradeIds = {};

  /// Technician profiles we have seen in request details (the API has no standalone endpoint).
  final Map<String, Technician> _techCache = {};

  bool? _availability;

  // ---------------------------------------------------------------- helpers

  String _errorMessage(DioException e) {
    final data = e.response?.data;
    return serverErrorMessage(
      data: data is Map ? data : null,
      statusCode: e.response?.statusCode,
      connectionError: e.type == DioExceptionType.connectionError,
      timeout: e.type == DioExceptionType.connectionTimeout || e.type == DioExceptionType.receiveTimeout,
    );
  }

  Failure _failure(DioException e) {
    final data = e.response?.data;
    final errCode = data is Map ? data['code'] as String? : null;
    return Failure(_errorMessage(e), code: errCode);
  }

  Future<Result<T>> _guard<T>(Future<T> Function() run) async {
    try {
      return Ok(await run());
    } on DioException catch (e) {
      if (e.response?.statusCode == 401) {
        _token = null;
        _user = null;
        await _store.clear();
      }
      return Err(_failure(e));
    } catch (e) {
      return Err(Failure('حصل خطأ غير متوقع: $e'));
    }
  }

  Future<Map<String, dynamic>> _get(String path) async {
    final res = await _api.dio.get<Map<String, dynamic>>(path);
    return res.data!;
  }

  Future<List<dynamic>> _getList(String path, [Map<String, dynamic>? query]) async {
    final res = await _api.dio.get<List<dynamic>>(path, queryParameters: query);
    return res.data ?? const [];
  }

  Future<Map<String, dynamic>> _post(String path, [Object? body]) async {
    final res = await _api.dio.post<Map<String, dynamic>>(path, data: body ?? const {});
    return res.data ?? const {};
  }

  Future<Map<String, dynamic>> _put(String path, [Object? body]) async {
    final res = await _api.dio.put<Map<String, dynamic>>(path, data: body ?? const {});
    return res.data ?? const {};
  }

  Future<void> _delete(String path) async {
    await _api.dio.delete<dynamic>(path);
  }

  // ------------------------------------------------------------ mapping

  static RequestStatus _status(String? raw, bool disputed) {
    if (disputed && raw == null) return RequestStatus.priceDisputed;
    return switch (raw) {
      'Pending' => RequestStatus.pending,
      'Assigned' => RequestStatus.assigned,
      'OnTheWay' => RequestStatus.onTheWay,
      'Arrived' => RequestStatus.arrived,
      'InProgress' => RequestStatus.inProgress,
      'QuotePending' => RequestStatus.quoted,
      'QuoteAccepted' => RequestStatus.inProgress,
      'QuoteRefused' => RequestStatus.quoteRefused,
      'AwaitingCustomerConfirmation' || 'AwaitingApproval' || 'AwaitingConfirmation' => RequestStatus.awaitingConfirmation,
      'PriceDisputed' => RequestStatus.priceDisputed,
      'Closed' || 'Completed' => RequestStatus.closed,
      'ResolvedByAdmin' => RequestStatus.resolvedByAdmin,
      'Refused' => RequestStatus.declinedRepair,
      'Cancelled' => RequestStatus.cancelled,
      _ => RequestStatus.pending,
    };
  }

  static VisitFeeRule _feeRule(String? mode) => switch (mode) {
        'IncludedInRepair' => VisitFeeRule.deduct,
        'Free' => VisitFeeRule.waive,
        _ => VisitFeeRule.add,
      };

  ServiceRequest _toRequest(Map<String, dynamic> j) {
    final tech = j['technician'] as Map<String, dynamic>?;
    final customer = j['customer'] as Map<String, dynamic>?;
    final fee = j['visitFee'] as Map<String, dynamic>?;
    final rating = j['rating'] as Map<String, dynamic>?;
    final status = _status(j['status'] as String?, j['status'] == 'PriceDisputed');
    if (tech != null) {
      final id = tech['id'] as String;
      // TechnicianCardDto.Trades holds trade names (List<string>)
      final trades = [for (final e in (tech['trades'] as List<dynamic>? ?? const [])) arabicTradeName(e.toString())];
      _techCache[id] = Technician(
        id: id,
        name: tech['fullName'] as String? ?? '',
        phone: tech['phone'] as String? ?? '',
        serviceType: trades.isEmpty ? arabicTradeName(j['tradeName'] as String? ?? '') : trades.first,
        rating: (tech['ratingAverage'] as num?)?.toDouble() ?? 0,
        completedJobs: 0,
        experienceYears: 0,
        area: '',
        bio: '',
        reviews: const [],
      );
    }
    return ServiceRequest(
      id: j['id'].toString(),
      number: j['requestNumber'] as String? ?? '',
      serviceType: arabicTradeName(j['tradeName'] as String? ?? ''),
      details: j['description'] as String? ?? '',
      address: j['addressDetails'] as String? ?? '',
      visitFee: (fee?['amount'] as num?) ?? (j['visitFeeAmount'] as num?) ?? 0,
      visitFeeRule: _feeRule(fee?['mode'] as String? ?? j['visitFeeMode'] as String?),
      status: status,
      customerId: customer?['id']?.toString() ?? '',
      customerName: customer?['fullName'] as String? ?? '',
      customerPhone: j['contactPhone'] as String? ?? '',
      createdAt: DateTime.tryParse(j['createdAt'] as String? ?? '')?.toLocal() ?? DateTime.now(),
      technicianId: tech?['id'] as String?,
      technicianName: tech?['fullName'] as String? ?? j['technicianName'] as String?,
      technicianPhone: tech?['phone'] as String?,
      collectedAmount: j['totalAmount'] as num?,
      rating: rating?['stars'] as int?,
      reviewNote: rating?['comment'] as String?,
      priceDisputed: j['status'] == 'PriceDisputed' || (j['disputeReason'] as String?) != null,
      quotedAmount: j['quotedAmount'] as num?,
      confirmedAmount: j['confirmedAmount'] as num?,
      conflictReason: j['conflictReason'] as String?,
      conflictDelta: j['conflictDelta'] as num?,
      customerConfirmed: j['customerConfirmed'] as bool? ?? false,
      finalAmount: j['finalAmount'] as num?,
      resolution: j['resolution'] as String?,
      repairAmount: j['repairAmount'] as num?,
      statusLabel: j['statusLabel'] as String? ?? '',
      closedAt: DateTime.tryParse(j['closedAt'] as String? ?? '')?.toLocal(),
      expectedArrival: DateTime.tryParse(j['expectedArrival'] as String? ?? '')?.toLocal(),
    );
  }

  AppUser _toUser(Map<String, dynamic> j) => AppUser(
        id: j['id'].toString(),
        name: j['fullName'] as String? ?? '',
        email: j['email'] as String? ?? '',
        phone: (j['phone'] as String?) ?? '',
        defaultAddress: j['defaultAddress'] as String? ?? '',
        role: switch (j['role']) {
          'Technician' => UserRole.technician,
          'Admin' => UserRole.customer,
          _ => UserRole.customer,
        },
      );

  Future<void> _applyAuth(Map<String, dynamic> res) async {
    _token = res['accessToken'] as String?;
    final user = res['user'] as Map<String, dynamic>?;
    if (user != null) _user = _toUser(user);
    final token = _token;
    if (token != null) await _store.save(token);
  }

  @override
  Future<AppUser?> restoreSession() async {
    final saved = await _store.read();
    if (saved == null || saved.isEmpty) return null;
    _token = saved;
    try {
      final me = await _get('/api/auth/me');
      _user = _toUser(me);
      return _user;
    } catch (_) {
      // The token expired or the server is unreachable: we start a fresh session.
      _token = null;
      _user = null;
      await _store.clear();
      return null;
    }
  }

  // -------------------------------------------------------------- auth

  @override
  Future<Result<AppUser>> login(String email, String password) => _guard(() async {
        final res = await _post('/api/auth/login', {'email': email.trim(), 'password': password});
        await _applyAuth(res);
        return _user!;
      });

  /// A 502 on either of these two means the mail channel could not send the code, which is not the
  /// customer's fault and is safe to retry: the same email reuses the same pending account.
  static const _mailFailed = Failure(
    'مش قادرين نبعت الكود دلوقتي. جرّب تاني، ولو كررت التسجيل بنفس الإيميل مش هتخسر حاجة.',
    code: 'email_send_failed',
  );

  /// Sign-up sends a verification code to the email; the token only arrives after it is confirmed.
  @override
  Future<Result<RegisterOutcome>> register(RegisterData data) async {
    try {
      final email = data.email.trim();
      final res = await _post('/api/auth/register', {
        'email': email,
        'password': data.password,
        'fullName': data.name.trim(),
      });
      if (res['requiresEmailVerification'] == true) {
        return Ok(RegisterOutcome.pendingVerification(
          email: email,
          expiresInMinutes: (res['expiresInMinutes'] as num?)?.toInt() ?? 10,
        ));
      }
      await _applyAuth(res);
      return Ok(RegisterOutcome.verified(_user!));
    } on DioException catch (e) {
      if (e.response?.statusCode == 502) return const Err(_mailFailed);
      return Err(_failure(e));
    } catch (e) {
      return Err(Failure('حصل خطأ غير متوقع: $e'));
    }
  }

  /// A 409 here means the account was confirmed already (a second tap, or an old code screen),
  /// not a wrong code, so it is reported with its own code and the app offers the login screen.
  @override
  Future<Result<AppUser>> confirmRegistration({required String email, required String code}) async {
    try {
      final res = await _post('/api/auth/register/confirm', {'email': email.trim(), 'code': code.trim()});
      await _applyAuth(res);
      return Ok(_user!);
    } on DioException catch (e) {
      if (e.response?.statusCode == 409) {
        return const Err(Failure(
          'الإيميل ده متأكد خلاص. سجّل دخول بالباسورد بتاعك.',
          code: 'email_already_confirmed',
        ));
      }
      return Err(_failure(e));
    } catch (e) {
      return Err(Failure('حصل خطأ غير متوقع: $e'));
    }
  }

  @override
  Future<Result<void>> resendRegistrationCode(String email) async {
    try {
      await _post('/api/auth/register/resend', {'email': email.trim()});
      return const Ok(null);
    } on DioException catch (e) {
      if (e.response?.statusCode == 502) return const Err(_mailFailed);
      return Err(_failure(e));
    } catch (e) {
      return Err(Failure('حصل خطأ غير متوقع: $e'));
    }
  }

  @override
  Future<Result<OtpChallenge>> requestPasswordReset(String email) => _guard(() async {
        final res = await _post('/api/auth/password-reset/request', {'email': email.trim()});
        return OtpChallenge(
          expiresInMinutes: (res['expiresInMinutes'] as num?)?.toInt() ?? 10,
          devCode: res['code'] as String?,
        );
      });

  @override
  Future<Result<void>> resetPassword({required String email, required String code, required String newPassword}) =>
      _guard(() async {
        await _post('/api/auth/password-reset/confirm', {
          'email': email.trim(),
          'code': code.trim(),
          'newPassword': newPassword,
        });
      });

  @override
  Future<Result<void>> changePassword({required String currentPassword, required String newPassword}) => _guard(() async {
        await _post('/api/auth/change-password', {'currentPassword': currentPassword, 'newPassword': newPassword});
      });

  @override
  Future<void> logout() async {
    _token = null;
    _user = null;
    await _store.clear();
  }

  // ------------------------------------------------------- profile edits

  @override
  Future<Result<AppUser>> updateProfile({required String fullName, required String defaultAddress}) => _guard(() async {
        final res = await _put('/api/customers/me', {'fullName': fullName.trim(), 'defaultAddress': defaultAddress.trim()});
        _user = _toUser(res);
        return _user!;
      });

  // ---------------------------------------------------- contact numbers

  static ContactPhone _toPhone(Map<String, dynamic> j) => ContactPhone(
        id: j['id'].toString(),
        phone: (j['phone'] ?? j['number'] ?? '').toString(),
        label: (j['label'] as String?) ?? '',
        isDefault: j['isDefault'] == true,
      );

  /// The backend returns the list of numbers after every operation, so we read it in both shapes
  /// (a bare list, or inside { phones: [...] }) to avoid any drift.
  static List<ContactPhone> _phonesOf(Object? data) {
    final raw = data is Map && data['phones'] is List ? data['phones'] as List : data;
    if (raw is! List) return const [];
    return [for (final e in raw) if (e is Map) _toPhone(e.cast<String, dynamic>())];
  }

  Future<Result<List<ContactPhone>>> _phonesCall(Future<Object?> Function() run) => _guard(() async => _phonesOf(await run()));

  @override
  Future<Result<List<ContactPhone>>> phones() => _phonesCall(() async => (await _api.dio.get<dynamic>('/api/customers/me/phones')).data);

  @override
  Future<Result<List<ContactPhone>>> addPhone({required String phone, String label = '', bool isDefault = false}) =>
      _phonesCall(() async => (await _api.dio.post<dynamic>('/api/customers/me/phones', data: {
                'phone': phone.trim(),
                'label': label.trim(),
                'isDefault': isDefault,
              }))
                  .data);

  @override
  Future<Result<List<ContactPhone>>> updatePhone(String id, {required String phone, String label = '', bool isDefault = false}) =>
      _phonesCall(() async => (await _api.dio.put<dynamic>('/api/customers/me/phones/$id', data: {
                'phone': phone.trim(),
                'label': label.trim(),
                'isDefault': isDefault,
              }))
                  .data);

  @override
  Future<Result<List<ContactPhone>>> deletePhone(String id) => _phonesCall(() async {
        await _delete('/api/customers/me/phones/$id');
        return (await _api.dio.get<dynamic>('/api/customers/me/phones')).data;
      });

  @override
  Future<Result<OtpChallenge>> requestEmailChange(String newEmail) => _guard(() async {
        final res = await _post('/api/customers/me/email/change-request', {'newEmail': newEmail.trim()});
        return OtpChallenge(
          expiresInMinutes: (res['expiresInMinutes'] as num?)?.toInt() ?? 5,
          devCode: res['code'] as String?,
        );
      });

  @override
  Future<Result<AppUser>> verifyEmailChange(String newEmail, String code) => _guard(() async {
        final res = await _post('/api/customers/me/email/change-verify', {'newEmail': newEmail.trim(), 'code': code.trim()});
        _user = _toUser(res);
        return _user!;
      });

  /// The technician's ratings come from the summary endpoint, which counts every rated job,
  /// unlike the request list the app has loaded.
  @override
  Future<Result<TechnicianRatings>> myRatings() => _guard(() async {
        final res = await _get('/api/technician/summary');
        final recent = res['recentRatings'];
        return TechnicianRatings(
          average: (res['ratingAverage'] as num?)?.toDouble() ?? 0,
          count: (res['ratingsCount'] as num?)?.toInt() ?? 0,
          recent: [
            if (recent is List)
              for (final r in recent)
                if (r is Map)
                  TechnicianRating(
                    requestNumber: (r['requestNumber'] ?? '').toString(),
                    stars: (r['stars'] as num?)?.toInt() ?? 0,
                    customerName: (r['customerName'] ?? '').toString(),
                    createdAt: DateTime.tryParse((r['createdAt'] ?? '').toString())?.toLocal() ?? DateTime.now(),
                    comment: (r['comment'] as String?)?.trim(),
                  ),
          ],
        );
      });

  // ----------------------------------------------------------- requests

  @override
  Future<Result<List<String>>> activeServices() => _guard(() async {
        final trades = await _getList('/api/trades');
        final names = <String>[];
        for (final t in trades) {
          final map = t as Map<String, dynamic>;
          if (map['isActive'] == false) continue;
          final name = arabicTradeName(map['name'] as String, iconKey: map['iconKey'] as String?);
          names.add(name);
          _tradeIds[name] = map['id'] as String;
        }
        return names;
      });

  Future<String?> _tradeId(String name) async {
    if (_tradeIds.containsKey(name)) return _tradeIds[name];
    final r = await activeServices();
    return r.when(ok: (_) => _tradeIds[name], err: (_) => null);
  }

  /// Lists come back as summaries without details, so we fetch the details of each request (a small number).
  Future<List<ServiceRequest>> _detailsOf(List<dynamic> summaries) async {
    final rows = <ServiceRequest>[];
    for (final s in summaries) {
      final summary = s as Map<String, dynamic>;
      final id = summary['id'].toString();
      try {
        final r = await _api.dio.get<Map<String, dynamic>>('/api/requests/$id');
        rows.add(_toRequest(r.data!));
      } catch (_) {
        // One request that cannot be read must not empty the whole list. The summary row still
        // carries the status, the money and the technician, which is what the list and the
        // closed/refused screen need.
        rows.add(_toRequestFromSummary(summary));
      }
    }
    return rows;
  }

  /// The list row without the detail call. Only the fields the summary carries are filled.
  ServiceRequest _toRequestFromSummary(Map<String, dynamic> j) {
    final status = _status(j['status'] as String?, j['status'] == 'PriceDisputed');
    return ServiceRequest(
      id: j['id'].toString(),
      number: j['requestNumber'] as String? ?? '',
      serviceType: arabicTradeName(j['tradeName'] as String? ?? ''),
      details: j['description'] as String? ?? '',
      address: j['addressDetails'] as String? ?? '',
      visitFee: (j['visitFeeAmount'] as num?) ?? 0,
      visitFeeRule: _feeRule(j['visitFeeMode'] as String?),
      status: status,
      customerId: '',
      customerName: j['customerName'] as String? ?? '',
      customerPhone: '',
      createdAt: DateTime.tryParse(j['createdAt'] as String? ?? '')?.toLocal() ?? DateTime.now(),
      technicianName: j['technicianName'] as String?,
      collectedAmount: (j['collectedAmount'] as num?) ?? (j['totalAmount'] as num?),
      confirmedAmount: j['confirmedAmount'] as num?,
      customerConfirmed: j['customerConfirmed'] as bool? ?? false,
      finalAmount: j['finalAmount'] as num?,
      repairAmount: j['repairAmount'] as num?,
      conflictReason: j['conflictReason'] as String?,
      conflictDelta: j['conflictDelta'] as num?,
      resolution: j['resolution'] as String?,
      quotedAmount: j['quotedAmount'] as num?,
      statusLabel: j['statusLabel'] as String? ?? '',
      closedAt: DateTime.tryParse(j['closedAt'] as String? ?? '')?.toLocal(),
      expectedArrival: DateTime.tryParse(j['expectedArrival'] as String? ?? '')?.toLocal(),
    );
  }

  @override
  Future<Result<ServiceRequest>> requestById(String requestId) => _guard(() async {
        final r = await _api.dio.get<Map<String, dynamic>>('/api/requests/$requestId');
        return _toRequest(r.data!);
      });

  @override
  Future<Result<ServiceRequest>> createRequest({
    required AppUser customer,
    required String serviceType,
    required String details,
    required String address,
    required String contactPhone,
  }) =>
      _guard(() async {
        final tradeId = await _tradeId(serviceType);
        if (tradeId == null) throw StateError('المهنة "$serviceType" مش موجودة في الباك.');
        final res = await _post('/api/requests', {
          'tradeId': tradeId,
          'description': details,
          'addressDetails': address,
          'contactPhone': contactPhone.trim(),
        });
        return _toRequest(res);
      });

  @override
  Future<Result<List<ServiceRequest>>> customerRequests(String customerId) => _guard(() async {
        final list = await _getList('/api/requests/my');
        return _detailsOf(list);
      });

  @override
  Future<Result<List<ServiceRequest>>> technicianJobs(String technicianId) => _guard(() async {
        final list = await _getList('/api/technician/jobs');
        return _detailsOf(list);
      });

  @override
  Future<Result<ServiceRequest>> updateStatus(String requestId, RequestStatus status) => _guard(() async {
        final action = switch (status) {
          RequestStatus.onTheWay => 'on-the-way',
          RequestStatus.arrived => 'arrived',
          RequestStatus.inProgress => 'start',
          _ => null,
        };
        if (action == null) throw StateError('الحالة دي مش بتتغيّر من التطبيق.');
        await _post('/api/technician/jobs/$requestId/$action');
        return _toRequest(await _get('/api/requests/$requestId'));
      });

  @override
  Future<Result<ServiceRequest>> quotePrice(String requestId, num quotedAmount, String? note) => _guard(() async {
        await _post('/api/technician/jobs/$requestId/quote', {'quotedAmount': quotedAmount, 'note': note});
        return _toRequest(await _get('/api/requests/$requestId'));
      });

  Future<Result<ServiceRequest>> acceptQuote(String requestId) => _guard(() async {
        await _post('/api/requests/$requestId/quote/accept', const <String, dynamic>{});
        return _toRequest(await _get('/api/requests/$requestId'));
      });

  Future<Result<ServiceRequest>> refuseQuote(String requestId) => _guard(() async {
        await _post('/api/requests/$requestId/quote/refuse', const <String, dynamic>{});
        return _toRequest(await _get('/api/requests/$requestId'));
      });

  Future<Result<ServiceRequest>> confirmCollectedAmount(String requestId, num amount) => _guard(() async {
        await _post('/api/requests/$requestId/confirm', {'amount': amount});
        return _toRequest(await _get('/api/requests/$requestId'));
      });

  Future<Result<ServiceRequest>> declineRepair(String requestId) => _guard(() async {
        await _post('/api/technician/jobs/$requestId/refuse', {'reason': 'العميل رفض التصليح بعد الفحص'});
        return _toRequest(await _get('/api/requests/$requestId'));
      });

  @override
  Future<Result<ServiceRequest>> finishJob(String requestId, num collectedAmount) => _guard(() async {
        await _post('/api/technician/jobs/$requestId/complete', {'collectedAmount': collectedAmount});
        return _toRequest(await _get('/api/requests/$requestId'));
      });

  @override
  Future<Result<ServiceRequest>> rateRequest(String requestId, int stars, String comment) => _guard(() async {
        await _post('/api/requests/$requestId/approve', {'stars': stars, 'comment': comment.isEmpty ? null : comment});
        return _toRequest(await _get('/api/requests/$requestId'));
      });

  @override
  Future<Result<ServiceRequest>> disputeAmount(String requestId) => _guard(() async {
        await _post('/api/requests/$requestId/dispute', {'reason': 'العميل عنده اعتراض على المبلغ'});
        return _toRequest(await _get('/api/requests/$requestId'));
      });

  @override
  Future<Result<ServiceRequest>> cancelRequest(String requestId) => _guard(() async {
        await _post('/api/requests/$requestId/cancel', {'reason': 'العميل ألغى الطلب'});
        return _toRequest(await _get('/api/requests/$requestId'));
      });

  // ----------------------------------------------------------- settings

  @override
  Future<AppSettings> settings() async {
    try {
      final j = await _get('/api/settings');
      return AppSettings(
        visitFee: (j['visitFeeAmount'] as num?) ?? 0,
        visitFeeRule: _feeRule(j['visitFeeMode'] as String?),
        visitFeeNote: j['visitFeeNote'] as String? ?? '',
      );
    } catch (_) {
      return const AppSettings(visitFee: 0, visitFeeRule: VisitFeeRule.add);
    }
  }

  // --------------------------------------------------------- technicians

  @override
  Future<Technician?> technician(String technicianId) async => _techCache[technicianId];

  @override
  Future<List<Technician>> techniciansByIds(Iterable<String> ids) async =>
      [for (final id in ids) if (_techCache[id] != null) _techCache[id]!];

  // ------------------------------------------------------------- profile

  @override
  Future<List<UserAddress>> addresses(String userId) async {
    // Read from the API, so the list survives a restart and a web refresh.
    try {
      final list = await _getList('/api/customers/me/addresses');
      return [
        for (final e in list)
          if (e is Map<String, dynamic>)
            UserAddress(
              id: e['id'].toString(),
              label: e['label'] as String? ?? '',
              text: e['text'] as String? ?? '',
            ),
      ];
    } catch (_) {
      // A failed read shows an empty list for now instead of breaking the screen.
      return const <UserAddress>[];
    }
  }

  @override
  Future<UserAddress> addAddress(String userId, String label, String text) async {
    final saved = await _post('/api/customers/me/addresses', {'label': label, 'text': text});
    return UserAddress(
      id: saved['id'].toString(),
      label: saved['label'] as String? ?? label,
      text: saved['text'] as String? ?? text,
    );
  }

  @override
  Future<void> removeAddress(String userId, String addressId) async {
    await _delete('/api/customers/me/addresses/$addressId');
  }

  @override
  Future<Set<String>> savedTechnicianIds(String customerId) async {
    // Read from the API, so the list survives a restart and a web refresh.
    try {
      final list = await _getList('/api/customers/me/saved-technicians');
      return {for (final e in list) e.toString()};
    } catch (_) {
      // A failed read leaves the hearts empty for now; the screens still render.
      return <String>{};
    }
  }

  @override
  Future<void> toggleSavedTechnician(String customerId, String technicianId) async {
    final path = '/api/customers/me/saved-technicians/$technicianId';
    try {
      final saved = await savedTechnicianIds(customerId);
      if (saved.contains(technicianId)) {
        await _delete(path);
      } else {
        await _api.dio.post<dynamic>(path);
      }
    } catch (_) {
      // The screen reloads the list after this call, so a failure shows up there.
    }
  }

  @override
  Future<bool> isAvailable(String technicianId) async {
    if (_availability != null) return _availability!;
    try {
      final j = await _get('/api/technician/me');
      _availability = j['isAvailable'] as bool? ?? true;
    } catch (_) {
      _availability = true;
    }
    return _availability!;
  }

  @override
  Future<void> setAvailable(String technicianId, bool value) async {
    await _put('/api/technician/availability', {'isAvailable': value});
    _availability = value;
  }
}
