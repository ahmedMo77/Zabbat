import 'dart:convert';
import 'dart:io';

import 'package:data_shared/data_shared.dart';
import 'package:flutter_test/flutter_test.dart';

/// Saved addresses live on the server now, so they survive a restart and a web refresh.
void main() {
  late HttpServer server;
  late List<Map<String, dynamic>> stored;
  final calls = <String>[];
  var nextId = 100;

  setUp(() async {
    stored = [
      {'id': 'a1', 'label': 'البيت', 'text': 'دمياط الجديدة، الحي الأول'},
    ];
    calls.clear();
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    server.listen((req) async {
      final path = req.uri.path;
      calls.add('${req.method} $path');
      req.response.headers.contentType = ContentType.json;
      if (path == '/api/customers/me/addresses' && req.method == 'GET') {
        req.response.write(jsonEncode(stored));
      } else if (path == '/api/customers/me/addresses' && req.method == 'POST') {
        final body = jsonDecode(await utf8.decodeStream(req)) as Map<String, dynamic>;
        final row = {'id': 'a${nextId++}', 'label': body['label'], 'text': body['text']};
        stored.add(row);
        req.response.write(jsonEncode(row));
      } else if (path.startsWith('/api/customers/me/addresses/') && req.method == 'DELETE') {
        final id = path.split('/').last;
        stored.removeWhere((a) => a['id'] == id);
        req.response.statusCode = 204;
      } else {
        req.response.statusCode = 404;
        req.response.write('{}');
      }
      await req.response.close();
    });
  });

  tearDown(() async => server.close(force: true));

  RemoteBackend backend() => RemoteBackend(baseUrl: 'http://127.0.0.1:${server.port}');

  test('the address list is read from the API', () async {
    final list = await backend().addresses('c1');
    expect(list.length, 1);
    expect(list.single.id, 'a1');
    expect(list.single.label, 'البيت');
    expect(list.single.text, 'دمياط الجديدة، الحي الأول');
    expect(calls, contains('GET /api/customers/me/addresses'));
  });

  test('a new address is posted and comes back with the id the server assigned', () async {
    final api = backend();
    final saved = await api.addAddress('c1', 'الشغل', 'المنطقة الصناعية');
    expect(calls, contains('POST /api/customers/me/addresses'));
    expect(saved.id, 'a100');
    expect(saved.label, 'الشغل');
    expect((await api.addresses('c1')).length, 2);
  });

  test('removing an address deletes it on the server', () async {
    final api = backend();
    await api.removeAddress('c1', 'a1');
    expect(calls, contains('DELETE /api/customers/me/addresses/a1'));
    expect(await api.addresses('c1'), isEmpty);
  });

  test('a fresh instance (a restart or a refresh) still sees the addresses', () async {
    await backend().addAddress('c1', 'بيت العيلة', 'شارع الجيش');
    final again = await backend().addresses('c1');
    expect(again.map((a) => a.label), containsAll(['البيت', 'بيت العيلة']));
  });

  test('a failed read returns an empty list instead of breaking the screen', () async {
    final api = backend();
    await server.close(force: true);
    expect(await api.addresses('c1'), isEmpty);
  });
}
