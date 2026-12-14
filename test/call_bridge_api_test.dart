import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:owner/api/call_bridge_api.dart';
import 'package:owner/api/client.dart';
import 'package:owner/api/owner_api.dart';

class _Recorder extends OwnerApi {
  _Recorder({this.reply = const {'id': 1, 'created': true}})
      : super(ApiClient(), null);

  final Map<String, dynamic> reply;
  final List<String> calls = [];
  final List<Object?> bodies = [];

  @override
  Future<OwnerResult> post(
    String path, {
    Object? body,
    Map<String, dynamic>? query,
    Map<String, String>? headers,
  }) async {
    calls.add('POST $path');
    bodies.add(body);
    return OwnerResult(Map<String, dynamic>.from(reply), mocked: false);
  }
}

String _json(Map<String, dynamic> row) {
  final buffer = StringBuffer('{');
  var first = true;
  row.forEach((key, value) {
    if (!first) buffer.write(',');
    first = false;
    buffer.write('"$key":');
    buffer.write(value is num || value is bool ? '$value' : '"$value"');
  });
  buffer.write('}');
  return buffer.toString();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final now = DateTime(2026, 12, 14, 15, 0);
  const channel = MethodChannel('net.icodet.owner/native');
  var queue = <String>[];
  final dropped = <int>[];

  setUp(() {
    queue = [];
    dropped.clear();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
      switch (call.method) {
        case 'callQueue':
          return List<String>.from(queue);
        case 'dropCallQueue':
          final count = (call.arguments as Map)['count'] as int;
          dropped.add(count);
          queue = queue.skip(count).toList();
          return true;
      }
      return null;
    });
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
  });

  Map<String, dynamic> create(String id) => {
        'kind': 'create',
        'call_id': id,
        'number': '01000000001',
        'direction': 'in',
        'started_at': '2026-12-14T14:50:00+02:00',
      };

  Map<String, dynamic> update(String id) => {
        'kind': 'update',
        'call_id': id,
        'answered': true,
        'duration': 73,
        'ended_at': '2026-12-14T14:51:13+02:00',
      };

  test('a ring sends the call, a hang-up updates the same call_id', () {
    final api = CallBridgeApi(_Recorder());
    expect(api.bodyFor(create('c-1-0001'), now: now), {
      'call_id': 'c-1-0001',
      'number': '01000000001',
      'direction': 'in',
      'started_at': '2026-12-14T14:50:00+02:00',
    });
    expect(api.bodyFor(update('c-1-0001'), now: now), {
      'call_id': 'c-1-0001',
      'answered': true,
      'duration': 73,
      'ended_at': '2026-12-14T14:51:13+02:00',
    });
  });

  test('an update without answered or duration is not sent', () {
    final api = CallBridgeApi(_Recorder());
    expect(api.bodyFor({'kind': 'update', 'call_id': 'c-1-0001'}, now: now), isNull);
  });

  test('rows the server would refuse are never sent', () {
    final api = CallBridgeApi(_Recorder());
    expect(
      api.bodyFor({
        'kind': 'create',
        'call_id': 'call id/1',
        'number': '01000000001',
        'started_at': '2026-12-14T14:50:00+02:00',
      }, now: now),
      isNull,
    );
    expect(
      api.bodyFor({
        'kind': 'create',
        'call_id': 'c-1-0001',
        'number': '',
        'started_at': '2026-12-14T14:50:00+02:00',
      }, now: now),
      isNull,
    );
    expect(
      api.bodyFor({
        'kind': 'create',
        'call_id': 'c-1-0001',
        'number': '01000000001',
        'started_at': '2026-10-01T10:00:00+02:00',
      }, now: now),
      isNull,
    );
  });

  test('duration is kept inside the server bounds', () {
    final api = CallBridgeApi(_Recorder());
    final body = api.bodyFor({
      'kind': 'update',
      'call_id': 'c-1-0001',
      'answered': false,
      'duration': 90000,
      'ended_at': '2026-12-14T14:51:13+02:00',
    }, now: now)!;
    expect(body['duration'], 86400);
  });

  test('the queue drains in order, one request per call, same call_id twice',
      () async {
    queue = [
      _json(create('c-1-0001')),
      _json(update('c-1-0001')),
      _json(create('c-2-0002')),
    ];
    final recorder = _Recorder();
    final sent = await CallBridgeApi(recorder).flush(now: now);

    expect(sent, 3);
    expect(recorder.calls, [
      'POST /pos/calls',
      'POST /pos/calls',
      'POST /pos/calls',
    ]);
    final bodies = recorder.bodies.cast<Map<String, dynamic>>();
    expect(bodies[0]['call_id'], 'c-1-0001');
    expect(bodies[0].containsKey('answered'), isFalse);
    expect(bodies[1]['call_id'], 'c-1-0001');
    expect(bodies[1]['answered'], isTrue);
    expect(bodies[2]['call_id'], 'c-2-0002');
    expect(dropped, [1, 1, 1]);
    expect(queue, isEmpty);
  });

  test('a reply without an id keeps the row queued', () async {
    queue = [_json(create('c-1-0001'))];
    final recorder = _Recorder(reply: const {'created': true});
    final sent = await CallBridgeApi(recorder).flush(now: now);
    expect(sent, 0);
    expect(dropped, isEmpty);
    expect(queue, hasLength(1));
  });

  test('a row the server would refuse is dropped, the rest still goes',
      () async {
    queue = [
      _json({'kind': 'create', 'call_id': 'bad id', 'number': '01000000001'}),
      _json(create('c-2-0002')),
    ];
    final recorder = _Recorder();
    final sent = await CallBridgeApi(recorder).flush(now: now);
    expect(sent, 1);
    expect(recorder.bodies.cast<Map<String, dynamic>>().single['call_id'],
        'c-2-0002');
    expect(dropped, [1, 1]);
  });

  test('the live route is the one the app posts to', () {
    expect(CallBridgeApi.path, '/pos/calls');
    expect(CallBridgeApi.sendingEnabled, isTrue);
  });
}
