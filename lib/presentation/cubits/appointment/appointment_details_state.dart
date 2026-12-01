part of 'appointment_details_cubit.dart';

enum DetailsStatus { loading, success, error }

enum BookingStatus { idle, inProgress, success, failure }

class AppointmentDetailsState extends Equatable {
  const AppointmentDetailsState({
    this.status = DetailsStatus.loading,
    this.details,
    this.selectedTimeId,
    this.selectedDateId,
    this.bookingStatus = BookingStatus.idle,
    this.bookedAppointment,
    this.errorMessage,
  });

  final DetailsStatus status;
  final DoctorDetails? details;
  final String? selectedTimeId;
  final String? selectedDateId;
  final BookingStatus bookingStatus;

  /// Appointment created by a successful booking.
  final Appointment? bookedAppointment;
  final String? errorMessage;

  bool isTimeAvailable(String timeId) =>
      selectedDateId == null ||
      (details?.isAvailable(dateId: selectedDateId!, timeId: timeId) ?? false);

  bool get canBook =>
      details != null &&
      selectedTimeId != null &&
      selectedDateId != null &&
      isTimeAvailable(selectedTimeId!) &&
      bookingStatus != BookingStatus.inProgress;

  AppointmentDetailsState copyWith({
    DetailsStatus? status,
    DoctorDetails? details,
    String? Function()? selectedTimeId,
    String? Function()? selectedDateId,
    BookingStatus? bookingStatus,
    Appointment? Function()? bookedAppointment,
    String? Function()? errorMessage,
  }) {
    return AppointmentDetailsState(
      status: status ?? this.status,
      details: details ?? this.details,
      selectedTimeId: selectedTimeId != null
          ? selectedTimeId()
          : this.selectedTimeId,
      selectedDateId: selectedDateId != null
          ? selectedDateId()
          : this.selectedDateId,
      bookingStatus: bookingStatus ?? this.bookingStatus,
      bookedAppointment: bookedAppointment != null
          ? bookedAppointment()
          : this.bookedAppointment,
      errorMessage: errorMessage != null ? errorMessage() : this.errorMessage,
    );
  }

  @override
  List<Object?> get props => [
    status,
    details,
    selectedTimeId,
    selectedDateId,
    bookingStatus,
    bookedAppointment,
    errorMessage,
  ];
}
