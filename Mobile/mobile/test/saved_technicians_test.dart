import 'dart:convert';
import 'dart:io';

import 'package:data_shared/data_shared.dart';
import 'package:flutter_test/flutter_test.dart';

/// Favourite technicians live on the server now, so the list survives a restart and a refresh.
void main() {
  late HttpServer server;
  late Set<String> stored;
  final calls = <String>[];

  setUp(() async {
    stored = {'t1'};
    calls.clear();
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    server.listen((req) async {
      final path = req.uri.path;
      calls.add('${req.method} $path');
      req.response.headers.contentType = ContentType.json;
      if (path == '/api/customers/me/saved-technicians' && req.method == 'GET') {
        req.response.write(jsonEncode(stored.toList()));
      } else if (path.startsWith('/api/customers/me/saved-technicians/')) {
        final id = path.split('/').last;
        if (req.method == 'POST') {
          stored.add(id);
          req.response.statusCode = 204;
        } else if (req.method == 'DELETE') {
          stored.remove(id);
          req.response.statusCode = 204;
        } else {
          req.response.statusCode = 405;
        }
      } else {
        req.response.statusCode = 404;
        req.response.write('{}');
      }
      await req.response.close();
    });
  });

  tearDown(() async => server.close(force: true));

  RemoteBackend backend() => RemoteBackend(baseUrl: 'http://127.0.0.1:${server.port}');

  test('the saved list is read from the API', () async {
    expect(await backend().savedTechnicianIds('c1'), {'t1'});
    expect(calls, contains('GET /api/customers/me/saved-technicians'));
  });

  test('saving a technician posts, and the next read comes from the server', () async {
    final api = backend();
    await api.toggleSavedTechnician('c1', 't2');
    expect(calls, contains('POST /api/customers/me/saved-technicians/t2'));
    expect(await api.savedTechnicianIds('c1'), {'t1', 't2'});
  });

  test('unsaving deletes', () async {
    final api = backend();
    await api.toggleSavedTechnician('c1', 't1');
    expect(calls, contains('DELETE /api/customers/me/saved-technicians/t1'));
    expect(await api.savedTechnicianIds('c1'), isEmpty);
  });

  test('a fresh instance (a restart or a refresh) still sees the saved list', () async {
    await backend().toggleSavedTechnician('c1', 't9');
    // A new object with no memory of the old one: everything it returns has to come from the API.
    expect(await backend().savedTechnicianIds('c1'), {'t1', 't9'});
  });

  test('a failed read returns an empty set instead of breaking the screen', () async {
    final api = backend();
    await server.close(force: true);
    expect(await api.savedTechnicianIds('c1'), isEmpty);
  });
}
