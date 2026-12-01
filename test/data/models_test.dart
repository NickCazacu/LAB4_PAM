import 'package:flutter_test/flutter_test.dart';
import 'package:lab4_pam/core/error/exceptions.dart';
import 'package:lab4_pam/data/models/date_time_text.dart';
import 'package:lab4_pam/data/models/doctor_details_model.dart';
import 'package:lab4_pam/data/models/doctor_model.dart';
import 'package:lab4_pam/data/models/feed_model.dart';
import 'package:lab4_pam/domain/entities/entities.dart';

import '../helpers/fake_api.dart';

void main() {
  const doctorJson = {
    'id': 'doctor-002',
    'name': 'Dr. Sonja Litel',
    'specialty': 'Dental Specialist',
    'distance': '950 Sigrid Port - 753M from you',
    'avatarUrl': 'https://img/2.jpg',
    'isFavorite': false,
  };

  group('DoctorModel', () {
    test('fromJson -> toJson round trip keeps every field', () {
      expect(DoctorModel.fromJson(doctorJson).toJson(), doctorJson);
    });

    test('maps to the domain entity, splitting the distance text', () {
      final doctor = DoctorModel.fromJson(doctorJson).toEntity();
      expect(doctor.address, '950 Sigrid Port');
      expect(doctor.distanceMeters, 753);
      expect(doctor.distanceLabel, doctorJson['distance']);
      expect(doctor.serviceId, 'tooth');
    });

    test('text without a distance is kept as the address', () {
      expect(DoctorModel.parseDistance('Downtown clinic'), (
        'Downtown clinic',
        0,
      ));
    });

    test('links specialties to health services', () {
      final map = DoctorModel.serviceIdForSpecialty;
      expect(map('Dental Specialist'), 'tooth');
      expect(map('Ophthalmologist'), 'eye');
      expect(map('Pulmonologist'), 'lungs');
      expect(map('ENT Specialist'), 'ear');
      expect(map('Heart Specialist'), isNull); // "heart" contains "ear"
      expect(map('General Practitioner'), isNull);
    });

    test('missing id -> ParsingException', () {
      expect(
        () => DoctorModel.fromJson({...doctorJson}..remove('id')),
        throwsA(isA<ParsingException>()),
      );
    });
  });

  group('FeedModel (GET /feed)', () {
    late Map<String, dynamic> json;
    setUp(() => json = FakeApi().feed);

    test('parses user, services, doctors and appointment', () {
      final feed = FeedModel.fromJson(json);

      final user = feed.user.toEntity();
      expect(user.greeting, 'Hi, Jonathan');
      expect(user.hasUnreadNotifications, isTrue);
      expect(feed.healthServices.map((s) => s.id), [
        'tooth',
        'eye',
        'lungs',
        'ear',
      ]);
      expect(feed.nearbyDoctors, hasLength(2));

      final appointment = feed.appointment!.toEntity();
      expect(appointment.date, DateTime(2023, 10, 22));
      expect(appointment.timeRange, '08:00 AM - 10.30 AM');
      expect(appointment.doctor.name, 'Dr. Richar Kandowen');
      // The API sends no doctor id: one is built from the name.
      expect(appointment.doctor.id, 'dr-richar-kandowen');
    });

    test('appointment doctor reuses the id of a nearby doctor', () {
      ((json['appointment'] as Map)['doctor'] as Map)['name'] =
          'Dr. Sonja Litel';
      final feed = FeedModel.fromJson(json);
      expect(feed.appointment!.doctorId, 'doctor-002');
    });

    test('toJson can be decoded again', () {
      final model = FeedModel.fromJson(json);
      expect(FeedModel.fromJson(model.toJson()).toJson(), model.toJson());
    });

    test('invalid appointment date -> ParsingException', () {
      (json['appointment'] as Map)['date'] = 'tomorrow';
      expect(() => FeedModel.fromJson(json), throwsA(isA<ParsingException>()));
    });
  });

  group('DoctorDetailsModel (GET /feed/details)', () {
    const tapped = Doctor(
      id: 'doctor-002',
      name: 'Dr. Sonja Litel',
      specialty: 'Dental Specialist',
      address: '950 Sigrid Port',
      distanceMeters: 753,
      avatarUrl: '',
    );

    test('parses nested objects and the suggested slots', () {
      final model = DoctorDetailsModel.fromJson(FakeApi().details);
      final details = model.toEntity(
        doctor: tapped,
        bookedSlots: {DoctorDetails.slotKey('sun-4', '10am')},
      );

      expect(details.doctor, tapped);
      expect(details.clinic, 'Denteeth');
      expect(details.fee, const Money(amount: 120, currency: 'USD'));
      expect(
        details.contact,
        const ContactOptions(message: true, call: true, videoCall: true),
      );
      expect(details.workingHours.map((s) => s.id), ['10am', '11am', '12pm']);
      expect(details.dates.map((s) => s.label), ['Sun 4', 'Mon 5', 'Tue 6']);
      expect(details.defaultTimeId, '11am');
      expect(details.defaultDateId, 'sun-4');
      expect(details.isAvailable(dateId: 'sun-4', timeId: '10am'), isFalse);
      expect(details.firstFreeTime('sun-4'), '11am');
    });

    test('toJson can be decoded again', () {
      final model = DoctorDetailsModel.fromJson(FakeApi().details);
      final again = DoctorDetailsModel.fromJson(model.toJson());
      expect(again.toEntity(doctor: tapped), model.toEntity(doctor: tapped));
    });
  });

  group('DateTimeText', () {
    test('parseLongDate', () {
      expect(
        DateTimeText.parseLongDate('22 October, 2023'),
        DateTime(2023, 10, 22),
      );
      expect(DateTimeText.parseLongDate('5 Jan 2027'), DateTime(2027, 1, 5));
      for (final bad in ['31 February, 2023', '22 Octember, 2023', '']) {
        expect(
          () => DateTimeText.parseLongDate(bad),
          throwsA(isA<ParsingException>()),
        );
      }
    });

    test('splitTimeRange', () {
      expect(DateTimeText.splitTimeRange('08:00 AM - 10.30 AM'), (
        '08:00 AM',
        '10.30 AM',
      ));
      expect(DateTimeText.splitTimeRange('11.00 AM'), ('11.00 AM', ''));
    });

    test('resolveDayLabel finds the next date with that weekday and day', () {
      final today = DateTime(2026, 11, 24);
      expect(
        DateTimeText.resolveDayLabel('Sun 4', today),
        DateTime(2027, 4, 4),
      );
      expect(
        DateTimeText.resolveDayLabel('Mon 5', today),
        DateTime(2027, 4, 5),
      );
      expect(
        DateTimeText.resolveDayLabel('Tue 24', today),
        DateTime(2026, 11, 24),
      );
      expect(
        () => DateTimeText.resolveDayLabel('someday', today),
        throwsA(isA<ParsingException>()),
      );
    });

    test('addMinutes', () {
      expect(DateTimeText.addMinutes('10.00 AM', 30), '10.30 AM');
      expect(DateTimeText.addMinutes('11:45 AM', 30), '12:15 PM');
      expect(DateTimeText.addMinutes('12.00 PM', 30), '12.30 PM');
      expect(DateTimeText.addMinutes('11.30 PM', 45), '12.15 AM');
      expect(DateTimeText.addMinutes('noon', 30), '');
    });
  });
}
