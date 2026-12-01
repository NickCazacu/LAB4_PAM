import 'dart:io';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lab4_pam/presentation/cubits/home/home_cubit.dart';

import '../helpers/fake_api.dart';

void main() {
  late FakeApi api;

  setUp(() {
    api = FakeApi()
      // The API has two doctors; one more makes filtering/sorting visible.
      ..addDoctor(
        id: 'doctor-003',
        name: 'Dr. Marcus Halden',
        specialty: 'Ophthalmologist',
        distance: '12 Kessler Avenue - 320M from you',
      );
  });

  HomeCubit buildCubit() => HomeCubit(
    api.dependencies().getHomeOverview,
    searchDebounce: Duration.zero,
  );

  List<String> names(HomeState s) =>
      s.visibleDoctors.map((d) => d.name).toList();

  group('HomeCubit', () {
    blocTest<HomeCubit, HomeState>(
      'emits Loading then Success sorted by distance',
      build: buildCubit,
      act: (cubit) => cubit.loadData(),
      expect: () => [
        isA<HomeState>().having((s) => s.status, 'status', HomeStatus.loading),
        isA<HomeState>()
            .having((s) => s.status, 'status', HomeStatus.success)
            .having((s) => names(s), 'by distance', [
              'Dr. Marcus Halden',
              'Dr. Emmly Lestiryno',
              'Dr. Sonja Litel',
            ])
            .having(
              (s) => s.data?.upcomingAppointment?.doctor.name,
              'appointment',
              'Dr. Richar Kandowen',
            ),
      ],
      // All Home data comes from a single GET /feed.
      verify: (_) => expect(api.requests, ['GET /feed']),
    );

    blocTest<HomeCubit, HomeState>(
      'emits Error when the server cannot be reached',
      setUp: () => api.networkError = const SocketException('refused'),
      build: buildCubit,
      act: (cubit) => cubit.loadData(),
      expect: () => [
        isA<HomeState>().having((s) => s.status, 'status', HomeStatus.loading),
        isA<HomeState>()
            .having((s) => s.status, 'status', HomeStatus.error)
            .having(
              (s) => s.errorMessage,
              'message',
              startsWith('Cannot reach the server'),
            ),
      ],
    );

    blocTest<HomeCubit, HomeState>(
      'emits Empty when the API returns no doctors',
      setUp: () => api.doctors = [],
      build: buildCubit,
      act: (cubit) => cubit.loadData(),
      skip: 1,
      expect: () => [
        isA<HomeState>().having((s) => s.status, 'status', HomeStatus.empty),
      ],
    );

    test('a failed refresh keeps the old data and reports the error', () async {
      final cubit = buildCubit();
      await cubit.loadData();
      api.forcedStatus = 503;

      await cubit.loadData();

      expect(cubit.state.status, HomeStatus.success);
      expect(cubit.state.visibleDoctors, hasLength(3));
      expect(cubit.state.errorMessage, 'Forced error');
      expect(cubit.state.isRefreshing, isFalse);
      await cubit.close();
    });

    test('search matches name and specialty (case-insensitive)', () async {
      final cubit = buildCubit();
      await cubit.loadData();

      cubit.searchChanged('DENTAL');
      await Future<void>.delayed(Duration.zero);
      expect(names(cubit.state), ['Dr. Sonja Litel']);

      cubit.searchChanged('nobody-matches');
      await Future<void>.delayed(Duration.zero);
      expect(cubit.state.status, HomeStatus.empty);
      await cubit.close();
    });

    test('filters by health service and toggles it off', () async {
      final cubit = buildCubit();
      await cubit.loadData();

      cubit.selectService('eye');
      expect(names(cubit.state), ['Dr. Marcus Halden']);

      cubit.selectService('tooth');
      expect(names(cubit.state), ['Dr. Sonja Litel']);

      cubit.selectService('tooth');
      expect(cubit.state.serviceId, isNull);
      expect(cubit.state.visibleDoctors, hasLength(3));
      await cubit.close();
    });

    test('sorts by name ignoring the "Dr." prefix', () async {
      final cubit = buildCubit();
      await cubit.loadData();

      cubit.changeSort(DoctorSort.nameAsc);
      expect(names(cubit.state).first, 'Dr. Emmly Lestiryno');

      cubit.changeSort(DoctorSort.nameDesc);
      expect(names(cubit.state).first, 'Dr. Sonja Litel');
      await cubit.close();
    });
  });
}
