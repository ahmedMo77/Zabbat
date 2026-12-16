import 'package:core_shared/core_shared.dart';
import 'package:dio/dio.dart';
import 'package:domain_shared/domain_shared.dart';

/// A real implementation that talks to the .NET API. The endpoints here are a proposal; adjust them to your Swagger.
class RemoteRequestRepository implements RequestRepository {
  RemoteRequestRepository(this._api);
  final ApiClient _api;

  ServiceRequest _fromJson(Map<String, dynamic> j) => ServiceRequest(
        id: j['id'].toString(),
        serviceType: j['serviceType'] as String,
        details: j['details'] as String,
        address: j['address'] as String,
        visitFee: j['visitFee'] as num,
        visitFeeRule: VisitFeeRule.values.byName(j['visitFeeRule'] as String),
        status: RequestStatus.values.byName(j['status'] as String),
        customerId: j['customerId'].toString(),
        customerName: j['customerName'] as String,
        customerPhone: j['customerPhone'] as String,
        createdAt: DateTime.parse(j['createdAt'] as String),
        technicianId: j['technicianId']?.toString(),
        technicianName: j['technicianName'] as String?,
        technicianPhone: j['technicianPhone'] as String?,
        expectedArrival: j['expectedArrival'] == null ? null : DateTime.parse(j['expectedArrival'] as String),
        collectedAmount: j['collectedAmount'] as num?,
        rating: j['rating'] as int?,
        reviewNote: j['reviewNote'] as String?,
        priceDisputed: j['priceDisputed'] as bool? ?? false,
      );

  Future<Result<T>> _guard<T>(Future<T> Function() run) async {
    try {
      return Ok(await run());
    } on DioException catch (e) {
      return Err(Failure(e.message ?? 'مشكلة في الاتصال'));
    } catch (e) {
      return Err(Failure(e.toString()));
    }
  }

  Future<ServiceRequest> _send(String method, String path, [Object? body]) async {
    final res = await _api.dio.request<Map<String, dynamic>>(path, data: body, options: Options(method: method));
    return _fromJson(res.data!);
  }

  @override
  Future<Result<List<String>>> activeServices() => _guard(() async {
        final res = await _api.dio.get<List<dynamic>>('/services');
        return [for (final j in res.data!) (j as Map<String, dynamic>)['name'] as String];
      });

  @override
  Future<Result<ServiceRequest>> createRequest({
    required AppUser customer,
    required String serviceType,
    required String details,
    required String address,
    required String contactPhone,
  }) =>
      _guard(() => _send('POST', '/requests', {'serviceType': serviceType, 'details': details, 'address': address, 'contactPhone': contactPhone}));

  Future<List<ServiceRequest>> _list(String path) async {
    final res = await _api.dio.get<List<dynamic>>(path);
    return res.data!.map((e) => _fromJson(e as Map<String, dynamic>)).toList();
  }

  @override
  Future<Result<List<ServiceRequest>>> customerRequests(String customerId) => _guard(() => _list('/requests/mine'));

  @override
  Future<Result<List<ServiceRequest>>> technicianJobs(String technicianId) => _guard(() => _list('/jobs/mine'));

  @override
  Future<Result<ServiceRequest>> updateStatus(String id, RequestStatus status) =>
      _guard(() => _send('PUT', '/requests/$id/status', {'status': status.name}));

  @override
  Future<Result<ServiceRequest>> quotePrice(String id, num quotedAmount, String? note) =>
      _guard(() => _send('POST', '/technician/jobs/$id/quote', {'quotedAmount': quotedAmount, 'note': note}));

  @override
  Future<Result<ServiceRequest>> acceptQuote(String id) => _guard(() => _send('POST', '/requests/$id/quote/accept'));

  @override
  Future<Result<ServiceRequest>> refuseQuote(String id) => _guard(() => _send('POST', '/requests/$id/quote/refuse'));

  @override
  Future<Result<ServiceRequest>> confirmCollectedAmount(String id, num amount) =>
      _guard(() => _send('POST', '/requests/$id/confirm', {'amount': amount}));

  @override
  Future<Result<ServiceRequest>> declineRepair(String id) => _guard(() => _send('POST', '/requests/$id/decline-repair'));

  @override
  Future<Result<ServiceRequest>> finishJob(String id, num collectedAmount) =>
      _guard(() => _send('POST', '/requests/$id/finish', {'collectedAmount': collectedAmount}));

  @override
  Future<Result<ServiceRequest>> requestById(String id) => _guard(() async {
        final res = await _api.dio.get<Map<String, dynamic>>('/requests/$id');
        return _fromJson(res.data!);
      });

  @override
  Future<Result<ServiceRequest>> rateRequest(String id, int stars, String comment) =>
      _guard(() => _send('POST', '/requests/$id/approve', {'stars': stars, 'comment': comment.isEmpty ? null : comment}));

  @override
  Future<Result<ServiceRequest>> disputeAmount(String id) => _guard(() => _send('POST', '/requests/$id/dispute'));

  @override
  Future<Result<ServiceRequest>> cancelRequest(String id) => _guard(() => _send('POST', '/requests/$id/cancel'));
}
