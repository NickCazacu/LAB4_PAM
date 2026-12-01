// MediCare REST API — a small HTTP server written only with `dart:io`.
//
// Run from the project root:
//   dart run server/medicare_server.dart            (port 8080, delay 600 ms)
//   dart run server/medicare_server.dart --port=9000 --delay=1500
//
// The data is loaded from `server/db.json` and kept in memory, so restarting
// the server resets everything (favorites, bookings).
//
// Endpoints (all JSON, prefix /api):
//   GET    /api/profile                  current user
//   GET    /api/services                 health services (Tooth, Eye, ...)
//   GET    /api/doctors                  nearby doctors (?serviceId=eye optional)
//   GET    /api/doctors/{id}             one doctor
//   PATCH  /api/doctors/{id}             body {"isFavorite": true}
//   GET    /api/doctors/{id}/details     clinic, fee, free slots for booking
//   GET    /api/appointments             all appointments, sorted by date
//   POST   /api/appointments             body {"doctorId","date","timeId"}
//   DELETE /api/appointments/{id}        cancel an appointment
//
// Errors are returned as {"error": "message"} with a matching status code.

import 'dart:convert';
import 'dart:io';

const _workingHours = [
  {'id': '10am', 'label': '10.00 AM', 'end': '10.30 AM'},
  {'id': '11am', 'label': '11.00 AM', 'end': '11.30 AM'},
  {'id': '12pm', 'label': '12.00 PM', 'end': '12.30 PM'},
];
const _bookingDays = 3;
const _weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

/// Public doctor fields (the list endpoint hides the details).
const _doctorFields = [
  'id',
  'name',
  'specialty',
  'serviceId',
  'address',
  'distanceMeters',
  'avatarUrl',
  'isFavorite',
];

late Map<String, dynamic> _profile;
late List<Map<String, dynamic>> _services;
late List<Map<String, dynamic>> _doctors;
late List<Map<String, dynamic>> _appointments;
var _nextAppointmentId = 1;

Future<void> main(List<String> args) async {
  final port = int.parse(_arg(args, 'port') ?? '8080');
  final delay = Duration(milliseconds: int.parse(_arg(args, 'delay') ?? '600'));
  _loadDatabase(File.fromUri(Platform.script.resolve('db.json')));

  final server = await HttpServer.bind(InternetAddress.anyIPv4, port);
  stdout
    ..writeln('MediCare API running on http://localhost:$port/api')
    ..writeln('Android emulator URL: http://10.0.2.2:$port/api')
    ..writeln('Simulated latency: ${delay.inMilliseconds} ms\n');

  await for (final request in server) {
    final watch = Stopwatch()..start();
    await Future<void>.delayed(delay);
    _Response response;
    try {
      response = await _route(request);
    } on _HttpError catch (e) {
      response = _Response(e.status, {'error': e.message});
    } on FormatException {
      response = const _Response(400, {
        'error': 'Request body is not valid JSON',
      });
    } catch (e) {
      response = _Response(500, {'error': 'Internal server error: $e'});
    }
    request.response
      ..statusCode = response.status
      ..headers.contentType = ContentType.json
      ..write(response.body == null ? '' : jsonEncode(response.body));
    await request.response.close();
    stdout.writeln(
      '${request.method.padRight(6)} ${request.uri} '
      '-> ${response.status} (${watch.elapsedMilliseconds} ms)',
    );
  }
}

Future<_Response> _route(HttpRequest request) async {
  final segments = request.uri.pathSegments.where((s) => s.isNotEmpty).toList();
  if (segments.isEmpty || segments.first != 'api') {
    throw const _HttpError(404, 'Unknown endpoint, use the /api prefix');
  }
  final path = segments.skip(1).toList();
  final method = request.method;

  switch (path) {
    case ['profile'] when method == 'GET':
      return _Response(200, _profile);

    case ['services'] when method == 'GET':
      return _Response(200, _services);

    case ['doctors'] when method == 'GET':
      final serviceId = request.uri.queryParameters['serviceId'];
      return _Response(200, [
        for (final d in _doctors)
          if (serviceId == null || d['serviceId'] == serviceId)
            _publicDoctor(d),
      ]);

    case ['doctors', final id] when method == 'GET':
      return _Response(200, _publicDoctor(_findDoctor(id)));

    case ['doctors', final id] when method == 'PATCH':
      final doctor = _findDoctor(id);
      final body = await _readJson(request);
      final isFavorite = body['isFavorite'];
      if (isFavorite is! bool) {
        throw const _HttpError(400, '"isFavorite" must be true or false');
      }
      doctor['isFavorite'] = isFavorite;
      return _Response(200, _publicDoctor(doctor));

    case ['doctors', final id, 'details'] when method == 'GET':
      return _Response(200, _doctorDetails(_findDoctor(id)));

    case ['appointments'] when method == 'GET':
      final sorted = [..._appointments]
        ..sort(
          (a, b) => '${a['date']}${a['timeId']}'.compareTo(
            '${b['date']}${b['timeId']}',
          ),
        );
      return _Response(200, sorted.map(_appointmentResponse).toList());

    case ['appointments'] when method == 'POST':
      return _Response(201, _createAppointment(await _readJson(request)));

    case ['appointments', final id] when method == 'DELETE':
      final before = _appointments.length;
      _appointments.removeWhere((a) => a['id'] == id);
      if (_appointments.length == before) {
        throw _HttpError(404, 'Appointment "$id" not found');
      }
      return const _Response(204, null);
  }
  throw _HttpError(404, 'No route for $method ${request.uri.path}');
}

