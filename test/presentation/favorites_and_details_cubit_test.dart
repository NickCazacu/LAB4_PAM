import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lab4_pam/core/di/injection.dart';
import 'package:lab4_pam/core/utils/result.dart';
import 'package:lab4_pam/domain/entities/home_overview.dart';
import 'package:lab4_pam/presentation/cubits/appointment/appointment_details_cubit.dart';
import 'package:lab4_pam/presentation/cubits/favorites/favorites_cubit.dart';

import '../helpers/fake_api.dart';

void main() {
  late FakeApi api;
  late AppDependencies deps;

  setUp(() {
    api = FakeApi();
    deps = api.dependencies(clock: () => DateTime(2026, 11, 24));
  });

  group('FavoritesCubit', () {
    test('syncs from loaded data and keeps a toggle after reload', () async {
      api.doctors.last['isFavorite'] = true; // Dr. Sonja Litel
      final cubit = FavoritesCubit(deps.setFavorite);
      final home = await deps.getHomeOverview() as Ok<HomeOverview>;
      cubit.syncFrom(home.value.doctors);
      expect(cubit.state.ids, {'doctor-002'});

      await cubit.toggle('doctor-001');
      expect(cubit.state.ids, {'doctor-001', 'doctor-002'});
      expect(cubit.state.pendingIds, isEmpty);

      // A reload of the Home data still has the user's choice.
      final again = await deps.getHomeOverview() as Ok<HomeOverview>;
      cubit.syncFrom(again.value.doctors);
      expect(cubit.state.ids, {'doctor-001', 'doctor-002'});
      expect(api.requests.every((r) => r.startsWith('GET ')), isTrue);
    });

    test('optimistic update is rolled back when saving fails', () async {
      final cubit = FavoritesCubit(deps.setFavorite);
      api.networkError = const SocketException('offline');

      final pending = cubit.toggle('doctor-001');
      // The heart turns red immediately...
      expect(cubit.state.ids, {'doctor-001'});
      await pending;

      // ...and goes back when the doctor cannot be loaded.
      expect(cubit.state.ids, isEmpty);
      expect(cubit.state.errorCount, 1);
      expect(cubit.state.errorMessage, contains('Could not update favorites'));
    });
  });

  group('AppointmentDetailsCubit', () {
    AppointmentDetailsCubit buildCubit(String doctorId) =>
        AppointmentDetailsCubit(
          doctorId: doctorId,
          getDoctorDetails: deps.getDoctorDetails,
          bookAppointment: deps.bookAppointment,
        );

    test('loads details and pre-selects the slots chosen by the API', () async {
      final cubit = buildCubit('doctor-002');
      await cubit.load();

      expect(cubit.state.status, DetailsStatus.success);
      expect(cubit.state.details?.doctor.name, 'Dr. Sonja Litel');
      expect(cubit.state.details?.clinic, 'Denteeth');
      expect(cubit.state.selectedDateId, 'sun-4');
      expect(cubit.state.selectedTimeId, '11am');
    });

    test('books the slot and marks it as taken', () async {
      final cubit = buildCubit('doctor-002');
      await cubit.load();

      await cubit.book();

      expect(cubit.state.bookingStatus, BookingStatus.success);
      final appointment = cubit.state.bookedAppointment!;
      expect(appointment.doctor.name, 'Dr. Sonja Litel');
      expect(appointment.date, DateTime(2027, 4, 4)); // next "Sun 4"
      expect(appointment.timeRange, '11.00 AM - 11.30 AM');
      expect(cubit.state.isTimeAvailable('11am'), isFalse);
      expect(cubit.state.selectedTimeId, '10am');

      // Opening the page again skips the taken suggestion.
      final reopened = buildCubit('doctor-002');
      await reopened.load();
      expect(reopened.state.isTimeAvailable('11am'), isFalse);
      expect(reopened.state.selectedTimeId, '10am');
    });

    test('a 409 conflict is reported and the slot is disabled', () async {
      // Two pages open on the same doctor; the first one books 11am.
      final first = buildCubit('doctor-002');
      final second = buildCubit('doctor-002');
      await first.load();
      await second.load();
      await first.book();

      await second.book();

      expect(second.state.bookingStatus, BookingStatus.failure);
      expect(second.state.errorMessage, 'This time slot is already booked');
      expect(second.state.isTimeAvailable('11am'), isFalse);
    });

    test('shows the error state when details cannot be loaded', () async {
      api.forcedStatus = 500;
      final cubit = buildCubit('doctor-002');
      await cubit.load();
      expect(cubit.state.status, DetailsStatus.error);
      expect(cubit.state.errorMessage, 'Forced error');
    });
  });
}
