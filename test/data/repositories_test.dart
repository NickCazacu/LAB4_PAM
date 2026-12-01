import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lab4_pam/core/error/failures.dart';
import 'package:lab4_pam/core/network/api_client.dart';
import 'package:lab4_pam/core/utils/result.dart';
import 'package:lab4_pam/data/datasources/medical_local_data_source.dart';
import 'package:lab4_pam/data/datasources/medical_remote_data_source.dart';
import 'package:lab4_pam/data/repositories/appointment_repository_impl.dart';
import 'package:lab4_pam/data/repositories/doctor_repository_impl.dart';
import 'package:lab4_pam/domain/entities/entities.dart';

import '../helpers/fake_api.dart';

T okValue<T>(Result<T> result) => (result as Ok<T>).value;

void main() {
  late FakeApi api;
  late MedicalRemoteDataSource remote;
  late MedicalLocalDataSource local;
  late DoctorRepositoryImpl doctors;
  late AppointmentRepositoryImpl appointments;

  setUp(() {
    api = FakeApi();
    remote = MedicalRemoteDataSourceImpl(
      ApiClient(baseUrl: testBaseUrl, httpClient: api.client),
    );
    local = InMemoryMedicalLocalDataSource();
    doctors = DoctorRepositoryImpl(remote, local);
    appointments = AppointmentRepositoryImpl(
      remote,
      local,
      clock: () => DateTime(2026, 11, 24),
    );
  });

  group('MedicalRemoteDataSource', () {
    test('parallel calls share one GET /feed request', () async {
      await Future.wait([remote.fetchFeed(), remote.fetchFeed()]);
      expect(api.requests, ['GET /feed']);
    });

    test('a later call (refresh) sends a new request', () async {
      await remote.fetchFeed();
      await remote.fetchFeed();
      expect(api.requests, ['GET /feed', 'GET /feed']);
    });
  });

  group('DoctorRepositoryImpl', () {
    test('getDoctors returns the nearby doctors as entities', () async {
      final list = okValue(await doctors.getDoctors());
      expect(list.map((d) => d.name), [
        'Dr. Emmly Lestiryno',
        'Dr. Sonja Litel',
      ]);
      expect(list.last.serviceId, 'tooth');
      expect(api.requests, ['GET /feed']);
    });

    test('network error becomes NetworkFailure', () async {
      api.networkError = const SocketException('Connection refused');
      final result = await doctors.getDoctors();
      expect((result as Err).failure, isA<NetworkFailure>());
    });

    test('server error becomes ServerFailure with status code', () async {
      api.forcedStatus = 500;
      final failure = (await doctors.getDoctors() as Err).failure;
      expect((failure as ServerFailure).statusCode, 500);
      expect(failure.message, 'Forced error');
    });

    test('invalid JSON structure becomes ParsingFailure', () async {
      api.feed.remove('user');
      api.feed['nearbyDoctors'] = 'oops';
      final result = await doctors.getDoctors();
      expect((result as Err).failure, isA<ParsingFailure>());
    });

    test('health services are cached after the first request', () async {
      await doctors.getHealthServices();
      await doctors.getHealthServices();
      expect(api.requests, ['GET /feed']);
    });

    test('details combine the tapped doctor with GET /feed/details', () async {
      await doctors.getDoctors();
      final details = okValue(await doctors.getDoctorDetails('doctor-002'));

      expect(details.doctor.name, 'Dr. Sonja Litel');
      expect(details.clinic, 'Denteeth');
      // The feed is already known: only the details are requested.
      expect(api.requests, ['GET /feed', 'GET /feed/details']);
    });

    test('details work for the doctor of the Home appointment', () async {
      final details = okValue(
        await doctors.getDoctorDetails('dr-richar-kandowen'),
      );
      expect(details.doctor.name, 'Dr. Richar Kandowen');
      expect(details.doctor.specialty, 'Child Specialist');
    });

    test('unknown id falls back to the doctor sent by the API', () async {
      final details = okValue(await doctors.getDoctorDetails('nobody'));
      expect(details.doctor.name, 'Dr.Upul');
    });

    test('setFavorite is saved locally and applied to later loads', () async {
      final updated = okValue(
        await doctors.setFavorite('doctor-001', value: true),
      );
      expect(updated.isFavorite, isTrue);

      final reloaded = okValue(await doctors.getDoctors());
      expect(reloaded.first.isFavorite, isTrue);
      // The API is read-only: nothing but GET requests were sent.
      expect(api.requests.every((r) => r.startsWith('GET ')), isTrue);
    });
  });

  group('AppointmentRepositoryImpl', () {
    const doctor = Doctor(
      id: 'doctor-002',
      name: 'Dr. Sonja Litel',
      specialty: 'Dental Specialist',
      address: '950 Sigrid Port',
      distanceMeters: 753,
      avatarUrl: '',
    );
    const sunday = Slot(id: 'sun-4', label: 'Sun 4');
    const tenAm = Slot(id: '10am', label: '10.00 AM');

    test('returns the feed appointment plus the booked ones', () async {
      expect(okValue(await appointments.getAppointments()), hasLength(1));

      final booked = okValue(
        await appointments.bookAppointment(
          doctor: doctor,
          date: sunday,
          time: tenAm,
        ),
      );
      expect(booked.date, DateTime(2027, 4, 4));
      expect(booked.timeRange, '10.00 AM - 10.30 AM');
      expect(booked.doctor.name, 'Dr. Sonja Litel');

      final all = okValue(await appointments.getAppointments());
      expect(all.map((a) => a.doctor.name), [
        'Dr. Richar Kandowen',
        'Dr. Sonja Litel',
      ]);
    });

    test('a booked slot is marked as taken in the details', () async {
      await appointments.bookAppointment(
        doctor: doctor,
        date: sunday,
        time: tenAm,
      );
      final details = okValue(await doctors.getDoctorDetails('doctor-002'));
      expect(details.isAvailable(dateId: 'sun-4', timeId: '10am'), isFalse);
      expect(details.isAvailable(dateId: 'mon-5', timeId: '10am'), isTrue);
    });

    test('booking the same slot twice returns a 409 conflict', () async {
      Future<Result<Appointment>> book() => appointments.bookAppointment(
        doctor: doctor,
        date: sunday,
        time: tenAm,
      );

      expect(await book(), isA<Ok<Appointment>>());
      final failure = (await book() as Err).failure as ServerFailure;
      expect(failure.isConflict, isTrue);
      expect(failure.message, 'This time slot is already booked');
    });
  });
}
