import 'package:equatable/equatable.dart';

import 'doctor.dart';

class ContactOptions extends Equatable {
  const ContactOptions({
    this.message = false,
    this.call = false,
    this.videoCall = false,
  });

  final bool message;
  final bool call;
  final bool videoCall;

  @override
  List<Object?> get props => [message, call, videoCall];
}

class Money extends Equatable {
  const Money({required this.amount, required this.currency});

  final double amount;
  final String currency;

  @override
  List<Object?> get props => [amount, currency];
}

/// A selectable option on the booking screen (an hour or a day).
class Slot extends Equatable {
  const Slot({required this.id, required this.label});

  final String id;
  final String label;

  @override
  List<Object?> get props => [id, label];
}

/// Everything needed by the details/booking screen of one doctor.
class DoctorDetails extends Equatable {
  const DoctorDetails({
    required this.doctor,
    required this.clinic,
    required this.description,
    required this.fee,
    required this.contact,
    required this.workingHours,
    required this.dates,
    this.bookedSlots = const {},
    this.defaultTimeId,
    this.defaultDateId,
  });

  final Doctor doctor;
  final String clinic;
  final String description;
  final Money fee;
  final ContactOptions contact;
  final List<Slot> workingHours;
  final List<Slot> dates;

  /// Already taken combinations, stored as "dateId|timeId".
  final Set<String> bookedSlots;

  /// Slots the API suggests as the initial selection (may be `null`).
  final String? defaultTimeId;
  final String? defaultDateId;

  static String slotKey(String dateId, String timeId) => '$dateId|$timeId';

  bool isAvailable({required String dateId, required String timeId}) =>
      !bookedSlots.contains(slotKey(dateId, timeId));

  /// Same details with [dateId]/[timeId] marked as taken.
  DoctorDetails withBookedSlot(String dateId, String timeId) => DoctorDetails(
    doctor: doctor,
    clinic: clinic,
    description: description,
    fee: fee,
    contact: contact,
    workingHours: workingHours,
    dates: dates,
    bookedSlots: {...bookedSlots, slotKey(dateId, timeId)},
    defaultTimeId: defaultTimeId,
    defaultDateId: defaultDateId,
  );

  /// First free time on [dateId], or `null` when the day is fully booked.
  String? firstFreeTime(String dateId) => workingHours
      .where((h) => isAvailable(dateId: dateId, timeId: h.id))
      .firstOrNull
      ?.id;

  @override
  List<Object?> get props => [
    doctor,
    clinic,
    description,
    fee,
    contact,
    workingHours,
    dates,
    bookedSlots,
    defaultTimeId,
    defaultDateId,
  ];
}
