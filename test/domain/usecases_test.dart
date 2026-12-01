import 'package:flutter_test/flutter_test.dart';
import 'package:lab4_pam/core/error/failures.dart';
import 'package:lab4_pam/core/utils/result.dart';
import 'package:lab4_pam/domain/entities/entities.dart';
import 'package:lab4_pam/domain/repositories/appointment_repository.dart';
import 'package:lab4_pam/domain/repositories/doctor_repository.dart';
import 'package:lab4_pam/domain/repositories/profile_repository.dart';
import 'package:lab4_pam/domain/usecases/book_appointment.dart';
import 'package:lab4_pam/domain/usecases/get_home_overview.dart';

// Hand-written fakes: the domain layer is tested without HTTP at all.

class _Profiles implements ProfileRepository {
  Result<UserProfile> result = const Ok(
    UserProfile(id: 'u', name: 'Jonathan', subtitle: '', avatarUrl: ''),
  );

  @override
  Future<Result<UserProfile>> getProfile() async => result;
}

class _Doctors implements DoctorRepository {
  @override
  Future<Result<List<HealthService>>> getHealthServices() async =>
      const Ok([HealthService(id: 'eye', name: 'Eye', iconUrl: '')]);

  @override
  Future<Result<List<Doctor>>> getDoctors() async => const Ok([]);

  @override
  Future<Result<DoctorDetails>> getDoctorDetails(String doctorId) =>
      throw UnimplementedError();

  @override
  Future<Result<Doctor>> setFavorite(String doctorId, {required bool value}) =>
      throw UnimplementedError();
}

class _Appointments implements AppointmentRepository {
  List<Appointment> items = [];
  int bookCalls = 0;
  Slot? bookedDate;
  Slot? bookedTime;

  @override
  Future<Result<List<Appointment>>> getAppointments() async => Ok(items);

  @override
  Future<Result<Appointment>> bookAppointment({
    required Doctor doctor,
    required Slot date,
    required Slot time,
  }) async {
    bookCalls++;
    bookedDate = date;
    bookedTime = time;
    return Ok(_appointment('new', DateTime(2026, 11, 24)));
  }
}

Appointment _appointment(String id, DateTime date) => Appointment(
  id: id,
  date: date,
  startTime: '10.00 AM',
  endTime: '10.30 AM',
  doctor: const AppointmentDoctor(
    id: 'd',
    name: 'Dr. D',
    specialty: '',
    avatarUrl: '',
  ),
);

void main() {
  group('GetHomeOverview', () {
    late _Profiles profiles;
    late _Appointments appointments;
    late GetHomeOverview useCase;

    setUp(() {
      profiles = _Profiles();
      appointments = _Appointments();
      useCase = GetHomeOverview(
        profileRepository: profiles,
        doctorRepository: _Doctors(),
        appointmentRepository: appointments,
        clock: () => DateTime(2026, 11, 23, 15),
      );
    });

    test('combines all responses and picks the next upcoming visit', () async {
      appointments.items = [
        _appointment('past', DateTime(2026, 11, 20)),
        _appointment('later', DateTime(2026, 12, 5)),
        _appointment('today', DateTime(2026, 11, 23)),
      ];

      final result = await useCase();

      final overview = (result as Ok<HomeOverview>).value;
      expect(overview.user.greeting, 'Hi, Jonathan');
      expect(overview.healthServices.single.id, 'eye');
      expect(overview.upcomingAppointment?.id, 'today');
    });

    test('no future appointments -> the most recent past one', () async {
      appointments.items = [
        _appointment('old', DateTime(2023, 10, 22)),
        _appointment('recent', DateTime(2026, 1, 1)),
      ];
      final result = await useCase();
      expect(
        (result as Ok<HomeOverview>).value.upcomingAppointment?.id,
        'recent',
      );
    });

    test('no appointments at all -> no card', () async {
      final result = await useCase();
      expect((result as Ok<HomeOverview>).value.upcomingAppointment, isNull);
    });

    test('returns the failure when one request fails', () async {
      profiles.result = const Err(NetworkFailure());
      expect(await useCase(), const Err<HomeOverview>(NetworkFailure()));
    });
  });

  group('BookAppointment', () {
    const details = DoctorDetails(
      doctor: Doctor(
        id: 'd',
        name: 'Dr. D',
        specialty: '',
        address: '',
        distanceMeters: 0,
        avatarUrl: '',
      ),
      clinic: '',
      description: '',
      fee: Money(amount: 1, currency: 'USD'),
      contact: ContactOptions(),
      workingHours: [
        Slot(id: '10am', label: '10.00 AM'),
        Slot(id: '11am', label: '11.00 AM'),
      ],
      dates: [Slot(id: 'tue-24', label: 'Tue 24')],
      bookedSlots: {'tue-24|10am'},
    );

    test('passes the chosen slots to the repository', () async {
      final repo = _Appointments();
      final result = await BookAppointment(repo)(
        details: details,
        dateId: 'tue-24',
        timeId: '11am',
      );
      expect(result, isA<Ok<Appointment>>());
      expect(repo.bookedDate?.label, 'Tue 24');
      expect(repo.bookedTime?.label, '11.00 AM');
    });

    test(
      'rejects a slot that is already booked without calling the repository',
      () async {
        final repo = _Appointments();
        final result = await BookAppointment(repo)(
          details: details,
          dateId: 'tue-24',
          timeId: '10am',
        );

        expect(((result as Err).failure as ServerFailure).isConflict, isTrue);
        expect(repo.bookCalls, 0);
      },
    );

    test('rejects unknown slot ids', () async {
      final repo = _Appointments();
      final result = await BookAppointment(repo)(
        details: details,
        dateId: 'x',
        timeId: '10am',
      );
      expect(result, isA<Err<Appointment>>());
      expect(repo.bookCalls, 0);
    });
  });
}