// ---------------------------------------------------------------------------
// Resources
// ---------------------------------------------------------------------------

Map<String, dynamic> _publicDoctor(Map<String, dynamic> d) => {
  for (final key in _doctorFields) key: d[key],
};

Map<String, dynamic> _doctorDetails(Map<String, dynamic> doctor) {
  final dates = _bookingDates();
  final dateIds = dates.map((d) => d['id']).toSet();
  return {
    'doctor': _publicDoctor(doctor),
    'clinic': doctor['clinic'],
    'description': doctor['description'],
    'fee': doctor['fee'],
    'contact': doctor['contact'],
    'workingHours': [
      for (final h in _workingHours) {'id': h['id'], 'label': h['label']},
    ],
    'dates': dates,
    'bookedSlots': [
      for (final a in _appointments)
        if (a['doctorId'] == doctor['id'] && dateIds.contains(a['date']))
          {'date': a['date'], 'timeId': a['timeId']},
    ],
  };
}

Map<String, dynamic> _createAppointment(Map<String, dynamic> body) {
  final doctorId = body['doctorId'];
  final date = body['date'];
  final timeId = body['timeId'];
  if (doctorId is! String || date is! String || timeId is! String) {
    throw const _HttpError(400, '"doctorId", "date" and "timeId" are required');
  }
  final doctor = _findDoctor(doctorId);
  final hour = _workingHours.where((h) => h['id'] == timeId).firstOrNull;
  if (hour == null) throw _HttpError(400, 'Unknown time slot "$timeId"');
  if (!_bookingDates().any((d) => d['id'] == date)) {
    throw _HttpError(400, 'Date "$date" is not available for booking');
  }
  final taken = _appointments.any(
    (a) =>
        a['doctorId'] == doctorId && a['date'] == date && a['timeId'] == timeId,
  );
  if (taken) {
    throw const _HttpError(409, 'This time slot is already booked');
  }
  final appointment = {
    'id': 'apt-${(_nextAppointmentId++).toString().padLeft(3, '0')}',
    'doctorId': doctor['id'],
    'date': date,
    'timeId': timeId,
    'startTime': hour['label'],
    'endTime': hour['end'],
  };
  _appointments.add(appointment);
  return _appointmentResponse(appointment);
}

/// Embeds a short doctor summary so the client needs a single request.
Map<String, dynamic> _appointmentResponse(Map<String, dynamic> a) {
  final doctor = _findDoctor(a['doctorId'] as String);
  return {
    ...a,
    'doctor': {
      'id': doctor['id'],
      'name': doctor['name'],
      'specialty': doctor['specialty'],
      'avatarUrl': doctor['avatarUrl'],
    },
  };
}

/// The next [_bookingDays] days, starting tomorrow.
List<Map<String, String>> _bookingDates() {
  final today = DateTime.now();
  return [
    for (var i = 1; i <= _bookingDays; i++)
      _dateSlot(DateTime(today.year, today.month, today.day + i)),
  ];
}

Map<String, String> _dateSlot(DateTime day) => {
  'id': _isoDate(day),
  'label': '${_weekdays[day.weekday - 1]} ${day.day}',
};

String _isoDate(DateTime d) =>
    '${d.year}-${d.month.toString().padLeft(2, '0')}-'
    '${d.day.toString().padLeft(2, '0')}';

Map<String, dynamic> _findDoctor(String id) =>
    _doctors.where((d) => d['id'] == id).firstOrNull ??
    (throw _HttpError(404, 'Doctor "$id" not found'));

// ---------------------------------------------------------------------------
// Helpers
// ---------------------------------------------------------------------------

void _loadDatabase(File file) {
  final db = jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
  List<Map<String, dynamic>> list(String key) =>
      (db[key] as List).cast<Map<String, dynamic>>();

  _profile = db['profile'] as Map<String, dynamic>;
  _services = list('services');
  _doctors = list('doctors');
  _appointments = list('appointments');

  // Seed appointments use "inDays" so they always lie in the future.
  final today = DateTime.now();
  for (final a in _appointments) {
    final inDays = a.remove('inDays');
    if (inDays is int) {
      a['date'] = _isoDate(
        DateTime(today.year, today.month, today.day + inDays),
      );
    }
  }
  _nextAppointmentId = _appointments.length + 1;
}

Future<Map<String, dynamic>> _readJson(HttpRequest request) async {
  final raw = await utf8.decoder.bind(request).join();
  final decoded = jsonDecode(raw.isEmpty ? '{}' : raw);
  if (decoded is! Map<String, dynamic>) {
    throw const _HttpError(400, 'Request body must be a JSON object');
  }
  return decoded;
}

String? _arg(List<String> args, String name) => args
    .where((a) => a.startsWith('--$name='))
    .map((a) => a.substring(name.length + 3))
    .firstOrNull;

class _Response {
  const _Response(this.status, this.body);

  final int status;
  final Object? body;
}

class _HttpError implements Exception {
  const _HttpError(this.status, this.message);

  final int status;
  final String message;
}
