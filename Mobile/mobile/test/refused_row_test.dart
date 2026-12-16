import 'dart:convert';
import 'dart:io';

import 'package:data_shared/data_shared.dart';
import 'package:domain_shared/domain_shared.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_app/core/status_labels.dart';

/// The exact row the v2 API returns for a request the customer refused, taken from a live run.
const summary = {
  "id": "b76d75ca-8424-46ed-baf7-0fb26f13e6bd",
  "requestNumber": "ZB-20261211-0002",
  "tradeId": "af5bea68-7965-4824-b5df-db9359226af4",
  "tradeName": "Electrical",
  "status": "Refused",
  "statusLabel": "Customer refused the repair",
  "createdAt": "2026-12-11T11:17:50.652665Z",
  "visitFeeAmount": 100,
  "visitFeeMode": "AddedOnTop",
  "visitFeeModeLabel": "Added on top of the repair price",
  "totalAmount": null,
  "repairAmount": null,
  "technicianName": "محمود الفني",
  "addressDetails": "شارع الجيش، عمارة 12، المنصورة",
  "customerName": null,
  "quotedAmount": null,
  "quotedAt": null,
  "collectedAmount": null,
  "confirmedAmount": null,
  "confirmedAt": null,
  "conflictReason": null,
  "conflictDelta": null,
  "resolution": null,
  "finalAmount": null,
  "customerConfirmed": false,
  "closedAt": "2026-12-11T11:17:51.249873Z",
  "visitFeeCollectedAmount": null,
  "visitFeeCollectedAt": null,
};

/// The detail shape for the same request, built from RequestDetailsDto.
const detail = {
  "id": "b76d75ca-8424-46ed-baf7-0fb26f13e6bd",
  "requestNumber": "ZB-20261211-0002",
  "tradeId": "af5bea68-7965-4824-b5df-db9359226af4",
  "tradeName": "Electrical",
  "status": "Refused",
  "statusLabel": "Customer refused the repair",
  "description": "فيشة بتفرقع في المطبخ",
  "addressDetails": "شارع الجيش، عمارة 12، المنصورة",
  "contactPhone": "01000000000",
  "createdAt": "2026-12-11T11:17:50.652665Z",
  "assignedAt": "2026-12-11T11:17:50.9Z",
  "onTheWayAt": null,
  "arrivedAt": null,
  "startedAt": null,
  "priceSubmittedAt": null,
  "completedAt": null,
  "closedAt": "2026-12-11T11:17:51.249873Z",
  "visitFee": {"amount": 100, "mode": "AddedOnTop", "modeLabel": "Added on top of the repair price", "note": null},
  "totalAmount": null,
  "repairAmount": null,
  "technicianNote": null,
  "refusalReason": "العميل رفض التصليح بعد الفحص",
  "disputeReason": null,
  "cancellationReason": null,
  "canCustomerCancel": false,
  "customer": {"id": "c1", "fullName": "أحمد", "phone": "01000000000", "requestsCount": 5},
  "technician": {"id": "t1", "fullName": "محمود الفني", "phone": "01111111111", "ratingAverage": 4.5, "ratingsCount": 2, "trades": ["Electrical"], "isAvailable": true},
  "photos": [],
  "history": [],
  "rating": null,
  "quotedAmount": null,
  "quotedAt": null,
  "collectedAmount": null,
  "collectedAt": null,
  "confirmedAmount": null,
  "confirmedAt": null,
  "conflictReason": null,
  "conflictDelta": null,
  "resolution": null,
  "finalAmount": null,
  "resolvedAt": null,
  "resolvedByUserId": null,
  "customerConfirmed": false,
  "visitFeeCollectedAmount": null,
  "visitFeeCollectedAt": null,
};

void main() {
  test('one unreadable detail call does not empty the whole list', () async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    server.listen((req) async {
      final path = req.uri.path;
      req.response.headers.contentType = ContentType.json;
      if (path == '/api/requests/my') {
        req.response.write(jsonEncode([summary]));
      } else if (path.endsWith('b76d75ca-8424-46ed-baf7-0fb26f13e6bd')) {
        req.response.statusCode = 500;
        req.response.write('{"status":500}');
      } else {
        req.response.write(jsonEncode(detail));
      }
      await req.response.close();
    });
    final api = RemoteBackend(baseUrl: 'http://127.0.0.1:${server.port}');
    final result = await api.customerRequests('c1');
    await server.close(force: true);
    final list = result.when(ok: (l) => l, err: (f) => throw StateError('list died: ${f.message}'));
    expect(list.length, 1);
    expect(list.single.status, RequestStatus.declinedRepair);
    expect(list.single.visitFee, 100);
  });

  test('a Refused row parses from the v2 API and keeps the visit fee', () async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    server.listen((req) async {
      final path = req.uri.path;
      req.response.headers.contentType = ContentType.json;
      if (path == '/api/requests/my') {
        req.response.write(jsonEncode([summary]));
      } else if (path.startsWith('/api/requests/')) {
        req.response.write(jsonEncode(detail));
      } else {
        req.response.statusCode = 404;
        req.response.write('{}');
      }
      await req.response.close();
    });

    final api = RemoteBackend(baseUrl: 'http://127.0.0.1:${server.port}');
    final result = await api.customerRequests('c1');
    await server.close(force: true);

    final list = result.when(ok: (l) => l, err: (f) => throw StateError('parse failed: ${f.message}'));
    expect(list.length, 1);
    expect(list.single.status, RequestStatus.declinedRepair);
    expect(list.single.collected, 100);
    expect(list.single.technicianName, 'محمود الفني');
  });
  test('a legacy Completed row from the API reads as closed and counts', () async {
    Map<String, dynamic> summary(String id, String status) => {
          'id': id,
          'requestNumber': 'ZB-1',
          'tradeId': 'af5bea68-7965-4824-b5df-db9359226af4',
          'tradeName': 'Electrical',
          'status': status,
          'statusLabel': status,
          'createdAt': '2026-12-14T10:00:00Z',
          'visitFeeAmount': 100,
          'visitFeeMode': 'AddedOnTop',
          'visitFeeModeLabel': 'Added on top of the repair price',
          'totalAmount': 400,
          'collectedAmount': 400,
          'technicianName': 'محمود الفني',
          'customerName': 'أحمد',
          'closedAt': '2026-12-14T12:00:00Z',
        };
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    server.listen((req) async {
      req.response.headers.contentType = ContentType.json;
      if (req.uri.path == '/api/requests/my') {
        req.response.write(jsonEncode([summary('a', 'Closed'), summary('b', 'Completed')]));
      } else {
        req.response.write(jsonEncode(summary('a', 'Closed')));
      }
      await req.response.close();
    });
    final api = RemoteBackend(baseUrl: 'http://127.0.0.1:${server.port}');
    final result = await api.customerRequests('c1');
    await server.close(force: true);
    final list = result.when(ok: (l) => l, err: (f) => throw StateError('parse failed: ${f.message}'));
    expect(list.length, 2);
    expect(list[0].status, RequestStatus.closed);
    expect(list[1].status, RequestStatus.closed, reason: 'the legacy Completed name maps to closed');
    expect(completedCount(list), 2);
    expect(completedSince(list, DateTime(2026, 12, 9)), 2);
  });
}
